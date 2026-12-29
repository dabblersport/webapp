-- KAN-1093 (design 5D, Partner notifications). Applied to wtncuzcskpigqpmnxwws.
-- Three of the four 5D notices already exist from KAN-1082b/c under other keys; they are extended, not duplicated
-- (a second key would notify the Partner twice for one event):
--   new booking        -> class.joined   : body now carries {booked}/{capacity}
--   class full         -> class.full     : dedupe key now per fill, so a class that drops below and fills again
--                                          notifies again (was once per class for ever)
--   mark payments      -> class.payments_pending : unchanged (worker run by cron kan1082_class_reminders_worker)
-- New: class.partner_waitlist_moved, sent by rpc_leave_class in place of class.left when the released place went
-- to a waitlisted player. The Partner's own actions (capacity raise, manual promote, removing a player) send nothing.
-- Every replaced body is the live pg_get_functiondef plus the marked KAN-1093 lines; signatures are unchanged, so
-- CREATE OR REPLACE keeps each ACL.

INSERT INTO public.notification_kinds
  (key, label_en, label_ar, default_priority, default_channels, route_template, timing, is_active,
   title_template_en, title_template_ar, body_template_en, body_template_ar, breaks_quiet, can_mute, category, channel_key)
VALUES
  ('class.partner_waitlist_moved', 'Waitlist moved up', 'تقدّم من قائمة الانتظار', 'normal', '{inapp,push}', NULL, NULL, true,
   '{title}: {actor} left', '{title}: انسحب {actor}',
   '{moved} moved in from the waitlist.', 'انتقل {moved} من قائمة الانتظار.',
   false, true, 'booking', 'booking.confirmations');

UPDATE public.notification_kinds
   SET body_template_en = '{booked}/{capacity} booked.', body_template_ar = 'المحجوز {booked}/{capacity}.'
 WHERE key = 'class.joined';

