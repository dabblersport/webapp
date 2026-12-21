-- KAN-1083: unify roles. player/organiser/socialiser -> contributor, host -> partner,
-- and merge the 3 users who hold an active player + an inactive organiser profile.
-- Legacy persona values stay valid (check constraint and legacy branches untouched: KAN-1089).
-- Rollback: supabase/rollbacks/20261222100000_kan1083_roles_unify_rollback.sql (restores from backup_alpha11).

-- 0. Backup -----------------------------------------------------------------
create schema if not exists backup_alpha11;
revoke all on schema backup_alpha11 from public, anon, authenticated;

create temp table _m(old_id uuid primary key, new_id uuid not null) on commit drop;
insert into _m values
  ('0f96c47c-6b48-4503-a182-723563efb578','b4002f84-8253-4306-9a4e-40ccac7a686a'),
  ('2982b2cc-1409-4cfa-8c76-af5cc4862b07','90746b60-9145-4f99-acec-9862ccb697fa'),
  ('d07ddbf4-fe03-48ce-a01c-19855488d825','8c85cc29-1a9c-46fb-bd2b-5963f89b6e22');

create table backup_alpha11.profiles  as select * from public.profiles;
create table backup_alpha11.player    as select * from public.player;
create table backup_alpha11.organiser as select * from public.organiser;
create table backup_alpha11.host      as select * from public.host;
create table backup_alpha11.profile_follows as select * from public.profile_follows;
create table backup_alpha11.posts as select id, author_profile_id from public.posts;
create table backup_alpha11.sport_profiles as select * from public.sport_profiles
  where profile_id in (select old_id from _m union select new_id from _m);
create table backup_alpha11.merge_map as select * from _m;
-- every other re-pointed FK row: (table, row key, column, old value)
create table backup_alpha11.repointed(tbl text, row_key text, col text, old_profile uuid);
-- ids of rows this migration inserts, so the rollback can remove exactly them
create table backup_alpha11.inserted(tbl text, row_key text);

-- 1. Migration-only bypass in the persona guard -----------------------------
CREATE OR REPLACE FUNCTION public.trgfn_unified_persona_guard()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_new_unified boolean := NEW.persona_type IN ('contributor','partner');
  v_old_unified boolean := TG_OP = 'UPDATE' AND OLD.persona_type IN ('contributor','partner');
BEGIN
  -- KAN-1083: one-off data migration. Only a direct postgres session (not PostgREST, whose
  -- session_user is authenticator) that set this transaction-local flag skips the guard.
  IF current_setting('app.persona_migration', true) = 'on'
     AND session_user = 'postgres'
     AND current_user NOT IN ('anon','authenticated','service_role') THEN
    RETURN NEW;
  END IF;
  IF TG_OP = 'INSERT' THEN
    PERFORM pg_advisory_xact_lock(hashtextextended('profiles:user:' || NEW.user_id::text, 0));
    IF v_new_unified AND current_user IN ('anon','authenticated') THEN
      RAISE EXCEPTION 'persona_write_via_rpc_only';
    END IF;
    IF v_new_unified THEN
      IF EXISTS (SELECT 1 FROM public.profiles WHERE user_id = NEW.user_id) THEN
        RAISE EXCEPTION 'single_profile_required';
      END IF;
    ELSIF EXISTS (SELECT 1 FROM public.profiles WHERE user_id = NEW.user_id
                  AND persona_type IN ('contributor','partner')) THEN
      RAISE EXCEPTION 'single_profile_required';
    END IF;
    RETURN NEW;
  END IF;

  -- UPDATE OF persona_type, onboarding_intention, user_id
  IF NEW.user_id IS DISTINCT FROM OLD.user_id AND (v_new_unified OR v_old_unified) THEN
    RAISE EXCEPTION 'single_profile_required';
  END IF;
  IF NEW.persona_type IS DISTINCT FROM OLD.persona_type THEN
    IF v_old_unified THEN
      RAISE EXCEPTION 'persona_conversion_blocked';        -- never downgrade or switch
    END IF;
    IF v_new_unified THEN
      -- legacy -> unified conversion is not an epic feature; only an unfinished sole row may be completed
      PERFORM pg_advisory_xact_lock(hashtextextended('profiles:user:' || NEW.user_id::text, 0));
      IF OLD.onboard IS TRUE OR current_user IN ('anon','authenticated')
         OR EXISTS (SELECT 1 FROM public.profiles WHERE user_id = NEW.user_id AND id <> NEW.id) THEN
        RAISE EXCEPTION 'persona_conversion_blocked';
      END IF;
    END IF;
  END IF;
  IF (v_new_unified OR v_old_unified)
     AND current_user IN ('anon','authenticated')
     AND (NEW.onboarding_intention IS DISTINCT FROM OLD.onboarding_intention
          OR NEW.persona_type IS DISTINCT FROM OLD.persona_type) THEN
    RAISE EXCEPTION 'persona_write_via_rpc_only';
  END IF;
  IF NEW.onboarding_intention IS DISTINCT FROM OLD.onboarding_intention
     AND current_user IN ('anon','authenticated') THEN
    RAISE EXCEPTION 'persona_write_via_rpc_only';           -- legacy rows too: intention is RPC-written
  END IF;
  RETURN NEW;
