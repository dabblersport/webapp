-- Rollback for 20261215120000_kan1075_regression.sql
DROP FUNCTION IF EXISTS public.rpc_squad_delete(uuid, uuid);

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
$function$
;

CREATE OR REPLACE FUNCTION public.rpc_squad_create(p_sport text, p_name text, p_bio text DEFAULT NULL::text, p_logo_url text DEFAULT NULL::text, p_listing_visibility text DEFAULT 'public'::text, p_join_policy text DEFAULT 'request'::text, p_max_members integer DEFAULT NULL::integer, p_city text DEFAULT NULL::text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE v_uid uuid := auth.uid(); v_profile uuid; sid uuid;
BEGIN
  IF v_uid IS NULL THEN RAISE EXCEPTION USING errcode='P0001', message='auth_required'; END IF;

  SELECT pr.id INTO v_profile
  FROM public.profiles pr
  WHERE pr.user_id = v_uid AND public.actor_is_player(pr.id)
  ORDER BY pr.created_at
  LIMIT 1;
  IF v_profile IS NULL THEN RAISE EXCEPTION USING errcode='P0001', message='profile_not_player'; END IF;

  IF public.is_frozen(v_uid) OR public.is_benched(v_uid) THEN
    RAISE EXCEPTION USING errcode='P0001', message='benched_or_frozen';
  END IF;

  IF EXISTS (SELECT 1 FROM public.squads WHERE owner_user_id = v_uid AND sport = p_sport) THEN
    RAISE EXCEPTION USING errcode='P0001', message='founder_limit_reached';
  END IF;

  INSERT INTO public.squads(
    sport, name, bio, logo_url, created_by_user_id, created_by_profile_id, created_by_role,
    owner_user_id, owner_profile_id, listing_visibility, join_policy, max_members, city
  ) VALUES (
    p_sport, p_name, p_bio, p_logo_url, v_uid, v_profile, 'player',
    v_uid, v_profile, COALESCE(p_listing_visibility,'public'), COALESCE(p_join_policy,'request'),
    p_max_members, COALESCE(NULLIF(btrim(p_city),''),'Dubai')
  ) RETURNING id INTO sid;

  INSERT INTO public.squad_members(squad_id,user_id,profile_id,role,status)
  VALUES (sid, v_uid, v_profile, 'captain','active');

  PERFORM public.emit_event('squad.created','squad', sid, v_uid,
    jsonb_build_object('sport',p_sport,'name',p_name));
  RETURN sid;
END;
$function$
;
