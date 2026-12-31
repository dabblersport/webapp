-- Rollback of 20261231122000_kan1147_gym_venues.sql. Run before the rollback of file 1; files 2 and 4 do not matter.
-- Puts back venues.sports, and sport_id, sport_variant_keys and capacity of the spaces that file 3 touched, removes the 8
-- new spaces and restores the three old gym variants with their ids from backup_gym_20261231.sport_variants.
-- It stops, changing nothing, if one of those values was edited since, or if a new space is in use: look at that first.
-- updated_at stays at the time of the rollback.

DO $body$
DECLARE
  c_gym constant uuid   := '91554c52-47b4-40e2-bf45-5f3b1e67f64a';
  c_old constant text[] := ARRAY['gym_strength_conditioning', 'gym_group_fitness', 'gym_testing'];
  r record; n integer;
BEGIN
  PERFORM set_config('lock_timeout', '3s', true);
  LOCK TABLE public.venues, public.venue_spaces IN SHARE ROW EXCLUSIVE MODE;
  IF to_regclass('backup_gym_20261231.kan1147_spaces') IS NULL OR to_regclass('backup_gym_20261231.kan1147_venues') IS NULL THEN
    RAISE EXCEPTION 'kan1147 rollback: file 3 has not run';
  END IF;
  SELECT count(*) INTO n FROM backup_gym_20261231.kan1147_venues b LEFT JOIN public.venues v ON v.id = b.id
   WHERE v.sports IS DISTINCT FROM b.new_sports;
  IF n <> 0 THEN RAISE EXCEPTION 'kan1147 rollback: % venues had their sports edited since', n; END IF;
  SELECT count(*) INTO n FROM backup_gym_20261231.kan1147_spaces b LEFT JOIN public.venue_spaces s ON s.id = b.id
   WHERE (s.sport_id, s.sport_variant_keys, s.capacity) IS DISTINCT FROM (c_gym, b.new_keys, b.old_capacity);
  IF n <> 0 THEN RAISE EXCEPTION 'kan1147 rollback: % spaces were edited since', n; END IF;
  SELECT count(*) INTO n FROM public.venue_spaces s WHERE s.sport_variant_keys && ARRAY['workout', 'barre', 'zumba', 'aerobics', 'weightlifting',
           'functional_training', 'hiit', 'crossfit', 'yoga', 'pilates']
     AND NOT EXISTS (SELECT 1 FROM backup_gym_20261231.kan1147_spaces b WHERE b.id = s.id);
  IF n <> 0 THEN RAISE EXCEPTION 'kan1147 rollback: % other spaces use the new variants by now', n; END IF;
  -- Deleting a space cascades into its bookings, prices and hours: refuse if any row anywhere points at a new one.
  FOR r IN SELECT c.conrelid::regclass AS t, a.attname AS col
             FROM pg_constraint c JOIN pg_attribute a ON a.attrelid = c.conrelid AND a.attnum = c.conkey[1]
            WHERE c.contype = 'f' AND c.confrelid = 'public.venue_spaces'::regclass LOOP
    EXECUTE format('SELECT count(*) FROM %s x JOIN backup_gym_20261231.kan1147_spaces b ON b.id = x.%I AND b.is_new', r.t, r.col) INTO n;
    IF n <> 0 THEN RAISE EXCEPTION 'kan1147 rollback: % rows of % use a new Fitness Area', n, r.t; END IF;
  END LOOP;

  INSERT INTO public.sport_variants (id, sport_id, variant_key, name_en, name_ar, required_players, players_per_side, is_indoor,
                                     is_outdoor, is_active, created_at, updated_at, surface_key, rule_hint)
  SELECT v.id, v.sport_id, v.variant_key, v.name_en, v.name_ar, v.required_players, v.players_per_side, v.is_indoor,
         v.is_outdoor, v.is_active, v.created_at, v.updated_at, v.surface_key, v.rule_hint
    FROM backup_gym_20261231.sport_variants v WHERE v.sport_id = c_gym AND v.variant_key = ANY (c_old);
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n <> 3 THEN RAISE EXCEPTION 'kan1147 rollback: the backup does not hold the three old variants'; END IF;

  DELETE FROM public.venue_spaces s USING backup_gym_20261231.kan1147_spaces b WHERE b.id = s.id AND b.is_new;
  -- trg_block_inactive_sport_venue_spaces refuses a change to an inactive sport, and the old sports are inactive
  ALTER TABLE public.venue_spaces DISABLE TRIGGER trg_block_inactive_sport_venue_spaces;
  UPDATE public.venue_spaces s SET sport_id = b.old_sport_id, sport_variant_keys = b.old_keys, original_sport_id = NULL
    FROM backup_gym_20261231.kan1147_spaces b WHERE b.id = s.id;
  ALTER TABLE public.venue_spaces ENABLE TRIGGER trg_block_inactive_sport_venue_spaces;
  UPDATE public.venue_spaces s SET capacity = b.old_capacity
    FROM backup_gym_20261231.kan1147_spaces b WHERE b.id = s.id AND s.capacity IS DISTINCT FROM b.old_capacity;
  UPDATE public.venues v SET sports = b.old_sports FROM backup_gym_20261231.kan1147_venues b WHERE b.id = v.id;

  IF EXISTS (SELECT 1 FROM backup_gym_20261231.kan1147_spaces b JOIN public.venue_spaces s ON s.id = b.id
              WHERE (s.sport_id, s.sport_variant_keys, s.capacity) IS DISTINCT FROM (b.old_sport_id, b.old_keys, b.old_capacity))
     OR EXISTS (SELECT 1 FROM public.venue_spaces s WHERE s.original_sport_id IS NOT NULL) THEN
    RAISE EXCEPTION 'kan1147 rollback result: the spaces are not what they were';
  END IF;
  DROP TABLE backup_gym_20261231.kan1147_spaces, backup_gym_20261231.kan1147_venues;
END
$body$;
