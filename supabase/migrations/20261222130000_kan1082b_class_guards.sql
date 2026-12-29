-- KAN-1082b (Alpha 1.1, classes follow-up). Applied to wtncuzcskpigqpmnxwws.
-- 1. Booking guards: rpc_book_class / rpc_book_course, every class_bookings activation and every class_waitlist
--    insert refuse a frozen user, a user the Partner banned (organiser_bans scope 'organiser'; event/series bans
--    name games, never a class) and a user blocked either way with the Partner. Same SQLSTATE and messages as a
--    game self-join: P0001 'frozen' | 'banned' | 'blocked'. Waitlist promotion skips and drops a refused user.
-- 2. Partner notifications: class.joined / class.left, one per class booking or exit and one per course booking
--    or exit (never one per session), routed /classes/<id> or /courses/<id> through kan1082_notify.
-- 3. Chat push: msg_notify_core had no recipients for kind 'class'/'course' (chat worked, nobody was notified).
-- Every function body below is the live pg_get_functiondef plus the marked KAN-1082b lines. CREATE OR REPLACE
-- with unchanged signatures keeps each function's ACL.

-- ---------------------------------------------------------------------------------------------------------------
-- Guards
-- ---------------------------------------------------------------------------------------------------------------
CREATE FUNCTION public.kan1082b_booking_refusal(p_user_id uuid, p_partner_user_id uuid)
RETURNS text LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO '' AS $$
  SELECT CASE
    WHEN p_user_id IS NULL THEN NULL
    WHEN public.is_frozen(p_user_id) THEN 'frozen'
    WHEN p_partner_user_id IS NOT NULL AND p_partner_user_id <> p_user_id AND EXISTS (
           SELECT 1 FROM public.organiser_bans b
            WHERE b.organiser_user_id = p_partner_user_id AND b.banned_user_id = p_user_id AND b.scope = 'organiser')
      THEN 'banned'
    WHEN p_partner_user_id IS NOT NULL AND EXISTS (
           SELECT 1 FROM public.user_blocks b
            WHERE (b.blocker_user_id = p_user_id AND b.blocked_user_id = p_partner_user_id)
               OR (b.blocker_user_id = p_partner_user_id AND b.blocked_user_id = p_user_id))
      THEN 'blocked'
  END;
$$;

CREATE FUNCTION public.kan1082b_actor(p_profile_id uuid)
RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO '' AS $$
  SELECT CASE WHEN p.display_name IS NULL OR btrim(p.display_name) = '' THEN '{}'::jsonb
              ELSE jsonb_build_object('actor', p.display_name) END
    FROM public.profiles p WHERE p.id = p_profile_id;
$$;

-- The table-level backstop, like kan1014_ban_guard on game_roster / game_waitlist: no path into a class
-- (RPC, promotion, service code) seats a refused user.
CREATE FUNCTION public.kan1082b_booking_guard()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path TO '' AS $$
DECLARE v_partner uuid; v_refusal text;
BEGIN
  IF TG_TABLE_NAME = 'class_bookings' THEN
    IF NEW.status <> 'active' THEN RETURN NEW; END IF;
    IF TG_OP = 'UPDATE' AND OLD.status = 'active' THEN RETURN NEW; END IF;
  END IF;
  SELECT k.partner_user_id INTO v_partner FROM public.classes k WHERE k.id = NEW.class_id;
  v_refusal := public.kan1082b_booking_refusal(NEW.user_id, v_partner);
  IF v_refusal IS NOT NULL THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = v_refusal;
  END IF;
  RETURN NEW;
END $$;

CREATE TRIGGER trg_zzz_kan1082b_booking_guard
BEFORE INSERT OR UPDATE OF status ON public.class_bookings
FOR EACH ROW EXECUTE FUNCTION public.kan1082b_booking_guard();

CREATE TRIGGER trg_zzz_kan1082b_booking_guard
BEFORE INSERT ON public.class_waitlist
FOR EACH ROW EXECUTE FUNCTION public.kan1082b_booking_guard();

