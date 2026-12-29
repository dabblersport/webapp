-- Rollback of 20261222150000_kan1082c_design_gaps.sql: restores the pre-KAN-1082c live definitions
-- (pg_get_functiondef taken before the migration was applied) and removes what it added.
DROP FUNCTION IF EXISTS public.rpc_my_classes(text, text, integer, timestamptz);
DROP FUNCTION IF EXISTS public.rpc_class_promote_waitlist(uuid, uuid);
DROP FUNCTION IF EXISTS public.rpc_cancel_class(uuid, text);
DROP FUNCTION IF EXISTS public.rpc_cancel_course(uuid, text);

CREATE OR REPLACE FUNCTION public.rpc_cancel_class(p_class_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE k public.classes%ROWTYPE; v_uid uuid := auth.uid(); b record; n integer := 0;
BEGIN
  SELECT * INTO k FROM public.classes WHERE id = p_class_id FOR UPDATE;
  IF k.id IS NULL OR v_uid IS NULL OR k.partner_user_id <> v_uid THEN
    RAISE EXCEPTION USING errcode = '42501', message = 'not_owner';
  END IF;
  PERFORM public.kan1082_assert_profile(k.partner_profile_id);
  IF k.is_cancelled THEN RETURN jsonb_build_object('class_id', p_class_id, 'notified', 0, 'already_cancelled', true); END IF;
  PERFORM public.kan1082_cancel_class_rows(p_class_id);
  FOR b IN SELECT DISTINCT x.user_id FROM public.class_bookings x WHERE x.class_id = p_class_id AND x.status = 'active' LOOP
    PERFORM public.kan1082_notify(b.user_id, 'class.cancelled', k.title, 'class', p_class_id, v_uid,
                                  'class.cancelled:' || p_class_id || ':' || b.user_id);
    n := n + 1;
  END LOOP;
  RETURN jsonb_build_object('class_id', p_class_id, 'notified', n, 'already_cancelled', false);
END $function$;

CREATE OR REPLACE FUNCTION public.rpc_cancel_course(p_course_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE c public.courses%ROWTYPE; v_uid uuid := auth.uid(); s uuid; b record; n integer := 0;
BEGIN
  SELECT * INTO c FROM public.courses WHERE id = p_course_id FOR UPDATE;
  IF c.id IS NULL OR v_uid IS NULL OR c.partner_user_id <> v_uid THEN
    RAISE EXCEPTION USING errcode = '42501', message = 'not_owner';
  END IF;
  PERFORM public.kan1082_assert_profile(c.partner_profile_id);
  IF c.is_cancelled THEN RETURN jsonb_build_object('course_id', p_course_id, 'notified', 0, 'already_cancelled', true); END IF;
  UPDATE public.courses SET is_cancelled = true, cancelled_at = now(), updated_at = now() WHERE id = p_course_id;
  FOR b IN SELECT DISTINCT x.user_id FROM public.class_bookings x JOIN public.classes k ON k.id = x.class_id
            WHERE k.course_id = p_course_id AND x.status = 'active' AND k.start_at > now() AND NOT k.is_cancelled LOOP
    PERFORM public.kan1082_notify(b.user_id, 'class.course_cancelled', c.title, 'course', p_course_id, v_uid,
                                  'class.course_cancelled:' || p_course_id || ':' || b.user_id);
    n := n + 1;
  END LOOP;
  FOR s IN SELECT k.id FROM public.classes k WHERE k.course_id = p_course_id AND k.start_at > now() LOOP
    PERFORM public.kan1082_cancel_class_rows(s);
  END LOOP;
  RETURN jsonb_build_object('course_id', p_course_id, 'notified', n, 'already_cancelled', false);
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
    'pin_lat', k.pin_lat, 'pin_lng', k.pin_lng, 'start_at', k.start_at, 'end_at', k.end_at, 'timezone', k.timezone,
    'capacity', k.capacity, 'spots_left', greatest(k.capacity - public.kan1082_booked_count(k.id), 0),
    'price_aed', k.price_aed, 'is_published', k.is_published, 'is_cancelled', k.is_cancelled,
    'my_status', CASE WHEN EXISTS (SELECT 1 FROM public.class_bookings b WHERE b.class_id = k.id AND b.user_id = auth.uid()
                                     AND b.status = 'active') THEN 'booked'
                      WHEN EXISTS (SELECT 1 FROM public.class_waitlist w WHERE w.class_id = k.id AND w.user_id = auth.uid())
                        THEN 'waitlisted' END,
    'my_booking_id', (SELECT b.id FROM public.class_bookings b WHERE b.class_id = k.id AND b.user_id = auth.uid()
                        AND b.status = 'active' LIMIT 1),
    'my_waitlist_position', (SELECT w.position FROM public.class_waitlist w WHERE w.class_id = k.id AND w.user_id = auth.uid() LIMIT 1),
    'is_owner', k.partner_user_id = auth.uid(),
    'conversation_id', public.kan1082_conversation_for_class(k.id))
  FROM public.classes k JOIN public.sports s ON s.id = k.sport_id WHERE k.id = p_class_id;
$function$;

CREATE OR REPLACE FUNCTION public.rpc_get_course(p_course_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
  IF NOT public.kan1082_can_view_course(p_course_id) THEN
    RAISE EXCEPTION USING errcode = 'P0002', message = 'not_found';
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
    'conversation_id', (SELECT c.id FROM public.msg_conversations c WHERE c.course_id = co.id),
    'my_course_booked', EXISTS (SELECT 1 FROM public.class_bookings b WHERE b.course_id = co.id AND b.user_id = auth.uid()
                                  AND b.status = 'active' AND b.kind = 'course'),
    'sessions', COALESCE((SELECT jsonb_agg(public.kan1082_class_json(k.id) ORDER BY k.start_at)
                            FROM public.classes k WHERE k.course_id = co.id), '[]'::jsonb))
    FROM public.courses co JOIN public.sports s ON s.id = co.sport_id WHERE co.id = p_course_id);
