-- KAN-1123 items 2 and 3.
-- 2: rpc_update_class tells everyone booked in, or waiting for, a published class when start_at really changes
--    (new kind class.rescheduled). A change of end_at alone sends nothing: the time to arrive is the same.
-- 3: rpc_cancel_class and rpc_cancel_course also tell the waitlist, as the Partner's dialog promises, with the existing
--    class.cancelled / class.course_cancelled texts (they say nothing about a booking). "notified" stays "how many
--    people were told", so it now counts waiting players too; the app does not read it.
-- Bodies taken from the live catalogue. CREATE OR REPLACE keeps the signatures, the owner and the grants.

DO $guard$
BEGIN
  IF (SELECT md5(p.prosrc) FROM pg_proc p WHERE p.oid = 'public.rpc_update_class(uuid,text,text,text,integer,timestamptz,timestamptz,numeric,boolean,boolean,boolean,text,text,text)'::regprocedure) IS DISTINCT FROM 'b86daf8e2a2d5047de3b2ad09ab6afc3'
     OR (SELECT md5(p.prosrc) FROM pg_proc p WHERE p.oid = 'public.rpc_cancel_class(uuid,text)'::regprocedure) IS DISTINCT FROM 'b39ed3aba42b20981a0d2eec8a330563'
     OR (SELECT md5(p.prosrc) FROM pg_proc p WHERE p.oid = 'public.rpc_cancel_course(uuid,text)'::regprocedure) IS DISTINCT FROM '1f8831f7399fbe51ae55a3d9147968e0' THEN
    RAISE EXCEPTION 'kan1123: a live body changed, re-author from pg_get_functiondef';
  END IF;
END
$guard$;

INSERT INTO public.notification_kinds
  (key, label_en, label_ar, default_priority, default_channels, is_active, breaks_quiet, can_mute, category, channel_key,
   title_template_en, title_template_ar, body_template_en, body_template_ar)
VALUES
  ('class.rescheduled', 'Class time changed', 'ميعاد الحصة اتغيّر', 'high', '{inapp,push}', true, true, true,
   'booking', 'booking.confirmations',
   '{title} has a new time', 'ميعاد {title} اتغيّر',
   'New time: {when} (was {old_when}). {leave_line}', 'الميعاد الجديد: {when} (كان {old_when}). {leave_line}')
ON CONFLICT (key) DO UPDATE SET is_active = true;  -- a re-apply after the rollback, which only switches it off

-- "Tue 5 Jan, 7:00 PM" / "التلات 5 يناير الساعة 7:00 م", always Dubai time (classes.timezone allows nothing else).
CREATE FUNCTION public.kan1123_when(p_at timestamptz, p_lang text)
 RETURNS text
 LANGUAGE sql
 STABLE
 SET search_path TO ''
AS $function$
  SELECT CASE WHEN p_lang = 'ar' THEN
      (ARRAY['الأحد','الاتنين','التلات','الأربع','الخميس','الجمعة','السبت'])[extract(dow FROM l.t)::int + 1]
      || ' ' || extract(day FROM l.t)::int || ' '
      || (ARRAY['يناير','فبراير','مارس','أبريل','مايو','يونيو','يوليو','أغسطس','سبتمبر','أكتوبر','نوفمبر','ديسمبر'])[extract(month FROM l.t)::int]
      || ' الساعة ' || to_char(l.t, 'FMHH12:MI') || CASE WHEN extract(hour FROM l.t) < 12 THEN ' ص' ELSE ' م' END
    ELSE to_char(l.t, 'Dy FMDD Mon, FMHH12:MI AM') END
    FROM (SELECT p_at AT TIME ZONE 'Asia/Dubai' AS t) l
