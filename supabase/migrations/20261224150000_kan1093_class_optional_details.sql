-- KAN-1093: optional "Add if you like" details from the creation design
-- (frames "Class flow 6 · Name · Class/Course"): ages, what to bring, coach bio.
-- Additive columns; RPCs gain trailing optional params (default null).
-- Signatures change, so the four write RPCs are dropped and recreated with
-- their previous ACL (postgres, authenticated, service_role; no PUBLIC, no anon).

ALTER TABLE public.classes ADD COLUMN IF NOT EXISTS ages text,
  ADD COLUMN IF NOT EXISTS what_to_bring text, ADD COLUMN IF NOT EXISTS coach_bio text;
ALTER TABLE public.courses ADD COLUMN IF NOT EXISTS ages text,
  ADD COLUMN IF NOT EXISTS what_to_bring text, ADD COLUMN IF NOT EXISTS coach_bio text;

DROP FUNCTION public.rpc_create_class(uuid,uuid,text,timestamptz,timestamptz,integer,numeric,text,text,uuid,double precision,double precision,text,uuid,boolean);
DROP FUNCTION public.rpc_create_course(uuid,uuid,text,smallint[],time,integer,date,integer,integer,text,numeric,numeric,text,text,uuid,double precision,double precision,text,uuid,boolean);
DROP FUNCTION public.rpc_update_class(uuid,text,text,text,integer,timestamptz,timestamptz,numeric,boolean,boolean,boolean);
DROP FUNCTION public.rpc_update_course(uuid,text,text,text,integer,numeric,numeric,boolean,boolean,boolean);

CREATE FUNCTION public.rpc_create_class(p_profile_id uuid, p_sport_id uuid, p_title text, p_start_at timestamp with time zone, p_end_at timestamp with time zone, p_capacity integer, p_price_aed numeric, p_level text DEFAULT NULL::text, p_description text DEFAULT NULL::text, p_venue_space_id uuid DEFAULT NULL::uuid, p_pin_lat double precision DEFAULT NULL::double precision, p_pin_lng double precision DEFAULT NULL::double precision, p_pin_label text DEFAULT NULL::text, p_request_id uuid DEFAULT NULL::uuid, p_waitlist_when_full boolean DEFAULT true, p_ages text DEFAULT NULL::text, p_what_to_bring text DEFAULT NULL::text, p_coach_bio text DEFAULT NULL::text)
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

CREATE FUNCTION public.rpc_create_course(p_profile_id uuid, p_sport_id uuid, p_title text, p_days_of_week smallint[], p_start_time time without time zone, p_duration_minutes integer, p_start_date date, p_session_count integer, p_capacity integer, p_booking_mode text, p_course_price_aed numeric DEFAULT NULL::numeric, p_drop_in_price_aed numeric DEFAULT NULL::numeric, p_level text DEFAULT NULL::text, p_description text DEFAULT NULL::text, p_venue_space_id uuid DEFAULT NULL::uuid, p_pin_lat double precision DEFAULT NULL::double precision, p_pin_lng double precision DEFAULT NULL::double precision, p_pin_label text DEFAULT NULL::text, p_request_id uuid DEFAULT NULL::uuid, p_waitlist_when_full boolean DEFAULT true, p_ages text DEFAULT NULL::text, p_what_to_bring text DEFAULT NULL::text, p_coach_bio text DEFAULT NULL::text)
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

CREATE FUNCTION public.rpc_update_class(p_class_id uuid, p_title text DEFAULT NULL::text, p_description text DEFAULT NULL::text, p_level text DEFAULT NULL::text, p_capacity integer DEFAULT NULL::integer, p_start_at timestamp with time zone DEFAULT NULL::timestamp with time zone, p_end_at timestamp with time zone DEFAULT NULL::timestamp with time zone, p_price_aed numeric DEFAULT NULL::numeric, p_is_published boolean DEFAULT NULL::boolean, p_clear_level boolean DEFAULT false, p_waitlist_when_full boolean DEFAULT NULL::boolean, p_ages text DEFAULT NULL::text, p_what_to_bring text DEFAULT NULL::text, p_coach_bio text DEFAULT NULL::text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE k public.classes%ROWTYPE; v_uid uuid := auth.uid();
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
  RETURN p_class_id;
END $function$;

CREATE FUNCTION public.rpc_update_course(p_course_id uuid, p_title text DEFAULT NULL::text, p_description text DEFAULT NULL::text, p_level text DEFAULT NULL::text, p_capacity integer DEFAULT NULL::integer, p_course_price_aed numeric DEFAULT NULL::numeric, p_drop_in_price_aed numeric DEFAULT NULL::numeric, p_is_published boolean DEFAULT NULL::boolean, p_clear_level boolean DEFAULT false, p_waitlist_when_full boolean DEFAULT NULL::boolean, p_ages text DEFAULT NULL::text, p_what_to_bring text DEFAULT NULL::text, p_coach_bio text DEFAULT NULL::text)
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

REVOKE ALL ON FUNCTION public.rpc_create_class(uuid,uuid,text,timestamptz,timestamptz,integer,numeric,text,text,uuid,double precision,double precision,text,uuid,boolean,text,text,text) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.rpc_create_course(uuid,uuid,text,smallint[],time,integer,date,integer,integer,text,numeric,numeric,text,text,uuid,double precision,double precision,text,uuid,boolean,text,text,text) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.rpc_update_class(uuid,text,text,text,integer,timestamptz,timestamptz,numeric,boolean,boolean,boolean,text,text,text) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.rpc_update_course(uuid,text,text,text,integer,numeric,numeric,boolean,boolean,boolean,text,text,text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.rpc_create_class(uuid,uuid,text,timestamptz,timestamptz,integer,numeric,text,text,uuid,double precision,double precision,text,uuid,boolean,text,text,text) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.rpc_create_course(uuid,uuid,text,smallint[],time,integer,date,integer,integer,text,numeric,numeric,text,text,uuid,double precision,double precision,text,uuid,boolean,text,text,text) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.rpc_update_class(uuid,text,text,text,integer,timestamptz,timestamptz,numeric,boolean,boolean,boolean,text,text,text) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.rpc_update_course(uuid,text,text,text,integer,numeric,numeric,boolean,boolean,boolean,text,text,text) TO authenticated, service_role;

-- Read side (CREATE OR REPLACE keeps the existing ACLs).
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
    'pin_lat', k.pin_lat, 'pin_lng', k.pin_lng, 'start_at', k.start_at, 'end_at', k.end_at, 'timezone', k.timezone,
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
    'pin_lat', co.pin_lat, 'pin_lng', co.pin_lng, 'capacity', co.capacity, 'days_of_week', co.days_of_week,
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
