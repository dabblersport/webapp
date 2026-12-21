-- Rollback for 20261222120000_kan1085_invites.sql (KAN-1085).
-- Restores rpc_invite_user and rpc_meetup_invite_user verbatim from pg_get_functiondef before the migration,
-- drops the new functions, trigger and kinds. meetup_invites rows in 'withdrawn' are set to 'expired' first so
-- the old CHECK can be restored. The responded_at column is kept (additive, harmless).
BEGIN;
DROP TRIGGER IF EXISTS trg_kan1085_meetup_invite_after_status ON public.meetup_invites;
DROP FUNCTION IF EXISTS public.kan1085_meetup_invite_after_status();
DROP FUNCTION IF EXISTS public.rpc_accept_game_invite(uuid);
DROP FUNCTION IF EXISTS public.rpc_accept_meetup_invite(uuid);
DROP FUNCTION IF EXISTS public.rpc_decline_meetup_invite(uuid);
DROP FUNCTION IF EXISTS public.rpc_withdraw_meetup_invite(uuid);
DROP FUNCTION IF EXISTS public.rpc_my_pending_invites();
DROP FUNCTION IF EXISTS public.rpc_game_waitlist(uuid);
DELETE FROM public.notification_kinds WHERE key IN ('meetup.invite_accepted','meetup.invite_declined','meetup.invite_withdrawn')
  AND NOT EXISTS (SELECT 1 FROM public.notifications n WHERE n.kind_key = notification_kinds.key);
UPDATE public.meetup_invites SET status = 'expired' WHERE status = 'withdrawn';
ALTER TABLE public.meetup_invites DROP CONSTRAINT IF EXISTS meetup_invites_status_check;
ALTER TABLE public.meetup_invites ADD CONSTRAINT meetup_invites_status_check
  CHECK (status = ANY (ARRAY['pending','accepted','declined','expired']));

CREATE OR REPLACE FUNCTION public.rpc_invite_user(p_game_id uuid, p_to_user_id uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE gid uuid;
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
END$function$
;

CREATE OR REPLACE FUNCTION public.rpc_meetup_invite_user(p_meetup_id uuid, p_to_user_id uuid, p_expires_at timestamp with time zone DEFAULT NULL::timestamp with time zone)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare idd uuid;
begin
  if not exists (select 1 from public.meetups m join public.events e on e.id = m.id and e.event_type = 'meetup'
                  where m.id=p_meetup_id and (e.creator_user_id=auth.uid() or public.is_admin(auth.uid()))) then
    raise exception using errcode='P0001', message='not_host';
  end if;

  insert into public.meetup_invites(meetup_id, to_user_id, created_by, expires_at)
  values (p_meetup_id, p_to_user_id, auth.uid(), p_expires_at)
  returning id into idd;

  perform public.emit_event('meetup.invite_sent','meetup', p_meetup_id, auth.uid(), jsonb_build_object('invite_id', idd, 'to_user_id', p_to_user_id));
  return idd;
end;
$function$
;

COMMIT;
