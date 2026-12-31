-- KAN-1149, file 2 of 3 (after file 1). Moves games and venue spaces off the 19 retired variants, then deletes those variants.
--  * Every game on cricket_test goes to cricket_t20: 15 when this was written. App traffic (n8n) may have added more since, and
--    they move too. Only games.sport_variant_id changes, never events, so no notification, listing push or live activity
--    starts: the triggers for those watch event_changed_at, series_id, event_id or the events row.
--  * Five keys on five spaces are replaced in place, without repeats; running_road is taken off and that space keeps '{}'.
--  * trg_set_venue_space_capacity rewrites capacity whenever the keys are written, so the old capacity is put back.
-- What was moved is kept in backup_variants_20261231.kan1149_games and .kan1149_spaces for the rollback.
-- No BEGIN/COMMIT inside: send the file as it is through apply_migration. It is one statement, so it is all or nothing.

DO $body$
DECLARE
  c_sports constant text[] := ARRAY['football', 'padel', 'tennis', 'badminton', 'basketball', 'volleyball', 'cricket', 'swimming',
                                    'running', 'road_cycling'];
  c_gone constant text[] := ARRAY['football_street', 'padel_mixed_doubles', 'tennis_mixed_doubles', 'badminton_mixed_doubles',
    'basketball_half_court', 'volleyball_indoor_6v6', 'volleyball_social_small_sided', 'grass_volleyball', 'volleyball_sitting',
    'cricket_test', 'cricket_odi', 'tennis_ball_cricket', 'swimming_lane_session', 'running_road', 'running_track',
    'running_cross_country_trail', 'road_cycling_group_ride', 'road_cycling_social_ride', 'road_cycling_training_ride'];
  c_move constant jsonb := '{"badminton_mixed_doubles": "badminton_doubles", "basketball_half_court": "basketball_triples",
                             "tennis_ball_cricket": "cricket_t20", "running_road": null}';
  v_t20 uuid; v_test uuid; v_facts text; v_games text; v_spaces text; n integer; m integer;