END $function$;

select set_config('app.persona_migration', 'on', true);

-- 2. Merge: re-point social rows (replica mode: no notifications/fan-out/geo rewrites) --
set local session_replication_role = replica;

insert into backup_alpha11.repointed select 'posts', x.id::text, 'author_profile_id', x.author_profile_id from public.posts x join _m on x.author_profile_id = _m.old_id;
update public.posts x set author_profile_id = _m.new_id from _m where x.author_profile_id = _m.old_id;

insert into backup_alpha11.repointed select 'comments', x.id::text, 'author_profile_id', x.author_profile_id from public.comments x join _m on x.author_profile_id = _m.old_id;
update public.comments x set author_profile_id = _m.new_id from _m where x.author_profile_id = _m.old_id;

-- one reaction per user per activity (idx_unique_reaction), so no collision is possible
insert into backup_alpha11.repointed select 'reactions', x.id::text, 'actor_profile_id', x.actor_profile_id from public.reactions x join _m on x.actor_profile_id = _m.old_id;
update public.reactions x set actor_profile_id = _m.new_id from _m where x.actor_profile_id = _m.old_id;

insert into backup_alpha11.repointed select 'public_activities', x.id::text, 'actor_profile_id', x.actor_profile_id from public.public_activities x join _m on x.actor_profile_id = _m.old_id;
update public.public_activities x set actor_profile_id = _m.new_id from _m where x.actor_profile_id = _m.old_id;
insert into backup_alpha11.repointed select 'public_activities', x.id::text, 'target_profile_id', x.target_profile_id from public.public_activities x join _m on x.target_profile_id = _m.old_id;
update public.public_activities x set target_profile_id = _m.new_id from _m where x.target_profile_id = _m.old_id;

-- unique-keyed rows: move only where no duplicate results; a duplicate stays on the inactive profile
insert into backup_alpha11.repointed select 'likes', x.id::text, 'profile_id', x.profile_id from public.likes x join _m on x.profile_id = _m.old_id
  where not exists (select 1 from public.likes y where y.profile_id = _m.new_id and y.parent_activity_id = x.parent_activity_id);
update public.likes x set profile_id = _m.new_id from _m, backup_alpha11.repointed r
  where r.tbl = 'likes' and r.row_key = x.id::text and x.profile_id = _m.old_id;

insert into backup_alpha11.repointed select 'feed_items', x.id::text, 'recipient_profile_id', x.recipient_profile_id from public.feed_items x join _m on x.recipient_profile_id = _m.old_id
  where not exists (select 1 from public.feed_items y where y.recipient_profile_id = _m.new_id and y.activity_id = x.activity_id);
update public.feed_items x set recipient_profile_id = _m.new_id from _m, backup_alpha11.repointed r
  where r.tbl = 'feed_items' and r.row_key = x.id::text and x.recipient_profile_id = _m.old_id;

insert into backup_alpha11.repointed select 'circles', x.id::text, 'owner_profile_id', x.owner_profile_id from public.circles x join _m on x.owner_profile_id = _m.old_id;
update public.circles x set owner_profile_id = _m.new_id from _m where x.owner_profile_id = _m.old_id;

insert into backup_alpha11.repointed select 'circle_members', x.circle_id::text, 'member_profile_id', x.member_profile_id from public.circle_members x join _m on x.member_profile_id = _m.old_id
  where not exists (select 1 from public.circle_members y where y.member_profile_id = _m.new_id and y.circle_id = x.circle_id);
