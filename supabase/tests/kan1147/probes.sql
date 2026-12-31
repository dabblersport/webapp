-- KAN-1147 probes, local harness only, after the four files. Every row must have pass = true.
\pset format unaligned
\set QUIET on
CREATE FUNCTION pg_temp.err(q text) RETURNS text LANGUAGE plpgsql AS $$ BEGIN EXECUTE q; RETURN 'no error'; EXCEPTION WHEN OTHERS THEN RETURN SQLERRM; END $$;
CREATE TEMP TABLE r (n serial, p text, pass boolean);
SELECT set_config('test.uid', u(11)::text, false) \gset _
\set gym '''91554c52-47b4-40e2-bf45-5f3b1e67f64a'''

INSERT INTO r (p, pass) VALUES
 ('capacity, price and the rest of every old space unchanged', NOT EXISTS (SELECT 1 FROM t.spaces0 a FULL JOIN (SELECT s.* FROM venue_spaces s JOIN t.spaces0 z USING (id)) b USING (id)
    WHERE (a.capacity, a.price_per_hour, a.is_active, a.indoor, a.surface_key, a.name_en, a.venue_id, a.joining_rule) IS DISTINCT FROM (b.capacity, b.price_per_hour, b.is_active, b.indoor, b.surface_key, b.name_en, b.venue_id, b.joining_rule))),
 ('no venue lost a sport, only gym was added, at the end', NOT EXISTS (SELECT 1 FROM t.venues0 a JOIN venues b USING (id) WHERE b.sports IS DISTINCT FROM a.sports AND b.sports IS DISTINCT FROM coalesce(a.sports, '{}') || ARRAY['gym_training'])),
 ('exactly the 10 variants, workout and yoga also outdoor', (SELECT string_agg(variant_key || ':' || is_outdoor::int, ' ' ORDER BY variant_key) FROM sport_variants WHERE sport_id = :gym AND is_active)
    = 'aerobics:0 barre:0 crossfit:0 functional_training:0 hiit:0 pilates:0 weightlifting:0 workout:1 yoga:1 zumba:0'),
 ('the 10 spaces with old variants: workout first, 114 converted spaces keep their sport', (SELECT count(*) FROM t.spaces0 a JOIN venue_spaces b USING (id) WHERE a.sport_key = 'gym_training' AND cardinality(a.sport_variant_keys) > 0 AND b.sport_variant_keys[1] = 'workout') = 10
    AND (SELECT count(*) FROM t.spaces0 a JOIN venue_spaces b USING (id) WHERE a.sport_id <> b.sport_id AND b.original_sport_id = a.sport_id) = 114 AND (SELECT count(original_sport_id) FROM venue_spaces) = 114),
 ('a converted space carries the variant of its old sport', NOT EXISTS (SELECT 1 FROM venue_spaces s JOIN sports p ON p.id = s.original_sport_id WHERE NOT s.sport_variant_keys @> ARRAY[replace(p.sport_key, 'powerlifting', 'weightlifting')])),
 ('no gym space changed that had no reason to', NOT EXISTS (SELECT 1 FROM t.spaces0 a JOIN venue_spaces b USING (id) JOIN t.venues0 v ON v.id = a.venue_id WHERE a.sport_variant_keys IS DISTINCT FROM b.sport_variant_keys
    AND a.sport_key = 'gym_training' AND a.sport_variant_keys = '{}' AND NOT coalesce(v.sports, '{}') && ARRAY['hiit','yoga','functional_training','pilates','crossfit','powerlifting'])),
 ('no space of another sport changed', NOT EXISTS (SELECT 1 FROM t.spaces0 a JOIN venue_spaces b USING (id) WHERE a.sport_key NOT IN ('gym_training','hiit','yoga','functional_training','pilates','crossfit','powerlifting') AND to_jsonb(a) - 'sport_key' <> to_jsonb(b) - 'original_sport_id')),
 ('8 new Fitness Areas, capacity null, active, 7 indoor and 1 unknown', (SELECT count(*) FROM venue_spaces s WHERE s.name_en = 'Fitness Area' AND s.name_ar = 'منطقة اللياقة' AND s.capacity IS NULL AND s.price_per_hour IS NULL AND s.is_active AND s.indoor IS NOT FALSE AND cardinality(s.sport_variant_keys) > 0) = 8
    AND (SELECT count(*) FROM venue_spaces s WHERE s.name_en = 'Fitness Area' AND s.indoor) = 7),
 ('powerlifting is reachable as weightlifting', (SELECT count(*) FROM venues v JOIN venue_spaces s ON s.venue_id = v.id WHERE v.sports @> ARRAY['powerlifting'] AND 'weightlifting' = ANY (s.sport_variant_keys)) >= 1),
 ('the view lists no more venues twice under gym than before (9)', (SELECT count(*) FROM t.gymrows0 WHERE n > 1) = 9 AND (SELECT count(*) FROM (SELECT id FROM v_venues_with_sports WHERE sport_id = :gym GROUP BY id HAVING count(*) > 1) x) = 9),
 ('... and the view kept every active gym venue', NOT EXISTS (SELECT 1 FROM venue_spaces s WHERE s.sport_id = :gym AND s.is_active AND NOT EXISTS (SELECT 1 FROM v_venues_with_sports w WHERE w.id = s.venue_id AND w.sport_id = s.sport_id))),
 ('the three others stay inactive without a variant', (SELECT count(*) FROM sports WHERE sport_key IN ('dance_fitness','stretching_mobility','personal_training') AND NOT is_active) = 3 AND NOT EXISTS (SELECT 1 FROM sport_variants WHERE variant_key IN ('dance_fitness','stretching_mobility','personal_training'))),
 ('backfill: the gym class is workout, the padel class null', (SELECT array_agg(coalesce(variant_key, '-') ORDER BY id) FROM classes WHERE id IN (u(501), u(502))) = ARRAY['workout', '-']),
 ('old json keys all there with the same value', (SELECT (kan1082_class_json(u(502)) @> (padel - 'is_owner')) AND (kan1082_class_json(u(501)) @> (gym - 'is_owner' - 'sport_name_en' - 'sport_name_ar')) FROM t.class0)),
 ('venue edit: a listed retired sport may stay', pg_temp.err('UPDATE venues SET sports = sports || ARRAY[''padel''] WHERE id = (SELECT id FROM venues WHERE sports @> ARRAY[''hiit''] AND NOT sports @> ARRAY[''padel''] LIMIT 1)') = 'no error'),
 ('venue edit: a new retired sport is refused', pg_temp.err('UPDATE venues SET sports = sports || ARRAY[''zumba''] WHERE id = (SELECT id FROM venues WHERE sports @> ARRAY[''hiit''] LIMIT 1)') LIKE 'Only active%'),
 ('venue insert: a retired sport is still refused', pg_temp.err('INSERT INTO venues (name_en, sports) VALUES (''x'', ARRAY[''hiit''])') LIKE 'Only active%');

