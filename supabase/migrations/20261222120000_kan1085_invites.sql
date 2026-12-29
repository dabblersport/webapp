-- KAN-1085 (Alpha 1.1, A3): an organiser adds a player by INVITING them; the player ACCEPTS.
-- Nobody is put on a roster without accepting.
--
-- Adds:
--   rpc_accept_game_invite(p_invite_id uuid)            -> jsonb
--   rpc_accept_meetup_invite(p_invite_id uuid)          -> jsonb
--   rpc_decline_meetup_invite(p_invite_id uuid)         -> text   (parity with rpc_decline_game_invite)
--   rpc_withdraw_meetup_invite(p_invite_id uuid)        -> text   (parity with rpc_withdraw_game_invite)
--   rpc_my_pending_invites()                            -> table  (games + meetups, for the invitee)
--   rpc_game_waitlist(p_game_id uuid)                   -> table  (organiser/admin only)
--   trigger kan1085_meetup_invite_after_status + kinds meetup.invite_accepted/declined/withdrawn
-- Changes:
--   rpc_invite_user        : refuses non-players, roster members, blocked pairs; returns the existing pending
--                            invite instead of inserting a duplicate.
--   rpc_meetup_invite_user : joins events on m.event_id (was e.id = m.id); returns an existing pending invite.
--   meetup_invites.status  : allows 'withdrawn'.

BEGIN;

-- ---------------------------------------------------------------------------------------------------------------
-- meetup_invites may be withdrawn
ALTER TABLE public.meetup_invites DROP CONSTRAINT IF EXISTS meetup_invites_status_check;
ALTER TABLE public.meetup_invites ADD CONSTRAINT meetup_invites_status_check
  CHECK (status = ANY (ARRAY['pending','accepted','declined','expired','withdrawn']));
ALTER TABLE public.meetup_invites ADD COLUMN IF NOT EXISTS responded_at timestamptz;

-- ---------------------------------------------------------------------------------------------------------------
-- notification kinds for the meetup invite outcome (games already have game.invite_*)
INSERT INTO public.notification_kinds (key, label_en, label_ar, default_priority, default_channels, is_active,
  title_template_en, title_template_ar, body_template_en, body_template_ar, breaks_quiet, can_mute, category, channel_key)
VALUES
 ('meetup.invite_accepted', 'Invite accepted', 'تم قبول الدعوة', 'normal', '{inapp,push}', true,
  '{actor} accepted your invite to {title}', '{actor} قبل دعوتك إلى {title}',
  'See who''s coming.', 'اطّلع على قائمة الحضور.', false, true, 'meetups', 'meetups.invites'),
 ('meetup.invite_declined', 'Invite declined', 'تم رفض الدعوة', 'normal', '{inapp,push}', true,
  '{actor} declined your invite to {title}', '{actor} رفض دعوتك إلى {title}',
  'You can invite someone else.', 'يمكنك دعوة شخص آخر.', false, true, 'meetups', 'meetups.invites'),
 ('meetup.invite_withdrawn', 'Invite withdrawn', 'تم سحب الدعوة', 'normal', '{inapp}', true,
  'Your invite to {title} was withdrawn', 'تم سحب دعوتك إلى {title}',
  'The organiser withdrew the invite.', 'قام المنظم بسحب الدعوة.', false, true, 'meetups', 'meetups.invites')
ON CONFLICT (key) DO NOTHING;

