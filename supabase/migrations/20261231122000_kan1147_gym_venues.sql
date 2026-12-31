-- KAN-1147, file 3 of 4. Venues and spaces of hiit, yoga, functional_training, pilates, crossfit and powerlifting join gym.
--  * The 10 spaces with an old gym variant get {workout}; then the three old gym variants are deleted.
--  * Every venue with one of the six (listed, or as a space) gets gym_training added at the end of venues.sports.
--  * A space of one of the six becomes a gym space with its variant (powerlifting -> weightlifting), and keeps its old
--    sport in original_sport_id. Its old sub-variant keys (yoga_hatha, crossfit_open...) are replaced.
--  * A listed sport with no space of its own is added to the gym spaces of the venue: the ones that were gym already, or,
--    where there was none, the converted ones. Keys are kept, without repeats, in the order of c_order below.
--  * The 8 venues with no fitness space at all get one: "Fitness Area" / "منطقة اللياقة", without opening hours or price.
-- Capacity: trg_set_venue_space_capacity writes required_players (1) whenever sport_variant_keys is written, so the old
-- capacity is put back by a second UPDATE of capacity alone, which does not fire it. New spaces get NULL.
-- updated_at moves on every venue and space touched, and the rollback cannot bring it back.
-- What was there before, and which spaces are new, is kept in backup_gym_20261231.kan1147_spaces and .kan1147_venues;
-- the rollback reads those two tables. Writers of the two tables wait while this runs, readers do not.
-- No BEGIN/COMMIT inside: send the file as it is through apply_migration. It is one statement, so it is all or nothing.

DO $body$
DECLARE
  c_gym   constant uuid   := '91554c52-47b4-40e2-bf45-5f3b1e67f64a';
  c_order constant text[] := ARRAY['workout', 'weightlifting', 'functional_training', 'hiit', 'crossfit', 'yoga', 'pilates',
                                   'barre', 'zumba', 'aerobics'];
  c_six   constant text[] := ARRAY['functional_training', 'hiit', 'crossfit', 'yoga', 'pilates', 'powerlifting'];
  c_old   constant text[] := ARRAY['gym_strength_conditioning', 'gym_group_fitness', 'gym_testing'];
  v_facts text; v_kept text; n integer; m integer;
