-- KAN-1082c (classes, gaps against the CEO-approved design). Applied to wtncuzcskpigqpmnxwws.
-- 1. Cancel with a reason: classes.cancel_reason / courses.cancel_reason; rpc_cancel_class and rpc_cancel_course
--    take p_reason text DEFAULT NULL (one-argument calls keep working); the reason goes into the class.cancelled /
--    class.course_cancelled body (EN and AR); rpc_get_class / rpc_get_course return cancel_reason.
-- 2. rpc_class_promote_waitlist: the Partner promotes one waitlisted profile by hand, through kan1082_promote_one,
--    the promotion path kan1082_promote_waitlist now uses too (guards, class.waitlist_promoted, chat membership).
-- 3. rpc_my_classes: the caller's classes as host or as booker, upcoming or past, keyset-paged.
-- 4. Partner notifications class.full (once, when a class reaches capacity) and class.payments_pending (once per
--    class, by the class reminder worker shortly after end_at, when active bookings are unpaid).
-- 5. rpc_class_roster returns what the manage screen shows (paid_count, waitlist rank, class state).
-- Every replaced body is the live pg_get_functiondef plus the marked KAN-1082c lines. CREATE OR REPLACE with an
-- unchanged signature keeps the function's ACL; the two re-created cancel RPCs get their grants back explicitly.

-- ---------------------------------------------------------------------------------------------------------------
-- Columns
-- ---------------------------------------------------------------------------------------------------------------
ALTER TABLE public.classes
  ADD COLUMN cancel_reason text CHECK (cancel_reason IS NULL OR char_length(cancel_reason) <= 500),
  -- set by kan1082c_payments_pending_run once the class has been checked for unpaid bookings (sent or not)
  ADD COLUMN payments_checked_at timestamptz;
ALTER TABLE public.courses
  ADD COLUMN cancel_reason text CHECK (cancel_reason IS NULL OR char_length(cancel_reason) <= 500);

CREATE INDEX classes_payments_check_idx ON public.classes (end_at)
  WHERE payments_checked_at IS NULL AND NOT is_cancelled;
CREATE INDEX classes_partner_start_idx ON public.classes (partner_user_id, start_at);

-- ---------------------------------------------------------------------------------------------------------------
-- Notification kinds
-- ---------------------------------------------------------------------------------------------------------------
UPDATE public.notification_kinds
   SET body_template_en = 'The partner cancelled this class. {reason_line}',
       body_template_ar = 'ألغى الشريك هذه الحصة. {reason_line}'
 WHERE key = 'class.cancelled';
UPDATE public.notification_kinds
   SET body_template_en = 'The partner cancelled this course and all its sessions. {reason_line}',
       body_template_ar = 'ألغى الشريك هذه الدورة وكل حصصها. {reason_line}'
 WHERE key = 'class.course_cancelled';

INSERT INTO public.notification_kinds
  (key, label_en, label_ar, default_priority, default_channels, route_template, timing, is_active,
   title_template_en, title_template_ar, body_template_en, body_template_ar, breaks_quiet, can_mute, category, channel_key)
VALUES
  ('class.full', 'Your class is full', 'اكتمل العدد في حصتك', 'normal', '{inapp,push}', NULL, NULL, true,
   '{title} is full', 'اكتمل العدد في {title}',
   '{n} on the waitlist.', 'في قائمة الانتظار: {n}',
   false, true, 'booking', 'booking.confirmations'),
  ('class.payments_pending', 'Payments to mark', 'مدفوعات لم تُسجَّل', 'normal', '{inapp,push}', NULL, NULL, true,
   '{title}', '{title}',
   'Session ended · {n} {players} not marked paid', 'انتهت الحصة · لم يُسجَّل دفع {n} من اللاعبين',
   false, true, 'booking', 'booking.confirmations');

-- ---------------------------------------------------------------------------------------------------------------
-- Cancel with a reason. The one-argument functions are dropped and re-created with a defaulted second argument
-- (an overload beside them would make a one-argument call ambiguous).
-- ---------------------------------------------------------------------------------------------------------------
CREATE FUNCTION public.kan1082c_reason(p_reason text)
RETURNS text LANGUAGE plpgsql IMMUTABLE SET search_path TO '' AS $$
DECLARE v text := NULLIF(btrim(regexp_replace(COALESCE(p_reason, ''), '\s+', ' ', 'g')), '');
BEGIN
  IF v IS NOT NULL AND char_length(v) > 500 THEN
    RAISE EXCEPTION USING errcode = '22023', message = 'reason_too_long';
  END IF;
  RETURN v;
END $$;