REVOKE ALL ON FUNCTION public.kan1082b_booking_refusal(uuid, uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.kan1082b_actor(uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.kan1082b_booking_guard() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.kan1082b_booking_refusal(uuid, uuid), public.kan1082b_actor(uuid),
  public.kan1082b_booking_guard() TO service_role;

-- ---------------------------------------------------------------------------------------------------------------
-- Partner notification kinds
-- ---------------------------------------------------------------------------------------------------------------
INSERT INTO public.notification_kinds
  (key, label_en, label_ar, default_priority, default_channels, route_template, timing, is_active,
   title_template_en, title_template_ar, body_template_en, body_template_ar, breaks_quiet, can_mute, category, channel_key)
VALUES
  ('class.joined', 'Someone booked your class', 'حجز أحدهم في حصتك', 'normal', '{inapp,push}', NULL, NULL, true,
   '{actor} booked {title}', 'حجز {actor} في {title}',
   'See who''s coming.', 'اطّلع على قائمة الحضور.',
   false, true, 'booking', 'booking.confirmations'),
  ('class.left', 'Someone left your class', 'انسحب أحدهم من حصتك', 'normal', '{inapp,push}', NULL, NULL, true,
   '{actor} left {title}', 'انسحب {actor} من {title}',
   'A place is open in your class.', 'أصبح هناك مكان شاغر في حصتك.',
   false, true, 'booking', 'booking.confirmations');

-- ---------------------------------------------------------------------------------------------------------------
-- Booking / leaving RPCs and promotion (live definitions + KAN-1082b lines)
-- ---------------------------------------------------------------------------------------------------------------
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
  IF k.id IS NULL OR NOT k.is_published THEN RAISE EXCEPTION USING errcode = 'P0002', message = 'not_found'; END IF;
  IF k.is_cancelled THEN RAISE EXCEPTION USING errcode = '22023', message = 'cancelled'; END IF;
  IF k.start_at <= now() THEN RAISE EXCEPTION USING errcode = '22023', message = 'started'; END IF;
  IF k.partner_user_id = v_uid THEN RAISE EXCEPTION USING errcode = '22023', message = 'own_class'; END IF;
  -- KAN-1082b: the game self-join guards, same messages (P0001 frozen | banned | blocked).
  v_refusal := public.kan1082b_booking_refusal(v_uid, k.partner_user_id);
  IF v_refusal IS NOT NULL THEN RAISE EXCEPTION USING errcode = 'P0001', message = v_refusal; END IF;
  IF k.course_id IS NOT NULL THEN
    SELECT co.booking_mode INTO v_mode FROM public.courses co WHERE co.id = k.course_id;
    IF v_mode = 'course_only' THEN RAISE EXCEPTION USING errcode = '22023', message = 'course_only'; END IF;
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
  IF c.id IS NULL OR NOT c.is_published THEN RAISE EXCEPTION USING errcode = 'P0002', message = 'not_found'; END IF;
  IF c.is_cancelled THEN RAISE EXCEPTION USING errcode = '22023', message = 'cancelled'; END IF;
  IF c.booking_mode = 'drop_in_only' THEN RAISE EXCEPTION USING errcode = '22023', message = 'drop_in_only'; END IF;
  IF c.partner_user_id = v_uid THEN RAISE EXCEPTION USING errcode = '22023', message = 'own_class'; END IF;
  -- KAN-1082b: the game self-join guards, same messages (P0001 frozen | banned | blocked).
  v_refusal := public.kan1082b_booking_refusal(v_uid, c.partner_user_id);
  IF v_refusal IS NOT NULL THEN RAISE EXCEPTION USING errcode = 'P0001', message = v_refusal; END IF;
  FOR s IN SELECT k.id FROM public.classes k
            WHERE k.course_id = p_course_id AND k.start_at > now() AND NOT k.is_cancelled ORDER BY k.start_at LOOP
    r := public.kan1082_book_one(s, p_profile_id, v_uid, 'course');
    IF r->>'status' = 'booked' THEN nb := nb + 1; ELSIF r->>'status' = 'waitlisted' THEN nw := nw + 1; END IF;
    v_out := v_out || jsonb_build_array(r);
  END LOOP;
  IF jsonb_array_length(v_out) = 0 THEN RAISE EXCEPTION USING errcode = '22023', message = 'no_future_sessions'; END IF;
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
  IF k.id IS NULL THEN RAISE EXCEPTION USING errcode = 'P0002', message = 'not_found'; END IF;
  IF EXISTS (SELECT 1 FROM public.class_waitlist w WHERE w.class_id = p_class_id AND w.profile_id = p_profile_id) THEN
    DELETE FROM public.class_waitlist WHERE class_id = p_class_id AND profile_id = p_profile_id;
    RETURN jsonb_build_object('class_id', p_class_id, 'status', 'left_waitlist');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.class_bookings b WHERE b.class_id = p_class_id AND b.profile_id = p_profile_id
                    AND b.status = 'active') THEN
    RAISE EXCEPTION USING errcode = 'P0002', message = 'not_booked';
  END IF;
  IF k.start_at - interval '12 hours' < now() THEN
    RAISE EXCEPTION USING errcode = '22023', message = 'too_late_to_leave';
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
    RAISE EXCEPTION USING errcode = 'P0002', message = 'not_found';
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
    IF n_kept > 0 THEN RAISE EXCEPTION USING errcode = '22023', message = 'too_late_to_leave'; END IF;
    RAISE EXCEPTION USING errcode = 'P0002', message = 'not_booked';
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

-- ---------------------------------------------------------------------------------------------------------------
-- Chat push for class / course conversations (live definition + KAN-1082b lines)
-- ---------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.msg_notify_core(p_uid uuid, p_conversation_id uuid, p_seq bigint, p_access_mode text, p_snippet text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_eval      record;
  v_payload   jsonb;
  v_to        uuid;
  v_kind      text;
  v_game_id   uuid;
  v_meetup_id uuid;
  v_class_id  uuid;
  v_course_id uuid;
  v_group     text;
  v_route     text;
  v_args      jsonb;
  v_snip      text;
  v_preview   text;
BEGIN
  IF p_uid IS NULL OR p_conversation_id IS NULL OR p_seq IS NULL OR p_seq < 1 THEN
    RETURN;
  END IF;
  SELECT * INTO v_eval FROM public.msg_evaluate(p_conversation_id, p_uid, p_access_mode);
  IF v_eval.allowed_action IS DISTINCT FROM 'send' THEN
    RETURN;
  END IF;
  BEGIN
    UPDATE public.msg_conversations SET last_activity_at = now() WHERE id = p_conversation_id;
  EXCEPTION WHEN OTHERS THEN
    RAISE WARNING 'msg_notify stamp failed (sqlstate %)', SQLSTATE;
  END;

  SELECT c.kind, c.game_id, c.meetup_id, c.class_id, c.course_id INTO v_kind, v_game_id, v_meetup_id, v_class_id, v_course_id
    FROM public.msg_conversations c WHERE c.id = p_conversation_id;
  v_game_id := COALESCE(v_eval.game_id, v_game_id);

  IF v_kind = 'game' THEN
    SELECT e.title INTO v_group
      FROM public.kan714_games_read g JOIN public.events e ON e.id = g.event_id WHERE g.id = v_game_id;
  ELSIF v_kind = 'meetup' THEN
    SELECT e.title INTO v_group
      FROM public.kan714_meetups_read mt JOIN public.events e ON e.id = mt.event_id WHERE mt.id = v_meetup_id;
  ELSIF v_kind = 'class' THEN   -- KAN-1082b
    SELECT k.title INTO v_group FROM public.classes k WHERE k.id = v_class_id;
  ELSIF v_kind = 'course' THEN  -- KAN-1082b
    SELECT co.title INTO v_group FROM public.courses co WHERE co.id = v_course_id;
  END IF;
  v_group := NULLIF(btrim(v_group), '');

  v_route := CASE
    WHEN v_kind = 'dm' THEN '/messaging/thread/' || p_conversation_id::text
    WHEN v_kind = 'game' AND v_game_id IS NOT NULL THEN '/messaging/game/' || v_game_id::text
    WHEN v_kind = 'meetup' AND v_meetup_id IS NOT NULL THEN '/meetups/' || v_meetup_id::text || '/chat'
    WHEN v_kind = 'class' AND v_class_id IS NOT NULL THEN '/classes/' || v_class_id::text     -- KAN-1082b
    WHEN v_kind = 'course' AND v_course_id IS NOT NULL THEN '/courses/' || v_course_id::text  -- KAN-1082b
    ELSE '/messaging'
  END;

  v_args := jsonb_strip_nulls(jsonb_build_object(
    'conversation_id', p_conversation_id::text,
    'game_id',         CASE WHEN v_kind = 'game' THEN v_game_id::text END,
    'meetup_id',       CASE WHEN v_kind = 'meetup' THEN v_meetup_id::text END,
    'in_group_en',     CASE WHEN v_kind <> 'dm' AND v_group IS NOT NULL THEN ' in ' || v_group END,
    'in_group_ar',     CASE WHEN v_kind <> 'dm' AND v_group IS NOT NULL THEN ' في ' || v_group END));

  -- the snippet: one line, at most 140 characters, never a blocklisted term
  v_snip := btrim(regexp_replace(regexp_replace(COALESCE(p_snippet, ''), '[[:cntrl:]]', ' ', 'g'), '\s+', ' ', 'g'));
  IF char_length(v_snip) > 140 THEN
    v_snip := left(v_snip, 139) || '…';
  END IF;
  v_snip := NULLIF(v_snip, '');
  IF v_snip IS NOT NULL AND public.content_hits_blocklist(v_snip) > 0 THEN
    v_snip := NULL;
  END IF;

  v_payload := jsonb_build_object('type', 'msg', 'conversation_id', p_conversation_id, 'seq', p_seq);

  FOR v_to IN
    WITH rec AS (
      SELECT r.user_id
        FROM public.game_roster r
       WHERE v_kind = 'game' AND r.game_id = v_game_id
         AND r.status = 'active' AND r.role IN ('host', 'player', 'sub')
      UNION
      SELECT dm.user_id
        FROM public.msg_conversation_members dm
       WHERE v_kind = 'dm' AND dm.conversation_id = p_conversation_id
      UNION
      SELECT e.creator_user_id
        FROM public.kan714_meetups_read mt JOIN public.events e ON e.id = mt.event_id
       WHERE v_kind = 'meetup' AND mt.id = v_meetup_id
      UNION
      SELECT cm.user_id   -- KAN-1082b: a class/course chat's members are its registry (Partner + active bookers)
        FROM public.msg_conversation_members cm
       WHERE v_kind IN ('class', 'course') AND cm.conversation_id = p_conversation_id
      UNION
      SELECT rv.user_id
        FROM public.meetup_rsvps rv
       WHERE v_kind = 'meetup' AND rv.meetup_id = v_meetup_id AND rv.status = 'going'
    )
    SELECT rec.user_id FROM rec
     WHERE rec.user_id IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM public.msg_conversation_members mm
                        WHERE mm.conversation_id = p_conversation_id AND mm.user_id = rec.user_id
                          AND mm.muted_at IS NOT NULL)
       AND NOT EXISTS (SELECT 1 FROM public.user_blocks b
                        WHERE b.blocker_user_id = rec.user_id AND b.blocked_user_id = p_uid)
  LOOP
    BEGIN
      PERFORM realtime.send(v_payload, 'msg', 'user:' || v_to::text, true);
    EXCEPTION WHEN OTHERS THEN
      RAISE WARNING 'msg_notify send failed (sqlstate %)', SQLSTATE;
    END;
    IF v_to <> p_uid THEN
      BEGIN
        -- one notice per conversation per recipient while an unread one from the last 2 minutes exists (unchanged)
        IF NOT EXISTS (
          SELECT 1 FROM public.notifications n
           WHERE n.to_user_id = v_to AND n.kind_key = 'message.received' AND n.is_read = false
             AND n.context->>'entity_id' = p_conversation_id::text
             AND n.created_at > now() - interval '2 minutes'
        ) THEN
          SELECT COALESCE(s.message_preview, 'sender_and_message') INTO v_preview
            FROM public.notification_settings s WHERE s.user_id = v_to;
          v_preview := COALESCE(v_preview, 'sender_and_message');
          PERFORM set_config('dabbler.push_body',
                             CASE WHEN v_preview = 'sender_and_message' THEN COALESCE(v_snip, '') ELSE '' END, true);
          PERFORM public.notify_v2(
            v_to, 'message.received', v_args, 'conversation', p_conversation_id, p_uid,
            'msg:' || p_conversation_id::text || ':' || p_seq::text,
            'message.received:' || p_conversation_id::text || ':' || p_seq::text,
            'conv:' || p_conversation_id::text,
            v_route);
          PERFORM set_config('dabbler.push_body', '', true);
        END IF;
      EXCEPTION WHEN OTHERS THEN
        PERFORM set_config('dabbler.push_body', '', true);
        RAISE WARNING 'msg_notify push failed (sqlstate %)', SQLSTATE;
      END;
    END IF;
  END LOOP;
EXCEPTION WHEN OTHERS THEN
  PERFORM set_config('dabbler.push_body', '', true);
  RAISE WARNING 'msg_notify failed (sqlstate %)', SQLSTATE;
END;
$function$;