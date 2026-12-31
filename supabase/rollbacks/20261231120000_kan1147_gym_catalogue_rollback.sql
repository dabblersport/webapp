-- Rollback of 20261231120000_kan1147_gym_catalogue.sql. Run last, after the rollbacks of files 4, 3 and 2.

SET LOCAL lock_timeout = '3s';

DO $guard$
BEGIN
  IF to_regclass('backup_gym_20261231.kan1147_spaces') IS NOT NULL
     OR EXISTS (SELECT 1 FROM information_schema.columns c WHERE c.table_schema = 'public'
                  AND c.table_name IN ('classes', 'courses') AND c.column_name = 'variant_key')
     OR EXISTS (SELECT 1 FROM public.sports s WHERE s.short_name_en IS NOT NULL OR s.short_name_ar IS NOT NULL) THEN
    RAISE EXCEPTION 'kan1147 rollback: roll back files 4, 3 and 2 first';
  END IF;
  IF (SELECT md5(p.prosrc) FROM pg_proc p WHERE p.oid = 'public.trgfn_validate_venue_sports_on_change()'::regprocedure)
       IS DISTINCT FROM '77a7e02fd330ccc308762fa432de2b3a' THEN
    RAISE EXCEPTION 'kan1147 rollback: trgfn_validate_venue_sports_on_change changed, re-author from pg_get_functiondef';
  END IF;
  IF EXISTS (SELECT 1 FROM (SELECT sport_variant_id FROM public.games UNION ALL SELECT sport_variant_id FROM public.game_series) g
               JOIN public.sport_variants v ON v.id = g.sport_variant_id
              WHERE v.sport_id = '91554c52-47b4-40e2-bf45-5f3b1e67f64a' AND v.variant_key NOT LIKE 'gym\_%') THEN
    RAISE EXCEPTION 'kan1147 rollback: a game or series uses a new gym variant';
  END IF;
END
$guard$;

CREATE OR REPLACE VIEW public.v_venues_with_sports WITH (security_invoker = true) AS
 SELECT v.id,
    vs.sport_id,
    v.name_en,
    v.name_ar,
    a.city,
    COALESCE(a.name, v.area) AS area,
    v.is_active,
    vs.indoor AS is_indoor,
    min(vs.price_per_hour) AS price_per_hour,
    v.lat AS latitude,
    v.lng AS longitude,
    v.address_en AS address,
    v.phone AS phone_number,
    v.description_en AS description,
    v.amenities,
    v.app_rating AS composite_score,
    v.created_at,
    ( SELECT p.url
           FROM venue_photos p
          WHERE (p.venue_id = v.id)
          ORDER BY p.sort_order, p.created_at
         LIMIT 1) AS cover_url,
    ( SELECT r.composite_score
           FROM venue_rating_aggregate r
          WHERE (r.venue_id = v.id)) AS rating,
    COALESCE(( SELECT r.event_count
           FROM venue_rating_aggregate r
          WHERE (r.venue_id = v.id)), 0) AS rating_count,
    COALESCE(v.is_verified, false) AS is_verified,
    venue_is_open_now(v.id) AS is_open_now,
    COALESCE(( SELECT array_agg(DISTINCT s.name_en) FILTER (WHERE (s.name_en IS NOT NULL)) AS array_agg
           FROM (venue_spaces x
             JOIN sports s ON ((s.id = x.sport_id)))
          WHERE ((x.venue_id = v.id) AND x.is_active)), '{}'::text[]) AS sports,
    COALESCE(( SELECT array_agg(DISTINCT COALESCE(s.name_ar, s.name_en)) FILTER (WHERE (s.name_en IS NOT NULL)) AS array_agg
           FROM (venue_spaces x
             JOIN sports s ON ((s.id = x.sport_id)))
          WHERE ((x.venue_id = v.id) AND x.is_active)), '{}'::text[]) AS sports_ar,
    favorite_count_of('venue'::text, v.id) AS favorite_count,
    (EXISTS ( SELECT 1
           FROM favorites f
          WHERE ((f.venue_id = v.id) AND (f.user_id = auth.uid())))) AS favourited_by_me,
    v.google_rating
   FROM ((venues v
     JOIN venue_spaces vs ON (((vs.venue_id = v.id) AND (vs.is_active = true))))
     LEFT JOIN areas a ON ((a.id = v.area_id)))
  GROUP BY v.id, vs.sport_id, v.name_en, v.name_ar, a.city, a.name, v.area, v.is_active, vs.indoor, v.lat, v.lng, v.address_en, v.phone, v.description_en, v.amenities, v.app_rating, v.created_at, v.is_verified;

CREATE OR REPLACE FUNCTION public.trgfn_validate_venue_sports_on_change()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF TG_OP = 'UPDATE' THEN
    IF NEW.sports IS NOT DISTINCT FROM OLD.sports THEN RETURN NEW; END IF;
  END IF;
  IF NEW.sports IS NOT NULL AND array_length(NEW.sports,1) IS NOT NULL THEN
    IF EXISTS (
       SELECT 1
       FROM unnest(NEW.sports) AS requested(sport_key)
       LEFT JOIN public.sports existing ON existing.sport_key = requested.sport_key
       WHERE existing.sport_key IS NULL OR existing.is_active IS DISTINCT FROM true
    ) THEN
       RAISE EXCEPTION USING errcode='23514', message='Only active catalog sports may be newly assigned to venues';
    END IF;
  END IF;
  RETURN NEW;
END;
$function$;

DELETE FROM public.sport_aliases WHERE alias_key IN ('gym', 'جيم') AND sport_id = '91554c52-47b4-40e2-bf45-5f3b1e67f64a';
DELETE FROM public.sport_variants WHERE sport_id = '91554c52-47b4-40e2-bf45-5f3b1e67f64a' AND variant_key IN ('workout',
  'weightlifting', 'functional_training', 'hiit', 'crossfit', 'yoga', 'pilates', 'barre', 'zumba', 'aerobics');
ALTER TABLE public.venue_spaces DROP COLUMN original_sport_id;
ALTER TABLE public.sport_variants DROP COLUMN search_aliases;
ALTER TABLE public.sports DROP COLUMN short_name_en, DROP COLUMN short_name_ar;

DO $guard$
BEGIN
  IF (SELECT md5(p.prosrc) FROM pg_proc p WHERE p.oid = 'public.trgfn_validate_venue_sports_on_change()'::regprocedure)
       IS DISTINCT FROM '7f9fcb06c9de705c172a69abb4288243' THEN
    RAISE EXCEPTION 'kan1147 rollback result: trgfn_validate_venue_sports_on_change is not the old body';
  END IF;
END
$guard$;
