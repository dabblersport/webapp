-- KAN-1065: Squads backend gaps (launch 2026-12-16).
-- 1. rpc_squad_invite / rpc_squad_add_member used the stale profiles.profile_type='player' check
--    (no profile has it). Replaced with public.actor_is_player(), as rpc_squad_create does.
--    Error key is now 'profile_not_player' (was 'only_player_profiles_can_join').
-- 2. SELECT policies on squad_members, squad_invites, squad_join_requests (RLS was on with none).
--    Writes stay RPC-only. Helpers are SECURITY DEFINER so policies never recurse on squad_members.
-- 3. Leave via rpc_squad_remove_member (caller == target), founder guard,
--    rpc_squad_accept_join_request and rpc_squad_decline_join_request.
-- Functions authored from pg_get_functiondef on the live catalogue (2026-12-01).
-- Rollback: 20261201140000_kan1065_squads_backend_gaps.rollback.sql

BEGIN;

-- join request vocabulary: brief uses accepted/declined; keep the old values valid too.
ALTER TABLE public.squad_join_requests DROP CONSTRAINT IF EXISTS squad_join_requests_status_check;
ALTER TABLE public.squad_join_requests ADD CONSTRAINT squad_join_requests_status_check
  CHECK (status = ANY (ARRAY['pending','approved','rejected','cancelled','accepted','declined']));

-- ---------- helpers (definer, stable) ----------
CREATE OR REPLACE FUNCTION public._squad_is_member(p_squad uuid, p_user uuid)
 RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'public'
AS $function$
  SELECT EXISTS (SELECT 1 FROM public.squad_members m
                 WHERE m.squad_id = p_squad AND m.user_id = p_user AND m.status = 'active')
$function$;

CREATE OR REPLACE FUNCTION public._squad_is_manager(p_squad uuid, p_user uuid)
 RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'public'
AS $function$
  SELECT EXISTS (SELECT 1 FROM public.squads s WHERE s.id = p_squad AND s.owner_user_id = p_user)
      OR EXISTS (SELECT 1 FROM public.squad_members m
                 WHERE m.squad_id = p_squad AND m.user_id = p_user
                   AND m.role = 'captain' AND m.status = 'active')
$function$;

CREATE OR REPLACE FUNCTION public._squad_is_listed(p_squad uuid)
 RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'public'
AS $function$
  SELECT EXISTS (SELECT 1 FROM public.squads s
                 WHERE s.id = p_squad AND s.is_active AND s.listing_visibility = 'public')
$function$;

