-- KAN-1147 local harness. THROWAWAY DATABASE kan1147_local ONLY, never the live project. run_local.sh runs everything.
-- Tables as live (columns, constraints and triggers that this ticket meets), filled from fixture_shape.sql.
DO $$ BEGIN IF current_database() <> 'kan1147_local' THEN RAISE EXCEPTION 'local database only'; END IF; END $$;
DO $$ DECLARE r text; BEGIN
  FOREACH r IN ARRAY ARRAY['anon', 'authenticated', 'service_role'] LOOP
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = r) THEN EXECUTE 'CREATE ROLE ' || r; END IF;
  END LOOP;
END $$;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT EXECUTE ON FUNCTIONS TO authenticated, service_role;
CREATE SCHEMA extensions; CREATE SCHEMA auth; CREATE SCHEMA backup_gym_20261231;
CREATE FUNCTION auth.uid() RETURNS uuid LANGUAGE sql STABLE AS $$ SELECT nullif(current_setting('test.uid', true), '')::uuid $$;
GRANT USAGE ON SCHEMA auth TO anon, authenticated, service_role;
CREATE FUNCTION u(n int) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$ SELECT ('00000000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid $$;

CREATE TABLE sports (id uuid PRIMARY KEY DEFAULT gen_random_uuid(), sport_key text NOT NULL UNIQUE, slug text NOT NULL UNIQUE, name_en text NOT NULL,
  name_ar text NOT NULL UNIQUE, is_active boolean NOT NULL, can_solo boolean, emoji text);
CREATE TABLE surface_catalog (key text PRIMARY KEY);
CREATE TABLE sport_variants (id uuid PRIMARY KEY DEFAULT gen_random_uuid(), sport_id uuid NOT NULL REFERENCES sports(id) ON DELETE CASCADE,
  variant_key text NOT NULL, name_en text NOT NULL, name_ar text, required_players integer NOT NULL, players_per_side integer NOT NULL,
  is_indoor boolean, is_outdoor boolean, is_active boolean NOT NULL DEFAULT true, created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(), surface_key text REFERENCES surface_catalog(key) ON UPDATE CASCADE ON DELETE SET NULL, rule_hint text,
  UNIQUE (sport_id, variant_key), CONSTRAINT sport_variants_variant_key_unique UNIQUE (variant_key));
CREATE TABLE sport_aliases (alias_key text PRIMARY KEY, sport_id uuid NOT NULL REFERENCES sports(id) ON DELETE CASCADE);
CREATE TABLE areas (id uuid PRIMARY KEY, city text, name text);
CREATE TABLE venues (id uuid PRIMARY KEY DEFAULT gen_random_uuid(), owner_user_id uuid, name_en text NOT NULL, name_ar text, description_en text, phone text,
  amenities text[] NOT NULL DEFAULT '{}', is_verified boolean NOT NULL DEFAULT false, is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(), area_id uuid, address_en text, area text, sports text[],
  lat numeric(10,7), lng numeric(10,7), google_rating numeric(3,1), app_rating numeric(3,1));
CREATE TABLE venue_spaces (id uuid PRIMARY KEY DEFAULT gen_random_uuid(), venue_id uuid NOT NULL REFERENCES venues(id) ON DELETE CASCADE,
  is_active boolean NOT NULL DEFAULT true, created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(), name_en text, name_ar text,
  surface_key text REFERENCES surface_catalog(key), indoor boolean, lighting boolean, notes text, format_hint text, sport_id uuid NOT NULL REFERENCES sports(id),
  capacity integer, price_per_hour numeric(10,2), joining_rule text NOT NULL DEFAULT 'free', sport_variant_keys text[]);
CREATE TABLE opening_hours (venue_space_id uuid REFERENCES venue_spaces(id) ON DELETE CASCADE);
CREATE TABLE games (id uuid PRIMARY KEY DEFAULT gen_random_uuid(), sport_variant_id uuid REFERENCES sport_variants(id) ON DELETE SET NULL);
CREATE TABLE game_series (id uuid PRIMARY KEY DEFAULT gen_random_uuid(), sport_variant_id uuid);
CREATE TABLE venue_photos (venue_id uuid, url text, sort_order int, created_at timestamptz);
CREATE TABLE venue_rating_aggregate (venue_id uuid, composite_score numeric, event_count int);
CREATE TABLE venue_submissions (id uuid, submitted_by_user_id uuid, status text, approved_venue_id uuid, name_en text, name_ar text, area text, district text, city text, created_at timestamptz);
CREATE TABLE venue_submission_sports (venue_submission_id uuid, sport_id uuid);
CREATE TABLE favorites (class_id uuid, venue_id uuid, user_id uuid);
CREATE TABLE profiles (id uuid PRIMARY KEY, user_id uuid, display_name text, avatar_url text, persona_type text, is_active boolean DEFAULT true, verified boolean);
CREATE TABLE host (profile_id uuid);
CREATE TABLE courses (id uuid PRIMARY KEY DEFAULT gen_random_uuid(), partner_profile_id uuid NOT NULL, partner_user_id uuid NOT NULL, sport_id uuid NOT NULL REFERENCES sports(id),
  title text NOT NULL, description text, level text, venue_space_id uuid REFERENCES venue_spaces(id), pin_lat double precision, pin_lng double precision, pin_label text, capacity integer NOT NULL,
  days_of_week smallint[] NOT NULL, start_time time NOT NULL, duration_minutes integer NOT NULL, start_date date NOT NULL, session_count integer NOT NULL,
  timezone text NOT NULL DEFAULT 'Asia/Dubai', booking_mode text NOT NULL, course_price_aed numeric(10,2), drop_in_price_aed numeric(10,2), is_published boolean NOT NULL DEFAULT true,
  is_cancelled boolean NOT NULL DEFAULT false, cancelled_at timestamptz, request_id uuid, created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(),
  cancel_reason text, waitlist_when_full boolean NOT NULL DEFAULT true, ages text, what_to_bring text, coach_bio text, UNIQUE (partner_profile_id, request_id));
CREATE TABLE classes (id uuid PRIMARY KEY DEFAULT gen_random_uuid(), course_id uuid REFERENCES courses(id) ON DELETE CASCADE, session_index integer, partner_profile_id uuid NOT NULL,
  partner_user_id uuid NOT NULL, sport_id uuid NOT NULL REFERENCES sports(id), title text NOT NULL, description text, level text, venue_space_id uuid REFERENCES venue_spaces(id),
  pin_lat double precision, pin_lng double precision, pin_label text, capacity integer NOT NULL, start_at timestamptz NOT NULL, end_at timestamptz NOT NULL,
  timezone text NOT NULL DEFAULT 'Asia/Dubai', price_aed numeric(10,2), is_published boolean NOT NULL DEFAULT true, is_cancelled boolean NOT NULL DEFAULT false, cancelled_at timestamptz,
  request_id uuid, created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(), cancel_reason text, payments_checked_at timestamptz,
  waitlist_when_full boolean NOT NULL DEFAULT true, ages text, what_to_bring text, coach_bio text, UNIQUE (course_id, session_index), UNIQUE (partner_profile_id, request_id));
CREATE TABLE class_bookings (id uuid PRIMARY KEY DEFAULT gen_random_uuid(), class_id uuid, course_id uuid, kind text, profile_id uuid, user_id uuid, status text, booked_at timestamptz DEFAULT now(), paid_at timestamptz);
CREATE TABLE class_waitlist (class_id uuid, profile_id uuid, user_id uuid, kind text, position int, joined_at timestamptz);
CREATE TABLE msg_conversations (id uuid PRIMARY KEY DEFAULT gen_random_uuid(), kind text, class_id uuid, course_id uuid);
CREATE TABLE msg_conversation_members (conversation_id uuid, user_id uuid);
GRANT SELECT ON ALL TABLES IN SCHEMA public TO anon, authenticated, service_role;

-- helpers the class functions call: as live, or a stub where the body does not matter here
CREATE FUNCTION is_blocked(a uuid, b uuid) RETURNS boolean LANGUAGE sql AS $$ SELECT false $$;
CREATE FUNCTION venue_is_open_now(v uuid) RETURNS boolean LANGUAGE sql STABLE AS $$ SELECT false $$;
CREATE FUNCTION favorite_count_of(t text, i uuid) RETURNS integer LANGUAGE sql STABLE AS $$ SELECT 0 $$;
CREATE FUNCTION class_reminder_plan_class(c uuid) RETURNS integer LANGUAGE sql AS $$ SELECT 0 $$;
CREATE FUNCTION kan1082_promote_waitlist(c uuid) RETURNS integer LANGUAGE sql AS $$ SELECT 0 $$;
CREATE FUNCTION actor_is_host(p uuid) RETURNS boolean LANGUAGE sql STABLE AS $$ SELECT EXISTS (SELECT 1 FROM public.host h WHERE h.profile_id = p) $$;
CREATE FUNCTION kan1082_assert_profile(p uuid) RETURNS uuid LANGUAGE plpgsql STABLE AS $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.profiles x WHERE x.id = p AND x.user_id = auth.uid()) THEN RAISE EXCEPTION 'profile_not_owned'; END IF; RETURN auth.uid(); END $$;
CREATE FUNCTION kan1082_partner_name(p uuid) RETURNS text LANGUAGE sql STABLE AS $$ SELECT display_name FROM public.profiles WHERE id = p $$;
CREATE FUNCTION kan1082_booked_count(c uuid) RETURNS integer LANGUAGE sql STABLE AS $$ SELECT count(*)::int FROM public.class_bookings b WHERE b.class_id = c AND b.status = 'active' $$;
CREATE FUNCTION kan1082_conversation_for_class(c uuid) RETURNS uuid LANGUAGE sql STABLE AS $$ SELECT id FROM public.msg_conversations WHERE class_id = c $$;
CREATE FUNCTION kan1082_place_label(s uuid, l text) RETURNS text LANGUAGE sql STABLE AS $$ SELECT coalesce((SELECT name_en FROM public.venue_spaces WHERE id = s), l) $$;
CREATE FUNCTION kan1082_can_view_class(c uuid) RETURNS boolean LANGUAGE sql STABLE AS $$ SELECT EXISTS (SELECT 1 FROM public.classes WHERE id = c) $$;
CREATE FUNCTION kan1082_can_view_course(c uuid) RETURNS boolean LANGUAGE sql STABLE AS $$ SELECT EXISTS (SELECT 1 FROM public.courses WHERE id = c) $$;
CREATE FUNCTION trg_touch_updated_at() RETURNS trigger LANGUAGE plpgsql AS $$ begin new.updated_at = now(); return new; end $$;