CREATE FUNCTION public.kan1082c_reason_args(p_reason text)
RETURNS jsonb LANGUAGE sql IMMUTABLE SET search_path TO '' AS $$
  SELECT CASE WHEN p_reason IS NULL THEN '{}'::jsonb
              ELSE jsonb_build_object('reason', p_reason,
                                      'reason_line_en', 'Reason: ' || p_reason,
                                      'reason_line_ar', 'السبب: ' || p_reason) END;
$$;

DROP FUNCTION public.rpc_cancel_class(uuid);
DROP FUNCTION public.rpc_cancel_course(uuid);

CREATE FUNCTION public.rpc_cancel_class(p_class_id uuid, p_reason text DEFAULT NULL)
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
    RAISE EXCEPTION USING errcode = '42501', message = 'not_owner';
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

CREATE FUNCTION public.rpc_cancel_course(p_course_id uuid, p_reason text DEFAULT NULL)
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
    RAISE EXCEPTION USING errcode = '42501', message = 'not_owner';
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

-- ---------------------------------------------------------------------------------------------------------------
-- Detail RPCs return the reason (kan1082_class_json feeds rpc_get_class and every session of rpc_get_course)
-- ---------------------------------------------------------------------------------------------------------------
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
    'cancelled_at', co.cancelled_at, 'cancel_reason', co.cancel_reason,  -- KAN-1082c
    'conversation_id', (SELECT c.id FROM public.msg_conversations c WHERE c.course_id = co.id),
    'my_course_booked', EXISTS (SELECT 1 FROM public.class_bookings b WHERE b.course_id = co.id AND b.user_id = auth.uid()
                                  AND b.status = 'active' AND b.kind = 'course'),
    'sessions', COALESCE((SELECT jsonb_agg(public.kan1082_class_json(k.id) ORDER BY k.start_at)
                            FROM public.classes k WHERE k.course_id = co.id), '[]'::jsonb))
    FROM public.courses co JOIN public.sports s ON s.id = co.sport_id WHERE co.id = p_course_id);
END $function$;

-- ---------------------------------------------------------------------------------------------------------------
-- Promotion: one path for the automatic queue and the Partner's manual pick
-- ---------------------------------------------------------------------------------------------------------------
-- Promotes one waitlisted profile: booking (re)activated, waitlist row removed, class.waitlist_promoted sent.
-- The booking guard trigger refuses a frozen/banned/blocked user (P0001); the bookings trigger syncs chat and
-- reminders. The caller holds the class row lock and has checked room.
CREATE FUNCTION public.kan1082_promote_one(p_class_id uuid, p_profile_id uuid)
RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path TO '' AS $$
DECLARE k record; w public.class_waitlist%ROWTYPE; v_booking uuid;
BEGIN
  SELECT c.id, c.title, c.course_id, c.partner_user_id INTO k FROM public.classes c WHERE c.id = p_class_id;
  SELECT * INTO w FROM public.class_waitlist x WHERE x.class_id = p_class_id AND x.profile_id = p_profile_id;
  IF k.id IS NULL OR w.profile_id IS NULL THEN
    RAISE EXCEPTION USING errcode = 'P0002', message = 'not_on_waitlist';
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
END $$;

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
      PERFORM public.kan1082_promote_one(p_class_id, w.profile_id);  -- KAN-1082c: the shared promotion path
      n := n + 1;
    EXCEPTION WHEN OTHERS THEN
      RAISE WARNING 'kan1082_promote_waitlist: could not promote % in %: %', w.profile_id, p_class_id, SQLERRM;
    END;
  END LOOP;
  RETURN n;
END $function$;

-- The Partner promotes one waitlisted profile, out of queue order if they choose, while the class has room.
CREATE FUNCTION public.rpc_class_promote_waitlist(p_class_id uuid, p_profile_id uuid)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path TO '' AS $$
DECLARE k public.classes%ROWTYPE; v_uid uuid := auth.uid(); v_user uuid; v_refusal text; v_booking uuid;
BEGIN
  SELECT * INTO k FROM public.classes WHERE id = p_class_id FOR UPDATE;
  IF k.id IS NULL OR v_uid IS NULL OR k.partner_user_id <> v_uid THEN
    RAISE EXCEPTION USING errcode = '42501', message = 'not_owner';
  END IF;
  PERFORM public.kan1082_assert_profile(k.partner_profile_id);
  IF k.is_cancelled THEN RAISE EXCEPTION USING errcode = '22023', message = 'cancelled'; END IF;
  IF k.start_at <= now() THEN RAISE EXCEPTION USING errcode = '22023', message = 'started'; END IF;
  SELECT w.user_id INTO v_user FROM public.class_waitlist w WHERE w.class_id = p_class_id AND w.profile_id = p_profile_id;
  IF v_user IS NULL THEN RAISE EXCEPTION USING errcode = 'P0002', message = 'not_on_waitlist'; END IF;
  IF public.kan1082_booked_count(p_class_id) >= k.capacity THEN
    RAISE EXCEPTION USING errcode = '22023', message = 'class_full';
  END IF;
  v_refusal := public.kan1082b_booking_refusal(v_user, k.partner_user_id);
  IF v_refusal IS NOT NULL THEN RAISE EXCEPTION USING errcode = 'P0001', message = v_refusal; END IF;
  v_booking := public.kan1082_promote_one(p_class_id, p_profile_id);
  RETURN jsonb_build_object('class_id', p_class_id, 'profile_id', p_profile_id, 'status', 'booked',
                            'booking_id', v_booking, 'booked_count', public.kan1082_booked_count(p_class_id),
                            'capacity', k.capacity);