REVOKE ALL ON FUNCTION public._squad_is_member(uuid, uuid) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public._squad_is_manager(uuid, uuid) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public._squad_is_listed(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public._squad_is_member(uuid, uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public._squad_is_manager(uuid, uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public._squad_is_listed(uuid) TO authenticated, service_role;

-- ---------- policies ----------
DROP POLICY IF EXISTS squad_members_select ON public.squad_members;
CREATE POLICY squad_members_select ON public.squad_members FOR SELECT TO authenticated
  USING (public._squad_is_member(squad_id, (SELECT auth.uid()))
      OR public._squad_is_manager(squad_id, (SELECT auth.uid()))
      OR public._squad_is_listed(squad_id));

DROP POLICY IF EXISTS squad_invites_select ON public.squad_invites;
CREATE POLICY squad_invites_select ON public.squad_invites FOR SELECT TO authenticated
  USING (to_user_id = (SELECT auth.uid())
      OR public._squad_is_manager(squad_id, (SELECT auth.uid())));

DROP POLICY IF EXISTS squad_join_requests_select ON public.squad_join_requests;
CREATE POLICY squad_join_requests_select ON public.squad_join_requests FOR SELECT TO authenticated
  USING (user_id = (SELECT auth.uid())
      OR public._squad_is_manager(squad_id, (SELECT auth.uid())));

-- writes are RPC-only: drop the stray direct INSERT grant on squad_invites
REVOKE INSERT ON public.squad_invites FROM authenticated;

-- ---------- gap 1: stale profile_type check ----------
CREATE OR REPLACE FUNCTION public.rpc_squad_add_member(p_squad_id uuid, p_profile_id uuid, p_as_captain boolean DEFAULT false)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  caller uuid := auth.uid();
  prof record;
  role_text text := case when p_as_captain then 'captain' else 'member' end;
begin
  if caller is null then raise exception using errcode='P0001', message='auth_required'; end if;
  if not public.is_squad_owner_or_captain(p_squad_id, caller) and not public.is_admin(caller) then
    raise exception using errcode='P0001', message='not_authorized';
  end if;

  select id, user_id into prof from public.profiles where id = p_profile_id;
  if prof.id is null then raise exception using errcode='P0001', message='profile_not_found'; end if;
  -- KAN-1065: live player check (profile_type='player' matched no profile)
  if not public.actor_is_player(p_profile_id) then
    raise exception using errcode='P0001', message='profile_not_player';
  end if;

  insert into public.squad_members(squad_id, profile_id, user_id, role, status)
  values (p_squad_id, p_profile_id, prof.user_id, role_text, 'active')
  on conflict (squad_id, profile_id) do update
    set status='active', left_at=null, role = excluded.role;

  perform public.emit_event('squad.member_added','squad', p_squad_id, caller, jsonb_build_object('profile_id', p_profile_id, 'role', role_text));

  return 'ok';
end;
$function$;

CREATE OR REPLACE FUNCTION public.rpc_squad_invite(p_squad_id uuid, p_to_profile_id uuid, p_expires_at timestamp with time zone DEFAULT NULL::timestamp with time zone)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  caller_profile uuid;
  caller_user uuid := auth.uid();
  rid uuid;
  tu record;
begin
  if caller_user is null then raise exception using errcode='P0001', message='auth_required'; end if;
  if not public.is_squad_owner_or_captain(p_squad_id, caller_user) and not public.is_admin(caller_user) then
    raise exception using errcode='P0001', message='not_authorized';
  end if;

  select id, user_id into tu from public.profiles where id = p_to_profile_id;
  if tu.id is null then raise exception using errcode='P0001', message='profile_not_found'; end if;
  -- KAN-1065: live player check (profile_type='player' matched no profile)
  if not public.actor_is_player(p_to_profile_id) then raise exception using errcode='P0001', message='profile_not_player'; end if;

  -- find a caller profile (any player or organiser linked to caller; prefer organiser/owner or first captain)
  select p.id into caller_profile
  from public.profiles p
  where p.user_id = caller_user
  order by case when p.id in (select owner_profile_id from public.squads where id=p_squad_id) then 0 else 1 end, p.created_at
  limit 1;

  insert into public.squad_invites(squad_id, to_profile_id, to_user_id, created_by_profile_id, expires_at)
  values (p_squad_id, p_to_profile_id, tu.user_id, caller_profile, p_expires_at)
  returning id into rid;

  perform public.emit_event('squad.invite_sent','squad', p_squad_id, caller_user, jsonb_build_object('invite_id', rid, 'to_profile_id', p_to_profile_id));

  return rid;
end;
$function$;

-- ---------- gap 3: leave ----------
CREATE OR REPLACE FUNCTION public.rpc_squad_remove_member(p_squad_id uuid, p_profile_id uuid)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  caller uuid := auth.uid();
  target_user uuid;
  sq record;
  heir record;
  is_self boolean;
begin
  if caller is null then raise exception using errcode='P0001', message='auth_required'; end if;

  select user_id into target_user from public.squad_members
  where squad_id = p_squad_id and profile_id = p_profile_id and status='active';
  if not found then raise exception using errcode='P0001', message='not_member'; end if;

  is_self := (target_user = caller);  -- KAN-1065: a member may leave
  if not is_self and not public.is_squad_owner_or_captain(p_squad_id, caller) and not public.is_admin(caller) then
    raise exception using errcode='P0001', message='not_authorized';
  end if;

  select id, owner_user_id, owner_profile_id into sq from public.squads where id = p_squad_id for update;

  if sq.owner_profile_id = p_profile_id or (sq.owner_user_id = target_user and is_self) then
    if not is_self and not public.is_admin(caller) then
      raise exception using errcode='P0001', message='cannot_remove_founder';
    end if;
    -- founder leaving: hand the squad to the longest-serving other active captain, else refuse
    select m.user_id, m.profile_id into heir from public.squad_members m
    where m.squad_id = p_squad_id and m.role='captain' and m.status='active' and m.user_id <> target_user
    order by m.joined_at limit 1;
    if heir.user_id is null then
      raise exception using errcode='P0001', message='founder_cannot_leave';
    end if;
    update public.squads set owner_user_id = heir.user_id, owner_profile_id = heir.profile_id where id = p_squad_id;
  end if;

  update public.squad_members
  set status='left', left_at=now()
  where squad_id = p_squad_id and profile_id = p_profile_id and status='active';

  perform public.emit_event(case when is_self then 'squad.member_left' else 'squad.member_removed' end,
    'squad', p_squad_id, caller, jsonb_build_object('profile_id', p_profile_id));

  return case when is_self then 'left' else 'ok' end;
end;
$function$;

-- ---------- gap 3: join request accept / decline ----------
CREATE OR REPLACE FUNCTION public.rpc_squad_accept_join_request(p_request_id uuid, p_actor_profile_id uuid)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE v_uid uuid := auth.uid(); r record; maxm int; members int;
BEGIN
  IF v_uid IS NULL THEN RAISE EXCEPTION USING errcode='P0001', message='auth_required'; END IF;
  IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = p_actor_profile_id AND user_id = v_uid) THEN
    RAISE EXCEPTION USING errcode='42501', message='profile_not_owned';
  END IF;
  IF public.is_frozen(v_uid) OR public.is_benched(v_uid) THEN
    RAISE EXCEPTION USING errcode='P0001', message='benched_or_frozen';
  END IF;

  SELECT * INTO r FROM public.squad_join_requests WHERE id = p_request_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION USING errcode='P0001', message='request_not_found'; END IF;
  IF NOT public._squad_is_manager(r.squad_id, v_uid) AND NOT public.is_admin(v_uid) THEN
    RAISE EXCEPTION USING errcode='P0001', message='not_authorized';
  END IF;
  IF r.status <> 'pending' THEN RAISE EXCEPTION USING errcode='P0001', message='request_not_pending'; END IF;
  IF NOT public.actor_is_player(r.profile_id) THEN
    RAISE EXCEPTION USING errcode='P0001', message='profile_not_player';
  END IF;
  IF public.is_frozen(r.user_id) OR public.is_benched(r.user_id) THEN
    RAISE EXCEPTION USING errcode='P0001', message='requester_benched_or_frozen';
  END IF;

  SELECT max_members INTO maxm FROM public.squads WHERE id = r.squad_id AND is_active;
  IF NOT FOUND THEN RAISE EXCEPTION USING errcode='P0001', message='squad_not_found'; END IF;
  IF maxm IS NOT NULL THEN
    SELECT COUNT(*) INTO members FROM public.squad_members WHERE squad_id = r.squad_id AND status='active';
    IF members >= maxm THEN RAISE EXCEPTION USING errcode='P0001', message='squad_full'; END IF;
  END IF;

  INSERT INTO public.squad_members(squad_id,user_id,profile_id,role,status)
  VALUES (r.squad_id, r.user_id, r.profile_id, 'member','active')
  ON CONFLICT (squad_id, profile_id) DO UPDATE
    SET status='active', user_id=EXCLUDED.user_id, left_at=NULL;

  UPDATE public.squad_join_requests SET status='accepted', decided_at=now() WHERE id = p_request_id;

  PERFORM public.emit_event('squad.member_joined','squad', r.squad_id, v_uid,
    jsonb_build_object('via','request','profile_id', r.profile_id));
  RETURN 'accepted';
END;
$function$;

CREATE OR REPLACE FUNCTION public.rpc_squad_decline_join_request(p_request_id uuid, p_actor_profile_id uuid)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE v_uid uuid := auth.uid(); r record;
BEGIN
  IF v_uid IS NULL THEN RAISE EXCEPTION USING errcode='P0001', message='auth_required'; END IF;
  IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = p_actor_profile_id AND user_id = v_uid) THEN
    RAISE EXCEPTION USING errcode='42501', message='profile_not_owned';
  END IF;
  IF public.is_frozen(v_uid) OR public.is_benched(v_uid) THEN
    RAISE EXCEPTION USING errcode='P0001', message='benched_or_frozen';
  END IF;

  SELECT * INTO r FROM public.squad_join_requests WHERE id = p_request_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION USING errcode='P0001', message='request_not_found'; END IF;
  IF NOT public._squad_is_manager(r.squad_id, v_uid) AND NOT public.is_admin(v_uid) THEN
    RAISE EXCEPTION USING errcode='P0001', message='not_authorized';
  END IF;
  IF r.status <> 'pending' THEN RAISE EXCEPTION USING errcode='P0001', message='request_not_pending'; END IF;

  UPDATE public.squad_join_requests SET status='declined', decided_at=now() WHERE id = p_request_id;

  PERFORM public.emit_event('squad.join_declined','squad', r.squad_id, v_uid,
    jsonb_build_object('request_id', p_request_id, 'profile_id', r.profile_id));
  RETURN 'declined';
END;
$function$;

REVOKE ALL ON FUNCTION public.rpc_squad_accept_join_request(uuid, uuid) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.rpc_squad_decline_join_request(uuid, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.rpc_squad_accept_join_request(uuid, uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.rpc_squad_decline_join_request(uuid, uuid) TO authenticated, service_role;

COMMIT;
