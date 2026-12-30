-- KAN-1110 item 3. The public "players" number of a sport counted Partners who keep a sport card.
-- Two functions produce it: recompute_sport_user_counts() writes sports.player_count (the class sport picker sorts by
-- it) and rpc_sport_overview() answers the sport page. Both now count Contributor profiles only.
-- followers, primary_user_count and interested_user_count keep counting everybody.
-- Measured on 30 Dec 2026: 7 Partner cards leave the count (badminton 1, basketball 2, gym 2, handball 1, padel 1).
-- The last line refreshes the stored number; the trigger on sport_profiles keeps it right afterwards.
-- Bodies come from pg_get_functiondef. CREATE OR REPLACE keeps the owner, the grants, SECURITY DEFINER and search_path.

DO $guard$
BEGIN
  IF (SELECT md5(p.prosrc) FROM pg_proc p WHERE p.oid = 'public.recompute_sport_user_counts()'::regprocedure)
        IS DISTINCT FROM '1994c459f24049161bfc5a47bc7a99d4'
     OR (SELECT md5(p.prosrc) FROM pg_proc p WHERE p.oid = 'public.rpc_sport_overview(uuid,text)'::regprocedure)
        IS DISTINCT FROM 'e3025d0f3985ff4951d3d261db7567a2' THEN
    RAISE EXCEPTION 'kan1110: a live body changed, re-author from pg_get_functiondef';
  END IF;
END
$guard$;

CREATE OR REPLACE FUNCTION public.recompute_sport_user_counts()
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  UPDATE public.sports
  SET primary_user_count = 0, interested_user_count = 0, player_count = 0
  WHERE true;

  -- KAN-1063: primary_sport is a uuid (sports.id); compare on id, not sport_key
  UPDATE public.sports s
  SET primary_user_count = sub.cnt
  FROM (
    SELECT primary_sport AS sport_id, COUNT(*) AS cnt
    FROM public.profiles
    WHERE primary_sport IS NOT NULL
      AND is_active = true
    GROUP BY primary_sport
  ) sub
  WHERE s.id = sub.sport_id;

  -- KAN-1059: interested = followers (profiles.interests)
  UPDATE public.sports s
  SET interested_user_count = sub.cnt
  FROM (
    SELECT i.sport_id, COUNT(DISTINCT p.id) AS cnt
    FROM public.profiles p
    CROSS JOIN LATERAL unnest(p.interests) AS i(sport_id)
    WHERE p.is_active = true
    GROUP BY i.sport_id
  ) sub
  WHERE s.id = sub.sport_id;

  -- KAN-1059: players = active (non-hidden) cards; KAN-1110: of Contributors
  UPDATE public.sports s
  SET player_count = sub.cnt
  FROM (
    SELECT sp.sport_id, COUNT(DISTINCT sp.profile_id) AS cnt
    FROM public.sport_profiles sp
    JOIN public.profiles p ON p.id = sp.profile_id
    WHERE p.is_active = true AND sp.hidden_at IS NULL
      AND p.persona_type = 'contributor'
    GROUP BY sp.sport_id
  ) sub
  WHERE s.id = sub.sport_id;
END;
$function$;

