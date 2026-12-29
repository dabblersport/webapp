-- Rollback KAN-1083: restore personas, extension rows, merged rows and the two functions
-- from backup_alpha11 (written by the migration). The backup schema itself is kept.
begin;
set local session_replication_role = replica;   -- the restore must not fire guards, notifications or fan-out

-- re-pointed rows back to the inactive profile
update public.posts x set author_profile_id = r.old_profile from backup_alpha11.repointed r where r.tbl='posts' and r.row_key = x.id::text;
update public.comments x set author_profile_id = r.old_profile from backup_alpha11.repointed r where r.tbl='comments' and r.row_key = x.id::text;
update public.reactions x set actor_profile_id = r.old_profile from backup_alpha11.repointed r where r.tbl='reactions' and r.row_key = x.id::text;
update public.public_activities x set actor_profile_id = r.old_profile from backup_alpha11.repointed r where r.tbl='public_activities' and r.col='actor_profile_id' and r.row_key = x.id::text;
update public.public_activities x set target_profile_id = r.old_profile from backup_alpha11.repointed r where r.tbl='public_activities' and r.col='target_profile_id' and r.row_key = x.id::text;
update public.likes x set profile_id = r.old_profile from backup_alpha11.repointed r where r.tbl='likes' and r.row_key = x.id::text;
update public.feed_items x set recipient_profile_id = r.old_profile from backup_alpha11.repointed r where r.tbl='feed_items' and r.row_key = x.id::text;
update public.circles x set owner_profile_id = r.old_profile from backup_alpha11.repointed r where r.tbl='circles' and r.row_key = x.id::text;
update public.circle_members x set member_profile_id = r.old_profile from backup_alpha11.repointed r, backup_alpha11.merge_map m
 where r.tbl='circle_members' and r.row_key = x.circle_id::text and m.old_id = r.old_profile and x.member_profile_id = m.new_id;
update public.profile_follows x set follower_profile_id = r.old_profile from backup_alpha11.repointed r where r.tbl='profile_follows' and r.col='follower_profile_id' and r.row_key = x.id::text;
update public.profile_follows x set following_profile_id = r.old_profile from backup_alpha11.repointed r where r.tbl='profile_follows' and r.col='following_profile_id' and r.row_key = x.id::text;
update public.organiser x set profile_id = r.old_profile from backup_alpha11.repointed r where r.tbl='organiser' and r.row_key = x.id::text;
update public.sport_profiles x set profile_id = r.old_profile from backup_alpha11.repointed r, backup_alpha11.merge_map m
 where r.tbl='sport_profiles' and m.old_id = r.old_profile and x.profile_id = m.new_id and x.sport = r.row_key;
-- collision stats back to their prior values
update public.sport_profiles x set skill_level=b.skill_level, xp_total=b.xp_total, matches_played=b.matches_played,
       rating_count=b.rating_count, rating_total=b.rating_total
  from backup_alpha11.sport_profiles b where b.profile_id = x.profile_id and b.sport = x.sport;

-- rows the migration inserted
delete from public.sport_profiles x using backup_alpha11.inserted i where i.tbl='sport_profiles' and i.row_key = x.profile_id::text || '|' || x.sport;
delete from public.player x using backup_alpha11.inserted i where i.tbl='player' and i.row_key = x.id::text;
delete from public.organiser x using backup_alpha11.inserted i where i.tbl='organiser' and i.row_key = x.id::text;
delete from public.host x using backup_alpha11.inserted i where i.tbl='host' and i.row_key = x.id::text;

-- personas
update public.profiles p set persona_type=b.persona_type, onboarding_intention=b.onboarding_intention,
       interests=b.interests, last_seen=b.last_seen, updated_at=b.updated_at
  from backup_alpha11.profiles b where b.id = p.id
   and (p.persona_type, p.onboarding_intention, p.interests) is distinct from (b.persona_type, b.onboarding_intention, b.interests);
set local session_replication_role = origin;

-- functions as they were before KAN-1083 (from pg_get_functiondef, 2026-12-21)
CREATE OR REPLACE FUNCTION public.trgfn_unified_persona_guard()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_new_unified boolean := NEW.persona_type IN ('contributor','partner');
  v_old_unified boolean := TG_OP = 'UPDATE' AND OLD.persona_type IN ('contributor','partner');
BEGIN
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
      AND persona_type = 'host'
  ) THEN
    RAISE EXCEPTION 'Host profiles cannot participate in social relationships';
  END IF;

  RETURN NEW;
END;
$function$;

delete from supabase_migrations.schema_migrations where version = '20261222100000';
commit;