-- the app, as authenticated ---------------------------------------------------------------------------------------------
GRANT ALL ON r TO authenticated; GRANT USAGE ON SEQUENCE r_n_seq TO authenticated; GRANT USAGE ON SCHEMA t TO authenticated;
SELECT id AS padel FROM sports WHERE sport_key = 'padel' \gset
SET ROLE authenticated;
SELECT rpc_create_class(p_profile_id := u(1), p_sport_id := :gym, p_title := 'No variant', p_start_at := now() + interval '3 days', p_end_at := now() + interval '3 days 1 hour',
  p_capacity := 10, p_price_aed := 40, p_level := null, p_description := null, p_venue_space_id := null, p_pin_lat := 25, p_pin_lng := 55, p_pin_label := null, p_request_id := null,
  p_waitlist_when_full := true, p_ages := null, p_what_to_bring := null, p_coach_bio := null) AS c1 \gset
SELECT rpc_create_class(p_profile_id := u(1), p_sport_id := :gym, p_title := 'Yoga class', p_start_at := now() + interval '3 days', p_end_at := now() + interval '3 days 1 hour',
  p_capacity := 10, p_price_aed := 40, p_pin_lat := 25, p_pin_lng := 55, p_variant_key := 'yoga') AS c2 \gset
SELECT rpc_create_class(p_profile_id := u(1), p_sport_id := :'padel', p_title := 'Padel class', p_start_at := now() + interval '3 days', p_end_at := now() + interval '3 days 1 hour',
  p_capacity := 10, p_price_aed := 40, p_pin_lat := 25, p_pin_lng := 55) AS c3 \gset
