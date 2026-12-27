-- KAN-1115: one read for the Partner profile page (owner and visitor): counts, venues, classes and courses, next sessions.
-- Applied 2026-12-27 on the CEO's approval. Rollback: supabase/rollbacks/20261227192708_kan1115_partner_profile_rollback.sql
-- Probes: supabase/tests/kan1115_partner_profile/probes.sql
-- Additive: one new function. No table, policy, index or data change.
-- SECURITY DEFINER because class_bookings is not readable by a visitor and the kan1082_* helpers are not granted to
-- authenticated. Only counts leave the function: no attendee, contact detail, admin note or cancel reason.
-- "Live" = published and not cancelled, session and course: what rpc_list_classes shows. Every count uses live rows
-- only, so the owner and a visitor read the same numbers.
-- Blocks: rpc_list_classes, rpc_get_class and the profiles policy do not filter blocked users, so this does not either.
-- games_organised is not here: the app counts it from v_game_card (computeGameCounts), as the Contributor profile does.
BEGIN;

CREATE OR REPLACE FUNCTION public.rpc_partner_profile(p_profile_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  c_classes  constant integer := 30;
  c_upcoming constant integer := 10;
  c_venues   constant integer := 50;
  v_uid uuid := auth.uid();
  v_user uuid; v_persona text; v_active boolean; v_owner boolean;
  v_counts jsonb; v_venue_count integer;
  v_venues jsonb; v_venues_more boolean;
  v_classes jsonb; v_classes_more boolean;
  v_upcoming jsonb; v_upcoming_more boolean;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'not_authenticated';
  END IF;

  SELECT p.user_id, p.persona_type, p.is_active INTO v_user, v_persona, v_active
    FROM public.profiles p WHERE p.id = p_profile_id;
  v_owner := COALESCE(v_user = v_uid, false);

  -- Unknown, deactivated (to anyone but its owner, as the profiles policies do) or not a partner: zeros and empty lists.
  IF v_user IS NULL OR NOT (v_owner OR COALESCE(v_active, false)) OR v_persona NOT IN ('partner', 'host') THEN
    RETURN jsonb_build_object(
      'is_owner', v_owner,
      'counts', jsonb_build_object('venues', 0, 'classes_total', 0, 'classes', 0, 'courses', 0, 'people_booked', 0),
      'venues', '[]'::jsonb, 'venues_has_more', false,
      'classes', '[]'::jsonb, 'classes_has_more', false,
      'upcoming', '[]'::jsonb, 'upcoming_has_more', false);
  END IF;

  -- Counts ---------------------------------------------------------------------------------------------------------
  SELECT count(*)::int INTO v_venue_count FROM public.venues v WHERE v.owner_user_id = v_user AND v.is_active;

  WITH live AS (
    SELECT k.id, k.course_id
      FROM public.classes k LEFT JOIN public.courses co ON co.id = k.course_id
     WHERE k.partner_profile_id = p_profile_id AND k.partner_user_id = v_user
       AND k.is_published AND NOT k.is_cancelled
       AND (co.id IS NULL OR (co.is_published AND NOT co.is_cancelled))
  ), n AS (
    SELECT (count(*) FILTER (WHERE l.course_id IS NULL))::int AS classes, count(DISTINCT l.course_id)::int AS courses
      FROM live l
  )
  SELECT jsonb_build_object('venues', v_venue_count, 'classes_total', n.classes + n.courses,
                            'classes', n.classes, 'courses', n.courses,
                            -- Distinct people: a course booking writes one row per session.
                            'people_booked', (SELECT count(DISTINCT b.user_id)::int
                                                FROM live l JOIN public.class_bookings b ON b.class_id = l.id
                                               WHERE b.status = 'active'))
    INTO v_counts FROM n;

  -- Venues: the active ones he owns, then (owner only) his submissions waiting for approval ---------------------------
  WITH src AS (
    SELECT v.id, false AS in_review, v.name_en, v.name_ar, COALESCE(a.name, v.area) AS area, v.created_at,
           -- KAN-1067: the same two sources as v_venues_with_sports; Google is a separate, labelled fallback.
           r.composite_score AS rating, COALESCE(r.event_count, 0) AS rating_count, v.google_rating,
           (SELECT jsonb_agg(jsonb_build_object('sport_id', s.id, 'sport_key', s.sport_key, 'name_en', s.name_en,
                                                'name_ar', s.name_ar) ORDER BY s.name_en)
              FROM public.sports s
             WHERE s.id IN (SELECT vs.sport_id FROM public.venue_spaces vs WHERE vs.venue_id = v.id AND vs.is_active)
                -- a venue approved a moment ago has no spaces yet: use its own sport keys
                OR (NOT EXISTS (SELECT 1 FROM public.venue_spaces vs WHERE vs.venue_id = v.id AND vs.is_active
                                   AND vs.sport_id IS NOT NULL)
                    AND s.sport_key = ANY (v.sports))) AS sports
      FROM public.venues v
      LEFT JOIN public.areas a ON a.id = v.area_id
      LEFT JOIN public.venue_rating_aggregate r ON r.venue_id = v.id
     WHERE v.owner_user_id = v_user AND v.is_active
    UNION ALL
    SELECT q.id, true, q.name_en, q.name_ar, COALESCE(NULLIF(btrim(q.area), ''), NULLIF(btrim(q.district), ''), q.city),
           q.created_at, NULL::numeric, 0, NULL::numeric,
           (SELECT jsonb_agg(jsonb_build_object('sport_id', s.id, 'sport_key', s.sport_key, 'name_en', s.name_en,
                                                'name_ar', s.name_ar) ORDER BY s.name_en)
              FROM public.venue_submission_sports x JOIN public.sports s ON s.id = x.sport_id
             WHERE x.venue_submission_id = q.id)
      FROM public.venue_submissions q
     WHERE v_owner AND q.submitted_by_user_id = v_user AND q.status = 'pending'
       AND NOT EXISTS (SELECT 1 FROM public.venues v
                        WHERE v.id = q.approved_venue_id AND v.owner_user_id = v_user AND v.is_active)
  ), numbered AS (
    SELECT src.*, row_number() OVER (ORDER BY src.in_review, src.created_at, src.id) AS rn FROM src
  )
  SELECT COALESCE(jsonb_agg(jsonb_build_object(
           'id', n.id, 'in_review', n.in_review, 'name_en', n.name_en, 'name_ar', n.name_ar, 'area', n.area,
           'sports', COALESCE(n.sports, '[]'::jsonb), 'rating', n.rating, 'rating_count', n.rating_count,
           'google_rating', n.google_rating) ORDER BY n.rn) FILTER (WHERE n.rn <= c_venues), '[]'::jsonb),
         count(*) > c_venues
    INTO v_venues, v_venues_more FROM numbered n;

  -- Classes and courses: one row per single class, one per course -----------------------------------------------------
  -- A course row stands on one session: its next live one, else its last. The owner also gets unpublished rows
  -- (is_published false) and cancelled ones (status 'cancelled'), as rpc_my_classes('hosting') returns them.
  WITH ses AS (
    SELECT k.id, k.course_id, k.start_at, k.end_at, k.is_published, k.is_cancelled,
           k.is_published AND NOT k.is_cancelled
             AND (co.id IS NULL OR (co.is_published AND NOT co.is_cancelled)) AS live
      FROM public.classes k LEFT JOIN public.courses co ON co.id = k.course_id
     WHERE k.partner_profile_id = p_profile_id AND k.partner_user_id = v_user
  ), ref AS (
    SELECT DISTINCT ON (COALESCE(s.course_id, s.id)) s.*, s.end_at >= now() AS is_up
      FROM ses s
     WHERE v_owner OR s.live
     ORDER BY COALESCE(s.course_id, s.id), s.live DESC, (s.end_at >= now()) DESC,
              CASE WHEN s.end_at >= now() THEN s.start_at END ASC, s.start_at DESC, s.id
  ), numbered AS (
    SELECT ref.*, count(*) OVER () AS total,
           row_number() OVER (ORDER BY ref.is_up DESC, CASE WHEN ref.is_up THEN ref.start_at END ASC,
                                       ref.start_at DESC, ref.id) AS rn
      FROM ref
  ), page AS (
    SELECT n.rn, n.total, jsonb_build_object(
             'kind', CASE WHEN k.course_id IS NULL THEN 'class' ELSE 'course' END,
             'id', COALESCE(k.course_id, k.id), 'class_id', k.id, 'course_id', k.course_id,
             'title', COALESCE(co.title, k.title),
             'sport_id', k.sport_id, 'sport_name_en', sp.name_en, 'sport_name_ar', sp.name_ar, 'sport_emoji', sp.emoji,
             'start_at', k.start_at, 'end_at', k.end_at, 'timezone', k.timezone,
             'days_of_week', to_jsonb(co.days_of_week), 'start_time', to_char(co.start_time, 'HH24:MI'),
             'session_index', k.session_index, 'session_count', co.session_count,
             'place_label', public.kan1082_place_label(k.venue_space_id, k.pin_label),
             'place_label_ar', pl.label_ar,
             'capacity', k.capacity, 'booked_count', bc.n,
             'status', CASE WHEN k.is_cancelled OR COALESCE(co.is_cancelled, false) THEN 'cancelled'
                            WHEN k.end_at < now() THEN 'ended'
                            WHEN k.start_at <= now() THEN 'ongoing'
                            WHEN bc.n >= k.capacity THEN 'full'
                            ELSE 'open' END,
             'is_published', k.is_published AND COALESCE(co.is_published, true)) AS j
      FROM numbered n
      JOIN public.classes k ON k.id = n.id
      JOIN public.sports sp ON sp.id = k.sport_id
      LEFT JOIN public.courses co ON co.id = k.course_id
      LEFT JOIN LATERAL (
        SELECT concat_ws(' · ', COALESCE(NULLIF(v.name_ar, ''), v.name_en), COALESCE(NULLIF(vs.name_ar, ''), vs.name_en)) AS label_ar
          FROM public.venue_spaces vs JOIN public.venues v ON v.id = vs.venue_id WHERE vs.id = k.venue_space_id) pl ON true
      CROSS JOIN LATERAL (SELECT public.kan1082_booked_count(k.id) AS n) bc
     WHERE n.rn <= c_classes
  )
  SELECT COALESCE(jsonb_agg(page.j ORDER BY page.rn), '[]'::jsonb), COALESCE(max(page.total) > c_classes, false)
    INTO v_classes, v_classes_more FROM page;

  -- Upcoming: his next live sessions, class or course; the same for owner and visitor --------------------------------
  WITH up AS (
    SELECT k.id, row_number() OVER (ORDER BY k.start_at, k.id) AS rn
      FROM public.classes k LEFT JOIN public.courses co ON co.id = k.course_id
     WHERE k.partner_profile_id = p_profile_id AND k.partner_user_id = v_user AND k.end_at >= now()
       AND k.is_published AND NOT k.is_cancelled
       AND (co.id IS NULL OR (co.is_published AND NOT co.is_cancelled))
     ORDER BY k.start_at, k.id LIMIT c_upcoming + 1
  ), page AS (
    SELECT u.rn, jsonb_build_object(
             'kind', CASE WHEN k.course_id IS NULL THEN 'class' ELSE 'course' END,
             'class_id', k.id, 'course_id', k.course_id, 'title', k.title,
             'sport_id', k.sport_id, 'sport_name_en', sp.name_en, 'sport_name_ar', sp.name_ar, 'sport_emoji', sp.emoji,
             'start_at', k.start_at, 'end_at', k.end_at, 'timezone', k.timezone,
             'session_index', k.session_index,
             'place_label', public.kan1082_place_label(k.venue_space_id, k.pin_label),
             'place_label_ar', pl.label_ar,
             'capacity', k.capacity, 'booked_count', public.kan1082_booked_count(k.id)) AS j
      FROM up u
      JOIN public.classes k ON k.id = u.id
      JOIN public.sports sp ON sp.id = k.sport_id
      LEFT JOIN LATERAL (
        SELECT concat_ws(' · ', COALESCE(NULLIF(v.name_ar, ''), v.name_en), COALESCE(NULLIF(vs.name_ar, ''), vs.name_en)) AS label_ar
          FROM public.venue_spaces vs JOIN public.venues v ON v.id = vs.venue_id WHERE vs.id = k.venue_space_id) pl ON true
     WHERE u.rn <= c_upcoming
  )
  SELECT COALESCE((SELECT jsonb_agg(page.j ORDER BY page.rn) FROM page), '[]'::jsonb),
         (SELECT count(*) > c_upcoming FROM up)
    INTO v_upcoming, v_upcoming_more;

  RETURN jsonb_build_object(
    'is_owner', v_owner, 'counts', v_counts,
    'venues', v_venues, 'venues_has_more', v_venues_more,
    'classes', v_classes, 'classes_has_more', v_classes_more,
    'upcoming', v_upcoming, 'upcoming_has_more', v_upcoming_more);
END $function$;

REVOKE ALL ON FUNCTION public.rpc_partner_profile(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.rpc_partner_profile(uuid) TO authenticated, service_role;

COMMIT;
