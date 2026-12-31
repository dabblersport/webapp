-- KAN-1147, file 1 of 4. The catalogue side of "Gym & Fitness is one sport with 10 variants".
-- Adds sports.short_name_en/_ar, sport_variants.search_aliases and venue_spaces.original_sport_id (all empty), the 10
-- variants of gym_training and the aliases gym / جيم. The three old gym variants stay until file 3 has moved their spaces.
-- trgfn_validate_venue_sports_on_change: an UPDATE is now checked only for keys the venue did not already have, so a
-- venue that still lists a retired sport (hiit, yoga...) can be edited. INSERT still checks every key.
-- v_venues_with_sports has one row per venue, sport and indoor value. File 3 turns fitness spaces into gym spaces, which
-- would list two more venues (Elevation Fitness, KO8 Fitness) twice under gym. A converted space whose venue already has
-- a gym row with another indoor value therefore adds no row. Nothing changes in the view until file 3 has run.
-- No BEGIN/COMMIT inside: send the file as it is through apply_migration.

SET LOCAL lock_timeout = '3s';

DO $guard$
BEGIN
  IF (SELECT array_agg(s.name_en || '/' || s.name_ar) FROM public.sports s
       WHERE s.id = '91554c52-47b4-40e2-bf45-5f3b1e67f64a' AND s.sport_key = 'gym_training' AND s.is_active)
       IS DISTINCT FROM ARRAY['Gym/الجيم'] THEN
    RAISE EXCEPTION 'kan1147: gym_training is not what this file was written for';
  END IF;
  IF (SELECT array_agg(v.variant_key ORDER BY v.variant_key COLLATE "C") FROM public.sport_variants v
       WHERE v.sport_id = '91554c52-47b4-40e2-bf45-5f3b1e67f64a')
       IS DISTINCT FROM ARRAY['gym_group_fitness', 'gym_strength_conditioning', 'gym_testing'] THEN
    RAISE EXCEPTION 'kan1147: the gym variants are not what this file was written for';
  END IF;
  IF EXISTS (SELECT 1 FROM public.sport_variants v WHERE v.variant_key IN ('workout', 'weightlifting',
        'functional_training', 'hiit', 'crossfit', 'yoga', 'pilates', 'barre', 'zumba', 'aerobics')) THEN
    RAISE EXCEPTION 'kan1147: one of the new variant keys is already taken';
  END IF;
  IF EXISTS (SELECT 1 FROM public.sport_aliases a WHERE a.alias_key IN ('gym', 'جيم')) THEN
    RAISE EXCEPTION 'kan1147: the alias gym or جيم already exists';
  END IF;
  IF (SELECT md5(p.prosrc) FROM pg_proc p WHERE p.oid = 'public.trgfn_validate_venue_sports_on_change()'::regprocedure)
       IS DISTINCT FROM '7f9fcb06c9de705c172a69abb4288243' THEN
    RAISE EXCEPTION 'kan1147: trgfn_validate_venue_sports_on_change changed, re-author from pg_get_functiondef';
  END IF;
END
$guard$;

ALTER TABLE public.sports ADD COLUMN short_name_en text, ADD COLUMN short_name_ar text;
COMMENT ON COLUMN public.sports.short_name_en IS 'KAN-1147. Name for tight places; NULL means use name_en.';
COMMENT ON COLUMN public.sports.short_name_ar IS 'KAN-1147. Name for tight places; NULL means use name_ar.';

ALTER TABLE public.sport_variants ADD COLUMN search_aliases text[] NOT NULL DEFAULT '{}';
COMMENT ON COLUMN public.sport_variants.search_aliases IS 'KAN-1147. Other words people type for this variant. No function reads it yet.';

ALTER TABLE public.venue_spaces ADD COLUMN original_sport_id uuid;
ALTER TABLE public.venue_spaces ADD CONSTRAINT venue_spaces_original_sport_id_fkey
  FOREIGN KEY (original_sport_id) REFERENCES public.sports(id);
COMMENT ON COLUMN public.venue_spaces.original_sport_id IS 'KAN-1147. The sport of the space before it became a gym_training space; NULL when it was not converted.';

INSERT INTO public.sport_variants (sport_id, variant_key, name_en, name_ar, required_players, players_per_side,
                                   is_indoor, is_outdoor, is_active, surface_key, search_aliases)