SELECT rpc_create_course(p_profile_id := u(1), p_sport_id := :gym, p_title := 'Pilates course', p_days_of_week := '{1,3,5}', p_start_time := '18:00', p_duration_minutes := 60,
  p_start_date := (current_date + 2), p_session_count := 4, p_capacity := 8, p_booking_mode := 'both', p_course_price_aed := 200, p_drop_in_price_aed := 60, p_pin_lat := 25, p_pin_lng := 55, p_variant_key := 'pilates') AS k1 \gset
SELECT rpc_create_course(p_profile_id := u(1), p_sport_id := :gym, p_title := 'Old app course', p_days_of_week := '{1,3,5}', p_start_time := '18:00', p_duration_minutes := 60,
  p_start_date := (current_date + 2), p_session_count := 3, p_capacity := 8, p_booking_mode := 'both', p_course_price_aed := 200, p_drop_in_price_aed := 60, p_pin_lat := 25, p_pin_lng := 55) AS k2 \gset
SELECT rpc_create_course(p_profile_id := u(1), p_sport_id := :'padel', p_title := 'Padel course', p_days_of_week := '{1,3,5}', p_start_time := '18:00', p_duration_minutes := 60,
  p_start_date := (current_date + 2), p_session_count := 3, p_capacity := 8, p_booking_mode := 'both', p_course_price_aed := 200, p_drop_in_price_aed := 60, p_pin_lat := 25, p_pin_lng := 55) AS k3 \gset
INSERT INTO r (p, pass) VALUES
 ('create class: old call -> workout, yoga -> yoga, padel -> null', (SELECT array_agg(coalesce(variant_key, '-') ORDER BY array_position(ARRAY[:'c1', :'c2', :'c3']::uuid[], id)) FROM classes WHERE id IN (:'c1', :'c2', :'c3')) = ARRAY['workout', 'yoga', '-']),
 ('create course: sessions inherit', (SELECT string_agg(c.variant_key || '/' || (SELECT string_agg(DISTINCT coalesce(k.variant_key, '-'), ',') || count(*) FROM classes k WHERE k.course_id = c.id), ' ' ORDER BY c.title DESC) FROM courses c WHERE c.id IN (:'k1', :'k2')) = 'pilates/pilates4 workout/workout3'),
 ('create course: padel null everywhere', NOT EXISTS (SELECT 1 FROM classes WHERE course_id = :'k3' AND variant_key IS NOT NULL) AND (SELECT variant_key IS NULL FROM courses WHERE id = :'k3'));