CREATE OR REPLACE FUNCTION public.rpc_sport_overview(p_sport_id uuid, p_city_code text DEFAULT NULL::text)
 RETURNS TABLE(followers bigint, games_next7 bigint, meetups_next7 bigint, venues bigint, spaces bigint, posts bigint, news bigint, mutual_followers jsonb, players bigint)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_uid    uuid := auth.uid();
  v_window interval := interval '7 days';
  v_key    text;
  v_city   text := p_city_code;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'permission denied for function rpc_sport_overview' USING ERRCODE = '42501';
  END IF;

  SELECT s.sport_key INTO v_key FROM public.sports s WHERE s.id = p_sport_id;

  RETURN QUERY
  SELECT
    (SELECT count(DISTINCT p.id) FROM public.profiles p
      WHERE p.interests @> ARRAY[p_sport_id]
        AND NOT public.is_blocked(v_uid, p.user_id)),

    (SELECT count(DISTINCT g.id) FROM public.games g
       JOIN public.events e ON e.id = g.event_id AND e.event_type = 'game'
       LEFT JOIN public.areas a ON a.id = e.area_id
      WHERE e.sport_id = p_sport_id AND e.is_cancelled = false
        AND e.listing_visibility = 'public'
        AND e.start_at >= now() AND e.start_at < now() + v_window
        AND NOT public.is_blocked(v_uid, e.creator_user_id)
        AND (v_city IS NULL OR a.city_code = v_city)),

    (SELECT count(DISTINCT m.id) FROM public.meetups m
       JOIN public.events e ON e.id = m.event_id AND e.event_type = 'meetup'
       LEFT JOIN public.areas a ON a.id = e.area_id
      WHERE e.sport_id = p_sport_id AND e.is_cancelled = false
        AND e.listing_visibility = 'public'
        AND e.start_at >= now() AND e.start_at < now() + v_window
        AND NOT public.is_blocked(v_uid, e.creator_user_id)
        AND (v_city IS NULL OR a.city_code = v_city)),

    (SELECT count(DISTINCT v.id) FROM public.venues v
       LEFT JOIN public.areas a ON a.id = v.area_id
      WHERE v.is_active = true
        AND (v_city IS NULL OR a.city_code = v_city)
        AND ( (v_key IS NOT NULL AND v.sports @> ARRAY[v_key])
              OR EXISTS (SELECT 1 FROM public.venue_spaces vs
                          WHERE vs.venue_id = v.id AND vs.sport_id = p_sport_id AND vs.is_active = true) )),

    (SELECT count(DISTINCT vs.id) FROM public.venue_spaces vs
       JOIN public.venues v ON v.id = vs.venue_id AND v.is_active = true
       LEFT JOIN public.areas a ON a.id = v.area_id
      WHERE vs.sport_id = p_sport_id AND vs.is_active = true
        AND (v_city IS NULL OR a.city_code = v_city)),

    (SELECT count(DISTINCT po.id) FROM public.posts po
      WHERE po.sport_id = p_sport_id AND po.visibility = 'public'
        AND po.is_deleted = false AND po.is_hidden_admin = false
        AND coalesce(po.is_active, true) = true
        AND (po.expires_at IS NULL OR po.expires_at > now())
        AND NOT public.is_blocked(v_uid, po.author_user_id)),

    (SELECT count(DISTINCT n.id) FROM public.news n
       LEFT JOIN public.areas a ON a.id = n.area_id
      WHERE n.sport_id = p_sport_id AND n.status = 'published'
        AND n.published_at <= now() AND (n.expires_at IS NULL OR n.expires_at > now())
        AND (v_city IS NULL OR a.city_code = v_city)),

    coalesce((SELECT jsonb_agg(jsonb_build_object('display_name', x.display_name,
                                                  'avatar_url', x.avatar_url,
                                                  'username', x.username::text) ORDER BY x.username)
                FROM (SELECT DISTINCT ON (p.id) p.id, p.display_name, p.avatar_url, p.username
                        FROM public.profile_follows f
                        JOIN public.profiles me ON me.id = f.follower_profile_id AND me.user_id = v_uid
                        JOIN public.profiles p  ON p.id = f.following_profile_id
                       WHERE p.interests @> ARRAY[p_sport_id]
                         AND p.user_id <> v_uid
                         AND NOT public.is_blocked(v_uid, p.user_id)
                       ORDER BY p.id
                       LIMIT 3) x), '[]'::jsonb),

    -- KAN-1059: players = active (non-hidden) cards; KAN-1110: of Contributors
    (SELECT count(DISTINCT sp.profile_id) FROM public.sport_profiles sp
       JOIN public.profiles p ON p.id = sp.profile_id
      WHERE sp.sport_id = p_sport_id AND sp.hidden_at IS NULL
        AND p.persona_type = 'contributor'
        AND NOT public.is_blocked(v_uid, p.user_id));
END;
$function$;

SELECT public.recompute_sport_user_counts();