\ir live_definitions.sql

REVOKE ALL ON ALL FUNCTIONS IN SCHEMA public FROM PUBLIC;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA public TO postgres;
REVOKE ALL ON FUNCTION kan1082_class_json(uuid), kan1082_check_common(uuid, uuid, text, uuid, double precision, double precision) FROM authenticated;
GRANT SELECT ON v_venues_with_sports TO anon, authenticated, service_role;

\ir fixture_shape.sql
INSERT INTO sports (id, sport_key, slug, name_en, name_ar, is_active, can_solo, emoji)
SELECT (r->>0)::uuid, r->>1, r->>2, r->>3, r->>4, (r->>5)::bool, (r->>6)::bool, r->>7 FROM fixture, jsonb_array_elements(j) r WHERE k = 'sports';
INSERT INTO surface_catalog SELECT DISTINCT s FROM (SELECT r->>10 AS s FROM fixture, jsonb_array_elements(j) r WHERE k = 'variants'
  UNION SELECT s->>2 FROM fixture, jsonb_array_elements(j) v, jsonb_array_elements(v->2) s WHERE k = 'venues' UNION SELECT unnest(ARRAY['gym_floor', 'yoga_studio'])) x WHERE s IS NOT NULL;
INSERT INTO sport_variants (id, sport_id, variant_key, name_en, name_ar, required_players, players_per_side, is_indoor, is_outdoor, is_active, surface_key)
SELECT (r->>0)::uuid, (r->>1)::uuid, r->>2, r->>3, r->>4, (r->>5)::int, (r->>6)::int, (r->>7)::bool, (r->>8)::bool, (r->>9)::bool, r->>10 FROM fixture, jsonb_array_elements(j) r WHERE k = 'variants';
INSERT INTO sport_aliases SELECT 'weightlifting', id FROM sports WHERE sport_key = 'weightlifting';
INSERT INTO areas VALUES (u(1), 'Dubai', 'Area');
INSERT INTO venues (id, name_en, is_active, area_id, sports)
SELECT u(1000 + n::int), 'Venue ' || n, (v->>0)::bool, u(1), CASE WHEN jsonb_typeof(v->1) = 'array' THEN ARRAY(SELECT x FROM jsonb_array_elements_text(v->1) WITH ORDINALITY e(x, o) ORDER BY o) END
  FROM fixture, jsonb_array_elements(j) WITH ORDINALITY e(v, n) WHERE k = 'venues';