CREATE FUNCTION pg_temp.new_class(sport uuid, v text) RETURNS text LANGUAGE sql AS $$ SELECT pg_temp.err(format('SELECT rpc_create_class(u(1), %L, ''Title'', now() + interval ''1 day'', now() + interval ''2 days'', 5, 10, p_pin_lat := 1, p_pin_lng := 1, p_variant_key := %L)', sport, v)) $$;
INSERT INTO r (p, pass) VALUES
 ('refused: unknown, empty, retired gym key, key of another sport, key on padel', ARRAY[pg_temp.new_class(:gym, 'nope'), pg_temp.new_class(:gym, ''), pg_temp.new_class(:gym, 'gym_testing'), pg_temp.new_class(:gym, 'yoga_hatha'), pg_temp.new_class(:'padel', 'yoga')] = array_fill('invalid_sport_variant'::text, ARRAY[5])),
 ('refused: course with an unknown key, update of a class and a course to one', ARRAY[
    pg_temp.err(format('SELECT rpc_create_course(p_profile_id := u(1), p_sport_id := %L, p_title := ''Title'', p_days_of_week := ''{1}'', p_start_time := ''18:00'', p_duration_minutes := 60, p_start_date := current_date + 2, p_session_count := 1, p_capacity := 8, p_booking_mode := ''course_only'', p_course_price_aed := 1, p_pin_lat := 1, p_pin_lng := 1, p_variant_key := ''nope'')', :gym)),
    pg_temp.err(format('SELECT rpc_update_class(%L, p_variant_key := ''nope'')', :'c1')), pg_temp.err(format('SELECT rpc_update_course(%L, p_variant_key := ''nope'')', :'k1')),
    pg_temp.err(format('SELECT rpc_update_class(%L, p_variant_key := ''yoga'')', :'c3'))] = array_fill('invalid_sport_variant'::text, ARRAY[4]));
SELECT rpc_update_class(p_class_id := :'c2', p_title := 'Renamed yoga', p_description := null, p_level := null, p_capacity := null, p_start_at := null, p_end_at := null, p_price_aed := null,
  p_is_published := null, p_clear_level := false, p_waitlist_when_full := null, p_ages := null, p_what_to_bring := null, p_coach_bio := null) AS x \gset
SELECT rpc_update_class(:'c1', p_variant_key := 'hiit') AS x \gset
SELECT rpc_update_class(:'c3', p_title := 'Renamed padel') AS x \gset
SELECT rpc_update_course(p_course_id := :'k2', p_title := 'Old app edit') AS x \gset
RESET ROLE;
UPDATE classes SET start_at = now() - interval '2 days', end_at = now() - interval '1 day' WHERE course_id = :'k1' AND session_index = 1;
SET ROLE authenticated;
SELECT rpc_update_course(:'k1', p_variant_key := 'barre') AS x \gset
INSERT INTO r (p, pass) VALUES
 ('update class: old call keeps yoga, new call sets hiit, padel stays null', (SELECT array_agg(title || ':' || coalesce(variant_key, '-') ORDER BY title) FROM classes WHERE id IN (:'c1', :'c2', :'c3')) = ARRAY['No variant:hiit', 'Renamed padel:-', 'Renamed yoga:yoga']),
 ('update course: future sessions follow, the past one does not', (SELECT string_agg(variant_key, ',' ORDER BY session_index) FROM classes WHERE course_id = :'k1') = 'pilates,barre,barre,barre' AND (SELECT variant_key FROM courses WHERE id = :'k1') = 'barre'),
 ('update course: old call keeps workout', (SELECT string_agg(DISTINCT variant_key || title, ',') FROM classes WHERE course_id = :'k2') = 'workoutOld app edit'),
 ('rpc_get_class', (SELECT j->>'variant_key' = 'yoga' AND j->>'variant_name_en' = 'Yoga' AND j->>'variant_name_ar' = 'يوجا' AND j->>'sport_name_en' = 'Gym & Fitness' AND j->>'sport_short_name_en' = 'Fitness' AND j->>'sport_short_name_ar' = 'لياقة' FROM rpc_get_class(:'c2') j)),
 ('rpc_get_class, padel: keys there, null', (SELECT j ? 'variant_key' AND j->>'variant_key' IS NULL AND j->>'sport_short_name_en' IS NULL FROM rpc_get_class(:'c3') j)),
 ('rpc_get_course and its sessions', (SELECT j->>'variant_key' = 'barre' AND j->>'variant_name_ar' = 'بار' AND j->>'sport_short_name_en' = 'Fitness' AND j->'sessions'->1->>'variant_key' = 'barre' AND jsonb_array_length(j->'sessions') = 4 FROM rpc_get_course(:'k1') j)),
 ('rpc_list_classes', (SELECT variant_key || variant_name_en || variant_name_ar FROM rpc_list_classes() WHERE class_id = :'c2') = 'yogaYogaيوجا' AND (SELECT count(*) FROM rpc_list_classes() WHERE class_id = :'c3' AND variant_key IS NULL) = 1),
 ('rpc_my_classes', (SELECT variant_key || variant_name_en || variant_name_ar FROM rpc_my_classes('hosting', 'upcoming', 100) WHERE class_id = :'c2') = 'yogaYogaيوجا'),
 ('rpc_partner_profile: classes and upcoming', (SELECT bool_or(e->>'class_id' = :'c2' AND e->>'variant_key' = 'yoga' AND e->>'sport_short_name_ar' = 'لياقة') FROM rpc_partner_profile(u(1)) j, jsonb_array_elements(j->'classes') e)
    AND (SELECT bool_or(e->>'class_id' = :'c1' AND e->>'variant_name_en' = 'HIIT') FROM rpc_partner_profile(u(1)) j, jsonb_array_elements(j->'upcoming') e));
