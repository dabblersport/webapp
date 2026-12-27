-- KAN-1115 probes. Run as postgres AFTER supabase/migrations/20261227192708_kan1115_partner_profile.sql (or with its body
-- pasted between BEGIN and the DO block). Before the migration the first call fails with 42883.
-- Fixtures are picked at run time (no ids here) and written with session_replication_role = replica, so no trigger runs:
-- no notification, no chat member, no reminder. The block always ends in an exception, so everything is undone:
-- the expected end is ERROR "KAN1115 PASS ...". Any other error is a failure.
BEGIN;
SET LOCAL session_replication_role = replica;
SET LOCAL lock_timeout = '3s';
DO $probe$
DECLARE
  p public.profiles%ROWTYPE; c public.profiles%ROWTYPE; b uuid[]; bp uuid[]; sp uuid;
  k_open uuid; k_past uuid; k_full uuid; k_on uuid; k_unpub uuid; k_canc uuid;
  c_run uuid; c_done uuid; c_canc uuid; c_unpub uuid; v1 uuid; v2 uuid; v_old uuid; s_pend uuid;
  o jsonb; v jsonb; w jsonb; plan json; e text; co uuid; t0 timestamptz := date_trunc('hour', now());
  empty constant jsonb := '{"venues":0,"classes_total":0,"classes":0,"courses":0,"people_booked":0}';