INSERT INTO venue_spaces (id, venue_id, name_en, is_active, sport_id, surface_key, indoor, capacity, price_per_hour, sport_variant_keys)
SELECT u((100000 + n * 100 + m)::int), u(1000 + n::int), 'Space ' || m, (s->>0)::bool, p.id, s->>2, (s->>3)::bool, (s->>4)::int, (s->>5)::numeric,
       CASE WHEN jsonb_typeof(s->6) = 'array' THEN ARRAY(SELECT x FROM jsonb_array_elements_text(s->6) WITH ORDINALITY e(x, o) ORDER BY o) END
  FROM fixture, jsonb_array_elements(j) WITH ORDINALITY e(v, n), jsonb_array_elements(v->2) WITH ORDINALITY f(s, m) JOIN sports p ON p.sport_key = s->>1 WHERE k = 'venues';

ALTER TABLE venues ADD CONSTRAINT venues_sports_in_catalog CHECK (validate_venue_sports(sports));
CREATE TRIGGER trg_venues_touch BEFORE UPDATE ON venues FOR EACH ROW EXECUTE FUNCTION trg_touch_updated_at();
CREATE TRIGGER trg_venues_validate_new_sports BEFORE INSERT OR UPDATE OF sports ON venues FOR EACH ROW EXECUTE FUNCTION trgfn_validate_venue_sports_on_change();
CREATE TRIGGER trg_block_inactive_sport_venue_spaces BEFORE INSERT OR UPDATE ON venue_spaces FOR EACH ROW EXECUTE FUNCTION trgfn_prevent_inactive_sport_usage();
CREATE TRIGGER trg_set_venue_space_capacity BEFORE INSERT OR UPDATE OF sport_variant_keys ON venue_spaces FOR EACH ROW EXECUTE FUNCTION trgfn_set_venue_space_capacity();
CREATE TRIGGER trg_spaces_touch BEFORE UPDATE ON venue_spaces FOR EACH ROW EXECUTE FUNCTION trg_touch_updated_at();