RESET ROLE;
-- a route that skips the rpcs
INSERT INTO classes (partner_profile_id, partner_user_id, sport_id, title, pin_lat, pin_lng, capacity, start_at, end_at, course_id, session_index) VALUES (u(1), u(11), :gym, 'Direct session', 1, 1, 5, now(), now() + interval '1 hour', :'k1', 99);
UPDATE sport_variants SET is_active = false WHERE variant_key = 'yoga';
INSERT INTO r (p, pass) VALUES
 ('direct insert of a session takes the variant of its course', (SELECT variant_key FROM classes WHERE title = 'Direct session') = 'barre'),
 ('direct update to null becomes the variant of the course, or workout', pg_temp.err('UPDATE classes SET variant_key = NULL WHERE title = ''Direct session''') = 'no error' AND (SELECT variant_key FROM classes WHERE title = 'Direct session') = 'barre'
    AND pg_temp.err('UPDATE classes SET variant_key = NULL WHERE id = ''' || u(501) || '''') = 'no error' AND (SELECT variant_key FROM classes WHERE id = u(501)) = 'workout'),
 ('direct delete of a variant in use is refused', pg_temp.err('DELETE FROM sport_variants WHERE variant_key = ''hiit''') LIKE '%classes_variant_key_fkey%'),
 ('retired variant: its class can still be edited, a new one cannot take it', pg_temp.err(format('SELECT rpc_update_class(%L, p_title := ''Edited later'')', :'c2')) = 'no error' AND pg_temp.new_class(:gym, 'yoga') = 'invalid_sport_variant'),
 ('one function per name, authenticated and service_role only', (SELECT bool_and(c = 1 AND a AND NOT an) AND count(*) = 6 FROM (SELECT proname, count(*) c, bool_and(has_function_privilege('authenticated', oid, 'EXECUTE') AND has_function_privilege('service_role', oid, 'EXECUTE')) a,
    bool_or(has_function_privilege('anon', oid, 'EXECUTE')) an FROM pg_proc WHERE proname IN ('rpc_create_class','rpc_create_course','rpc_update_class','rpc_update_course','rpc_list_classes','rpc_my_classes') GROUP BY 1) x)),
 ('all still SECURITY DEFINER with an empty search_path', (SELECT bool_and(prosecdef AND proconfig = ARRAY['search_path=""']) FROM pg_proc WHERE proname IN ('rpc_create_class','rpc_create_course','rpc_update_class','rpc_update_course','rpc_list_classes','rpc_my_classes','kan1082_class_json','rpc_get_course','rpc_partner_profile'))),
 ('the view is still security_invoker', (SELECT reloptions = ARRAY['security_invoker=true'] FROM pg_class WHERE relname = 'v_venues_with_sports'));
UPDATE sport_variants SET is_active = true WHERE variant_key = 'yoga';
SELECT n, p AS probe, pass FROM r ORDER BY n;
SELECT count(*) AS probes, count(*) FILTER (WHERE pass IS NOT TRUE) AS failed FROM r;
