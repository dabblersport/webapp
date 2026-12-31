-- KAN-1147 local test only: live definitions of 31 Dec 2026 (pg_get_functiondef), as they were before the ticket.
CREATE OR REPLACE FUNCTION public.kan1082_check_common(p_profile_id uuid, p_sport_id uuid, p_level text, p_venue_space_id uuid, p_lat double precision, p_lng double precision)
 RETURNS uuid
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v_uid uuid;
BEGIN
  v_uid := public.kan1082_assert_profile(p_profile_id);
  IF NOT public.actor_is_host(p_profile_id) THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'not_partner';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.sports s WHERE s.id = p_sport_id AND s.is_active) THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'sport_not_active';
  END IF;
  IF p_level IS NOT NULL AND p_level NOT IN ('beginner', 'intermediate', 'advanced') THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'invalid_level';
  END IF;
  IF (p_venue_space_id IS NULL) = (p_lat IS NULL OR p_lng IS NULL) THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'location_venue_space_or_pin';
  END IF;
  IF p_venue_space_id IS NOT NULL
     AND NOT EXISTS (SELECT 1 FROM public.venue_spaces v WHERE v.id = p_venue_space_id AND v.is_active) THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'venue_space_not_found';
  END IF;
  RETURN v_uid;
END $function$;

CREATE OR REPLACE FUNCTION public.kan1082_class_json(p_class_id uuid)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  SELECT jsonb_build_object(
    'class_id', k.id, 'course_id', k.course_id, 'session_index', k.session_index,
    'kind', CASE WHEN k.course_id IS NULL THEN 'individual' ELSE 'course' END,
    'title', k.title, 'description', k.description, 'level', k.level,
    'sport_id', k.sport_id, 'sport_name_en', s.name_en, 'sport_name_ar', s.name_ar, 'sport_emoji', s.emoji,
    'partner_profile_id', k.partner_profile_id, 'partner_name', public.kan1082_partner_name(k.partner_profile_id),
    'venue_space_id', k.venue_space_id, 'place_label', public.kan1082_place_label(k.venue_space_id, k.pin_label),
    'pin_lat', k.pin_lat, 'pin_lng', k.pin_lng,
    'venue_lat', (SELECT v.lat FROM public.venue_spaces vs JOIN public.venues v ON v.id = vs.venue_id WHERE vs.id = k.venue_space_id),
    'venue_lng', (SELECT v.lng FROM public.venue_spaces vs JOIN public.venues v ON v.id = vs.venue_id WHERE vs.id = k.venue_space_id), 'start_at', k.start_at, 'end_at', k.end_at, 'timezone', k.timezone,
    'capacity', k.capacity, 'spots_left', greatest(k.capacity - public.kan1082_booked_count(k.id), 0),
    'price_aed', k.price_aed, 'is_published', k.is_published, 'is_cancelled', k.is_cancelled,
    'cancelled_at', k.cancelled_at, 'cancel_reason', k.cancel_reason,  -- KAN-1082c
    'my_status', CASE WHEN EXISTS (SELECT 1 FROM public.class_bookings b WHERE b.class_id = k.id AND b.user_id = auth.uid()
                                     AND b.status = 'active') THEN 'booked'
                      WHEN EXISTS (SELECT 1 FROM public.class_waitlist w WHERE w.class_id = k.id AND w.user_id = auth.uid())
                        THEN 'waitlisted' END,
    'my_booking_id', (SELECT b.id FROM public.class_bookings b WHERE b.class_id = k.id AND b.user_id = auth.uid()
                        AND b.status = 'active' LIMIT 1),
    'my_waitlist_position', (SELECT w.position FROM public.class_waitlist w WHERE w.class_id = k.id AND w.user_id = auth.uid() LIMIT 1),
    'is_owner', k.partner_user_id = auth.uid(),
    'conversation_id', public.kan1082_conversation_for_class(k.id),
    -- KAN-1093 design frame 2A
    'booked_count', public.kan1082_booked_count(k.id),
    'players', COALESCE((
      SELECT jsonb_agg(jsonb_build_object('profile_id', x.profile_id, 'display_name', x.display_name,
                                          'avatar_url', x.avatar_url) ORDER BY x.booked_at, x.id)
      FROM (SELECT b.id, b.booked_at, b.profile_id, p.display_name, p.avatar_url
              FROM public.class_bookings b JOIN public.profiles p ON p.id = b.profile_id
             WHERE b.class_id = k.id AND b.status = 'active'
               AND NOT public.is_blocked(auth.uid(), b.user_id)
             ORDER BY b.booked_at, b.id LIMIT 6) x), '[]'::jsonb),
    'partner_avatar_url', hp.avatar_url,
    'partner_verified', COALESCE(hp.verified, false),
    'is_favourite', EXISTS (SELECT 1 FROM public.favorites f WHERE f.class_id = k.id AND f.user_id = auth.uid()),
    -- KAN-1093 design frame 4D
    'waitlist_when_full', k.waitlist_when_full,
    -- KAN-1093 creation frames "Add if you like"
    'ages', k.ages, 'what_to_bring', k.what_to_bring, 'coach_bio', k.coach_bio)
  FROM public.classes k JOIN public.sports s ON s.id = k.sport_id
  LEFT JOIN public.profiles hp ON hp.id = k.partner_profile_id
  WHERE k.id = p_class_id;
$function$;

