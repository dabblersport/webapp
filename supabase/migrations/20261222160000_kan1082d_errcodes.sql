-- KAN-1082d: class/course RPCs raise their text error codes with errcode P0001 (PostgREST 400, not 500).
-- Generated from pg_get_functiondef on the live catalogue; only the errcode changes. CREATE OR REPLACE keeps grants.

CREATE OR REPLACE FUNCTION public.kan1082_assert_booker(p_profile_id uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v_uid uuid;
BEGIN
  v_uid := public.kan1082_assert_profile(p_profile_id);
  IF NOT public.actor_is_player(p_profile_id) THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'not_player';
  END IF;
  RETURN v_uid;
END $function$;

CREATE OR REPLACE FUNCTION public.kan1082_assert_profile(p_profile_id uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v_uid uuid := auth.uid(); v_owner uuid;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'not_authenticated';
  END IF;
  SELECT p.user_id INTO v_owner FROM public.profiles p WHERE p.id = p_profile_id;
  IF v_owner IS NULL OR v_owner <> v_uid THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'profile_not_owned';
  END IF;
  RETURN v_uid;
END $function$;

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

CREATE OR REPLACE FUNCTION public.kan1082_promote_one(p_class_id uuid, p_profile_id uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE k record; w public.class_waitlist%ROWTYPE; v_booking uuid;
BEGIN
  SELECT c.id, c.title, c.course_id, c.partner_user_id INTO k FROM public.classes c WHERE c.id = p_class_id;
  SELECT * INTO w FROM public.class_waitlist x WHERE x.class_id = p_class_id AND x.profile_id = p_profile_id;
  IF k.id IS NULL OR w.profile_id IS NULL THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'not_on_waitlist';
  END IF;
  INSERT INTO public.class_bookings (class_id, course_id, kind, profile_id, user_id, status)
  VALUES (p_class_id, CASE WHEN w.kind = 'course' THEN k.course_id END, w.kind, w.profile_id, w.user_id, 'active')
  ON CONFLICT (class_id, profile_id) DO UPDATE
     SET status = 'active', left_at = NULL, kind = EXCLUDED.kind, course_id = EXCLUDED.course_id,
         booked_at = now(), paid_at = NULL, paid_marked_by = NULL, updated_at = now()
  RETURNING id INTO v_booking;
  DELETE FROM public.class_waitlist WHERE class_id = p_class_id AND profile_id = w.profile_id;
  PERFORM public.kan1082_notify(w.user_id, 'class.waitlist_promoted', k.title, 'class', p_class_id, k.partner_user_id,
    'class.waitlist_promoted:' || p_class_id || ':' || w.profile_id || ':' || extract(epoch FROM w.joined_at)::bigint);
  RETURN v_booking;
END $function$;

CREATE OR REPLACE FUNCTION public.kan1082c_reason(p_reason text)
 RETURNS text
 LANGUAGE plpgsql
 IMMUTABLE
 SET search_path TO ''
AS $function$
DECLARE v text := NULLIF(btrim(regexp_replace(COALESCE(p_reason, ''), '\s+', ' ', 'g')), '');
BEGIN
  IF v IS NOT NULL AND char_length(v) > 500 THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'reason_too_long';
  END IF;
  RETURN v;
END $function$;

CREATE OR REPLACE FUNCTION public.rpc_book_class(p_class_id uuid, p_profile_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v_uid uuid; k record; v_mode text; r jsonb; v_refusal text;
BEGIN
  v_uid := public.kan1082_assert_booker(p_profile_id);
  SELECT c.id, c.title, c.is_cancelled, c.is_published, c.start_at, c.course_id, c.partner_user_id INTO k
    FROM public.classes c WHERE c.id = p_class_id;
  IF k.id IS NULL OR NOT k.is_published THEN RAISE EXCEPTION USING errcode = 'P0001', message = 'not_found'; END IF;
  IF k.is_cancelled THEN RAISE EXCEPTION USING errcode = 'P0001', message = 'cancelled'; END IF;
  IF k.start_at <= now() THEN RAISE EXCEPTION USING errcode = 'P0001', message = 'started'; END IF;
  IF k.partner_user_id = v_uid THEN RAISE EXCEPTION USING errcode = 'P0001', message = 'own_class'; END IF;
  -- KAN-1082b: the game self-join guards, same messages (P0001 frozen | banned | blocked).
  v_refusal := public.kan1082b_booking_refusal(v_uid, k.partner_user_id);
  IF v_refusal IS NOT NULL THEN RAISE EXCEPTION USING errcode = 'P0001', message = v_refusal; END IF;
  IF k.course_id IS NOT NULL THEN
    SELECT co.booking_mode INTO v_mode FROM public.courses co WHERE co.id = k.course_id;
    IF v_mode = 'course_only' THEN RAISE EXCEPTION USING errcode = 'P0001', message = 'course_only'; END IF;
  END IF;
  r := public.kan1082_book_one(p_class_id, p_profile_id, v_uid, 'drop_in');
  IF r->>'status' = 'booked' THEN
    PERFORM public.kan1082_notify(v_uid, 'class.booked', k.title, 'class', p_class_id, NULL,
                                  'class.booked:' || (r->>'booking_id') || ':' || extract(epoch FROM now())::bigint);
    -- KAN-1082b: the Partner hears about the booking.
    PERFORM public.kan1082_notify(k.partner_user_id, 'class.joined', k.title, 'class', p_class_id, v_uid,
                                  'class.joined:' || (r->>'booking_id') || ':' || extract(epoch FROM now())::bigint,
                                  public.kan1082b_actor(p_profile_id));
  END IF;
  RETURN r;
END $function$;

CREATE OR REPLACE FUNCTION public.rpc_book_course(p_course_id uuid, p_profile_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v_uid uuid; c record; s uuid; r jsonb; v_out jsonb := '[]'::jsonb; nb int := 0; nw int := 0; v_refusal text;
BEGIN
  v_uid := public.kan1082_assert_booker(p_profile_id);
  SELECT co.* INTO c FROM public.courses co WHERE co.id = p_course_id FOR UPDATE;
  IF c.id IS NULL OR NOT c.is_published THEN RAISE EXCEPTION USING errcode = 'P0001', message = 'not_found'; END IF;
  IF c.is_cancelled THEN RAISE EXCEPTION USING errcode = 'P0001', message = 'cancelled'; END IF;
  IF c.booking_mode = 'drop_in_only' THEN RAISE EXCEPTION USING errcode = 'P0001', message = 'drop_in_only'; END IF;
  IF c.partner_user_id = v_uid THEN RAISE EXCEPTION USING errcode = 'P0001', message = 'own_class'; END IF;
  -- KAN-1082b: the game self-join guards, same messages (P0001 frozen | banned | blocked).
  v_refusal := public.kan1082b_booking_refusal(v_uid, c.partner_user_id);
  IF v_refusal IS NOT NULL THEN RAISE EXCEPTION USING errcode = 'P0001', message = v_refusal; END IF;
  FOR s IN SELECT k.id FROM public.classes k
            WHERE k.course_id = p_course_id AND k.start_at > now() AND NOT k.is_cancelled ORDER BY k.start_at LOOP
    r := public.kan1082_book_one(s, p_profile_id, v_uid, 'course');
    IF r->>'status' = 'booked' THEN nb := nb + 1; ELSIF r->>'status' = 'waitlisted' THEN nw := nw + 1; END IF;
    v_out := v_out || jsonb_build_array(r);
  END LOOP;
  IF jsonb_array_length(v_out) = 0 THEN RAISE EXCEPTION USING errcode = 'P0001', message = 'no_future_sessions'; END IF;
  IF nb > 0 THEN
    PERFORM public.kan1082_notify(v_uid, 'class.booked', c.title, 'course', p_course_id, NULL,
                                  'class.booked:course:' || p_course_id || ':' || p_profile_id || ':' || extract(epoch FROM now())::bigint);
    -- KAN-1082b: one notice to the Partner per course booking, not one per session.
    PERFORM public.kan1082_notify(c.partner_user_id, 'class.joined', c.title, 'course', p_course_id, v_uid,
                                  'class.joined:course:' || p_course_id || ':' || p_profile_id || ':' || extract(epoch FROM now())::bigint,
                                  public.kan1082b_actor(p_profile_id));
  END IF;
  RETURN jsonb_build_object('course_id', p_course_id, 'booked', nb, 'waitlisted', nw, 'sessions', v_out);
END $function$;

CREATE OR REPLACE FUNCTION public.rpc_cancel_class(p_class_id uuid, p_reason text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE k public.classes%ROWTYPE; v_uid uuid := auth.uid(); b record; n integer := 0;
        v_reason text := public.kan1082c_reason(p_reason);  -- KAN-1082c
BEGIN
  SELECT * INTO k FROM public.classes WHERE id = p_class_id FOR UPDATE;
  IF k.id IS NULL OR v_uid IS NULL OR k.partner_user_id <> v_uid THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'not_owner';
  END IF;
  PERFORM public.kan1082_assert_profile(k.partner_profile_id);
  IF k.is_cancelled THEN RETURN jsonb_build_object('class_id', p_class_id, 'notified', 0, 'already_cancelled', true); END IF;
  PERFORM public.kan1082_cancel_class_rows(p_class_id);
  UPDATE public.classes SET cancel_reason = v_reason WHERE id = p_class_id;  -- KAN-1082c
  FOR b IN SELECT DISTINCT x.user_id FROM public.class_bookings x WHERE x.class_id = p_class_id AND x.status = 'active' LOOP
    PERFORM public.kan1082_notify(b.user_id, 'class.cancelled', k.title, 'class', p_class_id, v_uid,
                                  'class.cancelled:' || p_class_id || ':' || b.user_id,
                                  public.kan1082c_reason_args(v_reason));  -- KAN-1082c
    n := n + 1;
  END LOOP;
  RETURN jsonb_build_object('class_id', p_class_id, 'notified', n, 'already_cancelled', false,
                            'cancel_reason', v_reason);  -- KAN-1082c
END $function$;

CREATE OR REPLACE FUNCTION public.rpc_cancel_course(p_course_id uuid, p_reason text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE c public.courses%ROWTYPE; v_uid uuid := auth.uid(); s uuid; b record; n integer := 0;
        v_reason text := public.kan1082c_reason(p_reason);  -- KAN-1082c
BEGIN
  SELECT * INTO c FROM public.courses WHERE id = p_course_id FOR UPDATE;
  IF c.id IS NULL OR v_uid IS NULL OR c.partner_user_id <> v_uid THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'not_owner';
  END IF;
  PERFORM public.kan1082_assert_profile(c.partner_profile_id);
  IF c.is_cancelled THEN RETURN jsonb_build_object('course_id', p_course_id, 'notified', 0, 'already_cancelled', true); END IF;
  UPDATE public.courses SET is_cancelled = true, cancelled_at = now(), updated_at = now(),
                            cancel_reason = v_reason  -- KAN-1082c
   WHERE id = p_course_id;
  FOR b IN SELECT DISTINCT x.user_id FROM public.class_bookings x JOIN public.classes k ON k.id = x.class_id
            WHERE k.course_id = p_course_id AND x.status = 'active' AND k.start_at > now() AND NOT k.is_cancelled LOOP
    PERFORM public.kan1082_notify(b.user_id, 'class.course_cancelled', c.title, 'course', p_course_id, v_uid,
                                  'class.course_cancelled:' || p_course_id || ':' || b.user_id,
                                  public.kan1082c_reason_args(v_reason));  -- KAN-1082c
    n := n + 1;
  END LOOP;
  FOR s IN SELECT k.id FROM public.classes k WHERE k.course_id = p_course_id AND k.start_at > now() LOOP
    -- KAN-1082c: a session cancelled here carries the course's reason (a session already cancelled keeps its own)
    UPDATE public.classes SET cancel_reason = v_reason WHERE id = s AND NOT is_cancelled;
    PERFORM public.kan1082_cancel_class_rows(s);
  END LOOP;
  RETURN jsonb_build_object('course_id', p_course_id, 'notified', n, 'already_cancelled', false,
                            'cancel_reason', v_reason);  -- KAN-1082c
END $function$;

CREATE OR REPLACE FUNCTION public.rpc_class_mark_paid(p_booking_id uuid, p_paid boolean)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v_uid uuid := auth.uid(); b record; n int;
BEGIN
  SELECT x.id, x.kind, x.course_id, x.profile_id, k.partner_user_id, k.partner_profile_id INTO b
    FROM public.class_bookings x JOIN public.classes k ON k.id = x.class_id WHERE x.id = p_booking_id;
  IF b.id IS NULL OR v_uid IS NULL OR b.partner_user_id <> v_uid THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'not_owner';
  END IF;
  PERFORM public.kan1082_assert_profile(b.partner_profile_id);
  UPDATE public.class_bookings x
     SET paid_at = CASE WHEN p_paid THEN now() END, paid_marked_by = CASE WHEN p_paid THEN v_uid END, updated_at = now()
   WHERE (b.kind = 'course' AND x.course_id = b.course_id AND x.profile_id = b.profile_id AND x.kind = 'course')
      OR x.id = p_booking_id;
  GET DIAGNOSTICS n = ROW_COUNT;
  RETURN jsonb_build_object('booking_id', p_booking_id, 'paid', p_paid, 'rows', n);
END $function$;

CREATE OR REPLACE FUNCTION public.rpc_class_promote_waitlist(p_class_id uuid, p_profile_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE k public.classes%ROWTYPE; v_uid uuid := auth.uid(); v_user uuid; v_refusal text; v_booking uuid;
BEGIN
  SELECT * INTO k FROM public.classes WHERE id = p_class_id FOR UPDATE;
  IF k.id IS NULL OR v_uid IS NULL OR k.partner_user_id <> v_uid THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'not_owner';
  END IF;
  PERFORM public.kan1082_assert_profile(k.partner_profile_id);
  IF k.is_cancelled THEN RAISE EXCEPTION USING errcode = 'P0001', message = 'cancelled'; END IF;
  IF k.start_at <= now() THEN RAISE EXCEPTION USING errcode = 'P0001', message = 'started'; END IF;
  SELECT w.user_id INTO v_user FROM public.class_waitlist w WHERE w.class_id = p_class_id AND w.profile_id = p_profile_id;
  IF v_user IS NULL THEN RAISE EXCEPTION USING errcode = 'P0001', message = 'not_on_waitlist'; END IF;
  IF public.kan1082_booked_count(p_class_id) >= k.capacity THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'class_full';
  END IF;
  v_refusal := public.kan1082b_booking_refusal(v_user, k.partner_user_id);
  IF v_refusal IS NOT NULL THEN RAISE EXCEPTION USING errcode = 'P0001', message = v_refusal; END IF;
  v_booking := public.kan1082_promote_one(p_class_id, p_profile_id);
  RETURN jsonb_build_object('class_id', p_class_id, 'profile_id', p_profile_id, 'status', 'booked',
                            'booking_id', v_booking, 'booked_count', public.kan1082_booked_count(p_class_id),
                            'capacity', k.capacity);
END $function$;

CREATE OR REPLACE FUNCTION public.rpc_class_roster(p_class_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v_uid uuid := auth.uid(); k record;
BEGIN
  SELECT c.id, c.partner_user_id, c.capacity, c.title, c.course_id, c.session_index, c.start_at, c.end_at,
         c.is_cancelled, c.cancel_reason INTO k
    FROM public.classes c WHERE c.id = p_class_id;
  IF k.id IS NULL OR v_uid IS NULL OR k.partner_user_id <> v_uid THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'not_owner';
  END IF;
  RETURN jsonb_build_object(
    'class_id', p_class_id, 'capacity', k.capacity, 'booked_count', public.kan1082_booked_count(p_class_id),
    -- KAN-1082c: class state and counts for the manage screen
    'title', k.title, 'course_id', k.course_id, 'session_index', k.session_index,
    'start_at', k.start_at, 'end_at', k.end_at, 'is_cancelled', k.is_cancelled, 'cancel_reason', k.cancel_reason,
    'spots_left', greatest(k.capacity - public.kan1082_booked_count(p_class_id), 0),
    'paid_count', (SELECT count(*)::int FROM public.class_bookings b
                    WHERE b.class_id = p_class_id AND b.status = 'active' AND b.paid_at IS NOT NULL),
    'waitlist_count', (SELECT count(*)::int FROM public.class_waitlist w WHERE w.class_id = p_class_id),
    'booked', COALESCE((SELECT jsonb_agg(jsonb_build_object(
                 'booking_id', b.id, 'profile_id', b.profile_id, 'user_id', b.user_id, 'display_name', p.display_name,
                 'avatar_url', p.avatar_url, 'kind', b.kind, 'booked_at', b.booked_at,
                 'paid', b.paid_at IS NOT NULL, 'paid_at', b.paid_at) ORDER BY b.booked_at)
               FROM public.class_bookings b JOIN public.profiles p ON p.id = b.profile_id
              WHERE b.class_id = p_class_id AND b.status = 'active'), '[]'::jsonb),
    -- 'position' is the stored queue number (it can have gaps); 'rank' is the place in line, 1..n (KAN-1082c)
    'waitlist', COALESCE((SELECT jsonb_agg(jsonb_build_object(
                 'profile_id', x.profile_id, 'user_id', x.user_id, 'display_name', x.display_name,
                 'avatar_url', x.avatar_url, 'kind', x.kind, 'position', x.position, 'rank', x.rank,
                 'joined_at', x.joined_at) ORDER BY x.rank)
               FROM (SELECT w.*, p.display_name, p.avatar_url,
                            row_number() OVER (ORDER BY w.position, w.joined_at)::int AS rank
                       FROM public.class_waitlist w JOIN public.profiles p ON p.id = w.profile_id
                      WHERE w.class_id = p_class_id) x), '[]'::jsonb));
END $function$;

CREATE OR REPLACE FUNCTION public.rpc_create_class(p_profile_id uuid, p_sport_id uuid, p_title text, p_start_at timestamp with time zone, p_end_at timestamp with time zone, p_capacity integer, p_price_aed numeric, p_level text DEFAULT NULL::text, p_description text DEFAULT NULL::text, p_venue_space_id uuid DEFAULT NULL::uuid, p_pin_lat double precision DEFAULT NULL::double precision, p_pin_lng double precision DEFAULT NULL::double precision, p_pin_label text DEFAULT NULL::text, p_request_id uuid DEFAULT NULL::uuid)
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
                              pin_lat, pin_lng, pin_label, capacity, start_at, end_at, price_aed, request_id)
  VALUES (p_profile_id, v_uid, p_sport_id, btrim(p_title), p_description, p_level, p_venue_space_id,
          p_pin_lat, p_pin_lng, p_pin_label, p_capacity, p_start_at, p_end_at, p_price_aed, p_request_id)
  RETURNING id INTO v_id;
  INSERT INTO public.msg_conversations (kind, class_id) VALUES ('class', v_id);
  INSERT INTO public.msg_conversation_members (conversation_id, user_id)
  SELECT c.id, v_uid FROM public.msg_conversations c WHERE c.class_id = v_id;
  RETURN v_id;
END $function$;

CREATE OR REPLACE FUNCTION public.rpc_create_course(p_profile_id uuid, p_sport_id uuid, p_title text, p_days_of_week smallint[], p_start_time time without time zone, p_duration_minutes integer, p_start_date date, p_session_count integer, p_capacity integer, p_booking_mode text, p_course_price_aed numeric DEFAULT NULL::numeric, p_drop_in_price_aed numeric DEFAULT NULL::numeric, p_level text DEFAULT NULL::text, p_description text DEFAULT NULL::text, p_venue_space_id uuid DEFAULT NULL::uuid, p_pin_lat double precision DEFAULT NULL::double precision, p_pin_lng double precision DEFAULT NULL::double precision, p_pin_label text DEFAULT NULL::text, p_request_id uuid DEFAULT NULL::uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v_uid uuid; v_id uuid; d date; i integer := 0; v_start timestamptz; v_guard integer := 0;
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
                              start_date, session_count, booking_mode, course_price_aed, drop_in_price_aed, request_id)
  VALUES (p_profile_id, v_uid, p_sport_id, btrim(p_title), p_description, p_level, p_venue_space_id,
          p_pin_lat, p_pin_lng, p_pin_label, p_capacity, p_days_of_week, p_start_time, p_duration_minutes,
          p_start_date, p_session_count, p_booking_mode,
          CASE WHEN p_booking_mode <> 'drop_in_only' THEN p_course_price_aed END,
          CASE WHEN p_booking_mode <> 'course_only' THEN p_drop_in_price_aed END, p_request_id)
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
                                    start_at, end_at)
        VALUES (v_id, i, p_profile_id, v_uid, p_sport_id, btrim(p_title), p_description, p_level, p_venue_space_id,
                p_pin_lat, p_pin_lng, p_pin_label, p_capacity, v_start,
                v_start + make_interval(mins => p_duration_minutes));
      END IF;
    END IF;
    d := d + 1;
  END LOOP;

  INSERT INTO public.msg_conversations (kind, course_id) VALUES ('course', v_id);
  INSERT INTO public.msg_conversation_members (conversation_id, user_id)
  SELECT c.id, v_uid FROM public.msg_conversations c WHERE c.course_id = v_id;
  RETURN v_id;
END $function$;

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
    'pin_lat', co.pin_lat, 'pin_lng', co.pin_lng, 'capacity', co.capacity, 'days_of_week', co.days_of_week,
    'start_time', co.start_time, 'duration_minutes', co.duration_minutes, 'start_date', co.start_date,
    'session_count', co.session_count, 'timezone', co.timezone, 'booking_mode', co.booking_mode,
    'course_price_aed', co.course_price_aed, 'drop_in_price_aed', co.drop_in_price_aed,
    'is_published', co.is_published, 'is_cancelled', co.is_cancelled, 'is_owner', co.partner_user_id = auth.uid(),
    'cancelled_at', co.cancelled_at, 'cancel_reason', co.cancel_reason,  -- KAN-1082c
    'conversation_id', (SELECT c.id FROM public.msg_conversations c WHERE c.course_id = co.id),
    'my_course_booked', EXISTS (SELECT 1 FROM public.class_bookings b WHERE b.course_id = co.id AND b.user_id = auth.uid()
                                  AND b.status = 'active' AND b.kind = 'course'),
    'sessions', COALESCE((SELECT jsonb_agg(public.kan1082_class_json(k.id) ORDER BY k.start_at)
                            FROM public.classes k WHERE k.course_id = co.id), '[]'::jsonb))
    FROM public.courses co JOIN public.sports s ON s.id = co.sport_id WHERE co.id = p_course_id);
END $function$;

CREATE OR REPLACE FUNCTION public.rpc_leave_class(p_class_id uuid, p_profile_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v_uid uuid; k record;
BEGIN
  v_uid := public.kan1082_assert_profile(p_profile_id);
  SELECT c.id, c.start_at, c.title, c.partner_user_id INTO k FROM public.classes c WHERE c.id = p_class_id;
  IF k.id IS NULL THEN RAISE EXCEPTION USING errcode = 'P0001', message = 'not_found'; END IF;
  IF EXISTS (SELECT 1 FROM public.class_waitlist w WHERE w.class_id = p_class_id AND w.profile_id = p_profile_id) THEN
    DELETE FROM public.class_waitlist WHERE class_id = p_class_id AND profile_id = p_profile_id;
    RETURN jsonb_build_object('class_id', p_class_id, 'status', 'left_waitlist');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.class_bookings b WHERE b.class_id = p_class_id AND b.profile_id = p_profile_id
                    AND b.status = 'active') THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'not_booked';
  END IF;
  IF k.start_at - interval '12 hours' < now() THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'too_late_to_leave';
  END IF;
  UPDATE public.class_bookings SET status = 'left', left_at = now(), updated_at = now()
   WHERE class_id = p_class_id AND profile_id = p_profile_id AND status = 'active';
  -- KAN-1082b: the Partner hears about a released place (not about a waitlist exit).
  PERFORM public.kan1082_notify(k.partner_user_id, 'class.left', k.title, 'class', p_class_id, v_uid,
                                'class.left:' || p_class_id || ':' || p_profile_id || ':' || extract(epoch FROM now())::bigint,
                                public.kan1082b_actor(p_profile_id));
  RETURN jsonb_build_object('class_id', p_class_id, 'status', 'left');
END $function$;

CREATE OR REPLACE FUNCTION public.rpc_leave_course(p_course_id uuid, p_profile_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v_uid uuid; s uuid; n_left int := 0; n_wait int := 0; n_kept int := 0; c record;
BEGIN
  v_uid := public.kan1082_assert_profile(p_profile_id);
  SELECT co.id, co.title, co.partner_user_id INTO c FROM public.courses co WHERE co.id = p_course_id;
  IF c.id IS NULL THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'not_found';
  END IF;
  DELETE FROM public.class_waitlist w USING public.classes k
   WHERE w.class_id = k.id AND k.course_id = p_course_id AND w.profile_id = p_profile_id;
  GET DIAGNOSTICS n_wait = ROW_COUNT;
  SELECT count(*) INTO n_kept FROM public.class_bookings b JOIN public.classes k ON k.id = b.class_id
   WHERE k.course_id = p_course_id AND b.profile_id = p_profile_id AND b.status = 'active'
     AND k.start_at > now() AND k.start_at - interval '12 hours' < now();
  FOR s IN SELECT b.class_id FROM public.class_bookings b JOIN public.classes k ON k.id = b.class_id
            WHERE k.course_id = p_course_id AND b.profile_id = p_profile_id AND b.status = 'active'
              AND k.start_at - interval '12 hours' >= now() ORDER BY k.start_at LOOP
    UPDATE public.class_bookings SET status = 'left', left_at = now(), updated_at = now()
     WHERE class_id = s AND profile_id = p_profile_id AND status = 'active';
    n_left := n_left + 1;
  END LOOP;
  IF n_left = 0 AND n_wait = 0 THEN
    IF n_kept > 0 THEN RAISE EXCEPTION USING errcode = 'P0001', message = 'too_late_to_leave'; END IF;
    RAISE EXCEPTION USING errcode = 'P0001', message = 'not_booked';
  END IF;
  IF n_left > 0 THEN
    -- KAN-1082b: one notice to the Partner per course exit.
    PERFORM public.kan1082_notify(c.partner_user_id, 'class.left', c.title, 'course', p_course_id, v_uid,
                                  'class.left:course:' || p_course_id || ':' || p_profile_id || ':' || extract(epoch FROM now())::bigint,
                                  public.kan1082b_actor(p_profile_id));
  END IF;
  RETURN jsonb_build_object('course_id', p_course_id, 'left_sessions', n_left, 'left_waitlist', n_wait,
                            'kept_within_12h', n_kept);
END $function$;

CREATE OR REPLACE FUNCTION public.rpc_my_classes(p_role text, p_when text, p_limit integer DEFAULT 30, p_before timestamp with time zone DEFAULT NULL::timestamp with time zone)
 RETURNS TABLE(kind text, class_id uuid, course_id uuid, title text, course_title text, sport_id uuid, sport_name_en text, sport_name_ar text, sport_emoji text, start_at timestamp with time zone, end_at timestamp with time zone, place_label text, capacity integer, booked_count integer, waitlist_count integer, paid_count integer, my_status text, my_waitlist_position integer, my_booking_id uuid, my_paid boolean, status text, is_published boolean, cancel_reason text, session_index integer, session_count integer)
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
         k.cancel_reason, k.session_index, co.session_count
    FROM rows_ r
    JOIN public.classes k ON k.id = r.id
    JOIN public.sports s ON s.id = k.sport_id
    LEFT JOIN public.courses co ON co.id = k.course_id
   WHERE (v_up AND k.end_at >= now() AND (p_before IS NULL OR k.start_at > p_before))
      OR (NOT v_up AND k.end_at < now() AND (p_before IS NULL OR k.start_at < p_before))
   ORDER BY CASE WHEN v_up THEN k.start_at END ASC, CASE WHEN NOT v_up THEN k.start_at END DESC, k.id
   LIMIT v_limit;
END $function$;

CREATE OR REPLACE FUNCTION public.rpc_update_class(p_class_id uuid, p_title text DEFAULT NULL::text, p_description text DEFAULT NULL::text, p_level text DEFAULT NULL::text, p_capacity integer DEFAULT NULL::integer, p_start_at timestamp with time zone DEFAULT NULL::timestamp with time zone, p_end_at timestamp with time zone DEFAULT NULL::timestamp with time zone, p_price_aed numeric DEFAULT NULL::numeric, p_is_published boolean DEFAULT NULL::boolean, p_clear_level boolean DEFAULT false)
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

CREATE OR REPLACE FUNCTION public.rpc_update_course(p_course_id uuid, p_title text DEFAULT NULL::text, p_description text DEFAULT NULL::text, p_level text DEFAULT NULL::text, p_capacity integer DEFAULT NULL::integer, p_course_price_aed numeric DEFAULT NULL::numeric, p_drop_in_price_aed numeric DEFAULT NULL::numeric, p_is_published boolean DEFAULT NULL::boolean, p_clear_level boolean DEFAULT false)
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
    updated_at        = now()
  WHERE id = p_course_id;
  UPDATE public.classes k SET
    title       = COALESCE(btrim(p_title), k.title),
    description = COALESCE(p_description, k.description),
    level       = CASE WHEN p_clear_level THEN NULL ELSE COALESCE(p_level, k.level) END,
    capacity    = COALESCE(p_capacity, k.capacity),
    is_published = COALESCE(p_is_published, k.is_published),
    updated_at  = now()
  WHERE k.course_id = p_course_id AND k.start_at > now() AND NOT k.is_cancelled;
  IF p_capacity IS NOT NULL AND p_capacity > c.capacity THEN
    FOR s IN SELECT k.id FROM public.classes k WHERE k.course_id = p_course_id AND k.start_at > now() AND NOT k.is_cancelled LOOP
      PERFORM public.kan1082_promote_waitlist(s);
    END LOOP;
  END IF;
  RETURN p_course_id;
END $function$;