update public.circle_members x set member_profile_id = _m.new_id from _m, backup_alpha11.repointed r
  where r.tbl = 'circle_members' and r.row_key = x.circle_id::text and x.member_profile_id = _m.old_id;

-- follows: never a duplicate pair, never a self-follow (those stay on the inactive profile)
insert into backup_alpha11.repointed select 'profile_follows', f.id::text, 'follower_profile_id', f.follower_profile_id from public.profile_follows f join _m on f.follower_profile_id = _m.old_id
  where f.following_profile_id <> _m.new_id
    and not exists (select 1 from public.profile_follows y where y.follower_profile_id = _m.new_id and y.following_profile_id = f.following_profile_id);
update public.profile_follows f set follower_profile_id = _m.new_id from _m, backup_alpha11.repointed r
  where r.tbl = 'profile_follows' and r.col = 'follower_profile_id' and r.row_key = f.id::text and f.follower_profile_id = _m.old_id;
insert into backup_alpha11.repointed select 'profile_follows', f.id::text, 'following_profile_id', f.following_profile_id from public.profile_follows f join _m on f.following_profile_id = _m.old_id
  where f.follower_profile_id <> _m.new_id
    and not exists (select 1 from public.profile_follows y where y.following_profile_id = _m.new_id and y.follower_profile_id = f.follower_profile_id);
update public.profile_follows f set following_profile_id = _m.new_id from _m, backup_alpha11.repointed r
  where r.tbl = 'profile_follows' and r.col = 'following_profile_id' and r.row_key = f.id::text and f.following_profile_id = _m.old_id;

set local session_replication_role = origin;

-- 3. Merge sport cards: move non-colliding cards; on a collision keep the higher stats on the active card
update public.sport_profiles n set
    skill_level    = greatest(n.skill_level, o.skill_level),
    xp_total       = greatest(coalesce(n.xp_total,0), coalesce(o.xp_total,0)),
    matches_played = greatest(coalesce(n.matches_played,0), coalesce(o.matches_played,0)),
    rating_count   = greatest(coalesce(n.rating_count,0), coalesce(o.rating_count,0)),
    rating_total   = greatest(coalesce(n.rating_total,0), coalesce(o.rating_total,0))
  from _m, public.sport_profiles o
 where n.profile_id = _m.new_id and o.profile_id = _m.old_id and o.sport = n.sport
   and (o.skill_level > n.skill_level or coalesce(o.xp_total,0) > coalesce(n.xp_total,0)
        or coalesce(o.matches_played,0) > coalesce(n.matches_played,0)
        or coalesce(o.rating_count,0) > coalesce(n.rating_count,0));
insert into backup_alpha11.repointed select 'sport_profiles', o.sport, 'profile_id', o.profile_id from public.sport_profiles o join _m on o.profile_id = _m.old_id
  where not exists (select 1 from public.sport_profiles n where n.profile_id = _m.new_id and n.sport = o.sport);
update public.sport_profiles o set profile_id = _m.new_id from _m
  where o.profile_id = _m.old_id and not exists (select 1 from public.sport_profiles n where n.profile_id = _m.new_id and n.sport = o.sport);

-- 4. Convert personas -------------------------------------------------------
update public.profiles p set
    persona_type = case when p.persona_type = 'host' then 'partner' else 'contributor' end,
    onboarding_intention = case
      when p.onboard is not true then p.onboarding_intention
      when p.persona_type = 'host' then 'host_games'
      when p.persona_type = 'organiser' or p.id in (select new_id from _m) then 'play_organise'
      else 'connect_play' end
 where p.persona_type in ('player','organiser','socialiser','host');

-- primary sport and every visible card's sport in interests (contributors)
update public.profiles p set interests = (
    select array_agg(distinct s) from unnest(
      coalesce(p.interests, '{}') || array[p.primary_sport]
      || coalesce((select array_agg(sp.sport_id) from public.sport_profiles sp where sp.profile_id = p.id and sp.hidden_at is null), '{}')) s
    where s is not null)
 where p.persona_type = 'contributor' and p.primary_sport is not null
   and (p.interests is null or not p.interests @> array[p.primary_sport]
        or exists (select 1 from public.sport_profiles sp where sp.profile_id = p.id and sp.hidden_at is null
                   and not p.interests @> array[sp.sport_id]));

