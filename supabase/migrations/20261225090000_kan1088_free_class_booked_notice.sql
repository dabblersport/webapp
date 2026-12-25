-- KAN-1088 (CEO decision): the class.booked notice of a free booking does not mention payment.
-- The template body becomes the {body_line} argument, filled per language by kan1088_booked_args (as {reason_line} is by
-- kan1082c_reason_args). The player's own price decides: single class -> classes.price_aed; course session ->
-- courses.drop_in_price_aed; whole course -> courses.course_price_aed. Price 0 also adds "is_free": "true". NULL is not free.
-- Every producer of class.booked must pass kan1088_booked_args, or the body is empty. Today: these two functions only.
-- Bodies taken from the live catalogue. CREATE OR REPLACE keeps the owner and the grants.

DO $guard$
BEGIN
  IF (SELECT md5(p.prosrc) FROM pg_proc p WHERE p.oid = 'public.rpc_book_class(uuid,uuid)'::regprocedure) <> 'b25af3f636120a4863cf0d80992cd458'
     OR (SELECT md5(p.prosrc) FROM pg_proc p WHERE p.oid = 'public.rpc_book_course(uuid,uuid)'::regprocedure) <> '1d054deb467309fd02f906ca7420b1d0' THEN
    RAISE EXCEPTION 'kan1088: a live body changed, re-author from pg_get_functiondef';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.notification_kinds WHERE key = 'class.booked'
                    AND body_template_en = 'See the time and place. Payment is arranged with the partner.'
                    AND body_template_ar = 'اطّلع على الموعد والمكان. الدفع يتم مع الشريك مباشرةً.') THEN
    RAISE EXCEPTION 'kan1088: the live class.booked template changed';
  END IF;
END
$guard$;

CREATE FUNCTION public.kan1088_booked_args(p_price numeric)
 RETURNS jsonb
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
  SELECT CASE WHEN p_price = 0
              THEN jsonb_build_object('is_free', 'true',
                                      'body_line_en', 'See the time and place.',
                                      'body_line_ar', 'شوف الميعاد والمكان.')
              ELSE jsonb_build_object('body_line_en', 'See the time and place. Payment is arranged with the partner.',
                                      'body_line_ar', 'اطّلع على الموعد والمكان. الدفع يتم مع الشريك مباشرةً.') END;
$function$;
REVOKE ALL ON FUNCTION public.kan1088_booked_args(numeric) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.kan1088_booked_args(numeric) TO service_role;

CREATE OR REPLACE FUNCTION public.rpc_book_class(p_class_id uuid, p_profile_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v_uid uuid; k record; v_mode text; r jsonb; v_refusal text; v_price numeric;
BEGIN
  v_uid := public.kan1082_assert_booker(p_profile_id);
  SELECT c.id, c.title, c.is_cancelled, c.is_published, c.start_at, c.course_id, c.partner_user_id, c.capacity, c.price_aed INTO k
    FROM public.classes c WHERE c.id = p_class_id;
  IF k.id IS NULL OR NOT k.is_published THEN RAISE EXCEPTION USING errcode = 'P0001', message = 'not_found'; END IF;
  IF k.is_cancelled THEN RAISE EXCEPTION USING errcode = 'P0001', message = 'cancelled'; END IF;
  IF k.start_at <= now() THEN RAISE EXCEPTION USING errcode = 'P0001', message = 'started'; END IF;
  IF k.partner_user_id = v_uid THEN RAISE EXCEPTION USING errcode = 'P0001', message = 'own_class'; END IF;
  -- KAN-1082b: the game self-join guards, same messages (P0001 frozen | banned | blocked).
  v_refusal := public.kan1082b_booking_refusal(v_uid, k.partner_user_id);
  IF v_refusal IS NOT NULL THEN RAISE EXCEPTION USING errcode = 'P0001', message = v_refusal; END IF;
  v_price := k.price_aed;  -- KAN-1088: the player's own price
  IF k.course_id IS NOT NULL THEN
    SELECT co.booking_mode, co.drop_in_price_aed INTO v_mode, v_price FROM public.courses co WHERE co.id = k.course_id;
    IF v_mode = 'course_only' THEN RAISE EXCEPTION USING errcode = 'P0001', message = 'course_only'; END IF;
  END IF;
  r := public.kan1082_book_one(p_class_id, p_profile_id, v_uid, 'drop_in');
  IF r->>'status' = 'booked' THEN
    PERFORM public.kan1082_notify(v_uid, 'class.booked', k.title, 'class', p_class_id, NULL,
                                  'class.booked:' || (r->>'booking_id') || ':' || extract(epoch FROM now())::bigint,
                                  public.kan1088_booked_args(v_price));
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
                                  'class.booked:course:' || p_course_id || ':' || p_profile_id || ':' || extract(epoch FROM now())::bigint,
                                  public.kan1088_booked_args(c.course_price_aed));  -- KAN-1088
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

UPDATE public.notification_kinds
   SET body_template_en = '{body_line}', body_template_ar = '{body_line}'
 WHERE key = 'class.booked';
