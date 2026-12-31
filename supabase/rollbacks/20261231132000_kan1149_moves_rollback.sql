-- Rollback of 20261231132000_kan1149_moves.sql. Run before the rollback of file 1; file 3 does not matter.
-- Puts the 19 variants back with their ids, and the moved games and spaces back on them. Games created on cricket_t20 since stay
-- there. It stops, changing nothing, if a moved game or space was edited since. updated_at of the spaces is not brought back.

DO $body$
DECLARE n integer;
BEGIN
  PERFORM set_config('lock_timeout', '3s', true);
  LOCK TABLE public.venue_spaces IN SHARE ROW EXCLUSIVE MODE;
  IF to_regclass('backup_variants_20261231.kan1149_games') IS NULL OR to_regclass('backup_variants_20261231.kan1149_spaces') IS NULL THEN
    RAISE EXCEPTION 'kan1149 rollback: file 2 has not run';
  END IF;
  SELECT count(*) INTO n FROM backup_variants_20261231.kan1149_spaces b LEFT JOIN public.venue_spaces s ON s.id = b.id
   WHERE (s.sport_variant_keys, s.capacity) IS DISTINCT FROM (b.new_keys, b.old_capacity);
  IF n <> 0 THEN RAISE EXCEPTION 'kan1149 rollback: % spaces were edited since', n; END IF;
  -- a game deleted since is fine, one on another variant is not
  SELECT count(*) INTO n FROM backup_variants_20261231.kan1149_games b JOIN public.games g ON g.id = b.id
   WHERE g.sport_variant_id IS DISTINCT FROM b.new_variant_id;
  IF n <> 0 THEN RAISE EXCEPTION 'kan1149 rollback: % games were edited since', n; END IF;

  INSERT INTO public.sport_variants SELECT b.* FROM backup_variants_20261231.sport_variants b
   WHERE b.variant_key IN ('football_street', 'padel_mixed_doubles', 'tennis_mixed_doubles', 'badminton_mixed_doubles',
    'basketball_half_court', 'volleyball_indoor_6v6', 'volleyball_social_small_sided', 'grass_volleyball', 'volleyball_sitting',
    'cricket_test', 'cricket_odi', 'tennis_ball_cricket', 'swimming_lane_session', 'running_road', 'running_track',
    'running_cross_country_trail', 'road_cycling_group_ride', 'road_cycling_social_ride', 'road_cycling_training_ride');
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n <> 19 THEN RAISE EXCEPTION 'kan1149 rollback: the backup does not hold the 19 variants'; END IF;
  UPDATE public.games g SET sport_variant_id = b.old_variant_id FROM backup_variants_20261231.kan1149_games b WHERE b.id = g.id;
  UPDATE public.venue_spaces s SET sport_variant_keys = b.old_keys FROM backup_variants_20261231.kan1149_spaces b WHERE b.id = s.id;
  UPDATE public.venue_spaces s SET capacity = b.old_capacity
    FROM backup_variants_20261231.kan1149_spaces b WHERE b.id = s.id AND s.capacity IS DISTINCT FROM b.old_capacity;
  DROP TABLE backup_variants_20261231.kan1149_games, backup_variants_20261231.kan1149_spaces;
END
$body$;