-- a visible card for the primary sport
update public.sport_profiles sp set hidden_at = null from public.profiles p
 where p.id = sp.profile_id and p.persona_type in ('contributor','partner') and sp.sport_id = p.primary_sport and sp.hidden_at is not null;
with ins as (
  insert into public.sport_profiles (profile_id, sport, sport_id, skill_level)
  select p.id, s.sport_key, s.id, 1
    from public.profiles p join public.sports s on s.id = p.primary_sport
   where p.persona_type in ('contributor','partner') and s.is_active
     and not exists (select 1 from public.sport_profiles sp where sp.profile_id = p.id and sp.sport_id = p.primary_sport)
  on conflict do nothing
  returning profile_id, sport)
insert into backup_alpha11.inserted select 'sport_profiles', profile_id::text || '|' || sport from ins;
-- A primary sport that is not active yet (basketball, tennis: KAN-1081 keeps is_active=false):
-- trgfn_set_sport_profile_sport_id refuses an inactive sport on insert, so these few cards are
-- written in replica mode with sport_id given. Tier stays null until the card's xp changes.
set local session_replication_role = replica;
with ins as (
  insert into public.sport_profiles (profile_id, sport, sport_id, skill_level)
  select p.id, s.sport_key, s.id, 1
    from public.profiles p join public.sports s on s.id = p.primary_sport
   where p.persona_type in ('contributor','partner') and not s.is_active
     and not exists (select 1 from public.sport_profiles sp where sp.profile_id = p.id and sp.sport_id = p.primary_sport)
  on conflict do nothing
  returning profile_id, sport)
insert into backup_alpha11.inserted select 'sport_profiles', profile_id::text || '|' || sport from ins;
set local session_replication_role = origin;

-- extension rows
with ins as (
  insert into public.player (profile_id)
  select p.id from public.profiles p
   where p.persona_type = 'contributor' and not exists (select 1 from public.player x where x.profile_id = p.id)
  on conflict do nothing returning id)
insert into backup_alpha11.inserted select 'player', id::text from ins;

insert into backup_alpha11.repointed select 'organiser', o.id::text, 'profile_id', o.profile_id from public.organiser o join _m on o.profile_id = _m.old_id
  where not exists (select 1 from public.organiser n where n.profile_id = _m.new_id and n.sport = o.sport);
update public.organiser o set profile_id = _m.new_id from _m
  where o.profile_id = _m.old_id and not exists (select 1 from public.organiser n where n.profile_id = _m.new_id and n.sport = o.sport);

with ins as (
  insert into public.organiser (profile_id, sport)
  select p.id, s.sport_key from public.profiles p join public.sports s on s.id = p.primary_sport
   where p.persona_type = 'contributor' and p.onboarding_intention = 'play_organise'
     and not exists (select 1 from public.organiser x where x.profile_id = p.id)
  on conflict do nothing returning id)
insert into backup_alpha11.inserted select 'organiser', id::text from ins;

with ins as (
  insert into public.host (profile_id)
  select p.id from public.profiles p
   where p.persona_type = 'partner' and not exists (select 1 from public.host x where x.profile_id = p.id)
  on conflict do nothing returning id)
insert into backup_alpha11.inserted select 'host', id::text from ins;

-- keep last_seen / updated_at as they were (the update triggers stamped now())
set local session_replication_role = replica;
update public.profiles p set last_seen = b.last_seen, updated_at = b.updated_at
  from backup_alpha11.profiles b where b.id = p.id
   and (p.last_seen is distinct from b.last_seen or p.updated_at is distinct from b.updated_at);
set local session_replication_role = origin;

select set_config('app.persona_migration', 'off', true);

-- 5. Partner follows the host social rule -----------------------------------
CREATE OR REPLACE FUNCTION public.trgfn_block_hoster_social()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF EXISTS (
    SELECT 1
    FROM public.profiles
    WHERE id IN (NEW.follower_profile_id, NEW.following_profile_id)
      AND persona_type IN ('host','partner')
  ) THEN
    RAISE EXCEPTION 'Host profiles cannot participate in social relationships';
  END IF;

  RETURN NEW;
END;
$function$;

revoke all on all tables in schema backup_alpha11 from public, anon, authenticated;