END $function$;

CREATE OR REPLACE FUNCTION public.kan1082_promote_waitlist(p_class_id uuid)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE k record; w record; n integer := 0;
BEGIN
  SELECT c.id, c.title, c.capacity, c.start_at, c.is_cancelled, c.course_id, c.partner_user_id
    INTO k FROM public.classes c WHERE c.id = p_class_id FOR UPDATE;
  IF k.id IS NULL OR k.is_cancelled OR k.start_at <= now() THEN RETURN 0; END IF;
  FOR w IN SELECT * FROM public.class_waitlist WHERE class_id = p_class_id ORDER BY position, joined_at LOOP
    EXIT WHEN public.kan1082_booked_count(p_class_id) >= k.capacity;
    -- KAN-1082b: a frozen, banned or blocked user is not promoted; their place in the queue is dropped so the
    -- queue does not stall behind them.
    IF public.kan1082b_booking_refusal(w.user_id, k.partner_user_id) IS NOT NULL THEN
      DELETE FROM public.class_waitlist WHERE class_id = p_class_id AND profile_id = w.profile_id;
      CONTINUE;
    END IF;
    BEGIN
      INSERT INTO public.class_bookings (class_id, course_id, kind, profile_id, user_id, status)
      VALUES (p_class_id, CASE WHEN w.kind = 'course' THEN k.course_id END, w.kind, w.profile_id, w.user_id, 'active')
      ON CONFLICT (class_id, profile_id) DO UPDATE
         SET status = 'active', left_at = NULL, kind = EXCLUDED.kind, course_id = EXCLUDED.course_id,
             booked_at = now(), paid_at = NULL, paid_marked_by = NULL, updated_at = now();
      DELETE FROM public.class_waitlist WHERE class_id = p_class_id AND profile_id = w.profile_id;
      PERFORM public.kan1082_notify(w.user_id, 'class.waitlist_promoted', k.title, 'class', p_class_id, k.partner_user_id,
        'class.waitlist_promoted:' || p_class_id || ':' || w.profile_id || ':' || extract(epoch FROM w.joined_at)::bigint);
      n := n + 1;
    EXCEPTION WHEN OTHERS THEN
      RAISE WARNING 'kan1082_promote_waitlist: could not promote % in %: %', w.profile_id, p_class_id, SQLERRM;
    END;
  END LOOP;
  RETURN n;
END $function$;

CREATE OR REPLACE FUNCTION public.kan1082_bookings_after()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
  PERFORM public.kan1082_sync_chat_member(NEW.class_id, NEW.user_id);
  BEGIN
    PERFORM public.class_reminder_plan_member(NEW.class_id, NEW.user_id);
  EXCEPTION WHEN OTHERS THEN
    RAISE WARNING 'kan1082 reminders: % (%)', SQLERRM, SQLSTATE;
  END;
  IF TG_OP = 'UPDATE' AND OLD.status = 'active' AND NEW.status = 'left' THEN
    PERFORM public.kan1082_promote_waitlist(NEW.class_id);
  END IF;
  RETURN NULL;
END $function$;

