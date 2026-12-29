-- KAN-1109: a partner has My sports (sport_profiles cards) under the same rules as a contributor.
-- Applied to production 2026-12-26 with the CEO's approval. Rollback: supabase/rollbacks/20261225110000_kan1109_partner_sports_rollback.sql
-- Probes: supabase/tests/kan1109_partner_sports/probes.sql
-- Bodies are authored from pg_get_functiondef on the live catalogue (2026-12-25). The onboarding RPC is edited
-- in place, so SECURITY, search_path and grants stay as they are.
-- A partner gets NO player and NO organiser row (the persona guards on those tables refuse one): actor_is_player and
-- actor_is_organiser stay false, so joining, squads, ratings, invites and class bookings do not change.
-- Nothing here inserts a profile or a notification.
-- Not changed (backlog): player counts include partners' cards, as today; trgfn_contributor_sports_check stays
-- contributor-only, so the app's direct update of primary_sport is not checked for a partner.
BEGIN;

-- 1. Owner check behind rpc_add/remove_my_sport, rpc_follow/unfollow_sport and rpc_set_sport_level ---------------
-- 'player' = the profile's sports are sport_profiles cards. It does not make the partner a player.
CREATE OR REPLACE FUNCTION public._kan1059_sport_owner_kind(p_profile_id uuid)
 RETURNS text
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  IF EXISTS (SELECT 1 FROM public.profiles
              WHERE id = p_profile_id AND persona_type = 'player' AND user_id = auth.uid())
     OR EXISTS (SELECT 1 FROM public.profiles pc
                 WHERE pc.id = p_profile_id AND pc.persona_type = 'contributor' AND pc.is_active = true
                   AND pc.user_id = public.effective_actor_uid()
                   AND EXISTS (SELECT 1 FROM public.player x WHERE x.profile_id = pc.id))
     -- KAN-1109: an owned active partner (it has a host row, never a player row).
     OR EXISTS (SELECT 1 FROM public.profiles pp
                 WHERE pp.id = p_profile_id AND pp.persona_type = 'partner' AND pp.is_active = true
                   AND pp.user_id = public.effective_actor_uid()) THEN
    RETURN 'player';
  END IF;
  IF EXISTS (SELECT 1 FROM public.profiles
              WHERE id = p_profile_id AND persona_type = 'organiser' AND user_id = auth.uid()) THEN
    RETURN 'organiser';
  END IF;
  RAISE EXCEPTION USING errcode = '42501', message = 'sport_profile requires owned player profile';
END;
$function$;

-- 2. Unified onboarding: a partner gets the same primary-sport card and Following list as a contributor ------------
DO $mig$
DECLARE
  d text; n text; m text;
  edits text[][] := ARRAY[
    ARRAY['  -- Partner keeps the caller''s list as given.
  IF v_persona = ''contributor'' THEN
    SELECT array_agg(d.x ORDER BY d.ord) INTO v_follow
    FROM (SELECT DISTINCT ON (t.x) t.x, t.ord
          FROM unnest(ARRAY[p_preferred_sport] || COALESCE(p_interests, ''{}''::uuid[])) WITH ORDINALITY AS t(x, ord)
          ORDER BY t.x, t.ord) d;
  ELSE
    v_follow := p_interests;
  END IF;
',
          '  -- KAN-1109: the same for a partner.
  SELECT array_agg(d.x ORDER BY d.ord) INTO v_follow
  FROM (SELECT DISTINCT ON (t.x) t.x, t.ord
        FROM unnest(ARRAY[p_preferred_sport] || COALESCE(p_interests, ''{}''::uuid[])) WITH ORDINALITY AS t(x, ord)
        ORDER BY t.x, t.ord) d;
'],
    ARRAY['    INSERT INTO public.host (profile_id) VALUES (v_pid)
      ON CONFLICT (profile_id) DO NOTHING;
',
          '    INSERT INTO public.host (profile_id) VALUES (v_pid)
      ON CONFLICT (profile_id) DO NOTHING;
    -- KAN-1109: the primary card, as for a contributor. No player or organiser row.
    INSERT INTO public.sport_profiles (profile_id, sport, sport_id, skill_level)
      VALUES (v_pid, v_sport_key, p_preferred_sport, 1)
      ON CONFLICT (profile_id, sport) DO UPDATE SET hidden_at = NULL;
'],
    ARRAY['  ELSIF NOT EXISTS (SELECT 1 FROM public.host WHERE profile_id = v_pid) THEN
',
          '  ELSIF NOT EXISTS (SELECT 1 FROM public.host WHERE profile_id = v_pid)
     OR NOT EXISTS (SELECT 1 FROM public.sport_profiles WHERE profile_id = v_pid AND sport_id = p_preferred_sport AND hidden_at IS NULL) THEN
']];
  i int;
BEGIN
  d := pg_get_functiondef('public.rpc_onboard_unified_profile(uuid,text,text,integer,text,text,uuid,uuid[],text,text)'::regprocedure);
  n := d;
  FOR i IN 1 .. array_length(edits, 1) LOOP
    m := replace(n, edits[i][1], edits[i][2]);
    IF m = n THEN RAISE EXCEPTION 'kan1109: rpc_onboard_unified_profile edit % did not match', i; END IF;
    n := m;
  END LOOP;
  EXECUTE n;
END
$mig$;

-- 3. Backfill: onboarded partners with no card at all (hidden ones count as having one) get the card for the primary
-- sport they chose at sign-up, which is what onboarding gives everyone. Their other chosen sports are already in
-- interests (Following) and stay there. 1 row on 2026-12-25. The fixed created_at is the rollback's marker.
DO $mig$
DECLARE
  v_n integer;
BEGIN
  INSERT INTO public.sport_profiles (profile_id, sport, sport_id, skill_level, created_at)
  SELECT p.id, s.sport_key, s.id, 1, timestamptz '2026-12-25 11:00:00.001109+00'
    FROM public.profiles p
    JOIN public.sports s ON s.id = p.primary_sport AND s.is_active
   WHERE p.persona_type = 'partner' AND p.onboard IS TRUE
     AND NOT EXISTS (SELECT 1 FROM public.sport_profiles sp WHERE sp.profile_id = p.id);
  GET DIAGNOSTICS v_n = ROW_COUNT;
  RAISE NOTICE 'kan1109: % card(s) backfilled', v_n;
  IF v_n > 1 THEN
    RAISE EXCEPTION 'kan1109: % partners to backfill, 1 expected; look again before applying', v_n;
  END IF;
END
$mig$;

COMMIT;
