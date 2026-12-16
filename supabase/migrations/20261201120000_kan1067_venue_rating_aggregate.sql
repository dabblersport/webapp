-- KAN-1067: Dabbler venue rating aggregate.
-- Rollback: supabase/rollbacks/20261201120000_kan1067_venue_rating_aggregate_rollback.sql
-- Root cause of the empty aggregate: venue_rating_recompute() is correct but deliberately publishes nothing
-- for a venue with fewer than 3 distinct raters (KAN-997b anonymity floor). Live data: 2 events, 1 rater.
-- The floor is kept. Fixed here: the trigger fired on INSERT only, so an UPDATE (re-rating) or DELETE of an
-- event left the aggregate stale for any writer other than rpc_rate_venue. Exposure: rpc_get_nearby_venues
-- already returns rating (composite_score) + rating_count (event_count); it gains google_rating for the
-- app's fallback label. Bodies authored from pg_get_functiondef on the live catalogue (2026-12-01).
BEGIN;

CREATE OR REPLACE FUNCTION public.trg_after_venue_rating_event()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$ begin
  if tg_op in ('UPDATE','DELETE') then
    perform public.venue_rating_recompute(old.venue_id);
  end if;
  if tg_op = 'INSERT' or (tg_op = 'UPDATE' and new.venue_id is distinct from old.venue_id) then
    perform public.venue_rating_recompute(new.venue_id);
  end if;
  return null;
end $function$;

DROP TRIGGER IF EXISTS trg_venue_rating_after ON public.venue_rating_events;
CREATE TRIGGER trg_venue_rating_after AFTER INSERT OR DELETE OR UPDATE OF scores, venue_id, rater_user_id
  ON public.venue_rating_events FOR EACH ROW EXECUTE FUNCTION public.trg_after_venue_rating_event();

DROP FUNCTION public.rpc_get_nearby_venues(double precision, double precision, integer, uuid, text, boolean, numeric, numeric);
CREATE OR REPLACE FUNCTION public.rpc_get_nearby_venues(p_lat double precision, p_lng double precision, p_radius_meters integer DEFAULT 10000, p_sport_id uuid DEFAULT NULL::uuid, p_sort text DEFAULT 'distance'::text, p_indoor boolean DEFAULT NULL::boolean, p_max_price numeric DEFAULT NULL::numeric, p_min_rating numeric DEFAULT NULL::numeric)
 RETURNS TABLE(id uuid, name_en text, name_ar text, city text, area text, is_indoor boolean, price_per_hour numeric, latitude double precision, longitude double precision, distance_meters double precision, sport_names text[], cover_url text, rating numeric, rating_count integer, is_verified boolean, is_open_now boolean, amenities text[], sports text[], sports_ar text[], favorite_count integer, favourited_by_me boolean, google_rating numeric)
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
  WITH origin AS (
    SELECT ST_SetSRID(ST_MakePoint(p_lng, p_lat), 4326)::geography AS g
  ),
  base AS (
    SELECT
      v.id, v.name_en, v.name_ar,
      a.city AS city, a.name AS area,
      bool_or(vs.indoor) AS is_indoor,
      min(vs.price_per_hour) AS price_per_hour,
      ST_Y(gl.location::geometry) AS latitude,
      ST_X(gl.location::geometry) AS longitude,
      ST_Distance(gl.location, (SELECT g FROM origin)) AS distance_meters,
      COALESCE(array_agg(DISTINCT s.name_en) FILTER (WHERE s.name_en IS NOT NULL), '{}'::text[]) AS sports,
      COALESCE(array_agg(DISTINCT COALESCE(s.name_ar, s.name_en)) FILTER (WHERE s.name_en IS NOT NULL), '{}'::text[]) AS sports_ar,
      v.amenities,
      COALESCE(v.is_verified, false) AS is_verified,
      vra.composite_score AS rating,
      COALESCE(vra.event_count, 0) AS rating_count,
      v.google_rating
    FROM venues v
    JOIN geo_locations gl ON v.geo_location_id = gl.id
    LEFT JOIN areas a ON v.area_id = a.id
    LEFT JOIN venue_spaces vs ON vs.venue_id = v.id AND vs.is_active = true
    LEFT JOIN sports s ON s.id = vs.sport_id
    LEFT JOIN venue_rating_aggregate vra ON vra.venue_id = v.id
    WHERE v.is_active = true
      AND ST_DWithin(gl.location, (SELECT g FROM origin), p_radius_meters)
      AND (p_sport_id IS NULL OR EXISTS (
             SELECT 1 FROM venue_spaces vs2
             WHERE vs2.venue_id = v.id AND vs2.sport_id = p_sport_id AND vs2.is_active = true))
      AND (p_indoor IS NULL OR EXISTS (
             SELECT 1 FROM venue_spaces vs3
             WHERE vs3.venue_id = v.id AND vs3.is_active = true AND vs3.indoor = p_indoor))
      AND (p_min_rating IS NULL OR COALESCE(vra.composite_score, 0) >= p_min_rating)
    GROUP BY v.id, v.name_en, v.name_ar, a.city, a.name, gl.location, v.amenities, v.is_verified,
             vra.composite_score, vra.event_count, v.google_rating
    HAVING p_max_price IS NULL OR min(vs.price_per_hour) <= p_max_price
  )
  SELECT
    b.id, b.name_en, b.name_ar, b.city, b.area, b.is_indoor, b.price_per_hour,
    b.latitude, b.longitude, b.distance_meters,
    b.sports AS sport_names,
    (SELECT p.url FROM venue_photos p WHERE p.venue_id = b.id
       ORDER BY p.sort_order, p.created_at LIMIT 1) AS cover_url,
    b.rating, b.rating_count::integer, b.is_verified,
    public.venue_is_open_now(b.id) AS is_open_now,
    b.amenities, b.sports, b.sports_ar,
    public.favorite_count_of('venue', b.id) AS favorite_count,
    EXISTS (SELECT 1 FROM public.favorites f WHERE f.venue_id = b.id AND f.user_id = auth.uid()) AS favourited_by_me,
    b.google_rating
  FROM base b
  ORDER BY
    CASE WHEN p_sort = 'distance' THEN b.distance_meters END ASC NULLS LAST,
    CASE WHEN p_sort = 'rating'   THEN b.rating END DESC NULLS LAST,
    CASE WHEN p_sort = 'price'    THEN b.price_per_hour END ASC NULLS LAST,
    b.distance_meters ASC,
    b.name_en ASC
  LIMIT 50;
