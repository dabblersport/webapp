-- KAN-1092: keep in-progress games in the distance-filtered Play list.
-- Only change: e.start_at > now()  ->  coalesce(e.end_at, e.start_at + interval '2 hours') > now().
-- events.end_at is nullable. Signature unchanged, so grants are kept. Body from pg_get_functiondef.
CREATE OR REPLACE FUNCTION public.rpc_get_nearby_games(p_lat double precision, p_lng double precision, p_radius_meters integer DEFAULT 10000, p_sport_id uuid DEFAULT NULL::uuid, p_sort text DEFAULT 'distance'::text, p_max_price numeric DEFAULT NULL::numeric)
 RETURNS TABLE(id uuid, title text, sport_name text, scheduled_at timestamp with time zone, status text, venue_name text, latitude double precision, longitude double precision, distance_meters double precision, player_count integer, spots_remaining integer, is_public boolean, min_skill integer, max_skill integer, end_at timestamp with time zone, variant_name_en text, variant_name_ar text, cost_cover text, joining_rule text, host_verified boolean, favorite_count integer, favourited_by_me boolean, price_aed numeric)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  -- KAN-723: shared facts from events e (authoritative); game-only fields from g; access from events (KAN-807).
  select
    g.id,
    coalesce(e.title, 'Untitled Game')    as title,
    s.name_en                              as sport_name,
    e.start_at                             as scheduled_at,
    case
      when e.is_cancelled         then 'cancelled'
      when now() >= e.end_at      then 'ended'
      when now() >= e.start_at    then 'live'
      else                             'upcoming'
    end                                    as status,
    ven.name_en                            as venue_name,
    st_y(gl.location::geometry)            as latitude,
    st_x(gl.location::geometry)            as longitude,
    st_distance(
      gl.location,
      st_setsrid(st_makepoint(p_lng, p_lat), 4326)::geography
    )                                      as distance_meters,
    coalesce(roster.cnt, 0)::int           as player_count,
    greatest(e.capacity - coalesce(roster.cnt, 0), 0)::int as spots_remaining,
    (e.listing_visibility = 'public')      as is_public,
    e.min_skill::int                       as min_skill,
    e.max_skill::int                       as max_skill,
    e.end_at,
    sv.name_en                             as variant_name_en,
    sv.name_ar                             as variant_name_ar,
    e.cost_cover,
    e.joining_rule,
    (coalesce((select pv.verified from profile_verifications pv
                where pv.profile_id = e.creator_profile_id), false)
     or exists (select 1 from organiser o
                where o.profile_id = e.creator_profile_id and o.sport = s.sport_key
                  and o.is_verified and o.is_active)) as host_verified,
    (select count(*) from public.favorites f where f.game_id = g.id)::int as favorite_count,
    exists (select 1 from public.favorites f
            where f.game_id = g.id and f.user_id = auth.uid()) as favourited_by_me,
    g.price_aed
  from   games g
  join public.events e on e.id = g.event_id and e.event_type = 'game'
  join   geo_locations gl on e.geo_location_id = gl.id
  join   sports s         on s.id = e.sport_id
  left   join sport_variants sv on sv.id = g.sport_variant_id
  left   join venue_spaces vs on vs.id = g.venue_space_id
  left   join venues ven      on ven.id = coalesce(vs.venue_id, e.venue_id)
  left   join lateral (
    select count(*) as cnt
    from   game_roster gr
    where  gr.game_id = g.id
      and  gr.status  = 'active'
      and  (gr.role = 'player' or (gr.role = 'host' and g.game_type in ('hosted', 'casual'))  /* KAN-934: a casual host plays */)
  ) roster on true
  where  e.is_cancelled = false
    and  coalesce(e.end_at, e.start_at + interval '2 hours') > now()  -- KAN-1092: keep live games
    and  st_dwithin(
           gl.location,
           st_setsrid(st_makepoint(p_lng, p_lat), 4326)::geography,
           p_radius_meters
         )
    and  (p_sport_id is null or e.sport_id = p_sport_id)
    and  (p_max_price is null or g.price_aed <= p_max_price)
    and  (
           (e.listing_visibility = 'public' and not public.is_blocked(auth.uid(), e.creator_user_id))
           or e.creator_user_id = auth.uid()
           or public.can_view_with_scope(
                auth.uid(), e.creator_user_id, e.listing_visibility, g.squad_id
              )
         )
  order  by
    case when p_sort = 'distance'
         then st_distance(
                gl.location,
                st_setsrid(st_makepoint(p_lng, p_lat), 4326)::geography
              )
    end asc nulls last,
    case when p_sort = 'price' then g.price_aed end asc nulls last,
    e.start_at asc
  limit 50;
$function$;