$function$;
REVOKE ALL ON FUNCTION public.kan1123_when(timestamptz, text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.kan1123_when(timestamptz, text) TO service_role;

-- The last sentence is what this player can really do: rpc_leave_class refuses a booked player from 12 hours before the
-- new start, and lets a waiting player go at any time.
CREATE FUNCTION public.kan1123_rescheduled_args(p_old timestamptz, p_new timestamptz, p_booked boolean)
 RETURNS jsonb
 LANGUAGE sql
 STABLE
 SET search_path TO ''
AS $function$
  SELECT jsonb_build_object(
           'when_en', public.kan1123_when(p_new, 'en'), 'when_ar', public.kan1123_when(p_new, 'ar'),
           'old_when_en', public.kan1123_when(p_old, 'en'), 'old_when_ar', public.kan1123_when(p_old, 'ar'))
         || CASE
              WHEN NOT p_booked THEN jsonb_build_object(
                'leave_line_en', 'You''re still on the waitlist and can leave it any time.',
                'leave_line_ar', 'لسه مكانك في قايمة الانتظار، وتقدر تخرج منها في أي وقت.')
              WHEN p_new - interval '12 hours' < now() THEN jsonb_build_object(
                'leave_line_en', 'It starts in less than 12 hours, so leaving is closed. Message the partner if you can''t make it.',
                'leave_line_ar', 'فاضل أقل من 12 ساعة على البداية، فالانسحاب اتقفل. لو مش هتقدر تحضر ابعت للشريك.')
              ELSE jsonb_build_object(
                'leave_line_en', 'Can''t make it? Leave up to 12 hours before it starts.',
                'leave_line_ar', 'مش هتقدر تحضر؟ تقدر تنسحب لحد 12 ساعة قبل البداية.')
            END
$function$;
REVOKE ALL ON FUNCTION public.kan1123_rescheduled_args(timestamptz, timestamptz, boolean) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.kan1123_rescheduled_args(timestamptz, timestamptz, boolean) TO service_role;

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

CREATE OR REPLACE FUNCTION public.rpc_cancel_class(p_class_id uuid, p_reason text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE k public.classes%ROWTYPE; v_uid uuid := auth.uid(); b record; n integer := 0;
        v_reason text := public.kan1082c_reason(p_reason);  -- KAN-1082c
        v_users uuid[];  -- KAN-1123
BEGIN
  SELECT * INTO k FROM public.classes WHERE id = p_class_id FOR UPDATE;
  IF k.id IS NULL OR v_uid IS NULL OR k.partner_user_id <> v_uid THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'not_owner';
  END IF;
  PERFORM public.kan1082_assert_profile(k.partner_profile_id);
  IF k.is_cancelled THEN RETURN jsonb_build_object('class_id', p_class_id, 'notified', 0, 'already_cancelled', true); END IF;
  -- KAN-1123: the waitlist hears too. Collected here: the next call deletes the waitlist rows. UNION = once per user.
  SELECT array_agg(x.user_id) INTO v_users FROM (
    SELECT cb.user_id FROM public.class_bookings cb WHERE cb.class_id = p_class_id AND cb.status = 'active'
    UNION
    SELECT w.user_id FROM public.class_waitlist w WHERE w.class_id = p_class_id) x;
  PERFORM public.kan1082_cancel_class_rows(p_class_id);
  UPDATE public.classes SET cancel_reason = v_reason WHERE id = p_class_id;  -- KAN-1082c
  FOR b IN SELECT unnest(v_users) AS user_id LOOP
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
  -- KAN-1123: the waitlist of the coming sessions hears too, before the loop below deletes it. UNION = once per user,
  -- also when booked in one session and waiting in another.
  FOR b IN SELECT x.user_id FROM public.class_bookings x JOIN public.classes k ON k.id = x.class_id
            WHERE k.course_id = p_course_id AND x.status = 'active' AND k.start_at > now() AND NOT k.is_cancelled
           UNION
           SELECT w.user_id FROM public.class_waitlist w JOIN public.classes k ON k.id = w.class_id
            WHERE k.course_id = p_course_id AND k.start_at > now() AND NOT k.is_cancelled LOOP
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
