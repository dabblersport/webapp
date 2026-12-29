-- KAN-1109 probes. Run as postgres AFTER supabase/migrations/20261225110000_kan1109_partner_sports.sql.
-- One transaction that ends in ROLLBACK. Fixtures are picked at run time (no ids here). It never inserts a profile,
-- so the welcome notification does not fire; the last probe proves no notification was written.
-- It takes row locks on one partner, one contributor and public.sports (existing count trigger) until it rolls back: run it at a quiet time.
-- Before the migration the first probe fails with 42501.
BEGIN;
DO $probe$
DECLARE
  p public.profiles%ROWTYPE; c public.profiles%ROWTYPE;
  v_new uuid; v_other uuid; v_cnew uuid; v_old uuid; r text; v_id uuid;
  v_notif bigint := (SELECT count(*) FROM public.notifications);
  n int := 0;
BEGIN
  SELECT * INTO p FROM public.profiles x
   WHERE x.persona_type = 'partner' AND x.onboard AND x.is_active
     AND EXISTS (SELECT 1 FROM public.sports s WHERE s.id = x.primary_sport AND s.is_active)
   ORDER BY x.created_at LIMIT 1;
  SELECT * INTO c FROM public.profiles x
   WHERE x.persona_type = 'contributor' AND x.onboard AND x.is_active
     AND EXISTS (SELECT 1 FROM public.player y WHERE y.profile_id = x.id) ORDER BY x.created_at LIMIT 1;
  v_old := p.primary_sport;
  SELECT s.id INTO v_new FROM public.sports s WHERE s.is_active AND NOT EXISTS
    (SELECT 1 FROM public.sport_profiles sp WHERE sp.profile_id = p.id AND sp.sport_id = s.id) ORDER BY s.sport_key LIMIT 1;
  SELECT s.id INTO v_other FROM public.sports s WHERE s.is_active AND s.id <> v_new AND NOT EXISTS
    (SELECT 1 FROM public.sport_profiles sp WHERE sp.profile_id = p.id AND sp.sport_id = s.id) ORDER BY s.sport_key LIMIT 1;
  SELECT s.id INTO v_cnew FROM public.sports s WHERE s.is_active AND NOT EXISTS
    (SELECT 1 FROM public.sport_profiles sp WHERE sp.profile_id = c.id AND sp.sport_id = s.id) ORDER BY s.sport_key LIMIT 1;
  ASSERT p.id IS NOT NULL AND c.id IS NOT NULL AND v_other IS NOT NULL AND v_cnew IS NOT NULL, 'fixtures missing';

  -- As the partner ----------------------------------------------------------------------------------------------
  PERFORM set_config('request.jwt.claims', json_build_object('sub', p.user_id, 'role', 'authenticated')::text, true);
  PERFORM set_config('role', 'authenticated', true);

  r := public.rpc_add_my_sport(p.id, v_new);                 ASSERT r = 'added', 'P1 add: ' || r;
  ASSERT EXISTS (SELECT 1 FROM public.sport_profiles WHERE profile_id = p.id AND sport_id = v_new AND hidden_at IS NULL), 'P1 card';
  ASSERT (SELECT interests @> ARRAY[v_new] FROM public.profiles WHERE id = p.id), 'P1 followed';
  r := public.rpc_add_my_sport(p.id, v_new);                 ASSERT r = 'unchanged', 'P2 add again: ' || r;
  r := public.rpc_unfollow_sport(p.id, v_new);               ASSERT r = 'blocked_in_my_sports', 'P3: ' || r;
  r := public.rpc_remove_my_sport(p.id, v_old);              ASSERT r = 'blocked_primary', 'P4: ' || r;
  r := public.rpc_remove_my_sport(p.id, v_new);              ASSERT r = 'removed', 'P5: ' || r;
  r := public.rpc_add_my_sport(p.id, v_new);                 ASSERT r = 'restored', 'P6: ' || r;
  SET CONSTRAINTS ALL IMMEDIATE;  SET CONSTRAINTS ALL DEFERRED;
  n := n + 6;

  -- P7 primary to a sport in My sports, then the old primary can go; P8 the one left cannot.
  UPDATE public.profiles SET primary_sport = v_new, preferred_sport = v_new WHERE id = p.id;
  FOR v_id IN SELECT sport_id FROM public.sport_profiles WHERE profile_id = p.id AND sport_id <> v_new AND hidden_at IS NULL LOOP
    r := public.rpc_remove_my_sport(p.id, v_id);             ASSERT r = 'removed', 'P7: ' || r;
  END LOOP;
  r := public.rpc_remove_my_sport(p.id, v_new);              ASSERT r IN ('blocked_primary', 'blocked_last'), 'P8: ' || r;
  -- P10 blocked_last: primary moved away (this block is undone), one active card left.
  BEGIN
    UPDATE public.profiles SET primary_sport = v_other WHERE id = p.id;
    r := public.rpc_remove_my_sport(p.id, v_new);
    RAISE EXCEPTION 'undo %', r;
  EXCEPTION WHEN raise_exception THEN
    ASSERT SQLERRM = 'undo blocked_last', 'P10: ' || SQLERRM;
  END;
  -- After every removal the primary still has an active card.
  ASSERT EXISTS (SELECT 1 FROM public.sport_profiles sp JOIN public.profiles x ON x.id = sp.profile_id AND x.primary_sport = sp.sport_id
                  WHERE x.id = p.id AND sp.hidden_at IS NULL), 'P9 primary card';
  n := n + 4;

  -- P11 / P12 ownership: another profile is refused both ways.
  BEGIN
    PERFORM public.rpc_add_my_sport(c.id, v_new); RAISE EXCEPTION 'P11 accepted';
  EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  PERFORM set_config('request.jwt.claims', json_build_object('sub', c.user_id, 'role', 'authenticated')::text, true);
  BEGIN
    PERFORM public.rpc_add_my_sport(p.id, v_other); RAISE EXCEPTION 'P12 accepted';
  EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  -- P13 a contributor works as before.
  r := public.rpc_add_my_sport(c.id, v_cnew);                ASSERT r = 'added', 'P13: ' || r;
  r := public.rpc_remove_my_sport(c.id, v_cnew);             ASSERT r = 'removed', 'P13b: ' || r;
  r := public.rpc_remove_my_sport(c.id, c.primary_sport);    ASSERT r = 'blocked_primary', 'P13c: ' || r;
  SET CONSTRAINTS ALL IMMEDIATE;  SET CONSTRAINTS ALL DEFERRED;
  n := n + 3;

  -- P14 the partner is not a player anywhere.
  PERFORM set_config('role', 'postgres', true);
  ASSERT NOT public.actor_is_player(p.id) AND NOT public.actor_is_organiser(p.id), 'P14';
  ASSERT NOT EXISTS (SELECT 1 FROM public.player y JOIN public.profiles x ON x.id = y.profile_id WHERE x.persona_type = 'partner'), 'P14b';
  n := n + 1;

  -- P16 onboarding: the same partner row, made incomplete and without cards, resumes (UPDATE path, no profile insert).
  -- p_interests leaves the primary out on purpose.
  UPDATE public.profiles SET onboard = false WHERE id = p.id;
  DELETE FROM public.sport_profiles WHERE profile_id = p.id;
  PERFORM set_config('request.jwt.claims', json_build_object('sub', p.user_id, 'role', 'authenticated')::text, true);
  PERFORM set_config('role', 'authenticated', true);
  v_id := public.rpc_onboard_unified_profile(p.user_id, 'Probe Partner', p.username::text, 30, NULL, 'host_games', v_new, ARRAY[v_other]);
  SET CONSTRAINTS ALL IMMEDIATE;  SET CONSTRAINTS ALL DEFERRED;
  PERFORM set_config('role', 'postgres', true);
  ASSERT v_id = p.id, 'P16 id';
  ASSERT (SELECT count(*) = 1 AND bool_and(sport_id = v_new AND skill_level = 1 AND skill_level_set_at IS NULL AND hidden_at IS NULL)
            FROM public.sport_profiles WHERE profile_id = p.id), 'P16 one primary card';
  ASSERT (SELECT onboard AND interests = ARRAY[v_new, v_other] FROM public.profiles WHERE id = p.id), 'P16 following';
  ASSERT EXISTS (SELECT 1 FROM public.host WHERE profile_id = p.id), 'P16 host';
  ASSERT NOT EXISTS (SELECT 1 FROM public.player WHERE profile_id = p.id), 'P16 no player row';
  ASSERT NOT EXISTS (SELECT 1 FROM public.organiser WHERE profile_id = p.id), 'P16 no organiser row';
  n := n + 1;

  -- P17 every onboarded partner has an active card; P18 grants; P19 no notification.
  ASSERT NOT EXISTS (SELECT 1 FROM public.profiles x WHERE x.persona_type = 'partner' AND x.onboard AND NOT EXISTS
    (SELECT 1 FROM public.sport_profiles sp WHERE sp.profile_id = x.id AND sp.hidden_at IS NULL)), 'P17';
  ASSERT NOT has_function_privilege('anon', 'public._kan1059_sport_owner_kind(uuid)', 'EXECUTE')
     AND NOT has_function_privilege('authenticated', 'public._kan1059_sport_owner_kind(uuid)', 'EXECUTE')
     AND NOT has_function_privilege('anon', 'public.rpc_onboard_unified_profile(uuid,text,text,integer,text,text,uuid,uuid[],text,text)', 'EXECUTE')
     AND has_function_privilege('authenticated', 'public.rpc_onboard_unified_profile(uuid,text,text,integer,text,text,uuid,uuid[],text,text)', 'EXECUTE'), 'P18';
  ASSERT (SELECT count(*) FROM public.notifications) <= v_notif, 'P19 (a live notification during the run also trips this)';
  n := n + 3;
  RAISE NOTICE 'KAN-1109: % probes passed', n;
END
$probe$;
ROLLBACK;
