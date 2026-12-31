-- KAN-1145. Search is SECURITY DEFINER and never looked at blocks, so two people in a block still found each other and
-- each other's posts, games and meetups. Those four sections now leave out rows whose owner is in a block with the
-- viewer, in either direction, before the LIMIT. The blocked ids are read once (user_blocks), not one is_blocked()
-- call per matching row; the meaning is the same, and signed-out search is unchanged. An owner that is NULL stays.
-- Squads and challenges are not filtered: they belong to a team, and no other squad or challenge surface looks at blocks.
-- Venue rows gain two keys at the end: title_ar (venues.name_ar) and subtitle_ar (the area text of subtitle, from
-- areas.name_ar in the same city; NULL when that text is empty or is not the name of an area).
-- Body from pg_get_functiondef. CREATE OR REPLACE keeps the owner and the grants (anon and authenticated both execute).

DO $guard$
BEGIN
  IF (SELECT md5(p.prosrc) FROM pg_proc p WHERE p.oid =
        'public.rpc_unified_search_sectioned(text,uuid,double precision,double precision,double precision,integer)'::regprocedure)
        IS DISTINCT FROM 'a4c424196f53e7dfedad55699878564d' THEN
    RAISE EXCEPTION 'kan1145: the live body changed, re-author from pg_get_functiondef';
  END IF;
END
$guard$;

CREATE OR REPLACE FUNCTION public.rpc_unified_search_sectioned(p_query text, p_sport_id uuid DEFAULT NULL::uuid, p_lat double precision DEFAULT NULL::double precision, p_lng double precision DEFAULT NULL::double precision, p_radius_km double precision DEFAULT NULL::double precision, p_limit_per_section integer DEFAULT 10)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_tsquery tsquery;
  v_q       text;
  v_blocked uuid[] := '{}';
