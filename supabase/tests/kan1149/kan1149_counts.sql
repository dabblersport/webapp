-- KAN-1149. Read only, one SELECT, safe on live before, between and after the files. One row per number: step, what, n.
WITH live(k) AS (VALUES ('football'), ('padel'), ('tennis'), ('badminton'), ('basketball'), ('volleyball'), ('cricket'), ('swimming'),
                        ('running'), ('road_cycling'), ('gym_training')),
gone(k) AS (VALUES ('football_street'), ('padel_mixed_doubles'), ('tennis_mixed_doubles'), ('badminton_mixed_doubles'),
  ('basketball_half_court'), ('volleyball_indoor_6v6'), ('volleyball_social_small_sided'), ('grass_volleyball'), ('volleyball_sitting'),
  ('cricket_test'), ('cricket_odi'), ('tennis_ball_cricket'), ('swimming_lane_session'), ('running_road'), ('running_track'),
  ('running_cross_country_trail'), ('road_cycling_group_ride'), ('road_cycling_social_ride'), ('road_cycling_training_ride')),
old(k) AS (VALUES ('beach_football'), ('beach_tennis'), ('street_basketball'), ('beach_volleyball'), ('open_water_swimming'), ('marathon'),
  ('trail_running'), ('cross_country_running'), ('sprinting'), ('race_walking'), ('mountain_biking'), ('track_cycling'),
  ('gravel_cycling'), ('bmx')),
v AS (SELECT x.*, s.sport_key FROM public.sport_variants x JOIN public.sports s ON s.id = x.sport_id),
sk AS (SELECT x.k FROM public.venue_spaces s CROSS JOIN LATERAL unnest(s.sport_variant_keys) AS x(k))
SELECT * FROM (
  SELECT 1 AS step, 'variants, all' AS what, count(*) AS n FROM v
  UNION ALL SELECT 1, 'variants of ' || l.k || ' (open)', count(v.id) FROM live l LEFT JOIN v ON v.sport_key = l.k AND v.is_active GROUP BY l.k
  UNION ALL SELECT 1, 'variants closed, live sports', count(*) FROM v JOIN live l ON l.k = v.sport_key WHERE NOT v.is_active
  UNION ALL SELECT 1, 'sports in racket_paddle', count(*) FROM public.sports WHERE category = 'racket_paddle'
  UNION ALL SELECT 1, 'sports in racket', count(*) FROM public.sports WHERE category = 'racket'
  UNION ALL SELECT 1, 'road_cycling named ' || name_en || ' / ' || name_ar, count(*) FROM public.sports WHERE sport_key = 'road_cycling' GROUP BY 2
  UNION ALL SELECT 2, 'retired variants left', count(*) FROM v JOIN gone g ON g.k = v.variant_key
  UNION ALL SELECT 2, 'games, all', count(*) FROM public.games
  UNION ALL SELECT 2, 'games without a variant', count(*) FROM public.games WHERE sport_variant_id IS NULL
  UNION ALL SELECT 2, 'games on ' || x.k, count(g.id) FROM (VALUES ('cricket_test'), ('cricket_t20')) x(k) LEFT JOIN v ON v.variant_key = x.k
              LEFT JOIN public.games g ON g.sport_variant_id = v.id GROUP BY x.k
  UNION ALL SELECT 2, 'series on a variant that is gone', count(*) FROM public.game_series s WHERE s.sport_variant_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM v WHERE v.id = s.sport_variant_id)
  UNION ALL SELECT 2, 'space keys, retired', count(*) FROM sk JOIN gone g ON g.k = sk.k
  UNION ALL SELECT 2, 'spaces with ' || x.k, count(sk.k) FROM (VALUES ('badminton_doubles'), ('basketball_triples'), ('cricket_t20')) x(k) LEFT JOIN sk ON sk.k = x.k GROUP BY x.k
  UNION ALL SELECT 2, 'space keys without a variant row', count(*) FROM sk WHERE NOT EXISTS (SELECT 1 FROM v WHERE v.variant_key = sk.k)
  UNION ALL SELECT 2, 'spaces, all', count(*) FROM public.venue_spaces
  UNION ALL SELECT 2, 'spaces with a capacity', count(capacity) FROM public.venue_spaces
  UNION ALL SELECT 2, 'sum of capacities', sum(capacity)::bigint FROM public.venue_spaces
  UNION ALL SELECT 3, 'sports, all', count(*) FROM public.sports
  UNION ALL SELECT 3, 'sports of the 14', count(*) FROM public.sports s JOIN old o ON o.k = s.sport_key
  UNION ALL SELECT 3, 'variants of the 14', count(*) FROM v JOIN old o ON o.k = v.sport_key
  UNION ALL SELECT 3, 'popularity rows by country, all', count(*) FROM public.sport_popularity_countries
  UNION ALL SELECT 3, 'popularity rows by region, all', count(*) FROM public.sport_popularity_regions
  UNION ALL SELECT 3, 'primary country rows, all', count(*) FROM public.sport_primary_sport_countries
  UNION ALL SELECT 3, 'profiles with an interest that is no sport row or one of the 14', count(*) FROM public.profiles p WHERE EXISTS (
              SELECT 1 FROM unnest(p.interests) AS i(id) LEFT JOIN public.sports s ON s.id = i.id WHERE s.id IS NULL OR s.sport_key IN (SELECT k FROM old))
) r ORDER BY step, what COLLATE "C";
