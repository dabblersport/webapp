-- Rollback of KAN-1109 (20261225110000_kan1109_partner_sports.sql): the previous bodies, then the backfilled cards.
-- Cards that partners added or got at sign-up after the migration stay (as the 5 older partners' cards did before it).
BEGIN;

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
                   AND EXISTS (SELECT 1 FROM public.player x WHERE x.profile_id = pc.id)) THEN
    RETURN 'player';
  END IF;
  IF EXISTS (SELECT 1 FROM public.profiles
              WHERE id = p_profile_id AND persona_type = 'organiser' AND user_id = auth.uid()) THEN
    RETURN 'organiser';
  END IF;
  RAISE EXCEPTION USING errcode = '42501', message = 'sport_profile requires owned player profile';
END;
$function$;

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
    m := replace(n, edits[i][2], edits[i][1]);
    IF m = n THEN RAISE EXCEPTION 'kan1109: rpc_onboard_unified_profile edit % did not match', i; END IF;
    n := m;
  END LOOP;
  EXECUTE n;
END
$mig$;

-- Only the backfilled cards (marker created_at), and only while the partner has not used them.
DELETE FROM public.sport_profiles sp
 USING public.profiles p
 WHERE p.id = sp.profile_id AND p.persona_type = 'partner'
   AND sp.created_at = timestamptz '2026-12-25 11:00:00.001109+00'
   AND sp.skill_level_set_at IS NULL AND sp.hidden_at IS NULL
   AND coalesce(sp.matches_played, 0) = 0 AND coalesce(sp.xp_total, 0) = 0;

COMMIT;