BEGIN
  IF p_query IS NULL OR length(trim(p_query)) < 2 THEN
    RETURN jsonb_build_object(
      'profiles','[]'::jsonb,'games','[]'::jsonb,'venues','[]'::jsonb,
      'squads','[]'::jsonb,'posts','[]'::jsonb,'meetups','[]'::jsonb,
      'challenges','[]'::jsonb,'hashtags','[]'::jsonb);
  END IF;
  v_tsquery := plainto_tsquery('simple', unaccent(p_query));
  v_q       := '%' || lower(trim(p_query)) || '%';
  -- KAN-1145: everybody in a block with the viewer, either direction (same meaning as is_blocked(); signed out = nobody)
  IF auth.uid() IS NOT NULL THEN
    SELECT COALESCE(array_agg(CASE WHEN b.blocker_user_id = auth.uid() THEN b.blocked_user_id ELSE b.blocker_user_id END), '{}')
      INTO v_blocked
      FROM public.user_blocks b
     WHERE b.blocker_user_id = auth.uid() OR b.blocked_user_id = auth.uid();
  END IF;
  RETURN jsonb_build_object(
    'hashtags', (
      SELECT COALESCE(jsonb_agg(row_to_json(t)), '[]'::jsonb) FROM (
        SELECT h.id, h.tag AS slug, h.display_tag, h.usage_count
        FROM public.hashtags h
        WHERE lower(h.tag) LIKE v_q
          AND (h.is_banned IS NULL OR h.is_banned = false)
          AND (h.is_searchable IS NULL OR h.is_searchable = true)
          AND (h.is_approved IS NULL OR h.is_approved = true)
        ORDER BY h.usage_count DESC NULLS LAST LIMIT p_limit_per_section) t),
    'posts', (
      SELECT COALESCE(jsonb_agg(row_to_json(t)), '[]'::jsonb) FROM (
        SELECT 'post' AS entity_type, p.id AS entity_id, left(p.body,80) AS title,
          p.author_display_name AS subtitle, NULL::text AS image_url,
          '/post/' || p.id AS route,
          ts_rank(p.search_tsv, v_tsquery)
          + (COALESCE(p.priority_score,0) * 0.01)
          + (SELECT COUNT(*) * 0.05 FROM public.comments pc
             WHERE pc.parent_activity_id = p.id
               AND pc.search_tsv @@ v_tsquery
               AND pc.is_deleted = FALSE AND pc.is_hidden_admin = FALSE) AS score
        FROM public.posts p
        WHERE p.search_tsv @@ v_tsquery AND p.visibility = 'public'
          AND p.is_deleted = FALSE AND p.is_hidden_admin = FALSE AND p.is_active = TRUE
          AND (p.author_user_id = ANY (v_blocked)) IS NOT TRUE
        ORDER BY score DESC LIMIT p_limit_per_section) t),
    'profiles', (
      SELECT COALESCE(jsonb_agg(row_to_json(t)), '[]'::jsonb) FROM (
        SELECT 'profile' AS entity_type, p.user_id AS entity_id, p.id AS profile_id,
          p.display_name AS title, p.username AS subtitle, p.avatar_url AS image_url,
          p.persona_type AS profile_type, p.is_active, '/profile/' || p.username AS route,
          ts_rank(p.search_tsv, v_tsquery) AS score
        FROM public.profiles p WHERE p.search_tsv @@ v_tsquery
          AND (p.user_id = ANY (v_blocked)) IS NOT TRUE
        ORDER BY score DESC LIMIT p_limit_per_section) t),
    'games', (
      SELECT COALESCE(jsonb_agg(row_to_json(t)), '[]'::jsonb) FROM (
        SELECT 'game' AS entity_type, e.id AS entity_id, e.title AS title,
          NULL::text AS subtitle, NULL::text AS image_url, '/game/' || e.id AS route,
          ts_rank(e.search_tsv, v_tsquery) + CASE WHEN e.start_at > NOW() THEN 0.2 ELSE 0 END AS score
        FROM public.events e
        JOIN public.kan714_games_read g ON g.event_id = e.id
        WHERE e.event_type = 'game' AND e.search_tsv @@ v_tsquery
          AND (e.listing_visibility = 'public'
               OR (auth.uid() IS NOT NULL AND e.creator_user_id = auth.uid()))
          AND e.is_cancelled = FALSE
          AND g.is_cancelled = FALSE
          AND (e.creator_user_id = ANY (v_blocked)) IS NOT TRUE
        ORDER BY score DESC, e.start_at, e.id LIMIT p_limit_per_section) t),
    'venues', (
      SELECT COALESCE(jsonb_agg(row_to_json(t)), '[]'::jsonb) FROM (
        SELECT 'venue' AS entity_type, v.id AS entity_id, v.name_en AS title,
          v.area AS subtitle, NULL::text AS image_url, '/venue/' || v.id AS route,
          ts_rank(v.search_tsv, v_tsquery) + (COALESCE(v.rating,0) * 0.05) AS score,
          v.name_ar AS title_ar,
          -- KAN-1145: the Arabic of the text in subtitle; that text and area_id sometimes name different areas
          (SELECT a.name_ar FROM public.areas a
             JOIN public.areas own ON own.id = v.area_id
            WHERE a.name = v.area AND a.city = own.city AND a.name_ar IS NOT NULL
            ORDER BY (a.id = v.area_id) DESC, a.id LIMIT 1) AS subtitle_ar
        FROM public.venues v WHERE v.search_tsv @@ v_tsquery AND v.is_active = TRUE
        ORDER BY score DESC LIMIT p_limit_per_section) t),
    'squads', (
      SELECT COALESCE(jsonb_agg(row_to_json(t)), '[]'::jsonb) FROM (
        SELECT 'squad' AS entity_type, s.id AS entity_id, s.name AS title,
          s.city AS subtitle, s.logo_url AS image_url, '/squad/' || s.id AS route,
          ts_rank(s.search_tsv, v_tsquery) AS score
        FROM public.squads s WHERE s.search_tsv @@ v_tsquery AND s.is_active = TRUE
        ORDER BY score DESC LIMIT p_limit_per_section) t),
    'meetups', (
      SELECT COALESCE(jsonb_agg(row_to_json(t)), '[]'::jsonb) FROM (
        SELECT 'meetup' AS entity_type, e.id AS entity_id, e.title AS title,
          m.location_name AS subtitle, NULL::text AS image_url, '/meetups/' || m.id AS route,
          ts_rank(m.search_tsv, v_tsquery) AS score
        FROM public.kan714_meetups_read m
        JOIN public.events e ON e.id = m.event_id
        WHERE e.event_type = 'meetup' AND m.search_tsv @@ v_tsquery
          AND e.listing_visibility = 'public' AND e.is_cancelled = FALSE
          AND m.listing_visibility = 'public' AND m.is_cancelled = FALSE
          AND (e.creator_user_id = ANY (v_blocked)) IS NOT TRUE
        ORDER BY score DESC, e.start_at, e.id LIMIT p_limit_per_section) t),
    'challenges', (
      SELECT COALESCE(jsonb_agg(row_to_json(t)), '[]'::jsonb) FROM (
        SELECT 'challenge' AS entity_type, c.id AS entity_id, c.title AS title,
          c.status AS subtitle, NULL::text AS image_url, '/challenge/' || c.id AS route,
          ts_rank(c.search_tsv, v_tsquery) AS score
        FROM public.challenges c WHERE c.search_tsv @@ v_tsquery AND c.is_active = TRUE
        ORDER BY score DESC LIMIT p_limit_per_section) t)
  );
END;
$function$;