CREATE OR REPLACE FUNCTION public.rpc_get_class(p_class_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v jsonb; v_course uuid;
BEGIN
  IF NOT public.kan1082_can_view_class(p_class_id) THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'not_found';
  END IF;
  v := public.kan1082_class_json(p_class_id);
  v_course := (v->>'course_id')::uuid;
  IF v_course IS NOT NULL THEN
    v := v || (SELECT jsonb_build_object('course_title', co.title, 'booking_mode', co.booking_mode,
                                         'course_price_aed', co.course_price_aed, 'drop_in_price_aed', co.drop_in_price_aed,
                                         'session_count', co.session_count)
                 FROM public.courses co WHERE co.id = v_course);
  END IF;
  RETURN v;
END $function$;

CREATE OR REPLACE FUNCTION public.rpc_get_course(p_course_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
  IF NOT public.kan1082_can_view_course(p_course_id) THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'not_found';
  END IF;
  RETURN (SELECT jsonb_build_object(
    'course_id', co.id, 'title', co.title, 'description', co.description, 'level', co.level,
    'sport_id', co.sport_id, 'sport_name_en', s.name_en, 'sport_name_ar', s.name_ar, 'sport_emoji', s.emoji,
    'partner_profile_id', co.partner_profile_id, 'partner_name', public.kan1082_partner_name(co.partner_profile_id),
    'venue_space_id', co.venue_space_id, 'place_label', public.kan1082_place_label(co.venue_space_id, co.pin_label),
    'pin_lat', co.pin_lat, 'pin_lng', co.pin_lng,
    'venue_lat', (SELECT v.lat FROM public.venue_spaces vs JOIN public.venues v ON v.id = vs.venue_id WHERE vs.id = co.venue_space_id),
    'venue_lng', (SELECT v.lng FROM public.venue_spaces vs JOIN public.venues v ON v.id = vs.venue_id WHERE vs.id = co.venue_space_id), 'capacity', co.capacity, 'days_of_week', co.days_of_week,
    'start_time', co.start_time, 'duration_minutes', co.duration_minutes, 'start_date', co.start_date,
    'session_count', co.session_count, 'timezone', co.timezone, 'booking_mode', co.booking_mode,
    'course_price_aed', co.course_price_aed, 'drop_in_price_aed', co.drop_in_price_aed,
    'is_published', co.is_published, 'is_cancelled', co.is_cancelled, 'is_owner', co.partner_user_id = auth.uid(),
    'cancelled_at', co.cancelled_at, 'cancel_reason', co.cancel_reason,  -- KAN-1082c
    'conversation_id', (SELECT c.id FROM public.msg_conversations c WHERE c.course_id = co.id),
    'my_course_booked', EXISTS (SELECT 1 FROM public.class_bookings b WHERE b.course_id = co.id AND b.user_id = auth.uid()
                                  AND b.status = 'active' AND b.kind = 'course'),
    'waitlist_when_full', co.waitlist_when_full,  -- KAN-1093 design frame 4D
    'ages', co.ages, 'what_to_bring', co.what_to_bring, 'coach_bio', co.coach_bio,  -- KAN-1093 creation frames
    'sessions', COALESCE((SELECT jsonb_agg(public.kan1082_class_json(k.id) ORDER BY k.start_at)
                            FROM public.classes k WHERE k.course_id = co.id), '[]'::jsonb))
    FROM public.courses co JOIN public.sports s ON s.id = co.sport_id WHERE co.id = p_course_id);
END $function$;

CREATE OR REPLACE FUNCTION public.rpc_list_classes(p_sport_ids uuid[] DEFAULT NULL::uuid[], p_from timestamp with time zone DEFAULT now(), p_to timestamp with time zone DEFAULT NULL::timestamp with time zone, p_kind text DEFAULT NULL::text)
 RETURNS TABLE(class_id uuid, course_id uuid, kind text, title text, course_title text, session_index integer, session_count integer, sport_id uuid, sport_name_en text, sport_name_ar text, sport_emoji text, level text, partner_profile_id uuid, partner_name text, venue_space_id uuid, place_label text, pin_lat double precision, pin_lng double precision, start_at timestamp with time zone, end_at timestamp with time zone, capacity integer, spots_left integer, booking_mode text, price_aed numeric, course_price_aed numeric, drop_in_price_aed numeric, my_status text)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  SELECT k.id, k.course_id, CASE WHEN k.course_id IS NULL THEN 'individual' ELSE 'course' END,
         k.title, co.title, k.session_index, co.session_count,
         k.sport_id, s.name_en, s.name_ar, s.emoji, k.level, k.partner_profile_id,
         public.kan1082_partner_name(k.partner_profile_id), k.venue_space_id,
         public.kan1082_place_label(k.venue_space_id, k.pin_label), k.pin_lat, k.pin_lng, k.start_at, k.end_at,
         k.capacity, greatest(k.capacity - public.kan1082_booked_count(k.id), 0),
         co.booking_mode, k.price_aed, co.course_price_aed, co.drop_in_price_aed,
         CASE WHEN EXISTS (SELECT 1 FROM public.class_bookings b WHERE b.class_id = k.id AND b.user_id = auth.uid()
                             AND b.status = 'active') THEN 'booked'
              WHEN EXISTS (SELECT 1 FROM public.class_waitlist w WHERE w.class_id = k.id AND w.user_id = auth.uid())
                THEN 'waitlisted' END
    FROM public.classes k
    JOIN public.sports s ON s.id = k.sport_id
    LEFT JOIN public.courses co ON co.id = k.course_id
   WHERE k.is_published AND NOT k.is_cancelled AND (co.id IS NULL OR (co.is_published AND NOT co.is_cancelled))
     AND k.start_at >= COALESCE(p_from, now())
     AND (p_to IS NULL OR k.start_at < p_to)
     AND (p_sport_ids IS NULL OR cardinality(p_sport_ids) = 0 OR k.sport_id = ANY (p_sport_ids))
     AND (p_kind IS NULL OR (p_kind = 'individual' AND k.course_id IS NULL) OR (p_kind = 'course' AND k.course_id IS NOT NULL))
   ORDER BY k.start_at
   LIMIT 500;
$function$;

CREATE OR REPLACE FUNCTION public.rpc_my_classes(p_role text, p_when text, p_limit integer DEFAULT 30, p_before timestamp with time zone DEFAULT NULL::timestamp with time zone)
 RETURNS TABLE(kind text, class_id uuid, course_id uuid, title text, course_title text, sport_id uuid, sport_name_en text, sport_name_ar text, sport_emoji text, start_at timestamp with time zone, end_at timestamp with time zone, place_label text, capacity integer, booked_count integer, waitlist_count integer, paid_count integer, my_status text, my_waitlist_position integer, my_booking_id uuid, my_paid boolean, status text, is_published boolean, cancel_reason text, session_index integer, session_count integer, level text, price_aed numeric, partner_name text, partner_avatar_url text)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
#variable_conflict use_column
DECLARE v_uid uuid := auth.uid(); v_limit integer := least(greatest(coalesce(p_limit, 30), 1), 100);
        v_up boolean;
BEGIN
  IF v_uid IS NULL THEN RAISE EXCEPTION USING errcode = 'P0001', message = 'not_authenticated'; END IF;
  IF p_role IS NULL OR p_role NOT IN ('hosting', 'booked') THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'invalid_role';
  END IF;
  IF p_when IS NULL OR p_when NOT IN ('upcoming', 'past') THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'invalid_when';
  END IF;
  v_up := p_when = 'upcoming';
  RETURN QUERY
  WITH mine AS (
    SELECT DISTINCT ON (m.class_id) m.class_id, m.st, m.pos, m.bid, m.paid
      FROM (SELECT b.class_id, 'booked'::text AS st, NULL::int AS pos, b.id AS bid, (b.paid_at IS NOT NULL) AS paid
              FROM public.class_bookings b WHERE b.user_id = v_uid AND b.status = 'active'
            UNION ALL
            SELECT w.class_id, 'waitlisted'::text,
                   (SELECT count(*)::int FROM public.class_waitlist w2
                     WHERE w2.class_id = w.class_id AND (w2.position, w2.joined_at) <= (w.position, w.joined_at)),
                   NULL::uuid, NULL::boolean
              FROM public.class_waitlist w WHERE w.user_id = v_uid) m
     WHERE p_role = 'booked'
     ORDER BY m.class_id, (m.st = 'booked') DESC, m.pos
  ), rows_ AS (
    SELECT k.id, NULL::text AS st, NULL::int AS pos, NULL::uuid AS bid, NULL::boolean AS paid
      FROM public.classes k
     WHERE p_role = 'hosting' AND k.partner_user_id = v_uid
       AND k.partner_profile_id IN (SELECT p.id FROM public.profiles p WHERE p.user_id = v_uid)
    UNION ALL
    SELECT mine.class_id, mine.st, mine.pos, mine.bid, mine.paid FROM mine
  )
  SELECT CASE WHEN k.course_id IS NULL THEN 'class' ELSE 'course' END,
         k.id, k.course_id, k.title, co.title, k.sport_id, s.name_en, s.name_ar, s.emoji, k.start_at, k.end_at,
         public.kan1082_place_label(k.venue_space_id, k.pin_label), k.capacity,
         public.kan1082_booked_count(k.id),
         (SELECT count(*)::int FROM public.class_waitlist w WHERE w.class_id = k.id),
         CASE WHEN p_role = 'hosting' THEN
           (SELECT count(*)::int FROM public.class_bookings b
             WHERE b.class_id = k.id AND b.status = 'active' AND b.paid_at IS NOT NULL) END,
         r.st, r.pos, r.bid, r.paid,
         CASE WHEN k.is_cancelled THEN 'cancelled'
              WHEN k.end_at < now() THEN 'ended'
              WHEN k.start_at <= now() THEN 'ongoing'
              WHEN public.kan1082_booked_count(k.id) >= k.capacity THEN 'full'
              ELSE 'open' END,
         k.is_published AND COALESCE(co.is_published, true),
         k.cancel_reason, k.session_index, co.session_count,
         -- KAN-1093 design frames 6A / 6B
         k.level,
         CASE WHEN k.course_id IS NULL THEN k.price_aed
              ELSE COALESCE(co.drop_in_price_aed, co.course_price_aed) END,
         hp.display_name, hp.avatar_url
    FROM rows_ r
    JOIN public.classes k ON k.id = r.id
    JOIN public.sports s ON s.id = k.sport_id
    LEFT JOIN public.courses co ON co.id = k.course_id
    LEFT JOIN public.profiles hp ON hp.id = k.partner_profile_id
   WHERE (v_up AND k.end_at >= now() AND (p_before IS NULL OR k.start_at > p_before))
      OR (NOT v_up AND k.end_at < now() AND (p_before IS NULL OR k.start_at < p_before))
   ORDER BY CASE WHEN v_up THEN k.start_at END ASC, CASE WHEN NOT v_up THEN k.start_at END DESC, k.id
   LIMIT v_limit;
END $function$;

CREATE OR REPLACE FUNCTION public.rpc_create_class(p_profile_id uuid, p_sport_id uuid, p_title text, p_start_at timestamp with time zone, p_end_at timestamp with time zone, p_capacity integer, p_price_aed numeric, p_level text DEFAULT NULL::text, p_description text DEFAULT NULL::text, p_venue_space_id uuid DEFAULT NULL::uuid, p_pin_lat double precision DEFAULT NULL::double precision, p_pin_lng double precision DEFAULT NULL::double precision, p_pin_label text DEFAULT NULL::text, p_request_id uuid DEFAULT NULL::uuid, p_waitlist_when_full boolean DEFAULT true, p_ages text DEFAULT NULL::text, p_what_to_bring text DEFAULT NULL::text, p_coach_bio text DEFAULT NULL::text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v_uid uuid; v_id uuid;
BEGIN
  v_uid := public.kan1082_check_common(p_profile_id, p_sport_id, p_level, p_venue_space_id, p_pin_lat, p_pin_lng);
  IF p_request_id IS NOT NULL THEN
    PERFORM pg_advisory_xact_lock(hashtextextended('rpc_create_class:' || p_profile_id || ':' || p_request_id, 0));
    SELECT c.id INTO v_id FROM public.classes c WHERE c.partner_profile_id = p_profile_id AND c.request_id = p_request_id;
    IF FOUND THEN RETURN v_id; END IF;
  END IF;
  IF p_start_at IS NULL OR p_start_at <= now() THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'start_in_past';
  END IF;
  INSERT INTO public.classes (partner_profile_id, partner_user_id, sport_id, title, description, level, venue_space_id,
                              pin_lat, pin_lng, pin_label, capacity, start_at, end_at, price_aed, request_id,
                              waitlist_when_full, ages, what_to_bring, coach_bio)
  VALUES (p_profile_id, v_uid, p_sport_id, btrim(p_title), p_description, p_level, p_venue_space_id,
          p_pin_lat, p_pin_lng, p_pin_label, p_capacity, p_start_at, p_end_at, p_price_aed, p_request_id,
          COALESCE(p_waitlist_when_full, true), p_ages, p_what_to_bring, p_coach_bio)
  RETURNING id INTO v_id;
  INSERT INTO public.msg_conversations (kind, class_id) VALUES ('class', v_id);
  INSERT INTO public.msg_conversation_members (conversation_id, user_id)
  SELECT c.id, v_uid FROM public.msg_conversations c WHERE c.class_id = v_id;
  RETURN v_id;
END $function$;

CREATE OR REPLACE FUNCTION public.rpc_create_course(p_profile_id uuid, p_sport_id uuid, p_title text, p_days_of_week smallint[], p_start_time time without time zone, p_duration_minutes integer, p_start_date date, p_session_count integer, p_capacity integer, p_booking_mode text, p_course_price_aed numeric DEFAULT NULL::numeric, p_drop_in_price_aed numeric DEFAULT NULL::numeric, p_level text DEFAULT NULL::text, p_description text DEFAULT NULL::text, p_venue_space_id uuid DEFAULT NULL::uuid, p_pin_lat double precision DEFAULT NULL::double precision, p_pin_lng double precision DEFAULT NULL::double precision, p_pin_label text DEFAULT NULL::text, p_request_id uuid DEFAULT NULL::uuid, p_waitlist_when_full boolean DEFAULT true, p_ages text DEFAULT NULL::text, p_what_to_bring text DEFAULT NULL::text, p_coach_bio text DEFAULT NULL::text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v_uid uuid; v_id uuid; d date; i integer := 0; v_start timestamptz; v_guard integer := 0;
        v_wl boolean := COALESCE(p_waitlist_when_full, true);
BEGIN
  v_uid := public.kan1082_check_common(p_profile_id, p_sport_id, p_level, p_venue_space_id, p_pin_lat, p_pin_lng);
  IF p_request_id IS NOT NULL THEN
    PERFORM pg_advisory_xact_lock(hashtextextended('rpc_create_course:' || p_profile_id || ':' || p_request_id, 0));
    SELECT c.id INTO v_id FROM public.courses c WHERE c.partner_profile_id = p_profile_id AND c.request_id = p_request_id;
    IF FOUND THEN RETURN v_id; END IF;
  END IF;
  IF p_start_date IS NULL OR p_start_date < (now() AT TIME ZONE 'Asia/Dubai')::date THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'start_in_past';
  END IF;
  INSERT INTO public.courses (partner_profile_id, partner_user_id, sport_id, title, description, level, venue_space_id,
                              pin_lat, pin_lng, pin_label, capacity, days_of_week, start_time, duration_minutes,
                              start_date, session_count, booking_mode, course_price_aed, drop_in_price_aed, request_id,
                              waitlist_when_full, ages, what_to_bring, coach_bio)
  VALUES (p_profile_id, v_uid, p_sport_id, btrim(p_title), p_description, p_level, p_venue_space_id,
          p_pin_lat, p_pin_lng, p_pin_label, p_capacity, p_days_of_week, p_start_time, p_duration_minutes,
          p_start_date, p_session_count, p_booking_mode,
          CASE WHEN p_booking_mode <> 'drop_in_only' THEN p_course_price_aed END,
          CASE WHEN p_booking_mode <> 'course_only' THEN p_drop_in_price_aed END, p_request_id, v_wl,
          p_ages, p_what_to_bring, p_coach_bio)
  RETURNING id INTO v_id;

  d := p_start_date;
  WHILE i < p_session_count LOOP
    v_guard := v_guard + 1;
    IF v_guard > 800 THEN RAISE EXCEPTION 'session generation did not terminate'; END IF;
    IF extract(isodow FROM d)::smallint = ANY (p_days_of_week) THEN
      v_start := (d + p_start_time) AT TIME ZONE 'Asia/Dubai';
      IF v_start > now() THEN
        i := i + 1;
        INSERT INTO public.classes (course_id, session_index, partner_profile_id, partner_user_id, sport_id, title,
                                    description, level, venue_space_id, pin_lat, pin_lng, pin_label, capacity,
                                    start_at, end_at, waitlist_when_full, ages, what_to_bring, coach_bio)
        VALUES (v_id, i, p_profile_id, v_uid, p_sport_id, btrim(p_title), p_description, p_level, p_venue_space_id,
                p_pin_lat, p_pin_lng, p_pin_label, p_capacity, v_start,
                v_start + make_interval(mins => p_duration_minutes), v_wl, p_ages, p_what_to_bring, p_coach_bio);
      END IF;
    END IF;
    d := d + 1;
  END LOOP;

  INSERT INTO public.msg_conversations (kind, course_id) VALUES ('course', v_id);
  INSERT INTO public.msg_conversation_members (conversation_id, user_id)
  SELECT c.id, v_uid FROM public.msg_conversations c WHERE c.course_id = v_id;
  RETURN v_id;
END $function$;

CREATE OR REPLACE FUNCTION public.rpc_update_class(p_class_id uuid, p_title text DEFAULT NULL::text, p_description text DEFAULT NULL::text, p_level text DEFAULT NULL::text, p_capacity integer DEFAULT NULL::integer, p_start_at timestamp with time zone DEFAULT NULL::timestamp with time zone, p_end_at timestamp with time zone DEFAULT NULL::timestamp with time zone, p_price_aed numeric DEFAULT NULL::numeric, p_is_published boolean DEFAULT NULL::boolean, p_clear_level boolean DEFAULT false, p_waitlist_when_full boolean DEFAULT NULL::boolean, p_ages text DEFAULT NULL::text, p_what_to_bring text DEFAULT NULL::text, p_coach_bio text DEFAULT NULL::text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE k public.classes%ROWTYPE; v_uid uuid := auth.uid(); b record;  -- KAN-1123
BEGIN
  SELECT * INTO k FROM public.classes WHERE id = p_class_id FOR UPDATE;
  IF k.id IS NULL OR v_uid IS NULL OR k.partner_user_id <> v_uid THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'not_owner';
  END IF;
  PERFORM public.kan1082_assert_profile(k.partner_profile_id);
  IF k.is_cancelled THEN RAISE EXCEPTION USING errcode = 'P0001', message = 'cancelled'; END IF;
  IF p_level IS NOT NULL AND p_level NOT IN ('beginner', 'intermediate', 'advanced') THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'invalid_level';
  END IF;
  IF p_capacity IS NOT NULL AND p_capacity < public.kan1082_booked_count(p_class_id) THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'capacity_below_booked';
  END IF;
  IF (p_start_at IS NOT NULL OR p_end_at IS NOT NULL) AND COALESCE(p_start_at, k.start_at) <= now() THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'start_in_past';
  END IF;
  IF p_price_aed IS NOT NULL AND k.course_id IS NOT NULL THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'price_is_on_course';
  END IF;
  UPDATE public.classes SET
    title        = COALESCE(btrim(p_title), title),
    description  = COALESCE(p_description, description),
    level        = CASE WHEN p_clear_level THEN NULL ELSE COALESCE(p_level, level) END,
    capacity     = COALESCE(p_capacity, capacity),
    start_at     = COALESCE(p_start_at, start_at),
    end_at       = COALESCE(p_end_at, end_at),
    price_aed    = COALESCE(p_price_aed, price_aed),
    is_published = COALESCE(p_is_published, is_published),
    waitlist_when_full = COALESCE(p_waitlist_when_full, waitlist_when_full),
    ages          = COALESCE(p_ages, ages),
    what_to_bring = COALESCE(p_what_to_bring, what_to_bring),
    coach_bio     = COALESCE(p_coach_bio, coach_bio),
    updated_at   = now()
  WHERE id = p_class_id;
  IF p_start_at IS NOT NULL AND p_start_at <> k.start_at THEN
    PERFORM public.class_reminder_plan_class(p_class_id);
  END IF;
  IF p_capacity IS NOT NULL AND p_capacity > k.capacity THEN
    PERFORM public.kan1082_promote_waitlist(p_class_id);
  END IF;
  -- KAN-1123: a published class got a new start: everyone booked or waiting hears once, the Partner never.
  -- After the promotion above, so a player who just got a place reads the booked text. The key carries the new start
  -- and this call's time, so every later reschedule sends again (also back to an earlier time).
  IF p_start_at IS NOT NULL AND p_start_at <> k.start_at AND COALESCE(p_is_published, k.is_published) THEN
    FOR b IN SELECT x.user_id, bool_or(x.is_booked) AS is_booked
               FROM (SELECT cb.user_id, true AS is_booked FROM public.class_bookings cb
                      WHERE cb.class_id = p_class_id AND cb.status = 'active'
                     UNION ALL
                     SELECT w.user_id, false FROM public.class_waitlist w WHERE w.class_id = p_class_id) x
              WHERE x.user_id <> k.partner_user_id GROUP BY x.user_id LOOP
      PERFORM public.kan1082_notify(b.user_id, 'class.rescheduled', COALESCE(btrim(p_title), k.title), 'class', p_class_id, v_uid,
                                    'class.rescheduled:' || p_class_id || ':' || b.user_id || ':'
                                      || extract(epoch FROM p_start_at) || ':' || extract(epoch FROM now()),
                                    public.kan1123_rescheduled_args(k.start_at, p_start_at, b.is_booked));
    END LOOP;
  END IF;
  RETURN p_class_id;
END $function$;

CREATE OR REPLACE FUNCTION public.rpc_update_course(p_course_id uuid, p_title text DEFAULT NULL::text, p_description text DEFAULT NULL::text, p_level text DEFAULT NULL::text, p_capacity integer DEFAULT NULL::integer, p_course_price_aed numeric DEFAULT NULL::numeric, p_drop_in_price_aed numeric DEFAULT NULL::numeric, p_is_published boolean DEFAULT NULL::boolean, p_clear_level boolean DEFAULT false, p_waitlist_when_full boolean DEFAULT NULL::boolean, p_ages text DEFAULT NULL::text, p_what_to_bring text DEFAULT NULL::text, p_coach_bio text DEFAULT NULL::text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE c public.courses%ROWTYPE; v_uid uuid := auth.uid(); s uuid;
BEGIN
  SELECT * INTO c FROM public.courses WHERE id = p_course_id FOR UPDATE;
  IF c.id IS NULL OR v_uid IS NULL OR c.partner_user_id <> v_uid THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'not_owner';
  END IF;
  PERFORM public.kan1082_assert_profile(c.partner_profile_id);
  IF c.is_cancelled THEN RAISE EXCEPTION USING errcode = 'P0001', message = 'cancelled'; END IF;
  IF p_level IS NOT NULL AND p_level NOT IN ('beginner', 'intermediate', 'advanced') THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'invalid_level';
  END IF;
  IF p_capacity IS NOT NULL AND EXISTS (
       SELECT 1 FROM public.classes k WHERE k.course_id = p_course_id AND k.start_at > now()
          AND public.kan1082_booked_count(k.id) > p_capacity) THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'capacity_below_booked';
  END IF;
  UPDATE public.courses SET
    title             = COALESCE(btrim(p_title), title),
    description       = COALESCE(p_description, description),
    level             = CASE WHEN p_clear_level THEN NULL ELSE COALESCE(p_level, level) END,
    capacity          = COALESCE(p_capacity, capacity),
    course_price_aed  = CASE WHEN booking_mode <> 'drop_in_only' THEN COALESCE(p_course_price_aed, course_price_aed) END,
    drop_in_price_aed = CASE WHEN booking_mode <> 'course_only' THEN COALESCE(p_drop_in_price_aed, drop_in_price_aed) END,
    is_published      = COALESCE(p_is_published, is_published),
    waitlist_when_full = COALESCE(p_waitlist_when_full, waitlist_when_full),
    ages              = COALESCE(p_ages, ages),
    what_to_bring     = COALESCE(p_what_to_bring, what_to_bring),
    coach_bio         = COALESCE(p_coach_bio, coach_bio),
    updated_at        = now()
  WHERE id = p_course_id;
  UPDATE public.classes k SET
    title       = COALESCE(btrim(p_title), k.title),
    description = COALESCE(p_description, k.description),
    level       = CASE WHEN p_clear_level THEN NULL ELSE COALESCE(p_level, k.level) END,
    capacity    = COALESCE(p_capacity, k.capacity),
    is_published = COALESCE(p_is_published, k.is_published),
    waitlist_when_full = COALESCE(p_waitlist_when_full, k.waitlist_when_full),
    ages          = COALESCE(p_ages, k.ages),
    what_to_bring = COALESCE(p_what_to_bring, k.what_to_bring),
    coach_bio     = COALESCE(p_coach_bio, k.coach_bio),
    updated_at  = now()
  WHERE k.course_id = p_course_id AND k.start_at > now() AND NOT k.is_cancelled;
  IF p_capacity IS NOT NULL AND p_capacity > c.capacity THEN
    FOR s IN SELECT k.id FROM public.classes k WHERE k.course_id = p_course_id AND k.start_at > now() AND NOT k.is_cancelled LOOP
      PERFORM public.kan1082_promote_waitlist(s);
    END LOOP;
  END IF;
  RETURN p_course_id;
END $function$;

CREATE OR REPLACE FUNCTION public.rpc_partner_profile(p_profile_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  c_classes  constant integer := 30;
  c_upcoming constant integer := 10;
  c_venues   constant integer := 50;
  v_uid uuid := auth.uid();
  v_user uuid; v_persona text; v_active boolean; v_owner boolean;
  v_counts jsonb; v_venue_count integer;
  v_venues jsonb; v_venues_more boolean;
  v_classes jsonb; v_classes_more boolean;
  v_upcoming jsonb; v_upcoming_more boolean;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'not_authenticated';
  END IF;

  SELECT p.user_id, p.persona_type, p.is_active INTO v_user, v_persona, v_active
    FROM public.profiles p WHERE p.id = p_profile_id;
  v_owner := COALESCE(v_user = v_uid, false);

  -- Unknown, deactivated (to anyone but its owner, as the profiles policies do) or not a partner: zeros and empty lists.
  IF v_user IS NULL OR NOT (v_owner OR COALESCE(v_active, false)) OR v_persona NOT IN ('partner', 'host') THEN
    RETURN jsonb_build_object(
      'is_owner', v_owner,
      'counts', jsonb_build_object('venues', 0, 'classes_total', 0, 'classes', 0, 'courses', 0, 'people_booked', 0),
      'venues', '[]'::jsonb, 'venues_has_more', false,
      'classes', '[]'::jsonb, 'classes_has_more', false,
      'upcoming', '[]'::jsonb, 'upcoming_has_more', false);
  END IF;

  -- Counts ---------------------------------------------------------------------------------------------------------
  SELECT count(*)::int INTO v_venue_count FROM public.venues v WHERE v.owner_user_id = v_user AND v.is_active;

  WITH live AS (
    SELECT k.id, k.course_id
      FROM public.classes k LEFT JOIN public.courses co ON co.id = k.course_id
     WHERE k.partner_profile_id = p_profile_id AND k.partner_user_id = v_user
       AND k.is_published AND NOT k.is_cancelled
       AND (co.id IS NULL OR (co.is_published AND NOT co.is_cancelled))
  ), n AS (
    SELECT (count(*) FILTER (WHERE l.course_id IS NULL))::int AS classes, count(DISTINCT l.course_id)::int AS courses
      FROM live l
  )
  SELECT jsonb_build_object('venues', v_venue_count, 'classes_total', n.classes + n.courses,
                            'classes', n.classes, 'courses', n.courses,
                            -- Distinct people: a course booking writes one row per session.
                            'people_booked', (SELECT count(DISTINCT b.user_id)::int
                                                FROM live l JOIN public.class_bookings b ON b.class_id = l.id
                                               WHERE b.status = 'active'))
    INTO v_counts FROM n;

  -- Venues: the active ones he owns, then (owner only) his submissions waiting for approval ---------------------------
  WITH src AS (
    SELECT v.id, false AS in_review, v.name_en, v.name_ar, COALESCE(a.name, v.area) AS area, v.created_at,
           -- KAN-1067: the same two sources as v_venues_with_sports; Google is a separate, labelled fallback.
           r.composite_score AS rating, COALESCE(r.event_count, 0) AS rating_count, v.google_rating,
           (SELECT jsonb_agg(jsonb_build_object('sport_id', s.id, 'sport_key', s.sport_key, 'name_en', s.name_en,
                                                'name_ar', s.name_ar) ORDER BY s.name_en)
              FROM public.sports s
             WHERE s.id IN (SELECT vs.sport_id FROM public.venue_spaces vs WHERE vs.venue_id = v.id AND vs.is_active)
                -- a venue approved a moment ago has no spaces yet: use its own sport keys
                OR (NOT EXISTS (SELECT 1 FROM public.venue_spaces vs WHERE vs.venue_id = v.id AND vs.is_active
                                   AND vs.sport_id IS NOT NULL)
                    AND s.sport_key = ANY (v.sports))) AS sports
      FROM public.venues v
      LEFT JOIN public.areas a ON a.id = v.area_id
      LEFT JOIN public.venue_rating_aggregate r ON r.venue_id = v.id
     WHERE v.owner_user_id = v_user AND v.is_active
    UNION ALL
    SELECT q.id, true, q.name_en, q.name_ar, COALESCE(NULLIF(btrim(q.area), ''), NULLIF(btrim(q.district), ''), q.city),
           q.created_at, NULL::numeric, 0, NULL::numeric,
           (SELECT jsonb_agg(jsonb_build_object('sport_id', s.id, 'sport_key', s.sport_key, 'name_en', s.name_en,
                                                'name_ar', s.name_ar) ORDER BY s.name_en)
              FROM public.venue_submission_sports x JOIN public.sports s ON s.id = x.sport_id
             WHERE x.venue_submission_id = q.id)
      FROM public.venue_submissions q
     WHERE v_owner AND q.submitted_by_user_id = v_user AND q.status = 'pending'
       AND NOT EXISTS (SELECT 1 FROM public.venues v
                        WHERE v.id = q.approved_venue_id AND v.owner_user_id = v_user AND v.is_active)
  ), numbered AS (
    SELECT src.*, row_number() OVER (ORDER BY src.in_review, src.created_at, src.id) AS rn FROM src
  )
  SELECT COALESCE(jsonb_agg(jsonb_build_object(
           'id', n.id, 'in_review', n.in_review, 'name_en', n.name_en, 'name_ar', n.name_ar, 'area', n.area,
           'sports', COALESCE(n.sports, '[]'::jsonb), 'rating', n.rating, 'rating_count', n.rating_count,
           'google_rating', n.google_rating) ORDER BY n.rn) FILTER (WHERE n.rn <= c_venues), '[]'::jsonb),
         count(*) > c_venues
    INTO v_venues, v_venues_more FROM numbered n;

  -- Classes and courses: one row per single class, one per course -----------------------------------------------------
  -- A course row stands on one session: its next live one, else its last. The owner also gets unpublished rows
  -- (is_published false) and cancelled ones (status 'cancelled'), as rpc_my_classes('hosting') returns them.
  WITH ses AS (
    SELECT k.id, k.course_id, k.start_at, k.end_at, k.is_published, k.is_cancelled,
           k.is_published AND NOT k.is_cancelled
             AND (co.id IS NULL OR (co.is_published AND NOT co.is_cancelled)) AS live
      FROM public.classes k LEFT JOIN public.courses co ON co.id = k.course_id
     WHERE k.partner_profile_id = p_profile_id AND k.partner_user_id = v_user
  ), ref AS (
    SELECT DISTINCT ON (COALESCE(s.course_id, s.id)) s.*, s.end_at >= now() AS is_up
      FROM ses s
     WHERE v_owner OR s.live
     ORDER BY COALESCE(s.course_id, s.id), s.live DESC, (s.end_at >= now()) DESC,
              CASE WHEN s.end_at >= now() THEN s.start_at END ASC, s.start_at DESC, s.id
  ), numbered AS (
    SELECT ref.*, count(*) OVER () AS total,
           row_number() OVER (ORDER BY ref.is_up DESC, CASE WHEN ref.is_up THEN ref.start_at END ASC,
                                       ref.start_at DESC, ref.id) AS rn
      FROM ref
  ), page AS (
    SELECT n.rn, n.total, jsonb_build_object(
             'kind', CASE WHEN k.course_id IS NULL THEN 'class' ELSE 'course' END,
             'id', COALESCE(k.course_id, k.id), 'class_id', k.id, 'course_id', k.course_id,
             'title', COALESCE(co.title, k.title),
             'sport_id', k.sport_id, 'sport_name_en', sp.name_en, 'sport_name_ar', sp.name_ar, 'sport_emoji', sp.emoji,
             'start_at', k.start_at, 'end_at', k.end_at, 'timezone', k.timezone,
             'days_of_week', to_jsonb(co.days_of_week), 'start_time', to_char(co.start_time, 'HH24:MI'),
             'session_index', k.session_index, 'session_count', co.session_count,
             'place_label', public.kan1082_place_label(k.venue_space_id, k.pin_label),
             'place_label_ar', pl.label_ar,
             'capacity', k.capacity, 'booked_count', bc.n,
             'status', CASE WHEN k.is_cancelled OR COALESCE(co.is_cancelled, false) THEN 'cancelled'
                            WHEN k.end_at < now() THEN 'ended'
                            WHEN k.start_at <= now() THEN 'ongoing'
                            WHEN bc.n >= k.capacity THEN 'full'
                            ELSE 'open' END,
             'is_published', k.is_published AND COALESCE(co.is_published, true)) AS j
      FROM numbered n
      JOIN public.classes k ON k.id = n.id
      JOIN public.sports sp ON sp.id = k.sport_id
      LEFT JOIN public.courses co ON co.id = k.course_id
      LEFT JOIN LATERAL (
        SELECT concat_ws(' · ', COALESCE(NULLIF(v.name_ar, ''), v.name_en), COALESCE(NULLIF(vs.name_ar, ''), vs.name_en)) AS label_ar
          FROM public.venue_spaces vs JOIN public.venues v ON v.id = vs.venue_id WHERE vs.id = k.venue_space_id) pl ON true
      CROSS JOIN LATERAL (SELECT public.kan1082_booked_count(k.id) AS n) bc
     WHERE n.rn <= c_classes
  )
  SELECT COALESCE(jsonb_agg(page.j ORDER BY page.rn), '[]'::jsonb), COALESCE(max(page.total) > c_classes, false)
    INTO v_classes, v_classes_more FROM page;

  -- Upcoming: his next live sessions, class or course; the same for owner and visitor --------------------------------
  WITH up AS (
    SELECT k.id, row_number() OVER (ORDER BY k.start_at, k.id) AS rn
      FROM public.classes k LEFT JOIN public.courses co ON co.id = k.course_id
     WHERE k.partner_profile_id = p_profile_id AND k.partner_user_id = v_user AND k.end_at >= now()
       AND k.is_published AND NOT k.is_cancelled
       AND (co.id IS NULL OR (co.is_published AND NOT co.is_cancelled))
     ORDER BY k.start_at, k.id LIMIT c_upcoming + 1
  ), page AS (
    SELECT u.rn, jsonb_build_object(
             'kind', CASE WHEN k.course_id IS NULL THEN 'class' ELSE 'course' END,
             'class_id', k.id, 'course_id', k.course_id, 'title', k.title,
             'sport_id', k.sport_id, 'sport_name_en', sp.name_en, 'sport_name_ar', sp.name_ar, 'sport_emoji', sp.emoji,
             'start_at', k.start_at, 'end_at', k.end_at, 'timezone', k.timezone,
             'session_index', k.session_index,
             'place_label', public.kan1082_place_label(k.venue_space_id, k.pin_label),
             'place_label_ar', pl.label_ar,
             'capacity', k.capacity, 'booked_count', public.kan1082_booked_count(k.id)) AS j
      FROM up u
      JOIN public.classes k ON k.id = u.id
      JOIN public.sports sp ON sp.id = k.sport_id
      LEFT JOIN LATERAL (
        SELECT concat_ws(' · ', COALESCE(NULLIF(v.name_ar, ''), v.name_en), COALESCE(NULLIF(vs.name_ar, ''), vs.name_en)) AS label_ar
          FROM public.venue_spaces vs JOIN public.venues v ON v.id = vs.venue_id WHERE vs.id = k.venue_space_id) pl ON true
     WHERE u.rn <= c_upcoming
  )
  SELECT COALESCE((SELECT jsonb_agg(page.j ORDER BY page.rn) FROM page), '[]'::jsonb),
         (SELECT count(*) > c_upcoming FROM up)
    INTO v_upcoming, v_upcoming_more;

  RETURN jsonb_build_object(
    'is_owner', v_owner, 'counts', v_counts,
    'venues', v_venues, 'venues_has_more', v_venues_more,
    'classes', v_classes, 'classes_has_more', v_classes_more,
    'upcoming', v_upcoming, 'upcoming_has_more', v_upcoming_more);
END $function$;

CREATE OR REPLACE FUNCTION public.trgfn_prevent_inactive_sport_usage()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF TG_OP = 'UPDATE' AND NEW.sport_id IS NOT DISTINCT FROM OLD.sport_id THEN
    RETURN NEW;
  END IF;
  IF EXISTS (SELECT 1 FROM public.sports s WHERE s.id=NEW.sport_id AND s.is_active=false) THEN
    RAISE EXCEPTION USING errcode='P0001',message='inactive_sport_not_allowed';
  END IF;
  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION public.trgfn_set_venue_space_capacity()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF new.sport_variant_keys IS NOT NULL
     AND array_length(new.sport_variant_keys, 1) > 0 THEN
    SELECT required_players
      INTO new.capacity
      FROM public.sport_variants
     WHERE variant_key = new.sport_variant_keys[1];
  END IF;
  RETURN new;
END;
$function$;

CREATE OR REPLACE FUNCTION public.trgfn_validate_venue_sports_on_change()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF TG_OP = 'UPDATE' THEN
    IF NEW.sports IS NOT DISTINCT FROM OLD.sports THEN RETURN NEW; END IF;
  END IF;
  IF NEW.sports IS NOT NULL AND array_length(NEW.sports,1) IS NOT NULL THEN
    IF EXISTS (
       SELECT 1
       FROM unnest(NEW.sports) AS requested(sport_key)
       LEFT JOIN public.sports existing ON existing.sport_key = requested.sport_key
       WHERE existing.sport_key IS NULL OR existing.is_active IS DISTINCT FROM true
    ) THEN
       RAISE EXCEPTION USING errcode='23514', message='Only active catalog sports may be newly assigned to venues';
    END IF;
  END IF;
  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION public.validate_venue_sports(sport_keys text[])
 RETURNS boolean
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF sport_keys IS NULL OR array_length(sport_keys,1) IS NULL THEN RETURN true; END IF;
  RETURN NOT EXISTS (
    SELECT k.sport_key FROM unnest(sport_keys) AS k(sport_key)
    EXCEPT SELECT s.sport_key FROM public.sports s
  );
END;
$function$;

CREATE VIEW public.v_venues_with_sports WITH (security_invoker = true) AS
 SELECT v.id,
    vs.sport_id,
    v.name_en,
    v.name_ar,
    a.city,
    COALESCE(a.name, v.area) AS area,
    v.is_active,
    vs.indoor AS is_indoor,
    min(vs.price_per_hour) AS price_per_hour,
    v.lat AS latitude,
    v.lng AS longitude,
    v.address_en AS address,
    v.phone AS phone_number,
    v.description_en AS description,
    v.amenities,
    v.app_rating AS composite_score,
    v.created_at,
    ( SELECT p.url
           FROM venue_photos p
          WHERE (p.venue_id = v.id)
          ORDER BY p.sort_order, p.created_at
         LIMIT 1) AS cover_url,
    ( SELECT r.composite_score
           FROM venue_rating_aggregate r
          WHERE (r.venue_id = v.id)) AS rating,
    COALESCE(( SELECT r.event_count
           FROM venue_rating_aggregate r
          WHERE (r.venue_id = v.id)), 0) AS rating_count,
    COALESCE(v.is_verified, false) AS is_verified,
    venue_is_open_now(v.id) AS is_open_now,
    COALESCE(( SELECT array_agg(DISTINCT s.name_en) FILTER (WHERE (s.name_en IS NOT NULL)) AS array_agg
           FROM (venue_spaces x
             JOIN sports s ON ((s.id = x.sport_id)))
          WHERE ((x.venue_id = v.id) AND x.is_active)), '{}'::text[]) AS sports,
    COALESCE(( SELECT array_agg(DISTINCT COALESCE(s.name_ar, s.name_en)) FILTER (WHERE (s.name_en IS NOT NULL)) AS array_agg
           FROM (venue_spaces x
             JOIN sports s ON ((s.id = x.sport_id)))
          WHERE ((x.venue_id = v.id) AND x.is_active)), '{}'::text[]) AS sports_ar,
    favorite_count_of('venue'::text, v.id) AS favorite_count,
    (EXISTS ( SELECT 1
           FROM favorites f
          WHERE ((f.venue_id = v.id) AND (f.user_id = auth.uid())))) AS favourited_by_me,
    v.google_rating
   FROM ((venues v
     JOIN venue_spaces vs ON (((vs.venue_id = v.id) AND (vs.is_active = true))))
     LEFT JOIN areas a ON ((a.id = v.area_id)))
  GROUP BY v.id, vs.sport_id, v.name_en, v.name_ar, a.city, a.name, v.area, v.is_active, vs.indoor, v.lat, v.lng, v.address_en, v.phone, v.description_en, v.amenities, v.app_rating, v.created_at, v.is_verified;