$function$;
REVOKE ALL ON FUNCTION public.rpc_get_nearby_venues(double precision, double precision, integer, uuid, text, boolean, numeric, numeric) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.rpc_get_nearby_venues(double precision, double precision, integer, uuid, text, boolean, numeric, numeric) TO anon, authenticated, service_role;

-- v_venues_with_sports (sport-filtered listing) gains google_rating as its last column.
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
          WHERE p.venue_id = v.id
          ORDER BY p.sort_order, p.created_at
         LIMIT 1) AS cover_url,
    ( SELECT r.composite_score
           FROM venue_rating_aggregate r
          WHERE r.venue_id = v.id) AS rating,
    COALESCE(( SELECT r.event_count
           FROM venue_rating_aggregate r
          WHERE r.venue_id = v.id), 0) AS rating_count,
    COALESCE(v.is_verified, false) AS is_verified,
    venue_is_open_now(v.id) AS is_open_now,
    COALESCE(( SELECT array_agg(DISTINCT s.name_en) FILTER (WHERE s.name_en IS NOT NULL) AS array_agg
           FROM venue_spaces x
             JOIN sports s ON s.id = x.sport_id
          WHERE x.venue_id = v.id AND x.is_active), '{}'::text[]) AS sports,
    COALESCE(( SELECT array_agg(DISTINCT COALESCE(s.name_ar, s.name_en)) FILTER (WHERE s.name_en IS NOT NULL) AS array_agg
           FROM venue_spaces x
             JOIN sports s ON s.id = x.sport_id
          WHERE x.venue_id = v.id AND x.is_active), '{}'::text[]) AS sports_ar,
    favorite_count_of('venue'::text, v.id) AS favorite_count,
    (EXISTS ( SELECT 1
           FROM favorites f
          WHERE f.venue_id = v.id AND f.user_id = auth.uid())) AS favourited_by_me,
    v.google_rating
   FROM venues v
     JOIN venue_spaces vs ON vs.venue_id = v.id AND vs.is_active = true
     LEFT JOIN areas a ON a.id = v.area_id
  GROUP BY v.id, vs.sport_id, v.name_en, v.name_ar, a.city, a.name, v.area, v.is_active, vs.indoor, v.lat, v.lng, v.address_en, v.phone, v.description_en, v.amenities, v.app_rating, v.created_at, v.is_verified;
-- Backfill
SELECT public.venue_rating_recompute(s.v) FROM (SELECT DISTINCT venue_id AS v FROM public.venue_rating_events) s;

COMMIT;
