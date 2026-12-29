-- Rollback of KAN-1123: restore the three earlier bodies and drop the helpers. The kind stays, switched off:
-- notifications already sent reference it.
DO $guard$
BEGIN
  IF (SELECT md5(p.prosrc) FROM pg_proc p WHERE p.oid = 'public.rpc_update_class(uuid,text,text,text,integer,timestamptz,timestamptz,numeric,boolean,boolean,boolean,text,text,text)'::regprocedure) IS DISTINCT FROM '8516ba757e2138ae2dac7d07fc268960'
     OR (SELECT md5(p.prosrc) FROM pg_proc p WHERE p.oid = 'public.rpc_cancel_class(uuid,text)'::regprocedure) IS DISTINCT FROM 'f5f1d3f5e4ce3019082d50a492dac8c2'
     OR (SELECT md5(p.prosrc) FROM pg_proc p WHERE p.oid = 'public.rpc_cancel_course(uuid,text)'::regprocedure) IS DISTINCT FROM 'a61ee3d6402eb51d3bb6fe5b80fda62c' THEN
    RAISE EXCEPTION 'kan1123: a live body changed, re-author from pg_get_functiondef';
  END IF;
END
$guard$;

CREATE OR REPLACE FUNCTION public.rpc_update_class(p_class_id uuid, p_title text DEFAULT NULL::text, p_description text DEFAULT NULL::text, p_level text DEFAULT NULL::text, p_capacity integer DEFAULT NULL::integer, p_start_at timestamp with time zone DEFAULT NULL::timestamp with time zone, p_end_at timestamp with time zone DEFAULT NULL::timestamp with time zone, p_price_aed numeric DEFAULT NULL::numeric, p_is_published boolean DEFAULT NULL::boolean, p_clear_level boolean DEFAULT false, p_waitlist_when_full boolean DEFAULT NULL::boolean, p_ages text DEFAULT NULL::text, p_what_to_bring text DEFAULT NULL::text, p_coach_bio text DEFAULT NULL::text)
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

DROP FUNCTION public.kan1123_rescheduled_args(timestamptz, timestamptz, boolean);
DROP FUNCTION public.kan1123_when(timestamptz, text);

UPDATE public.notification_kinds SET is_active = false WHERE key = 'class.rescheduled';