CREATE OR REPLACE FUNCTION public.rpc_book_class(p_class_id uuid, p_profile_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v_uid uuid; k record; v_mode text; r jsonb; v_refusal text;
BEGIN
  v_uid := public.kan1082_assert_booker(p_profile_id);
  SELECT c.id, c.title, c.is_cancelled, c.is_published, c.start_at, c.course_id, c.partner_user_id, c.capacity INTO k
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
    -- KAN-1082b: the Partner hears about the booking. KAN-1093: with booked/capacity.
    PERFORM public.kan1082_notify(k.partner_user_id, 'class.joined', k.title, 'class', p_class_id, v_uid,
                                  'class.joined:' || (r->>'booking_id') || ':' || extract(epoch FROM now())::bigint,
                                  public.kan1082b_actor(p_profile_id)
                                  || jsonb_build_object('booked', public.kan1082_booked_count(p_class_id)::text,
                                                        'capacity', k.capacity::text));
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
        v_first uuid; v_cap int;  -- KAN-1093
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
    IF r->>'status' = 'booked' AND v_first IS NULL THEN v_first := s; END IF;  -- KAN-1093
    v_out := v_out || jsonb_build_array(r);
  END LOOP;
  IF jsonb_array_length(v_out) = 0 THEN RAISE EXCEPTION USING errcode = 'P0001', message = 'no_future_sessions'; END IF;
  IF nb > 0 THEN
    PERFORM public.kan1082_notify(v_uid, 'class.booked', c.title, 'course', p_course_id, NULL,
                                  'class.booked:course:' || p_course_id || ':' || p_profile_id || ':' || extract(epoch FROM now())::bigint);
    -- KAN-1082b: one notice to the Partner per course booking, not one per session.
    -- KAN-1093: booked/capacity of the first session this booking took a place in.
    SELECT k.capacity INTO v_cap FROM public.classes k WHERE k.id = v_first;
    PERFORM public.kan1082_notify(c.partner_user_id, 'class.joined', c.title, 'course', p_course_id, v_uid,
                                  'class.joined:course:' || p_course_id || ':' || p_profile_id || ':' || extract(epoch FROM now())::bigint,
                                  public.kan1082b_actor(p_profile_id)
                                  || jsonb_build_object('booked', public.kan1082_booked_count(v_first)::text,
                                                        'capacity', v_cap::text));
  END IF;
  RETURN jsonb_build_object('course_id', p_course_id, 'booked', nb, 'waitlisted', nw, 'sessions', v_out);
END $function$;

CREATE OR REPLACE FUNCTION public.kan1082c_notify_full(p_class_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE k record; v_wait integer;
BEGIN
  SELECT c.id, c.title, c.capacity, c.course_id, c.partner_user_id, c.is_cancelled INTO k
    FROM public.classes c WHERE c.id = p_class_id;
  IF k.id IS NULL OR k.is_cancelled OR public.kan1082_booked_count(p_class_id) < k.capacity THEN RETURN; END IF;
  -- KAN-1093: the Partner's own action (manual promote) filling the class sends nothing.
  IF auth.uid() IS NOT DISTINCT FROM k.partner_user_id THEN RETURN; END IF;
  IF k.course_id IS NOT NULL AND EXISTS (
       SELECT 1 FROM public.notifications n
        WHERE n.to_user_id = k.partner_user_id AND n.kind_key = 'class.full' AND n.created_at = now()
          AND n.args->>'course_id' = k.course_id::text) THEN
    RETURN;
  END IF;
  SELECT count(*)::int INTO v_wait FROM public.class_waitlist w WHERE w.class_id = p_class_id;
  -- KAN-1093: once per fill (the key carries the transaction time), not once per class.
  PERFORM public.kan1082_notify(k.partner_user_id, 'class.full', k.title, 'class', p_class_id, NULL,
                                'class.full:' || p_class_id || ':' || extract(epoch FROM now())::bigint,
                                jsonb_build_object('n', v_wait::text, 'class_id', p_class_id, 'course_id', k.course_id));
END $function$;

CREATE OR REPLACE FUNCTION public.rpc_leave_class(p_class_id uuid, p_profile_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v_uid uuid; k record;
        v_waiting uuid[]; v_moved uuid;  -- KAN-1093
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
  -- KAN-1093: who was waiting before the place is released (the bookings trigger promotes from this list).
  SELECT array_agg(w.profile_id) INTO v_waiting FROM public.class_waitlist w WHERE w.class_id = p_class_id;
  UPDATE public.class_bookings SET status = 'left', left_at = now(), updated_at = now()
   WHERE class_id = p_class_id AND profile_id = p_profile_id AND status = 'active';
  SELECT b.profile_id INTO v_moved FROM public.class_bookings b
   WHERE b.class_id = p_class_id AND b.status = 'active' AND b.profile_id = ANY (coalesce(v_waiting, '{}'::uuid[]))
     AND NOT EXISTS (SELECT 1 FROM public.class_waitlist w WHERE w.class_id = p_class_id AND w.profile_id = b.profile_id)
   ORDER BY b.booked_at DESC LIMIT 1;
  IF v_moved IS NOT NULL THEN
    -- KAN-1093: the released place went to the waitlist; one notice says both.
    PERFORM public.kan1082_notify(k.partner_user_id, 'class.partner_waitlist_moved', k.title, 'class', p_class_id, v_uid,
                                  'class.partner_waitlist_moved:' || p_class_id || ':' || p_profile_id || ':' || extract(epoch FROM now())::bigint,
                                  public.kan1082b_actor(p_profile_id)
                                  || jsonb_build_object('moved', (SELECT p.display_name FROM public.profiles p WHERE p.id = v_moved)));
  ELSE
  -- KAN-1082b: the Partner hears about a released place (not about a waitlist exit).
  PERFORM public.kan1082_notify(k.partner_user_id, 'class.left', k.title, 'class', p_class_id, v_uid,
                                'class.left:' || p_class_id || ':' || p_profile_id || ':' || extract(epoch FROM now())::bigint,
                                public.kan1082b_actor(p_profile_id));
  END IF;
  RETURN jsonb_build_object('class_id', p_class_id, 'status', 'left');
END $function$;
