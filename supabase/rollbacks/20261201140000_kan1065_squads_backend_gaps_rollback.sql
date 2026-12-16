-- Rollback for 20261201140000_kan1065_squads_backend_gaps.sql
-- Function bodies captured with pg_get_functiondef on 2026-12-01 before the migration.
BEGIN;
DROP FUNCTION IF EXISTS public.rpc_squad_accept_join_request(uuid, uuid);
DROP FUNCTION IF EXISTS public.rpc_squad_decline_join_request(uuid, uuid);
DROP POLICY IF EXISTS squad_members_select ON public.squad_members;
DROP POLICY IF EXISTS squad_invites_select ON public.squad_invites;
DROP POLICY IF EXISTS squad_join_requests_select ON public.squad_join_requests;
DROP FUNCTION IF EXISTS public._squad_is_member(uuid, uuid);
DROP FUNCTION IF EXISTS public._squad_is_manager(uuid, uuid);
DROP FUNCTION IF EXISTS public._squad_is_listed(uuid);
GRANT INSERT ON public.squad_invites TO authenticated;
UPDATE public.squad_join_requests SET status = CASE status WHEN 'accepted' THEN 'approved' ELSE 'rejected' END
  WHERE status IN ('accepted','declined');
ALTER TABLE public.squad_join_requests DROP CONSTRAINT IF EXISTS squad_join_requests_status_check;
ALTER TABLE public.squad_join_requests ADD CONSTRAINT squad_join_requests_status_check
  CHECK (status = ANY (ARRAY['pending','approved','rejected','cancelled']));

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

  select id, user_id, profile_type into prof from public.profiles where id = p_profile_id;
  if prof.id is null then raise exception using errcode='P0001', message='profile_not_found'; end if;
  if prof.profile_type <> 'player' then
    raise exception using errcode='P0001', message='only_player_profiles_can_join';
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

  select id, user_id, profile_type into tu from public.profiles where id = p_to_profile_id;
  if tu.id is null then raise exception using errcode='P0001', message='profile_not_found'; end if;
  if tu.profile_type <> 'player' then raise exception using errcode='P0001', message='only_player_profiles_can_join'; end if;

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

CREATE OR REPLACE FUNCTION public.rpc_squad_remove_member(p_squad_id uuid, p_profile_id uuid)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  caller uuid := auth.uid();
begin
  if caller is null then raise exception using errcode='P0001', message='auth_required'; end if;
  if not public.is_squad_owner_or_captain(p_squad_id, caller) and not public.is_admin(caller) then
    raise exception using errcode='P0001', message='not_authorized';
  end if;

  update public.squad_members
  set status='left', left_at=now()
  where squad_id = p_squad_id and profile_id = p_profile_id and status='active';

  if not found then
    raise exception using errcode='P0001', message='not_member';
  end if;

  perform public.emit_event('squad.member_removed','squad', p_squad_id, caller, jsonb_build_object('profile_id', p_profile_id));

  return 'ok';
end;
$function$;

DELETE FROM supabase_migrations.schema_migrations WHERE version = '20261201140000';
COMMIT;