CREATE OR REPLACE FUNCTION public.class_reminder_worker_run(p_limit integer DEFAULT 200, p_now timestamp with time zone DEFAULT now())
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v_ids bigint[]; v_id bigint; v_res text; v_sent int := 0; v_skipped int := 0; v_failed int := 0; v_retry int := 0;
BEGIN
  WITH due AS (
    SELECT j.id FROM public.class_reminder_jobs j
     WHERE (j.status = 'pending' AND coalesce(j.retry_at, j.due_at) <= p_now)
        OR (j.status = 'claimed' AND j.lease_until < p_now)
     ORDER BY j.due_at LIMIT p_limit FOR UPDATE SKIP LOCKED)
  , upd AS (
    UPDATE public.class_reminder_jobs j
       SET status = 'claimed', lease_until = p_now + interval '2 minutes', attempts = j.attempts + 1, updated_at = now()
      FROM due WHERE j.id = due.id RETURNING j.id)
  SELECT array_agg(id) INTO v_ids FROM upd;

  FOREACH v_id IN ARRAY coalesce(v_ids, '{}'::bigint[]) LOOP
    BEGIN
      v_res := public.class_reminder_job_process(v_id, p_now);
      IF v_res = 'sent' THEN v_sent := v_sent + 1;
      ELSIF v_res LIKE 'skipped:%' THEN v_skipped := v_skipped + 1;
      ELSIF v_res LIKE 'failed:%' THEN v_failed := v_failed + 1;
      END IF;
    EXCEPTION WHEN OTHERS THEN
      UPDATE public.class_reminder_jobs j
         SET status = CASE WHEN j.attempts >= 5 THEN 'failed' ELSE 'pending' END,
             skip_reason = CASE WHEN j.attempts >= 5 THEN 'max_attempts' END,
             retry_at = p_now + make_interval(mins => j.attempts), lease_until = NULL,
             last_error = left(SQLERRM, 500), updated_at = now()
       WHERE j.id = v_id;
      v_retry := v_retry + 1;
    END;
  END LOOP;
  RETURN jsonb_build_object('claimed', coalesce(cardinality(v_ids), 0), 'sent', v_sent, 'skipped', v_skipped,
                            'failed', v_failed, 'errored', v_retry);
END $function$;

CREATE OR REPLACE FUNCTION public.rpc_class_roster(p_class_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v_uid uuid := auth.uid(); k record;
BEGIN
  SELECT c.id, c.partner_user_id, c.capacity INTO k FROM public.classes c WHERE c.id = p_class_id;
  IF k.id IS NULL OR v_uid IS NULL OR k.partner_user_id <> v_uid THEN
    RAISE EXCEPTION USING errcode = '42501', message = 'not_owner';
  END IF;
  RETURN jsonb_build_object(
    'class_id', p_class_id, 'capacity', k.capacity, 'booked_count', public.kan1082_booked_count(p_class_id),
    'booked', COALESCE((SELECT jsonb_agg(jsonb_build_object(
                 'booking_id', b.id, 'profile_id', b.profile_id, 'user_id', b.user_id, 'display_name', p.display_name,
                 'avatar_url', p.avatar_url, 'kind', b.kind, 'booked_at', b.booked_at,
                 'paid', b.paid_at IS NOT NULL, 'paid_at', b.paid_at) ORDER BY b.booked_at)
               FROM public.class_bookings b JOIN public.profiles p ON p.id = b.profile_id
              WHERE b.class_id = p_class_id AND b.status = 'active'), '[]'::jsonb),
    'waitlist', COALESCE((SELECT jsonb_agg(jsonb_build_object(
                 'profile_id', w.profile_id, 'user_id', w.user_id, 'display_name', p.display_name,
                 'avatar_url', p.avatar_url, 'kind', w.kind, 'position', w.position, 'joined_at', w.joined_at)
                 ORDER BY w.position, w.joined_at)
               FROM public.class_waitlist w JOIN public.profiles p ON p.id = w.profile_id
              WHERE w.class_id = p_class_id), '[]'::jsonb));
END $function$;

REVOKE ALL ON FUNCTION public.rpc_cancel_class(uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.rpc_cancel_course(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.rpc_cancel_class(uuid), public.rpc_cancel_course(uuid) TO authenticated, service_role;

DROP FUNCTION IF EXISTS public.kan1082c_payments_pending_run(timestamptz, integer);
DROP FUNCTION IF EXISTS public.kan1082c_notify_full(uuid);
DROP FUNCTION IF EXISTS public.kan1082_promote_one(uuid, uuid);
DROP FUNCTION IF EXISTS public.kan1082c_reason_args(text);
DROP FUNCTION IF EXISTS public.kan1082c_reason(text);

DELETE FROM public.notifications WHERE kind_key IN ('class.full', 'class.payments_pending');
DELETE FROM public.notification_kinds WHERE key IN ('class.full', 'class.payments_pending');
UPDATE public.notification_kinds
   SET body_template_en = 'The partner cancelled this class.', body_template_ar = 'ألغى الشريك هذه الحصة.'
 WHERE key = 'class.cancelled';
UPDATE public.notification_kinds
   SET body_template_en = 'The partner cancelled this course and all its sessions.',
       body_template_ar = 'ألغى الشريك هذه الدورة وكل حصصها.'
 WHERE key = 'class.course_cancelled';

DROP INDEX IF EXISTS public.classes_payments_check_idx;
DROP INDEX IF EXISTS public.classes_partner_start_idx;
ALTER TABLE public.classes DROP COLUMN IF EXISTS cancel_reason, DROP COLUMN IF EXISTS payments_checked_at;
ALTER TABLE public.courses DROP COLUMN IF EXISTS cancel_reason;
