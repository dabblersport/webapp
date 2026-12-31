-- KAN-1149, file 3 of 3. Deletes 14 sports that became variants, with their 30 variants and their popularity rows (75 by
-- country, 40 by region, 7 primary countries), as the CEO approved. It needs file 0 only.
-- It first looks for the ids, keys and slugs of those sports, and the ids and keys of their variants, in every text, uuid, array
-- and json column outside the backup and system schemas, and in the functions and views of public. Any hit stops it.
-- One hit was known when this was written: public.profiles.interests of 1 profile lists track_cycling and trail_running. The CEO
-- was not asked about that when he approved. If he agrees, set c_clear_interests to true: those ids are then taken out of
-- interests (the old list is kept for the rollback; last_seen and updated_at of that profile move).
-- No BEGIN/COMMIT inside: send the file as it is through apply_migration. It is one statement, so it is all or nothing.

DO $body$
DECLARE
  c_clear_interests constant boolean := false;
  c_keys constant text[] := ARRAY['beach_football', 'beach_tennis', 'street_basketball', 'beach_volleyball', 'open_water_swimming',
    'marathon', 'trail_running', 'cross_country_running', 'sprinting', 'race_walking', 'mountain_biking', 'track_cycling',
    'gravel_cycling', 'bmx'];
  v_ids uuid[]; v_rx text; v_found text := ''; v_facts text; r record; n integer;