-- ---------------------------------------------------------------------------------------------------------------
-- rpc_invite_user: authored from pg_get_functiondef; adds invitee checks and duplicate handling.
CREATE OR REPLACE FUNCTION public.rpc_invite_user(p_game_id uuid, p_to_user_id uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE gid uuid; v_host uuid;
BEGIN
  -- KAN-798: host from events.
  IF NOT EXISTS (
    SELECT 1 FROM public.games g
    JOIN public.events e ON e.id = g.event_id AND e.event_type = 'game'
    WHERE g.id = p_game_id
      AND (e.creator_user_id = auth.uid() OR public.is_admin(auth.uid()))
  ) THEN
    RAISE EXCEPTION USING errcode='P0001', message='not_host';
  END IF;

  -- KAN-1085: the invitee must be able to join as a player, must not already be on the roster, and must not be
  -- blocked either way with the inviter.
  IF NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.user_id = p_to_user_id AND public.actor_is_player(p.id)) THEN
    RAISE EXCEPTION USING errcode='P0001', message='invitee_not_player';
  END IF;
  IF EXISTS (SELECT 1 FROM public.game_roster r WHERE r.game_id = p_game_id AND r.user_id = p_to_user_id AND r.status = 'active') THEN
    RAISE EXCEPTION USING errcode='P0001', message='already_on_roster';
  END IF;
  IF EXISTS (SELECT 1 FROM public.user_blocks b
              WHERE (b.blocker_user_id = auth.uid() AND b.blocked_user_id = p_to_user_id)
                 OR (b.blocker_user_id = p_to_user_id AND b.blocked_user_id = auth.uid())) THEN
    RAISE EXCEPTION USING errcode='P0001', message='blocked';
  END IF;
  SELECT i.id INTO gid FROM public.game_invites i
   WHERE i.game_id = p_game_id AND i.to_user_id = p_to_user_id AND i.status = 'pending' LIMIT 1;
  IF gid IS NOT NULL THEN
    RETURN gid;
  END IF;

  INSERT INTO public.game_invites(game_id, to_user_id, invited_by_profile_id, status)
  VALUES (
    p_game_id,
    p_to_user_id,
    -- KAN-1017: always the caller's profile (was the organiser profile only, so NULL for most hosts).
    COALESCE(
      (SELECT id FROM public.profiles WHERE user_id = auth.uid() AND profile_type = 'organiser' LIMIT 1),
      (SELECT e.creator_profile_id FROM public.games g
         JOIN public.events e ON e.id = g.event_id AND e.event_type = 'game'
        WHERE g.id = p_game_id AND e.creator_user_id = auth.uid()),
      (SELECT id FROM public.profiles WHERE user_id = auth.uid() AND is_active = true ORDER BY created_at LIMIT 1)),
    'pending'
  )
  RETURNING id INTO gid;

  RETURN gid;
END$function$;

-- ---------------------------------------------------------------------------------------------------------------
-- rpc_meetup_invite_user: authored from pg_get_functiondef; fixes the events join, returns an existing invite.
CREATE OR REPLACE FUNCTION public.rpc_meetup_invite_user(p_meetup_id uuid, p_to_user_id uuid, p_expires_at timestamp with time zone DEFAULT NULL::timestamp with time zone)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare idd uuid;
begin
  if not exists (select 1 from public.meetups m join public.events e on e.id = m.event_id and e.event_type = 'meetup'
                  where m.id=p_meetup_id and (e.creator_user_id=auth.uid() or public.is_admin(auth.uid()))) then
    raise exception using errcode='P0001', message='not_host';
  end if;

  -- KAN-1085
  if exists (select 1 from public.meetup_rsvps r where r.meetup_id = p_meetup_id and r.user_id = p_to_user_id and r.status = 'going') then
    raise exception using errcode='P0001', message='already_on_roster';
  end if;
  if exists (select 1 from public.user_blocks b
              where (b.blocker_user_id = auth.uid() and b.blocked_user_id = p_to_user_id)
                 or (b.blocker_user_id = p_to_user_id and b.blocked_user_id = auth.uid())) then
    raise exception using errcode='P0001', message='blocked';
  end if;
  select i.id into idd from public.meetup_invites i
   where i.meetup_id = p_meetup_id and i.to_user_id = p_to_user_id and i.status = 'pending'
     and (i.expires_at is null or i.expires_at > now()) limit 1;
  if idd is not null then
    return idd;
  end if;

  insert into public.meetup_invites(meetup_id, to_user_id, created_by, expires_at)
  values (p_meetup_id, p_to_user_id, auth.uid(), p_expires_at)
  returning id into idd;

  perform public.emit_event('meetup.invite_sent','meetup', p_meetup_id, auth.uid(), jsonb_build_object('invite_id', idd, 'to_user_id', p_to_user_id));
  return idd;
end;
$function$;