SELECT '91554c52-47b4-40e2-bf45-5f3b1e67f64a', n.k, n.en, n.ar, 1, 1, true, n.outdoor, true, n.surface, n.aliases
  FROM (VALUES
  ('workout',             'Workout',             'تمرين',         true,  'gym_floor',   ARRAY['calisthenics', 'street workout']),
  ('weightlifting',       'Weightlifting',       'رفع أثقال',     false, 'gym_floor',   ARRAY['powerlifting', 'bodybuilding']),
  ('functional_training', 'Functional Training', 'تدريب وظيفي',   false, 'gym_floor',   '{}'::text[]),
  ('hiit',                'HIIT',                'هيت',           false, 'gym_floor',   '{}'),
  ('crossfit',            'CrossFit',            'كروس فيت',      false, 'gym_floor',   '{}'),
  ('yoga',                'Yoga',                'يوجا',          true,  'yoga_studio', '{}'),
  ('pilates',             'Pilates',             'بيلاتس',        false, 'yoga_studio', '{}'),
  ('barre',               'Barre',               'بار',           false, 'yoga_studio', '{}'),
  ('zumba',               'Zumba',               'زومبا',         false, 'gym_floor',   '{}'),
  ('aerobics',            'Aerobics',            'أيروبكس',       false, 'gym_floor',   '{}')
  ) AS n(k, en, ar, outdoor, surface, aliases);

INSERT INTO public.sport_aliases (alias_key, sport_id)
VALUES ('gym', '91554c52-47b4-40e2-bf45-5f3b1e67f64a'), ('جيم', '91554c52-47b4-40e2-bf45-5f3b1e67f64a');

CREATE OR REPLACE FUNCTION public.trgfn_validate_venue_sports_on_change()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE v_kept text[] := '{}';
BEGIN
  IF TG_OP = 'UPDATE' THEN
    IF NEW.sports IS NOT DISTINCT FROM OLD.sports THEN RETURN NEW; END IF;
    v_kept := COALESCE(OLD.sports, '{}');  -- KAN-1147: a retired sport the venue already lists may stay
  END IF;
  IF NEW.sports IS NOT NULL AND array_length(NEW.sports,1) IS NOT NULL THEN
    IF EXISTS (
       SELECT 1
       FROM unnest(NEW.sports) AS requested(sport_key)
       LEFT JOIN public.sports existing ON existing.sport_key = requested.sport_key
       WHERE (existing.sport_key IS NULL OR existing.is_active IS DISTINCT FROM true)
         AND (requested.sport_key = ANY (v_kept)) IS NOT TRUE
    ) THEN
       RAISE EXCEPTION USING errcode='23514', message='Only active catalog sports may be newly assigned to venues';
    END IF;
  END IF;
  RETURN NEW;
END;
$function$;

DO $view$
DECLARE
  v_path text := current_setting('search_path');
  v_def  text;
  v_mark constant text := E'\n  GROUP BY v.id, vs.sport_id, ';
BEGIN
  -- pg_get_viewdef writes names relative to search_path, so fix it for the md5
  PERFORM set_config('search_path', 'public, extensions', true);
  v_def := pg_get_viewdef('public.v_venues_with_sports'::regclass);
  IF md5(v_def) <> '0a91a1fa6af80c4e2f1038aab5902820' OR position(v_mark IN v_def) = 0 THEN
    RAISE EXCEPTION 'kan1147: v_venues_with_sports changed, re-author from pg_get_viewdef';
  END IF;
  EXECUTE 'CREATE OR REPLACE VIEW public.v_venues_with_sports WITH (security_invoker = true) AS '
    || replace(v_def, v_mark, $where$
  WHERE NOT (vs.original_sport_id IS NOT NULL AND EXISTS (
        SELECT 1 FROM public.venue_spaces o
         WHERE o.venue_id = vs.venue_id AND o.sport_id = vs.sport_id AND o.is_active
           AND o.indoor IS DISTINCT FROM vs.indoor
           AND (o.original_sport_id IS NULL OR o.indoor IS TRUE)))$where$ || v_mark);
  PERFORM set_config('search_path', v_path, true);
END
$view$;

DO $guard$
BEGIN
  IF (SELECT count(*) FROM public.sport_variants v JOIN public.surface_catalog c ON c.key = v.surface_key
       WHERE v.sport_id = '91554c52-47b4-40e2-bf45-5f3b1e67f64a' AND v.is_active AND v.required_players = 1
         AND v.players_per_side = 1 AND v.variant_key NOT LIKE 'gym\_%') <> 10 THEN
    RAISE EXCEPTION 'kan1147 result: not exactly 10 new gym variants';
  END IF;
  IF (SELECT count(*) FROM public.sports s WHERE s.sport_key IN ('dance_fitness', 'stretching_mobility', 'personal_training')
         AND NOT s.is_active) <> 3
     OR EXISTS (SELECT 1 FROM public.sport_variants v WHERE v.sport_id = '91554c52-47b4-40e2-bf45-5f3b1e67f64a'
                  AND v.variant_key IN ('dance_fitness', 'stretching_mobility', 'personal_training')) THEN
    RAISE EXCEPTION 'kan1147 result: dance_fitness, stretching_mobility and personal_training must stay inactive, without a variant';
  END IF;
  IF (SELECT md5(p.prosrc) FROM pg_proc p WHERE p.oid = 'public.trgfn_validate_venue_sports_on_change()'::regprocedure)
       IS DISTINCT FROM '77a7e02fd330ccc308762fa432de2b3a' THEN
    RAISE EXCEPTION 'kan1147 result: trgfn_validate_venue_sports_on_change is not what this file was written for';
  END IF;
END
$guard$;
