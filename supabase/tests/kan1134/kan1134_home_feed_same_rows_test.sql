-- KAN-1134 check: get_home_feed returns the same rows in the same order before and after the migration.
-- Run BEFORE applying 20261230100000. One DO block: hashes every case on the current function, makes the
-- migration's two changes, hashes again, compares, and always ends in RAISE EXCEPTION, so nothing stays.
-- now() is fixed for the transaction, so both runs see the same clock and the same data snapshot rules; a post
-- published by someone else between the two runs can cause a false "FAIL": run it again.
-- On live it needs approval first: it briefly holds a write lock on venues and makes up to 160 feed calls, so run
-- it at a quiet time. No user id is printed.
-- Expected: ERROR 'KAN-1134 PASS ...'. v_neg := true is the negative control (the second run asks for one row
-- fewer) and must give 'KAN-1134 FAIL ...'.
BEGIN;
SET LOCAL lock_timeout = '3s';
SET LOCAL statement_timeout = '60s';
DO $t$
DECLARE
  v_neg     boolean := false;
  v_users   uuid[];
  v_u       uuid;
  v_pass    integer;
  v_case    integer;
  v_hash    text;
  v_n       integer;
  v_rows    integer := 0;
  v_cards   integer := 0;
  v_c       integer;
  v_before  text[] := '{}';
  v_after   text[] := '{}';
  v_sports  uuid[];
  v_cur     record;
  v_card    record;
  v_bad     integer;
  k         integer;
BEGIN
  IF (SELECT proconfig FROM pg_proc WHERE oid = 'public.get_home_feed(integer,timestamptz,uuid,uuid[],uuid,text)'::regprocedure)
     IS DISTINCT FROM ARRAY['search_path=public'] THEN
    RAISE EXCEPTION 'KAN-1134: the migration is already applied, nothing to compare';
  END IF;

  -- Up to 2 viewers of each kind the function treats differently.
  SELECT array_agg(DISTINCT x.user_id) INTO v_users FROM (
    (SELECT p.user_id FROM profiles p WHERE p.is_active AND cardinality(p.interests) >= 3 AND p.city ILIKE 'dubai%' ORDER BY p.created_at LIMIT 2)
    UNION ALL (SELECT p.user_id FROM profiles p WHERE p.is_active AND EXISTS (SELECT 1 FROM user_blocks b WHERE p.user_id IN (b.blocker_user_id, b.blocked_user_id)) ORDER BY p.created_at LIMIT 2)
    UNION ALL (SELECT p.user_id FROM profiles p JOIN profile_locations l ON l.profile_id = p.id WHERE p.is_active AND NULLIF(btrim(p.city), '') IS NULL ORDER BY p.created_at LIMIT 2)
    UNION ALL (SELECT p.user_id FROM profiles p WHERE p.is_active AND COALESCE(cardinality(p.interests), 0) = 0 ORDER BY p.created_at LIMIT 1)
    UNION ALL (SELECT p.user_id FROM profiles p JOIN home_feed_impressions i ON i.profile_id = p.id WHERE p.is_active GROUP BY p.user_id ORDER BY count(*) DESC, p.user_id LIMIT 2)
    UNION ALL (SELECT p.user_id FROM profiles p JOIN profile_follows f ON f.follower_profile_id = p.id WHERE p.is_active GROUP BY p.user_id ORDER BY count(*) DESC, p.user_id LIMIT 1)
  ) x WHERE x.user_id IS NOT NULL;

  FOR v_pass IN 1..2 LOOP
    IF v_pass = 2 THEN
      CREATE INDEX idx_venues_active_created_at ON public.venues USING btree (created_at) WHERE (is_active = true);
      ALTER FUNCTION public.get_home_feed(integer, timestamptz, uuid, uuid[], uuid, text) SET plan_cache_mode = 'force_generic_plan';
    END IF;
    k := CASE WHEN v_neg AND v_pass = 2 THEN 1 ELSE 0 END;
    FOREACH v_u IN ARRAY v_users LOOP
      PERFORM set_config('request.jwt.claims', json_build_object('sub', v_u, 'role', 'authenticated')::text, true);
      SELECT COALESCE(p.interests, '{}') INTO v_sports FROM profiles p WHERE p.user_id = v_u
       ORDER BY p.is_active DESC NULLS LAST, p.created_at, p.id LIMIT 1;
      SELECT f.feed_at, f.cursor_id, f.item_kind INTO v_cur FROM get_home_feed(20) WITH ORDINALITY f ORDER BY f.ordinality DESC LIMIT 1;
      SELECT f.feed_at, f.cursor_id, f.item_kind INTO v_card FROM get_home_feed(100) WITH ORDINALITY f WHERE f.item_kind = 'active' ORDER BY f.ordinality LIMIT 1;
      FOR v_case IN 1..8 LOOP
        SELECT md5(COALESCE(string_agg(f::text, E'\n' ORDER BY f.ordinality), '')), count(*), count(*) FILTER (WHERE f.item_kind = 'active')
          INTO v_hash, v_n, v_c
          FROM get_home_feed(
            CASE v_case WHEN 2 THEN 5000 ELSE 20 END - k,
            CASE WHEN v_case IN (3, 4) THEN v_cur.feed_at WHEN v_case = 5 THEN v_card.feed_at END,  -- page 2; legacy time-only cursor; after a card
            CASE WHEN v_case = 6 THEN v_sports[1] END,                                               -- one sport
            CASE WHEN v_case = 7 THEN v_sports WHEN v_case = 8 THEN '{}'::uuid[] END,                -- My sports; none followed
            CASE v_case WHEN 3 THEN v_cur.cursor_id WHEN 5 THEN v_card.cursor_id END,
            CASE v_case WHEN 3 THEN v_cur.item_kind WHEN 5 THEN v_card.item_kind END
          ) WITH ORDINALITY f;
        IF v_pass = 1 THEN
          v_before := v_before || v_hash; v_rows := v_rows + v_n; v_cards := v_cards + v_c;
        ELSE
          v_after := v_after || v_hash;
        END IF;
      END LOOP;
    END LOOP;
  END LOOP;

  SELECT count(*) INTO v_bad FROM unnest(v_before, v_after) AS h(b, a) WHERE h.b IS DISTINCT FROM h.a;
  IF v_bad > 0 OR v_rows = 0 OR v_cards = 0 THEN
    RAISE EXCEPTION 'KAN-1134 FAIL: % of % cases differ (viewers %, rows %, cards %)', v_bad, cardinality(v_before), cardinality(v_users), v_rows, v_cards;
  END IF;
  RAISE EXCEPTION 'KAN-1134 PASS: % cases identical (viewers %, rows %, cards %)', cardinality(v_before), cardinality(v_users), v_rows, v_cards;
END $t$;
ROLLBACK;