BEGIN
  PERFORM set_config('lock_timeout', '3s', true);
  LOCK TABLE public.venue_spaces, public.game_series IN SHARE ROW EXCLUSIVE MODE;
  -- a game being created on one of these variants finishes first; a later one is refused
  PERFORM 1 FROM public.sport_variants v WHERE v.variant_key = ANY (c_gone) ORDER BY v.id FOR UPDATE;

  -- What this file was written for ------------------------------------------------------------------------------------
  IF to_regclass('backup_variants_20261231.sport_variants') IS NULL
     OR to_regclass('backup_variants_20261231.kan1149_games') IS NOT NULL
     OR (SELECT count(*) FROM public.sport_variants v WHERE v.variant_key IN ('running_5k', 'cycling_road', 'football_beach')) <> 3 THEN
    RAISE EXCEPTION 'kan1149: run files 0 and 1 first, and this file once';
  END IF;
  SELECT count(*) INTO n FROM public.sport_variants v JOIN public.sports s ON s.id = v.sport_id
   WHERE v.variant_key = ANY (c_gone) AND s.sport_key = ANY (c_sports);
  IF n <> 19 THEN RAISE EXCEPTION 'kan1149: % of the 19 retired variants are there', n; END IF;
  SELECT v.id INTO STRICT v_t20 FROM public.sport_variants v WHERE v.variant_key = 'cricket_t20' AND v.is_active;
  SELECT v.id INTO STRICT v_test FROM public.sport_variants v WHERE v.variant_key = 'cricket_test';
  -- games lose a deleted variant silently (ON DELETE SET NULL) and series have no foreign key
  IF EXISTS (SELECT 1 FROM public.sport_variants v WHERE v.variant_key = ANY (c_gone) AND (
        EXISTS (SELECT 1 FROM public.game_series x WHERE x.sport_variant_id = v.id)
        OR (v.id <> v_test AND EXISTS (SELECT 1 FROM public.games x WHERE x.sport_variant_id = v.id)))) THEN
    RAISE EXCEPTION 'kan1149: a series, or a game outside cricket_test, uses a retired variant';
  END IF;
  SELECT string_agg(k || ' ' || c, ', ' ORDER BY k COLLATE "C") INTO v_facts
    FROM (SELECT x.k, count(*) AS c FROM public.venue_spaces s CROSS JOIN LATERAL unnest(s.sport_variant_keys) AS x(k)
           WHERE x.k = ANY (c_gone) GROUP BY x.k) f;
  IF v_facts IS DISTINCT FROM 'badminton_mixed_doubles 1, basketball_half_court 1, running_road 1, tennis_ball_cricket 2' THEN
    RAISE EXCEPTION 'kan1149: the venue spaces moved, measure again. Found: %', v_facts;
  END IF;
  -- everything in the two tables that must not move
  SELECT md5(string_agg((to_jsonb(g) - 'sport_variant_id')::text, E'\n' ORDER BY g.id)) INTO v_games
    FROM public.games g WHERE g.sport_variant_id = v_test;
  SELECT md5(string_agg((to_jsonb(s) - 'sport_variant_keys' - 'updated_at')::text, E'\n' ORDER BY s.id)) INTO v_spaces
    FROM public.venue_spaces s;

  -- The plan, which is also the record for the rollback ----------------------------------------------------------------
  CREATE TABLE backup_variants_20261231.kan1149_games AS
  SELECT g.id, g.sport_variant_id AS old_variant_id, v_t20 AS new_variant_id FROM public.games g WHERE g.sport_variant_id = v_test;
  GET DIAGNOSTICS m = ROW_COUNT;
  IF m < 15 THEN RAISE EXCEPTION 'kan1149: % games on cricket_test, expected 15 or more', m; END IF;

  CREATE TABLE backup_variants_20261231.kan1149_spaces AS
  SELECT s.id, s.sport_variant_keys AS old_keys, s.capacity AS old_capacity,
         ARRAY(SELECT r.k FROM (SELECT CASE WHEN c_move ? x.k THEN c_move->>x.k ELSE x.k END AS k, x.i
                                  FROM unnest(s.sport_variant_keys) WITH ORDINALITY AS x(k, i)) r
                WHERE r.k IS NOT NULL GROUP BY r.k ORDER BY min(r.i)) AS new_keys
    FROM public.venue_spaces s WHERE s.sport_variant_keys && c_gone;

  -- The change ---------------------------------------------------------------------------------------------------------
  UPDATE public.games g SET sport_variant_id = b.new_variant_id FROM backup_variants_20261231.kan1149_games b WHERE b.id = g.id;
  UPDATE public.venue_spaces s SET sport_variant_keys = b.new_keys FROM backup_variants_20261231.kan1149_spaces b WHERE b.id = s.id;
  UPDATE public.venue_spaces s SET capacity = b.old_capacity
    FROM backup_variants_20261231.kan1149_spaces b WHERE b.id = s.id AND s.capacity IS DISTINCT FROM b.old_capacity;
  IF EXISTS (SELECT 1 FROM public.games g JOIN public.sport_variants v ON v.id = g.sport_variant_id WHERE v.variant_key = ANY (c_gone)) THEN
    RAISE EXCEPTION 'kan1149: a game still uses a retired variant';
  END IF;
  DELETE FROM public.sport_variants v WHERE v.variant_key = ANY (c_gone);

  -- Result -------------------------------------------------------------------------------------------------------------
  IF (SELECT md5(string_agg((to_jsonb(g) - 'sport_variant_id')::text, E'\n' ORDER BY g.id)) FROM public.games g
        JOIN backup_variants_20261231.kan1149_games b ON b.id = g.id AND g.sport_variant_id = v_t20) IS DISTINCT FROM v_games THEN
    RAISE EXCEPTION 'kan1149 result: a moved game changed in something else than its variant';
  END IF;
  IF (SELECT md5(string_agg((to_jsonb(s) - 'sport_variant_keys' - 'updated_at')::text, E'\n' ORDER BY s.id)) FROM public.venue_spaces s)
       IS DISTINCT FROM v_spaces THEN
    RAISE EXCEPTION 'kan1149 result: a capacity or another column of a space moved';
  END IF;
  IF EXISTS (SELECT 1 FROM public.venue_spaces s WHERE s.sport_variant_keys && c_gone) THEN
    RAISE EXCEPTION 'kan1149 result: a space still has a retired variant';
  END IF;
  SELECT string_agg(k || ' ' || c, ', ' ORDER BY k COLLATE "C") INTO v_facts
    FROM (SELECT s.sport_key AS k, count(*) AS c FROM public.sport_variants v JOIN public.sports s ON s.id = v.sport_id
           WHERE s.sport_key = ANY (c_sports) GROUP BY s.sport_key) f;
  IF v_facts IS DISTINCT FROM 'badminton 2, basketball 2, cricket 4, football 4, padel 2, road_cycling 3, running 6, swimming 2, tennis 3, volleyball 3' THEN
    RAISE EXCEPTION 'kan1149 result: the variants per sport are %', v_facts;
  END IF;
  RAISE NOTICE 'kan1149: % games moved to cricket_t20', m;
END
$body$;
