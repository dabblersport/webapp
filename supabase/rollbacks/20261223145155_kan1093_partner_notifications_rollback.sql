-- Rollback for KAN-1093: restores the pre-KAN-1093 live definitions (pg_get_functiondef, 2026-12-23).
DELETE FROM public.notification_kinds WHERE key = 'class.partner_waitlist_moved';
UPDATE public.notification_kinds SET body_template_en = 'See who''s coming.', body_template_ar = 'اطّلع على قائمة الحضور.'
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
END $function$;
