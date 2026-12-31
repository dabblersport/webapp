-- KAN-1147. Read only, one SELECT, safe on live before, between and after the four files (it reads the new columns through
-- to_jsonb, so it also runs while they do not exist). One row per number: step, what, n.
WITH six(k) AS (VALUES ('functional_training'), ('hiit'), ('crossfit'), ('yoga'), ('pilates'), ('powerlifting')),
g AS (SELECT s.*, to_jsonb(s) AS j FROM public.sports s WHERE s.sport_key = 'gym_training'),
sp AS (SELECT s.*, p.sport_key, v.is_active AS venue_active, to_jsonb(s)->>'original_sport_id' AS original_sport_id_text
         FROM public.venue_spaces s JOIN public.sports p ON p.id = s.sport_id JOIN public.venues v ON v.id = s.venue_id),
ven AS (SELECT v.id, v.sports, coalesce(v.sports, '{}') @> ARRAY['gym_training'] AS gym, v.sports && ARRAY(SELECT k FROM six) AS lists_six,
               EXISTS (SELECT 1 FROM sp WHERE sp.venue_id = v.id AND sp.sport_key IN (SELECT k FROM six)) AS space_six,
               EXISTS (SELECT 1 FROM sp WHERE sp.venue_id = v.id AND sp.sport_key = 'gym_training') AS gym_space
          FROM public.venues v),
cls AS (SELECT 'classes' AS t, p.sport_key, to_jsonb(k)->>'variant_key' AS vk FROM public.classes k JOIN public.sports p ON p.id = k.sport_id
        UNION ALL SELECT 'courses', p.sport_key, to_jsonb(k)->>'variant_key' FROM public.courses k JOIN public.sports p ON p.id = k.sport_id)
SELECT * FROM (
  SELECT 1 AS step, 'gym names: ' || concat_ws(' | ', g.name_en, g.name_ar, coalesce(g.j->>'short_name_en', '-'), coalesce(g.j->>'short_name_ar', '-')) AS what, count(*) AS n FROM g GROUP BY 2
  UNION ALL SELECT 1, 'sports with a short name', count(*) FROM public.sports s WHERE to_jsonb(s)->>'short_name_en' IS NOT NULL OR to_jsonb(s)->>'short_name_ar' IS NOT NULL
  UNION ALL SELECT 1, 'aliases of gym', count(*) FROM public.sport_aliases a JOIN g ON g.id = a.sport_id
  UNION ALL SELECT 1, 'aliases, all', count(*) FROM public.sport_aliases
  UNION ALL SELECT 2, 'variants, all', count(*) FROM public.sport_variants
  UNION ALL SELECT 2, 'variants of gym, active', count(*) FROM public.sport_variants v JOIN g ON g.id = v.sport_id WHERE v.is_active
  UNION ALL SELECT 2, 'variants of gym with search aliases', count(*) FROM public.sport_variants v JOIN g ON g.id = v.sport_id WHERE jsonb_array_length(coalesce(to_jsonb(v)->'search_aliases', '[]')) > 0
  UNION ALL SELECT 3, 'old gym variants left', count(*) FROM public.sport_variants v WHERE v.variant_key IN ('gym_strength_conditioning', 'gym_group_fitness', 'gym_testing')
  UNION ALL SELECT 3, 'spaces with an old gym variant', count(*) FROM sp WHERE sp.sport_variant_keys && ARRAY['gym_strength_conditioning', 'gym_group_fitness', 'gym_testing']
  UNION ALL SELECT 4, 'venues, all', count(*) FROM ven
  UNION ALL SELECT 4, 'venues that list gym', count(*) FROM ven WHERE gym
  UNION ALL SELECT 4, 'venues with one of the six (listed or space)', count(*) FROM ven WHERE lists_six OR space_six
  UNION ALL SELECT 4, 'venues that list one of the six, without gym', count(*) FROM ven WHERE lists_six AND NOT gym
  UNION ALL SELECT 4, 'venues with one of the six and no fitness space', count(*) FROM ven WHERE lists_six AND NOT space_six AND NOT gym_space
  UNION ALL SELECT 4, 'sport entries in venues.sports, without gym', sum(cardinality(sports))::bigint - count(*) FILTER (WHERE gym) FROM ven
  UNION ALL SELECT 4, 'spaces, all', count(*) FROM sp
  UNION ALL SELECT 4, 'spaces of ' || x.k, count(sp.id) FROM (SELECT k FROM six UNION ALL SELECT 'gym_training') x LEFT JOIN sp ON sp.sport_key = x.k GROUP BY x.k
  UNION ALL SELECT 4, 'gym spaces without a variant', count(*) FROM sp WHERE sp.sport_key = 'gym_training' AND coalesce(cardinality(sp.sport_variant_keys), 0) = 0
  UNION ALL SELECT 4, 'gym spaces with ' || v.variant_key, count(sp.id) FROM public.sport_variants v JOIN g ON g.id = v.sport_id
              LEFT JOIN sp ON sp.sport_key = 'gym_training' AND sp.sport_variant_keys @> ARRAY[v.variant_key] GROUP BY v.variant_key
  UNION ALL SELECT 4, 'spaces converted (original_sport_id)', count(sp.original_sport_id_text) FROM sp
  UNION ALL SELECT 4, 'spaces named Fitness Area / منطقة اللياقة', count(*) FROM sp WHERE sp.name_en = 'Fitness Area' AND sp.name_ar = 'منطقة اللياقة'
  UNION ALL SELECT 4, 'spaces with a capacity', count(sp.capacity) FROM sp
  UNION ALL SELECT 4, 'sum of capacities', sum(sp.capacity)::bigint FROM sp
  UNION ALL SELECT 4, 'spaces with a price', count(sp.price_per_hour) FROM sp
  UNION ALL SELECT 4, 'sum of prices, in fils', (sum(sp.price_per_hour) * 100)::bigint FROM sp
  UNION ALL SELECT 4, 'gym venues in v_venues_with_sports', count(DISTINCT w.id) FROM public.v_venues_with_sports w JOIN g ON g.id = w.sport_id
  UNION ALL SELECT 4, 'gym venues twice in v_venues_with_sports', count(*) FROM (SELECT w.id FROM public.v_venues_with_sports w JOIN g ON g.id = w.sport_id GROUP BY w.id HAVING count(*) > 1) d
  UNION ALL SELECT 5, 'dance_fitness, stretching_mobility, personal_training: active', count(*) FROM public.sports s WHERE s.is_active AND s.sport_key IN ('dance_fitness', 'stretching_mobility', 'personal_training')
  UNION ALL SELECT 6, 'gym ' || x.t || ' with a variant', count(c.vk) FROM (VALUES ('classes'), ('courses')) x(t) LEFT JOIN cls c ON c.t = x.t AND c.sport_key = 'gym_training' GROUP BY x.t
  UNION ALL SELECT 6, 'gym ' || x.t || ' without a variant', count(c.t) FROM (VALUES ('classes'), ('courses')) x(t) LEFT JOIN cls c ON c.t = x.t AND c.sport_key = 'gym_training' AND c.vk IS NULL GROUP BY x.t
  UNION ALL SELECT 6, 'other sports: classes and courses with a variant', count(*) FROM cls WHERE sport_key <> 'gym_training' AND vk IS NOT NULL
) r ORDER BY step, what COLLATE "C";