BEGIN
  PERFORM set_config('lock_timeout', '3s', true);
  IF to_regclass('backup_variants_20261231.sports') IS NULL THEN RAISE EXCEPTION 'kan1149: run file 0 (backup) first'; END IF;
  PERFORM 1 FROM public.sports s WHERE s.sport_key = ANY (c_keys) ORDER BY s.id FOR UPDATE;
  SELECT array_agg(s.id) INTO v_ids FROM public.sports s WHERE s.sport_key = ANY (c_keys) AND NOT s.is_active;
  PERFORM 1 FROM public.sport_variants v WHERE v.sport_id = ANY (v_ids) ORDER BY v.id FOR UPDATE;
  v_facts := concat_ws(' ', 'sports', cardinality(v_ids),
    'variants', (SELECT count(*) FROM public.sport_variants x WHERE x.sport_id = ANY (v_ids)),
    'countries', (SELECT count(*) FROM public.sport_popularity_countries x WHERE x.sport_id = ANY (v_ids)),
    'regions', (SELECT count(*) FROM public.sport_popularity_regions x WHERE x.sport_id = ANY (v_ids)),
    'primary countries', (SELECT count(*) FROM public.sport_primary_sport_countries x WHERE x.sport_id = ANY (v_ids)));
  IF v_facts IS DISTINCT FROM 'sports 14 variants 30 countries 75 regions 40 primary countries 7' THEN
    RAISE EXCEPTION 'kan1149: the live data moved, measure again. Found: %', v_facts;
  END IF;
  -- the rollback reads the backup, so it must hold these rows as they are now
  IF (SELECT count(*) FROM backup_variants_20261231.sports b JOIN public.sports s ON to_jsonb(s) = to_jsonb(b) WHERE s.id = ANY (v_ids)) <> 14
     OR (SELECT count(*) FROM backup_variants_20261231.sport_variants b JOIN public.sport_variants v ON to_jsonb(v) = to_jsonb(b)
          WHERE v.sport_id = ANY (v_ids)) <> 30 THEN
    RAISE EXCEPTION 'kan1149: one of these sports or variants changed since the backup';
  END IF;

  IF c_clear_interests THEN
    CREATE TABLE backup_variants_20261231.kan1149_interests AS
    SELECT p.id, p.interests AS old_interests,
           ARRAY(SELECT x.i FROM unnest(p.interests) WITH ORDINALITY AS x(i, o) WHERE x.i <> ALL (v_ids) ORDER BY x.o) AS new_interests
      FROM public.profiles p WHERE p.interests && v_ids;
    GET DIAGNOSTICS n = ROW_COUNT;
    IF n <> 1 THEN RAISE EXCEPTION 'kan1149: % profiles have one of these interests, expected 1', n; END IF;
    UPDATE public.profiles p SET interests = b.new_interests FROM backup_variants_20261231.kan1149_interests b WHERE b.id = p.id;
  END IF;

  -- Any other reference ------------------------------------------------------------------------------------------------
  SELECT '(' || string_agg(DISTINCT x.v, '|') || ')' INTO v_rx FROM (
    SELECT unnest(ARRAY[s.id::text, s.sport_key, s.slug]) AS v FROM public.sports s WHERE s.id = ANY (v_ids)
    UNION ALL SELECT unnest(ARRAY[v.id::text, v.variant_key]) FROM public.sport_variants v WHERE v.sport_id = ANY (v_ids)) x;
  FOR r IN
    SELECT c.oid::regclass::text AS t, a.attname AS col, y.typname IN ('text', 'varchar', 'bpchar', 'citext', 'uuid') AS plain
      FROM pg_class c JOIN pg_namespace s ON s.oid = c.relnamespace JOIN pg_attribute a ON a.attrelid = c.oid
      JOIN pg_type y ON y.oid = a.atttypid
     WHERE c.relkind IN ('r', 'p', 'm') AND NOT c.relispartition AND a.attnum > 0 AND NOT a.attisdropped
       AND y.typname IN ('text', 'varchar', 'bpchar', 'citext', 'uuid', 'json', 'jsonb', '_text', '_varchar', '_uuid')
       AND s.nspname !~ '^pg_|backup'
       AND s.nspname NOT IN ('information_schema', 'auth', 'storage', 'realtime', 'vault', 'net', 'graphql', 'cron', 'extensions', 'supabase_migrations')
       AND c.oid NOT IN ('public.sports'::regclass, 'public.sport_variants'::regclass, 'public.sport_popularity_countries'::regclass,
                         'public.sport_popularity_regions'::regclass, 'public.sport_primary_sport_countries'::regclass)
     ORDER BY 1, 2
  LOOP
    EXECUTE format('SELECT count(*) FROM %s x WHERE x.%I::text ~ $1', r.t, r.col) INTO n
      USING CASE WHEN r.plain THEN '^' || v_rx || '$' ELSE '(^|["{,])' || v_rx || '($|["},])' END;
    IF n > 0 THEN v_found := v_found || format(' %s.%s (%s rows)', r.t, r.col, n); END IF;
  END LOOP;
  SELECT v_found || coalesce(string_agg(' function ' || p.proname, ''), '') INTO v_found FROM pg_proc p
   WHERE p.pronamespace = 'public'::regnamespace AND p.prosrc ~ ('''' || v_rx || '''');
  SELECT v_found || coalesce(string_agg(' view ' || w.viewname, ''), '') INTO v_found FROM pg_views w
   WHERE w.schemaname = 'public' AND w.definition ~ ('''' || v_rx || '''');
  IF v_found <> '' THEN RAISE EXCEPTION 'kan1149: these sports are still used, nothing was deleted. Found:%', v_found; END IF;

  -- The change ---------------------------------------------------------------------------------------------------------
  DELETE FROM public.sport_popularity_countries x WHERE x.sport_id = ANY (v_ids);
  DELETE FROM public.sport_popularity_regions x WHERE x.sport_id = ANY (v_ids);
  DELETE FROM public.sport_primary_sport_countries x WHERE x.sport_id = ANY (v_ids);
  DELETE FROM public.sport_variants x WHERE x.sport_id = ANY (v_ids);
  DELETE FROM public.sports x WHERE x.id = ANY (v_ids);
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n <> 14 THEN RAISE EXCEPTION 'kan1149 result: % sports deleted, expected 14', n; END IF;
END
$body$;