INSERT INTO profiles VALUES (u(1), u(11), 'Coach', NULL, 'partner', true, true);
INSERT INTO host VALUES (u(1));
INSERT INTO classes (id, partner_profile_id, partner_user_id, sport_id, title, pin_lat, pin_lng, capacity, start_at, end_at, price_aed)
SELECT u(n), u(1), u(11), s.id, 'Old ' || s.sport_key, 25, 55, 10, now() + interval '2 days', now() + interval '2 days 1 hour', 50
  FROM (VALUES (501, 'gym_training'), (502, 'padel')) x(n, k) JOIN sports s ON s.sport_key = x.k;
CREATE TABLE backup_gym_20261231.sport_variants AS SELECT * FROM sport_variants;

-- what the rollback has to bring back: data (without updated_at), columns, function bodies, grants, triggers, view
CREATE FUNCTION state() RETURNS TABLE (part text, h text) LANGUAGE sql AS $$
  SELECT 'venues', md5(string_agg((to_jsonb(v) - 'updated_at')::text, E'\n' ORDER BY id)) FROM public.venues v
  UNION ALL SELECT 'spaces', md5(string_agg((to_jsonb(v) - 'updated_at')::text, E'\n' ORDER BY id)) FROM public.venue_spaces v
  UNION ALL SELECT 'sports', md5(string_agg(to_jsonb(v)::text, E'\n' ORDER BY id)) FROM public.sports v
  UNION ALL SELECT 'variants', md5(string_agg(to_jsonb(v)::text, E'\n' ORDER BY id)) FROM public.sport_variants v
  UNION ALL SELECT 'aliases', md5(string_agg(to_jsonb(v)::text, E'\n' ORDER BY alias_key)) FROM public.sport_aliases v
  UNION ALL SELECT 'classes', md5(string_agg(to_jsonb(v)::text, E'\n' ORDER BY id)) FROM public.classes v
  UNION ALL SELECT 'columns', md5(string_agg(table_name || column_name || data_type, ',' ORDER BY table_name, column_name)) FROM information_schema.columns WHERE table_schema = 'public'
  UNION ALL SELECT 'functions', md5(string_agg(pg_get_functiondef(oid) || proowner || (SELECT string_agg(x::text, ',' ORDER BY x::text) FROM unnest(proacl) x), ',' ORDER BY oid::regprocedure::text))
              FROM pg_proc WHERE pronamespace = 'public'::regnamespace AND proname NOT IN ('state', 'u')
  UNION ALL SELECT 'triggers', md5(string_agg(pg_get_triggerdef(oid) || tgenabled::text, ',' ORDER BY tgrelid::regclass::text, tgname)) FROM pg_trigger WHERE NOT tgisinternal
  UNION ALL SELECT 'view', md5(pg_get_viewdef('public.v_venues_with_sports'::regclass) || (SELECT reloptions::text || relacl::text FROM pg_class WHERE oid = 'public.v_venues_with_sports'::regclass))
  UNION ALL SELECT 'backup', md5(string_agg(relname, ',' ORDER BY relname)) FROM pg_class WHERE relnamespace = 'backup_gym_20261231'::regnamespace AND relkind = 'r' $$;
CREATE SCHEMA t;
CREATE TABLE t.state0 AS SELECT * FROM state();
CREATE TABLE t.spaces0 AS SELECT s.*, p.sport_key FROM venue_spaces s JOIN sports p ON p.id = s.sport_id;
CREATE TABLE t.venues0 AS SELECT * FROM venues;
CREATE TABLE t.gymrows0 AS SELECT id, count(*) n FROM v_venues_with_sports WHERE sport_id = '91554c52-47b4-40e2-bf45-5f3b1e67f64a' GROUP BY 1;
CREATE TABLE t.class0 AS SELECT kan1082_class_json(u(501)) AS gym, kan1082_class_json(u(502)) AS padel;