END $$;

-- ---------------------------------------------------------------------------------------------------------------
-- class.full: once per class, when an activation brings the booked count to capacity
-- ---------------------------------------------------------------------------------------------------------------
-- A course booking fills several sessions in one transaction; the Partner hears once for that course in that
-- transaction (notifications.created_at is the transaction's now()).
CREATE FUNCTION public.kan1082c_notify_full(p_class_id uuid)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path TO '' AS $$
DECLARE k record; v_wait integer;
BEGIN
  SELECT c.id, c.title, c.capacity, c.course_id, c.partner_user_id, c.is_cancelled INTO k
    FROM public.classes c WHERE c.id = p_class_id;
  IF k.id IS NULL OR k.is_cancelled OR public.kan1082_booked_count(p_class_id) < k.capacity THEN RETURN; END IF;
  IF k.course_id IS NOT NULL AND EXISTS (
       SELECT 1 FROM public.notifications n
        WHERE n.to_user_id = k.partner_user_id AND n.kind_key = 'class.full' AND n.created_at = now()
          AND n.args->>'course_id' = k.course_id::text) THEN
    RETURN;
  END IF;
  SELECT count(*)::int INTO v_wait FROM public.class_waitlist w WHERE w.class_id = p_class_id;
  PERFORM public.kan1082_notify(k.partner_user_id, 'class.full', k.title, 'class', p_class_id, NULL,
                                'class.full:' || p_class_id,
                                jsonb_build_object('n', v_wait::text, 'class_id', p_class_id, 'course_id', k.course_id));
END $$;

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
  -- KAN-1082c: the Partner hears once when the class fills.
  IF NEW.status = 'active' AND (TG_OP = 'INSERT' OR OLD.status IS DISTINCT FROM 'active') THEN
    BEGIN
      PERFORM public.kan1082c_notify_full(NEW.class_id);
    EXCEPTION WHEN OTHERS THEN
      RAISE WARNING 'kan1082c class.full: % (%)', SQLERRM, SQLSTATE;
    END;
  END IF;
  RETURN NULL;
END $function$;

-- ---------------------------------------------------------------------------------------------------------------
-- class.payments_pending: run by the class reminder worker (cron every minute)
-- ---------------------------------------------------------------------------------------------------------------
-- A class that ended 15 minutes to 2 days ago and was not checked yet: if any active booking is unpaid, the
-- Partner is told once. The class is marked checked either way.
CREATE FUNCTION public.kan1082c_payments_pending_run(p_now timestamptz DEFAULT now(), p_limit integer DEFAULT 200)
RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path TO '' AS $$
DECLARE k record; v_unpaid integer; n integer := 0;
BEGIN
  FOR k IN SELECT c.id, c.title, c.partner_user_id, c.course_id FROM public.classes c
            WHERE c.payments_checked_at IS NULL AND NOT c.is_cancelled
              AND c.end_at <= p_now - interval '15 minutes' AND c.end_at > p_now - interval '2 days'
            ORDER BY c.end_at LIMIT p_limit FOR UPDATE SKIP LOCKED LOOP
    SELECT count(*)::int INTO v_unpaid FROM public.class_bookings b
     WHERE b.class_id = k.id AND b.status = 'active' AND b.paid_at IS NULL;
    IF v_unpaid > 0 THEN
      PERFORM public.kan1082_notify(k.partner_user_id, 'class.payments_pending', k.title, 'class', k.id, NULL,
                                    'class.payments_pending:' || k.id,
                                    jsonb_build_object('n', v_unpaid::text, 'class_id', k.id, 'course_id', k.course_id,
                                                       'players_en', CASE WHEN v_unpaid = 1 THEN 'player' ELSE 'players' END));
      n := n + 1;
    END IF;
    UPDATE public.classes SET payments_checked_at = p_now WHERE id = k.id;
  END LOOP;
  RETURN n;
END $$;

CREATE OR REPLACE FUNCTION public.class_reminder_worker_run(p_limit integer DEFAULT 200, p_now timestamp with time zone DEFAULT now())
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v_ids bigint[]; v_id bigint; v_res text; v_sent int := 0; v_skipped int := 0; v_failed int := 0; v_retry int := 0;
        v_pay int := 0;  -- KAN-1082c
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
  -- KAN-1082c: unpaid bookings after a class ends.
  BEGIN
    v_pay := public.kan1082c_payments_pending_run(p_now, p_limit);
  EXCEPTION WHEN OTHERS THEN
    RAISE WARNING 'kan1082c payments_pending: % (%)', SQLERRM, SQLSTATE;
  END;
  RETURN jsonb_build_object('claimed', coalesce(cardinality(v_ids), 0), 'sent', v_sent, 'skipped', v_skipped,
                            'failed', v_failed, 'errored', v_retry, 'payments_pending', v_pay);
END $function$;

-- ---------------------------------------------------------------------------------------------------------------
-- Roster: everything the manage screen shows
-- ---------------------------------------------------------------------------------------------------------------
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
    RAISE EXCEPTION USING errcode = '42501', message = 'not_owner';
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

-- ---------------------------------------------------------------------------------------------------------------
-- My classes
-- ---------------------------------------------------------------------------------------------------------------
-- p_role 'hosting': classes of the caller's Partner profiles. 'booked': classes the caller holds an active
-- booking or a waitlist place in. p_when 'upcoming' (end_at >= now, oldest start first) or 'past' (end_at < now,
-- newest start first). Keyset paging: pass the last row's start_at as p_before; 'upcoming' then returns rows that
-- start after it, 'past' rows that start before it.
CREATE FUNCTION public.rpc_my_classes(p_role text, p_when text, p_limit integer DEFAULT 30,
                                      p_before timestamptz DEFAULT NULL)
RETURNS TABLE(kind text, class_id uuid, course_id uuid, title text, course_title text, sport_id uuid,
              sport_name_en text, sport_name_ar text, sport_emoji text, start_at timestamptz, end_at timestamptz,
              place_label text, capacity integer, booked_count integer, waitlist_count integer, paid_count integer,
              my_status text, my_waitlist_position integer, my_booking_id uuid, my_paid boolean, status text,
              is_published boolean, cancel_reason text, session_index integer, session_count integer)
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO '' AS $$
#variable_conflict use_column
DECLARE v_uid uuid := auth.uid(); v_limit integer := least(greatest(coalesce(p_limit, 30), 1), 100);
        v_up boolean;
BEGIN
  IF v_uid IS NULL THEN RAISE EXCEPTION USING errcode = '42501', message = 'not_authenticated'; END IF;
  IF p_role IS NULL OR p_role NOT IN ('hosting', 'booked') THEN
    RAISE EXCEPTION USING errcode = '22023', message = 'invalid_role';
  END IF;
  IF p_when IS NULL OR p_when NOT IN ('upcoming', 'past') THEN
    RAISE EXCEPTION USING errcode = '22023', message = 'invalid_when';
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
END $$;

-- ---------------------------------------------------------------------------------------------------------------
-- Grants. New and re-created functions start from pg_default_acl, which grants anon by name: revoke from
-- PUBLIC, anon and authenticated, then grant back. rpc_* to authenticated; helpers to service_role only.
-- ---------------------------------------------------------------------------------------------------------------
DO $$
DECLARE f regprocedure;
BEGIN
  FOREACH f IN ARRAY ARRAY[
      'public.kan1082c_reason(text)'::regprocedure, 'public.kan1082c_reason_args(text)'::regprocedure,
      'public.kan1082_promote_one(uuid,uuid)'::regprocedure, 'public.kan1082c_notify_full(uuid)'::regprocedure,
      'public.kan1082c_payments_pending_run(timestamptz,integer)'::regprocedure,
      'public.rpc_cancel_class(uuid,text)'::regprocedure, 'public.rpc_cancel_course(uuid,text)'::regprocedure,
      'public.rpc_class_promote_waitlist(uuid,uuid)'::regprocedure,
      'public.rpc_my_classes(text,text,integer,timestamptz)'::regprocedure] LOOP
    EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO service_role', f);
    IF f::text LIKE 'rpc\_%' THEN
      EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated', f);
    END IF;
  END LOOP;
END $$;