BEGIN
  ASSERT current_setting('session_replication_role') = 'replica', 'triggers are on: stop';
  SELECT * INTO p FROM public.profiles x WHERE x.persona_type = 'partner' AND x.is_active
     AND NOT EXISTS (SELECT 1 FROM public.classes k WHERE k.partner_profile_id = x.id) ORDER BY x.created_at LIMIT 1;
  SELECT * INTO c FROM public.profiles x WHERE x.persona_type = 'contributor' AND x.is_active
     AND NOT EXISTS (SELECT 1 FROM public.user_blocks ub WHERE x.user_id IN (ub.blocker_user_id, ub.blocked_user_id))
   ORDER BY x.created_at LIMIT 1;
  SELECT array_agg(y.user_id), array_agg(y.id) INTO b, bp FROM (SELECT x.user_id, x.id FROM public.profiles x
     WHERE x.persona_type = 'contributor' AND x.is_active AND x.id <> c.id ORDER BY x.created_at LIMIT 3) y;
  SELECT s.id INTO sp FROM public.sports s WHERE s.is_active ORDER BY s.sport_key LIMIT 1;
  ASSERT p.id IS NOT NULL AND c.id IS NOT NULL AND cardinality(b) = 3, 'fixtures missing';

  -- P1 anon refused by the grant; P2 no uid refused in the body.
  PERFORM set_config('request.jwt.claims', '{"role":"anon"}', true);
  PERFORM set_config('role', 'anon', true);
  BEGIN PERFORM public.rpc_partner_profile(p.id); e := 'ran'; EXCEPTION WHEN insufficient_privilege THEN e := 'refused'; END;
  ASSERT e = 'refused', 'P1 anon ' || e;
  PERFORM set_config('role', 'authenticated', true);
  BEGIN PERFORM public.rpc_partner_profile(p.id); e := 'ran'; EXCEPTION WHEN raise_exception THEN e := SQLERRM; END;
  ASSERT e = 'not_authenticated', 'P2 ' || e;

  -- P3 a new partner: zeros, also for the visitor.
  PERFORM set_config('request.jwt.claims', json_build_object('sub', p.user_id, 'role', 'authenticated')::text, true);
  o := public.rpc_partner_profile(p.id);
  ASSERT (o->>'is_owner')::boolean AND o->'counts' = empty AND o->'classes' = '[]' AND o->'upcoming' = '[]'
         AND o->>'classes_has_more' = 'false' AND o->>'venues_has_more' = 'false', 'P3 ' || o::text;

  -- Fixtures ----------------------------------------------------------------------------------------------------------
  PERFORM set_config('role', 'postgres', true);
  INSERT INTO public.classes (partner_profile_id, partner_user_id, sport_id, title, pin_lat, pin_lng, pin_label, capacity,
                              start_at, end_at, price_aed, is_published, is_cancelled, cancel_reason)
  SELECT p.id, p.user_id, sp, f.t, 25, 55, 'Probe place', f.cap, f.s, f.s + interval '3 hours', 0, f.pub, f.canc, f.r
    FROM (VALUES ('k_open', 3, t0 + interval '2 days', true, false, NULL),
                 ('k_past', 2, t0 - interval '5 days', true, false, NULL),
                 ('k_full', 1, t0 + interval '3 days', true, false, NULL),
                 ('k_ongoing', 5, t0 - interval '1 hour', true, false, NULL),
                 ('k_unpublished', 5, t0 + interval '1 day', false, false, NULL),
                 ('k_cancelled', 5, t0 + interval '4 days', true, true, 'secret reason')) f(t, cap, s, pub, canc, r);
  SELECT id INTO k_open FROM public.classes WHERE partner_profile_id = p.id AND title = 'k_open';
  SELECT id INTO k_past FROM public.classes WHERE partner_profile_id = p.id AND title = 'k_past';
  SELECT id INTO k_full FROM public.classes WHERE partner_profile_id = p.id AND title = 'k_full';
  SELECT id INTO k_on FROM public.classes WHERE partner_profile_id = p.id AND title = 'k_ongoing';
  SELECT id INTO k_unpub FROM public.classes WHERE partner_profile_id = p.id AND title = 'k_unpublished';
  SELECT id INTO k_canc FROM public.classes WHERE partner_profile_id = p.id AND title = 'k_cancelled';
  FOR e IN SELECT unnest(ARRAY['c_running', 'c_done', 'c_cancelled', 'c_unpublished']) LOOP
    INSERT INTO public.courses (partner_profile_id, partner_user_id, sport_id, title, pin_lat, pin_lng, pin_label, capacity,
                                days_of_week, start_time, duration_minutes, start_date, session_count, booking_mode,
                                course_price_aed, drop_in_price_aed, is_published, is_cancelled)
    VALUES (p.id, p.user_id, sp, e, 25, 55, 'Probe place', 4, ARRAY[1]::smallint[], '18:00', 60, current_date, 6, 'both',
            0, 0, e <> 'c_unpublished', e = 'c_cancelled') RETURNING id INTO co;
    IF e = 'c_running' THEN c_run := co; ELSIF e = 'c_done' THEN c_done := co;
    ELSIF e = 'c_cancelled' THEN c_canc := co; ELSE c_unpub := co; END IF;
    -- 6 weekly sessions: c_running has 2 past and 4 to come (the first of those cancelled), c_done has none to come.
    INSERT INTO public.classes (course_id, session_index, partner_profile_id, partner_user_id, sport_id, title, pin_lat,
                                pin_lng, pin_label, capacity, start_at, end_at, is_published, is_cancelled)
    SELECT co, i, p.id, p.user_id, sp, e, 25, 55, 'Probe place', 4, x.s, x.s + interval '1 hour', e <> 'c_unpublished',
           (e = 'c_running' AND i = 3) OR (e = 'c_cancelled' AND x.s > now())
      FROM generate_series(1, 6) i
      CROSS JOIN LATERAL (SELECT t0 + interval '12 hours' + make_interval(days => 7 * (i - CASE WHEN e = 'c_done' THEN 7 ELSE 3 END)) AS s) x;
  END LOOP;
  INSERT INTO public.class_bookings (class_id, kind, profile_id, user_id, status)
  VALUES (k_open, 'drop_in', bp[1], b[1], 'active'), (k_open, 'drop_in', bp[2], b[2], 'active'), (k_open, 'drop_in', bp[3], b[3], 'left'),
         (k_past, 'drop_in', bp[1], b[1], 'active'), (k_full, 'drop_in', bp[1], b[1], 'active'),
         (k_unpub, 'drop_in', bp[3], b[3], 'active'), (k_canc, 'drop_in', bp[3], b[3], 'active');
  INSERT INTO public.class_bookings (class_id, course_id, kind, profile_id, user_id, status)
  SELECT k.id, c_run, 'course', c.id, c.user_id, 'active' FROM public.classes k WHERE k.course_id = c_run AND k.start_at > now();
  -- Venues: one active and owned, one owned but switched off; submissions in every status.
  SELECT v0.id INTO v1 FROM public.venues v0 WHERE v0.is_active AND EXISTS (SELECT 1 FROM public.venue_spaces s
     WHERE s.venue_id = v0.id AND s.is_active) ORDER BY v0.created_at, v0.id LIMIT 1;
  SELECT v0.id INTO v2 FROM public.venues v0 WHERE v0.is_active AND v0.id <> v1 ORDER BY v0.created_at, v0.id LIMIT 1;
  UPDATE public.venues SET owner_user_id = p.user_id, google_rating = 4.4 WHERE id = v1;
  UPDATE public.venues SET owner_user_id = p.user_id, is_active = false WHERE id = v2;
  INSERT INTO public.venue_submissions (organiser_profile_id, submitted_by_user_id, name_en, city, district, status, admin_note, approved_venue_id)
  SELECT gen_random_uuid(), p.user_id, 'sub ' || s, 'Dubai', 'Dubai Marina', s::public.venue_submission_status, 'secret note',
         CASE WHEN s = 'approved' THEN v1 WHEN s = 'revoked' THEN v2 END
    FROM unnest(ARRAY['draft', 'pending', 'returned', 'approved', 'rejected', 'revoked']) s;
  INSERT INTO public.venue_submission_sports (venue_submission_id, sport_id)
  SELECT id, sp FROM public.venue_submissions WHERE submitted_by_user_id = p.user_id AND status = 'pending' RETURNING venue_submission_id INTO s_pend;

  -- Owner and visitor ---------------------------------------------------------------------------------------------------
  PERFORM set_config('role', 'authenticated', true);
  o := public.rpc_partner_profile(p.id);
  PERFORM set_config('request.jwt.claims', json_build_object('sub', c.user_id, 'role', 'authenticated')::text, true);
  v := public.rpc_partner_profile(p.id);

  ASSERT (o->>'is_owner')::boolean AND NOT (v->>'is_owner')::boolean, 'P4 is_owner';
  ASSERT o->'counts' = '{"venues":1,"classes_total":6,"classes":4,"courses":2,"people_booked":3}'::jsonb, 'P5 ' || (o->'counts')::text;
  ASSERT v->'counts' = o->'counts', 'P6 visitor counts ' || (v->'counts')::text;
  SELECT string_agg((x.j->>'title') || ':' || (x.j->>'status') || ':' || (x.j->>'booked_count') || '/' || (x.j->>'capacity'), ' ' ORDER BY x.n)
    INTO e FROM jsonb_array_elements(v->'classes') WITH ORDINALITY x(j, n);
  ASSERT e = 'k_ongoing:ongoing:0/5 k_open:open:2/3 k_full:full:1/1 c_running:open:1/4 k_past:ended:1/2 c_done:ended:0/4', 'P7 ' || e;
  SELECT string_agg((x.j->>'title') || ':' || (x.j->>'status') || CASE WHEN x.j->>'is_published' = 'false' THEN ':hidden' ELSE '' END, ' ' ORDER BY x.n)
    INTO e FROM jsonb_array_elements(o->'classes') WITH ORDINALITY x(j, n);
  ASSERT e LIKE 'k_ongoing:ongoing c_cancelled:cancelled c_unpublished:open:hidden k_unpublished:open:hidden k_open:open k_full:full k_cancelled:cancelled c_running:open %'
      OR e LIKE 'k_ongoing:ongoing c_unpublished:open:hidden c_cancelled:cancelled k_unpublished:open:hidden k_open:open k_full:full k_cancelled:cancelled c_running:open %'
      , 'P8 ' || e;
  ASSERT jsonb_array_length(o->'classes') = 10, 'P8 rows';
  SELECT x INTO w FROM jsonb_array_elements(v->'classes') x WHERE x->>'title' = 'c_running';
  ASSERT w->>'kind' = 'course' AND w->>'id' = c_run::text AND w->>'session_index' = '4' AND w->'days_of_week' = '[1]'
         AND w->>'start_time' = '18:00' AND w->>'place_label' = 'Probe place', 'P9 ' || w::text;
  ASSERT o->'upcoming' = v->'upcoming' AND jsonb_array_length(v->'upcoming') = 6 AND v->'upcoming'->0->>'title' = 'k_ongoing'
         AND NOT EXISTS (SELECT 1 FROM jsonb_array_elements(v->'upcoming') x WHERE x->>'title' IN ('k_cancelled', 'k_unpublished', 'k_past', 'c_cancelled', 'c_unpublished')),
         'P10 ' || (v->'upcoming')::text;
  ASSERT jsonb_array_length(v->'venues') = 1 AND v->'venues'->0->>'id' = v1::text AND v->'venues'->0->'rating' = 'null'
         AND (v->'venues'->0->>'google_rating')::numeric = 4.4 AND jsonb_array_length(v->'venues'->0->'sports') > 0, 'P11 visitor venues';
  ASSERT jsonb_array_length(o->'venues') = 2 AND o->'venues'->1->>'id' = s_pend::text AND (o->'venues'->1->>'in_review')::boolean
         AND o->'venues'->1->>'area' = 'Dubai Marina' AND jsonb_array_length(o->'venues'->1->'sports') = 1, 'P12 owner venues ' || (o->'venues')::text;
  ASSERT position('secret' IN o::text || v::text) = 0, 'P13 a note or reason left the function';
  ASSERT NOT EXISTS (SELECT 1 FROM unnest(b || c.user_id || bp || c.id) z WHERE position(z::text IN o::text || v::text) > 0), 'P14 an attendee id left the function';

  -- P15 blocked, both directions: the same as any visitor (rpc_list_classes does not filter blocks either).
  PERFORM set_config('role', 'postgres', true);
  INSERT INTO public.user_blocks (blocker_user_id, blocked_user_id) VALUES (p.user_id, c.user_id);
  PERFORM set_config('role', 'authenticated', true);
  ASSERT public.rpc_partner_profile(p.id) = v, 'P15a';
  PERFORM set_config('role', 'postgres', true);
  UPDATE public.user_blocks SET blocker_user_id = c.user_id, blocked_user_id = p.user_id WHERE blocker_user_id = p.user_id AND blocked_user_id = c.user_id;
  PERFORM set_config('role', 'authenticated', true);
  ASSERT public.rpc_partner_profile(p.id) = v, 'P15b';

  -- P16 not a partner (own profile and someone else's), unknown, null.
  w := public.rpc_partner_profile(c.id);
  ASSERT (w->>'is_owner')::boolean AND w->'counts' = empty AND w->'venues' = '[]', 'P16a';
  w := public.rpc_partner_profile(bp[1]);
  ASSERT NOT (w->>'is_owner')::boolean AND w->'counts' = empty, 'P16b';
  ASSERT public.rpc_partner_profile(gen_random_uuid()) = w AND public.rpc_partner_profile(NULL) = w, 'P16c';

  -- P17 more than the caps.
  PERFORM set_config('role', 'postgres', true);
  INSERT INTO public.classes (partner_profile_id, partner_user_id, sport_id, title, pin_lat, pin_lng, capacity, start_at, end_at, price_aed)
  SELECT p.id, p.user_id, sp, 'many', 25, 55, 5, t0 + make_interval(days => 60 + i), t0 + make_interval(days => 60 + i, hours => 1), 0 FROM generate_series(1, 25) i;
  PERFORM set_config('role', 'authenticated', true);
  w := public.rpc_partner_profile(p.id);
  ASSERT jsonb_array_length(w->'classes') = 30 AND (w->>'classes_has_more')::boolean AND w->'counts'->>'classes_total' = '31'
         AND jsonb_array_length(w->'upcoming') = 10 AND (w->>'upcoming_has_more')::boolean, 'P17 ' || (w->'counts')::text;

  EXECUTE format('EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON) SELECT public.rpc_partner_profile(%L)', p.id) INTO plan;

  -- P18 deactivated: hidden from a visitor, still read by its owner.
  PERFORM set_config('role', 'postgres', true);
  UPDATE public.profiles SET is_active = false WHERE id = p.id;
  PERFORM set_config('role', 'authenticated', true);
  ASSERT public.rpc_partner_profile(p.id)->'counts' = empty, 'P18a';
  PERFORM set_config('request.jwt.claims', json_build_object('sub', p.user_id, 'role', 'authenticated')::text, true);
  ASSERT public.rpc_partner_profile(p.id)->'counts'->>'classes_total' = '31', 'P18b';

  RAISE EXCEPTION 'KAN1115 PASS ms % ||| % ||| % ||| %', plan->0->'Execution Time', o->'classes'->7, o->'upcoming'->0, o->'venues'->1;
END $probe$;
ROLLBACK;