BEGIN
  PERFORM set_config('lock_timeout', '3s', true);
  LOCK TABLE public.venues, public.venue_spaces IN SHARE ROW EXCLUSIVE MODE;

  -- What this file was written for ------------------------------------------------------------------------------------
  IF to_regclass('backup_gym_20261231.kan1147_spaces') IS NOT NULL
     OR EXISTS (SELECT 1 FROM public.venue_spaces s WHERE s.original_sport_id IS NOT NULL) THEN
    RAISE EXCEPTION 'kan1147: this file has already run';
  END IF;
  IF (SELECT count(*) FROM public.sport_variants v WHERE v.sport_id = c_gym AND v.variant_key = ANY (c_order)) <> 10
     OR (SELECT count(*) FROM public.sport_variants v WHERE v.sport_id = c_gym AND v.variant_key = ANY (c_old)) <> 3 THEN
    RAISE EXCEPTION 'kan1147: the gym variants are not what this file was written for (run file 1 first)';
  END IF;
  -- the old variants are deleted below: games lose theirs silently (ON DELETE SET NULL) and series have no foreign key
  IF EXISTS (SELECT 1 FROM (SELECT sport_variant_id FROM public.games UNION ALL SELECT sport_variant_id FROM public.game_series) g
               JOIN public.sport_variants v ON v.id = g.sport_variant_id WHERE v.sport_id = c_gym AND v.variant_key = ANY (c_old)) THEN
    RAISE EXCEPTION 'kan1147: a game or series uses an old gym variant';
  END IF;
  SELECT concat_ws(' ', 'gym spaces', count(*) FILTER (WHERE s.sport_id = c_gym),
                   'old gym variants', count(*) FILTER (WHERE s.sport_id = c_gym AND s.sport_variant_keys && c_old),
                   'other keys', count(*) FILTER (WHERE s.sport_id = c_gym AND NOT s.sport_variant_keys <@ c_old),
                   'null keys', count(*) FILTER (WHERE (s.sport_id = c_gym OR p.sport_key = ANY (c_six)) AND s.sport_variant_keys IS NULL),
                   'six', count(*) FILTER (WHERE p.sport_key = ANY (c_six)),
                   'old variants elsewhere', count(*) FILTER (WHERE s.sport_id <> c_gym AND s.sport_variant_keys && c_old))
    INTO v_facts FROM public.venue_spaces s JOIN public.sports p ON p.id = s.sport_id;
  v_facts := v_facts || ' venues with six ' || (SELECT count(*) FROM public.venues v WHERE v.sports && c_six
        OR EXISTS (SELECT 1 FROM public.venue_spaces s JOIN public.sports p ON p.id = s.sport_id
                    WHERE s.venue_id = v.id AND p.sport_key = ANY (c_six)));
  IF v_facts IS DISTINCT FROM 'gym spaces 329 old gym variants 10 other keys 0 null keys 0 six 114 old variants elsewhere 0 venues with six 172' THEN
    RAISE EXCEPTION 'kan1147: the live data moved, measure again. Found: %', v_facts;
  END IF;
  -- capacity, price and everything else that must not move
  SELECT md5(string_agg(concat_ws('|', s.id, coalesce(s.capacity::text, 'null'), coalesce(s.price_per_hour::text, 'null'), s.is_active, s.indoor,
                                  s.name_en, s.name_ar, s.surface_key, s.joining_rule, s.venue_id), E'\n' ORDER BY s.id))
    INTO v_kept FROM public.venue_spaces s;
  SELECT count(*) INTO m FROM public.venue_spaces;

  -- The plan, which is also the record for the rollback ----------------------------------------------------------------
  CREATE TABLE backup_gym_20261231.kan1147_venues AS
  SELECT v.id, v.sports AS old_sports, coalesce(v.sports, '{}') || ARRAY['gym_training'] AS new_sports
    FROM public.venues v
   WHERE NOT coalesce(v.sports, '{}') @> ARRAY['gym_training']
     AND (v.sports && c_six OR EXISTS (SELECT 1 FROM public.venue_spaces s JOIN public.sports p ON p.id = s.sport_id
                                        WHERE s.venue_id = v.id AND p.sport_key = ANY (c_six)));

  CREATE TABLE backup_gym_20261231.kan1147_spaces AS
  WITH fit AS (  -- every gym space and every space of the six, with the keys it brings
    SELECT s.id, s.venue_id, s.sport_id, s.sport_variant_keys, s.capacity, p.sport_key,
           s.sport_id = c_gym AS was_gym,
           CASE WHEN s.sport_id = c_gym THEN CASE WHEN s.sport_variant_keys && c_old THEN ARRAY['workout'] ELSE '{}' END
                WHEN p.sport_key = 'powerlifting' THEN ARRAY['weightlifting'] ELSE ARRAY[p.sport_key] END AS own
      FROM public.venue_spaces s JOIN public.sports p ON p.id = s.sport_id
     WHERE s.sport_id = c_gym OR p.sport_key = ANY (c_six)
  ), missing AS (  -- listed, but no space of that sport at the venue
    SELECT v.id AS venue_id, array_agg(CASE l.k WHEN 'powerlifting' THEN 'weightlifting' ELSE l.k END) AS keys
      FROM public.venues v CROSS JOIN LATERAL unnest(v.sports) AS l(k)
     WHERE l.k = ANY (c_six) AND NOT EXISTS (SELECT 1 FROM fit f WHERE f.venue_id = v.id AND f.sport_key = l.k)
     GROUP BY v.id
  ), planned AS (
    SELECT f.id, f.venue_id, f.sport_id AS old_sport_id, f.sport_variant_keys AS old_keys, f.capacity AS old_capacity,
           ARRAY(SELECT o.k FROM unnest(c_order) WITH ORDINALITY AS o(k, i)
                  WHERE o.k = ANY (f.own || CASE WHEN f.was_gym
                          OR NOT EXISTS (SELECT 1 FROM fit g WHERE g.venue_id = f.venue_id AND g.was_gym)
                        THEN coalesce(x.keys, '{}') ELSE '{}' END)
                  ORDER BY o.i) AS new_keys, false AS is_new
      FROM fit f LEFT JOIN missing x ON x.venue_id = f.venue_id
    UNION ALL
    SELECT gen_random_uuid(), x.venue_id, NULL, NULL, NULL,
           ARRAY(SELECT o.k FROM unnest(c_order) WITH ORDINALITY AS o(k, i) WHERE o.k = ANY (x.keys) ORDER BY o.i), true
      FROM missing x WHERE NOT EXISTS (SELECT 1 FROM fit f WHERE f.venue_id = x.venue_id)
  )
  SELECT * FROM planned p
   WHERE p.is_new OR p.old_sport_id <> c_gym OR p.old_keys IS DISTINCT FROM p.new_keys;

  IF (SELECT count(*) FROM backup_gym_20261231.kan1147_spaces b WHERE b.is_new) <> 8 THEN
    RAISE EXCEPTION 'kan1147: expected 8 venues without a fitness space';
  END IF;

  -- The change ---------------------------------------------------------------------------------------------------------
  UPDATE public.venues v SET sports = b.new_sports FROM backup_gym_20261231.kan1147_venues b WHERE b.id = v.id;

  UPDATE public.venue_spaces s
     SET sport_id = c_gym, sport_variant_keys = b.new_keys,
         original_sport_id = CASE WHEN b.old_sport_id <> c_gym THEN b.old_sport_id END
    FROM backup_gym_20261231.kan1147_spaces b WHERE b.id = s.id AND NOT b.is_new;

  INSERT INTO public.venue_spaces (id, venue_id, name_en, name_ar, sport_id, sport_variant_keys, surface_key, indoor)
  SELECT b.id, b.venue_id, 'Fitness Area', 'منطقة اللياقة', c_gym, b.new_keys,
         (SELECT x.surface_key FROM public.sport_variants x WHERE x.variant_key = b.new_keys[1]),
         -- indoor like the other spaces of the venue; where those are outdoor (PadelX: padel courts) it is not known
         (SELECT NULLIF(bool_or(o.indoor), false) FROM public.venue_spaces o WHERE o.venue_id = b.venue_id AND o.is_active)
    FROM backup_gym_20261231.kan1147_spaces b WHERE b.is_new;

  UPDATE public.venue_spaces s SET capacity = b.old_capacity
    FROM backup_gym_20261231.kan1147_spaces b WHERE b.id = s.id AND s.capacity IS DISTINCT FROM b.old_capacity;

  DELETE FROM public.sport_variants v WHERE v.sport_id = c_gym AND v.variant_key = ANY (c_old);

  -- Result -------------------------------------------------------------------------------------------------------------
  IF (SELECT md5(string_agg(concat_ws('|', s.id, coalesce(s.capacity::text, 'null'), coalesce(s.price_per_hour::text, 'null'), s.is_active, s.indoor,
                                      s.name_en, s.name_ar, s.surface_key, s.joining_rule, s.venue_id), E'\n' ORDER BY s.id))
        FROM public.venue_spaces s WHERE NOT EXISTS (SELECT 1 FROM backup_gym_20261231.kan1147_spaces b WHERE b.id = s.id AND b.is_new))
       IS DISTINCT FROM v_kept THEN
    RAISE EXCEPTION 'kan1147 result: a capacity, price or another column of an existing space moved';
  END IF;
  IF (SELECT count(*) FROM public.venue_spaces) <> m + 8
     OR EXISTS (SELECT 1 FROM public.venue_spaces s JOIN backup_gym_20261231.kan1147_spaces b ON b.id = s.id AND b.is_new
                 WHERE s.capacity IS NOT NULL OR NOT s.is_active) THEN
    RAISE EXCEPTION 'kan1147 result: the new spaces are wrong';
  END IF;
  IF (SELECT array_agg(v.variant_key ORDER BY array_position(c_order, v.variant_key)) FROM public.sport_variants v
       WHERE v.sport_id = c_gym AND v.is_active) IS DISTINCT FROM c_order THEN
    RAISE EXCEPTION 'kan1147 result: gym does not have exactly the 10 variants';
  END IF;
  SELECT count(*) INTO n FROM public.venue_spaces s JOIN public.sports p ON p.id = s.sport_id
   WHERE p.sport_key = ANY (c_six) OR (s.sport_id = c_gym AND NOT s.sport_variant_keys <@ c_order);
  IF n <> 0 THEN RAISE EXCEPTION 'kan1147 result: % spaces still have an old sport or an old variant', n; END IF;
  SELECT count(*) INTO n FROM public.venues v CROSS JOIN LATERAL unnest(v.sports) AS l(k)
   WHERE l.k = ANY (c_six) AND (NOT v.sports @> ARRAY['gym_training'] OR NOT EXISTS (
         SELECT 1 FROM public.venue_spaces s WHERE s.venue_id = v.id AND s.sport_id = c_gym AND (s.is_active OR NOT v.is_active)
            AND CASE l.k WHEN 'powerlifting' THEN 'weightlifting' ELSE l.k END = ANY (s.sport_variant_keys)));
  IF n <> 0 THEN RAISE EXCEPTION 'kan1147 result: % listed sports have no gym space with their variant', n; END IF;
  IF EXISTS (SELECT 1 FROM backup_gym_20261231.kan1147_venues b JOIN public.venues v ON v.id = b.id
              WHERE NOT v.sports @> coalesce(b.old_sports, '{}')) THEN
    RAISE EXCEPTION 'kan1147 result: a venue lost a sport';
  END IF;
END
$body$;