-- ---------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.rpc_accept_game_invite(p_invite_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_uid  uuid := auth.uid();
  i      record;
  c      record;
  v_pid  uuid;
  v_pos  integer;
  v_slots integer;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'auth_required';
  END IF;
  SELECT * INTO i FROM public.game_invites WHERE id = p_invite_id FOR UPDATE;
  IF NOT FOUND OR i.to_user_id <> v_uid THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'invite_not_found';
  END IF;

  -- idempotent: an accepted invite answers with where the caller is now
  IF i.status = 'accepted' THEN
    IF EXISTS (SELECT 1 FROM public.game_roster r WHERE r.game_id = i.game_id AND r.user_id = v_uid AND r.status = 'active') THEN
      RETURN jsonb_build_object('status', 'already_on_roster', 'game_id', i.game_id, 'waitlist_position', NULL);
    END IF;
    SELECT w.position INTO v_pos FROM public.game_waitlist w WHERE w.game_id = i.game_id AND w.user_id = v_uid;
    IF FOUND THEN
      RETURN jsonb_build_object('status', 'already_waitlisted', 'game_id', i.game_id, 'waitlist_position', v_pos);
    END IF;
    RAISE EXCEPTION USING errcode = 'P0001', message = 'invite_accepted_left';
  END IF;
  IF i.status <> 'pending' THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'invite_' || i.status;   -- invite_declined|invite_withdrawn|invite_expired
  END IF;

  SELECT * INTO c FROM public.kan982_game_ctx(i.game_id);
  IF NOT FOUND THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'game_not_found';
  END IF;
  IF c.is_cancelled THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'game_cancelled';
  END IF;
  IF c.start_at <= now() THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'game_started';
  END IF;
  IF public.is_frozen(v_uid) THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'frozen';
  END IF;
  IF EXISTS (SELECT 1 FROM public.user_blocks b
              WHERE (b.blocker_user_id = v_uid AND b.blocked_user_id = c.host_user_id)
                 OR (b.blocker_user_id = c.host_user_id AND b.blocked_user_id = v_uid)) THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'blocked';
  END IF;

  -- the same player capability rpc_join_game uses (choose_actor('player') + actor_is_player)
  BEGIN
    v_pid := public.choose_actor('player');
  EXCEPTION WHEN OTHERS THEN
    v_pid := NULL;
  END;
  IF v_pid IS NULL OR NOT public.actor_is_player(v_pid) THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'not_a_player';
  END IF;

  -- serialise with rpc_join_game / kan982_promote_waitlist, then re-check the cancel
  PERFORM 1 FROM public.games WHERE id = i.game_id FOR UPDATE;
  IF EXISTS (SELECT 1 FROM public.games g JOIN public.events e ON e.id = g.event_id AND e.event_type = 'game'
              WHERE g.id = i.game_id AND e.is_cancelled) THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'game_cancelled';
  END IF;

  UPDATE public.game_invites SET status = 'accepted', responded_at = now() WHERE id = p_invite_id;
  -- the organiser chose them: a pending join request is settled by the invite
  UPDATE public.game_join_requests SET status = 'approved'
   WHERE game_id = i.game_id AND status = 'pending' AND (from_user_id = v_uid OR from_profile_id = v_pid);

  IF EXISTS (SELECT 1 FROM public.game_roster r WHERE r.game_id = i.game_id AND r.status = 'active'
              AND (r.user_id = v_uid OR r.profile_id = v_pid)) THEN
    RETURN jsonb_build_object('status', 'already_on_roster', 'game_id', i.game_id, 'waitlist_position', NULL);
  END IF;
  SELECT w.position INTO v_pos FROM public.game_waitlist w WHERE w.game_id = i.game_id AND w.profile_id = v_pid;
  IF FOUND THEN
    RETURN jsonb_build_object('status', 'already_waitlisted', 'game_id', i.game_id, 'waitlist_position', v_pos);
  END IF;

  v_slots := public.game_slots_left(i.game_id);
  IF v_slots > 0 THEN
    INSERT INTO public.game_roster(game_id, profile_id, role, status)
    VALUES (i.game_id, v_pid, 'player', 'active')
    ON CONFLICT (game_id, profile_id) DO UPDATE SET status = 'active', left_at = NULL;
    RETURN jsonb_build_object('status', 'joined', 'game_id', i.game_id, 'waitlist_position', NULL);
  END IF;

  INSERT INTO public.game_waitlist(game_id, profile_id, user_id, position)
  SELECT i.game_id, v_pid, v_uid,
         COALESCE((SELECT max(position) + 1 FROM public.game_waitlist WHERE game_id = i.game_id), 1)
  ON CONFLICT DO NOTHING;
  SELECT w.position INTO v_pos FROM public.game_waitlist w WHERE w.game_id = i.game_id AND w.profile_id = v_pid;
  RETURN jsonb_build_object('status', 'waitlisted', 'game_id', i.game_id, 'waitlist_position', v_pos);
END;
$function$;

-- ---------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.rpc_accept_meetup_invite(p_invite_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_uid  uuid := auth.uid();
  i      record;
  e      record;
  v_pid  uuid;
  v_cur  text;
  v_slots integer;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'auth_required';
  END IF;
  SELECT * INTO i FROM public.meetup_invites WHERE id = p_invite_id FOR UPDATE;
  IF NOT FOUND OR i.to_user_id <> v_uid THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'invite_not_found';
  END IF;

  SELECT r.status INTO v_cur FROM public.meetup_rsvps r WHERE r.meetup_id = i.meetup_id AND r.user_id = v_uid;
  IF i.status = 'accepted' THEN
    IF v_cur = 'going' THEN
      RETURN jsonb_build_object('status', 'already_on_roster', 'meetup_id', i.meetup_id);
    ELSIF v_cur = 'interested' THEN
      RETURN jsonb_build_object('status', 'already_waitlisted', 'meetup_id', i.meetup_id);
    END IF;
    RAISE EXCEPTION USING errcode = 'P0001', message = 'invite_accepted_left';
  END IF;
  IF i.status <> 'pending' THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'invite_' || i.status;
  END IF;
  IF i.expires_at IS NOT NULL AND i.expires_at <= now() THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'invite_expired';
  END IF;

  SELECT ev.creator_user_id, ev.is_cancelled, ev.start_at, m.event_id INTO e
    FROM public.meetups m JOIN public.events ev ON ev.id = m.event_id AND ev.event_type = 'meetup'
   WHERE m.id = i.meetup_id FOR UPDATE OF m;
  IF NOT FOUND THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'meetup_not_found';
  END IF;
  IF e.is_cancelled THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'meetup_cancelled';
  END IF;
  IF e.start_at <= now() THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'meetup_started';
  END IF;
  IF public.is_frozen(v_uid) THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'frozen';
  END IF;
  IF EXISTS (SELECT 1 FROM public.user_blocks b
              WHERE (b.blocker_user_id = v_uid AND b.blocked_user_id = e.creator_user_id)
                 OR (b.blocker_user_id = e.creator_user_id AND b.blocked_user_id = v_uid)) THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'blocked';
  END IF;

  -- same profile choice as rpc_meetup_rsvp (any active profile; meetups enforce no player capability)
  SELECT p.id INTO v_pid FROM public.profiles p WHERE p.user_id = v_uid AND p.is_active = true
   ORDER BY p.created_at ASC LIMIT 1;
  IF v_pid IS NULL THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'no_active_profile';
  END IF;

  UPDATE public.meetup_invites SET status = 'accepted', responded_at = now() WHERE id = p_invite_id;

  IF v_cur = 'going' THEN
    RETURN jsonb_build_object('status', 'already_on_roster', 'meetup_id', i.meetup_id);
  END IF;

  v_slots := public.meetup_slots_left(i.meetup_id);
  IF v_slots = 0 THEN
    IF v_cur = 'interested' THEN
      RETURN jsonb_build_object('status', 'already_waitlisted', 'meetup_id', i.meetup_id);
    END IF;
    PERFORM set_config('dabbler.rsvp_full_downgrade', i.meetup_id::text, true);
    INSERT INTO public.meetup_rsvps(meetup_id, user_id, profile_id, status)
    VALUES (i.meetup_id, v_uid, v_pid, 'interested')
    ON CONFLICT (meetup_id, user_id) DO UPDATE SET status = 'interested', profile_id = excluded.profile_id, updated_at = now();
    PERFORM set_config('dabbler.rsvp_full_downgrade', '', true);
    PERFORM public.emit_event('meetup.waitlisted', 'meetup', i.meetup_id, v_uid, jsonb_build_object('reason', 'full'));
    RETURN jsonb_build_object('status', 'waitlisted', 'meetup_id', i.meetup_id);
  END IF;

  INSERT INTO public.meetup_rsvps(meetup_id, user_id, profile_id, status)
  VALUES (i.meetup_id, v_uid, v_pid, 'going')
  ON CONFLICT (meetup_id, user_id) DO UPDATE SET status = 'going', profile_id = excluded.profile_id, updated_at = now();
  PERFORM public.emit_event('meetup.rsvp_going', 'meetup', i.meetup_id, v_uid, jsonb_build_object('profile_id', v_pid));
  RETURN jsonb_build_object('status', 'joined', 'meetup_id', i.meetup_id);
END;
$function$;

-- ---------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.rpc_decline_meetup_invite(p_invite_id uuid)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE i record;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'auth_required';
  END IF;
  SELECT * INTO i FROM public.meetup_invites WHERE id = p_invite_id FOR UPDATE;
  IF NOT FOUND OR i.to_user_id <> auth.uid() THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'invite_not_found';
  END IF;
  IF i.status <> 'pending' THEN
    RETURN 'already_' || i.status;
  END IF;
  UPDATE public.meetup_invites SET status = 'declined', responded_at = now() WHERE id = p_invite_id;
  RETURN 'declined';
END;
$function$;

CREATE OR REPLACE FUNCTION public.rpc_withdraw_meetup_invite(p_invite_id uuid)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE i record; v_host uuid;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'auth_required';
  END IF;
  SELECT * INTO i FROM public.meetup_invites WHERE id = p_invite_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'invite_not_found';
  END IF;
  SELECT ev.creator_user_id INTO v_host FROM public.meetups m
    JOIN public.events ev ON ev.id = m.event_id AND ev.event_type = 'meetup' WHERE m.id = i.meetup_id;
  IF auth.uid() IS DISTINCT FROM v_host AND auth.uid() IS DISTINCT FROM i.created_by
     AND NOT public.is_admin(auth.uid()) THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'not_host';
  END IF;
  IF i.status <> 'pending' THEN
    RETURN 'already_' || i.status;
  END IF;
  UPDATE public.meetup_invites SET status = 'withdrawn', responded_at = now() WHERE id = p_invite_id;
  RETURN 'withdrawn';
END;
$function$;

-- ---------------------------------------------------------------------------------------------------------------
-- organiser is told the outcome of a meetup invite (games: kan982_game_invite_after_status already does this)
CREATE OR REPLACE FUNCTION public.kan1085_meetup_invite_after_status()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_title text; v_to uuid; v_actor uuid; v_kind text;
BEGIN
  SELECT ev.title INTO v_title FROM public.meetups m
    JOIN public.events ev ON ev.id = m.event_id AND ev.event_type = 'meetup' WHERE m.id = NEW.meetup_id;
  CASE NEW.status
    WHEN 'accepted'  THEN v_kind := 'meetup.invite_accepted';  v_to := NEW.created_by; v_actor := NEW.to_user_id;
    WHEN 'declined'  THEN v_kind := 'meetup.invite_declined';  v_to := NEW.created_by; v_actor := NEW.to_user_id;
    WHEN 'withdrawn' THEN v_kind := 'meetup.invite_withdrawn'; v_to := NEW.to_user_id; v_actor := COALESCE(auth.uid(), NEW.created_by);
    ELSE RETURN NULL;
  END CASE;
  IF v_to IS NULL OR v_to = v_actor THEN RETURN NULL; END IF;
  PERFORM public.kan982_notify(v_to, v_kind, jsonb_build_object('title', v_title), 'meetup', NEW.meetup_id, v_actor,
    v_kind || ':' || NEW.id);
  RETURN NULL;
END;
$function$;

DROP TRIGGER IF EXISTS trg_kan1085_meetup_invite_after_status ON public.meetup_invites;
CREATE TRIGGER trg_kan1085_meetup_invite_after_status
  AFTER UPDATE OF status ON public.meetup_invites
  FOR EACH ROW WHEN (OLD.status = 'pending' AND NEW.status IS DISTINCT FROM 'pending')
  EXECUTE FUNCTION public.kan1085_meetup_invite_after_status();

-- ---------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.rpc_my_pending_invites()
 RETURNS TABLE(kind text, invite_id uuid, entity_id uuid, title text, start_at timestamptz,
               organiser_user_id uuid, organiser_name text, organiser_avatar_url text,
               invited_at timestamptz, expires_at timestamptz)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  WITH me AS (SELECT auth.uid() AS uid)
  SELECT 'game'::text, i.id, i.game_id, e.title, e.start_at, e.creator_user_id,
         op.display_name, op.avatar_url, i.created_at, NULL::timestamptz
    FROM public.game_invites i
    JOIN me ON i.to_user_id = me.uid
    JOIN public.games g ON g.id = i.game_id
    JOIN public.events e ON e.id = g.event_id AND e.event_type = 'game'
    LEFT JOIN LATERAL (SELECT p.display_name, p.avatar_url FROM public.profiles p
                        WHERE p.user_id = e.creator_user_id AND p.is_active = true
                        ORDER BY p.created_at LIMIT 1) op ON true
   WHERE i.status = 'pending' AND NOT e.is_cancelled AND e.start_at > now()
  UNION ALL
  SELECT 'meetup'::text, i.id, i.meetup_id, e.title, e.start_at, e.creator_user_id,
         op.display_name, op.avatar_url, i.created_at, i.expires_at
    FROM public.meetup_invites i
    JOIN me ON i.to_user_id = me.uid
    JOIN public.meetups m ON m.id = i.meetup_id
    JOIN public.events e ON e.id = m.event_id AND e.event_type = 'meetup'
    LEFT JOIN LATERAL (SELECT p.display_name, p.avatar_url FROM public.profiles p
                        WHERE p.user_id = e.creator_user_id AND p.is_active = true
                        ORDER BY p.created_at LIMIT 1) op ON true
   WHERE i.status = 'pending' AND NOT e.is_cancelled AND e.start_at > now()
     AND (i.expires_at IS NULL OR i.expires_at > now())
   ORDER BY 5;
$function$;

-- ---------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.rpc_game_waitlist(p_game_id uuid)
 RETURNS TABLE(profile_id uuid, user_id uuid, display_name text, avatar_url text, "position" integer, joined_at timestamptz)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v_host uuid;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'auth_required';
  END IF;
  SELECT c.host_user_id INTO v_host FROM public.kan982_game_ctx(p_game_id) c;
  IF NOT FOUND THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'game_not_found';
  END IF;
  IF auth.uid() IS DISTINCT FROM v_host AND NOT public.is_admin(auth.uid()) THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'not_host';
  END IF;
  RETURN QUERY
    SELECT w.profile_id, w.user_id, p.display_name, p.avatar_url, w.position, w.joined_at
      FROM public.game_waitlist w
      LEFT JOIN public.profiles p ON p.id = w.profile_id
     WHERE w.game_id = p_game_id
     ORDER BY w.position, w.joined_at;
END;
$function$;

-- ---------------------------------------------------------------------------------------------------------------
-- grants: callable by signed-in users only
DO $$
DECLARE f text;
BEGIN
  FOREACH f IN ARRAY ARRAY[
    'public.rpc_accept_game_invite(uuid)', 'public.rpc_accept_meetup_invite(uuid)',
    'public.rpc_decline_meetup_invite(uuid)', 'public.rpc_withdraw_meetup_invite(uuid)',
    'public.rpc_my_pending_invites()', 'public.rpc_game_waitlist(uuid)'] LOOP
    EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC, anon', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END LOOP;
  EXECUTE 'REVOKE ALL ON FUNCTION public.kan1085_meetup_invite_after_status() FROM PUBLIC, anon, authenticated';
END $$;

COMMIT;
