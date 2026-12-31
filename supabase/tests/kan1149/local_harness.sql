-- KAN-1149 local harness. THROWAWAY DATABASE kan1149_local ONLY, never the live project. run_local.sh runs everything.
-- Sports and variants are the live catalogue (from the KAN-1147 fixture); spaces and games are made up in the live shape.
DO $$ BEGIN IF current_database() <> 'kan1149_local' THEN RAISE EXCEPTION 'local database only'; END IF; END $$;
DO $$ DECLARE r text; BEGIN
  FOREACH r IN ARRAY ARRAY['anon', 'authenticated', 'service_role'] LOOP
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = r) THEN EXECUTE 'CREATE ROLE ' || r; END IF;
  END LOOP;
END $$;
CREATE FUNCTION u(n int) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$ SELECT ('00000000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid $$;

CREATE TABLE sports (id uuid PRIMARY KEY, sport_key text NOT NULL UNIQUE, slug text NOT NULL UNIQUE, name_en text NOT NULL, name_ar text NOT NULL UNIQUE,
  category text NOT NULL, is_active boolean NOT NULL, updated_at timestamptz NOT NULL DEFAULT '2026-01-01');
CREATE TABLE sport_variants (id uuid PRIMARY KEY DEFAULT gen_random_uuid(), sport_id uuid NOT NULL REFERENCES sports(id) ON DELETE CASCADE,
  variant_key text NOT NULL UNIQUE, name_en text NOT NULL, name_ar text, required_players integer NOT NULL, players_per_side integer NOT NULL,
  is_indoor boolean, is_outdoor boolean, is_active boolean NOT NULL DEFAULT true, created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(), surface_key text, rule_hint text, search_aliases text[] NOT NULL DEFAULT '{}');
CREATE TABLE sport_aliases (alias_key text PRIMARY KEY, sport_id uuid NOT NULL REFERENCES sports(id) ON DELETE CASCADE);
CREATE TABLE sport_popularity_countries (sport_id uuid NOT NULL REFERENCES sports(id) ON DELETE CASCADE, country_code text NOT NULL, sort_order int, PRIMARY KEY (sport_id, country_code));
CREATE TABLE sport_popularity_regions (sport_id uuid NOT NULL REFERENCES sports(id) ON DELETE CASCADE, region_key_text text NOT NULL, sort_order int, PRIMARY KEY (sport_id, region_key_text));
CREATE TABLE sport_primary_sport_countries (sport_id uuid NOT NULL REFERENCES sports(id) ON DELETE CASCADE, country_code text NOT NULL, sort_order int, PRIMARY KEY (sport_id, country_code));
CREATE TABLE venues (id uuid PRIMARY KEY, sports text[]);
CREATE TABLE venue_spaces (id uuid PRIMARY KEY, venue_id uuid REFERENCES venues(id), sport_id uuid NOT NULL REFERENCES sports(id), sport_variant_keys text[],
  capacity integer, is_active boolean NOT NULL DEFAULT true, updated_at timestamptz NOT NULL DEFAULT now());
CREATE TABLE games (id uuid PRIMARY KEY, sport_variant_id uuid REFERENCES sport_variants(id) ON DELETE SET NULL, event_id uuid, series_id uuid,
  event_changed_at timestamptz, price_aed numeric);
CREATE TABLE game_series (id uuid PRIMARY KEY, sport_variant_id uuid);
CREATE TABLE profiles (id uuid PRIMARY KEY, interests uuid[]);
CREATE TABLE notes (id int, body text, meta jsonb);

\ir ../kan1147/fixture_shape.sql
INSERT INTO sports (id, sport_key, slug, name_en, name_ar, category, is_active)
SELECT (r->>0)::uuid, r->>1, r->>2, r->>3, r->>4, CASE r->>1 WHEN 'padel' THEN 'racket_paddle' WHEN 'tennis' THEN 'racket' ELSE 'other' END, (r->>5)::bool
  FROM fixture, jsonb_array_elements(j) r WHERE k = 'sports';
INSERT INTO sport_variants (id, sport_id, variant_key, name_en, name_ar, required_players, players_per_side, is_indoor, is_outdoor, is_active, surface_key)
SELECT (r->>0)::uuid, (r->>1)::uuid, r->>2, r->>3, r->>4, (r->>5)::int, (r->>6)::int, (r->>7)::bool, (r->>8)::bool, (r->>9)::bool, r->>10
  FROM fixture, jsonb_array_elements(j) r WHERE k = 'variants';
DROP TABLE fixture;
-- popularity rows per sport: countries, regions, primary countries, as counted on live; one other sport keeps its rows
CREATE TEMP TABLE pop AS SELECT * FROM (VALUES ('beach_tennis',3,2,1), ('street_basketball',4,2,0), ('bmx',5,3,0), ('race_walking',6,3,1), ('cross_country_running',5,2,0),
  ('sprinting',6,3,1), ('beach_football',7,3,1), ('marathon',6,4,2), ('track_cycling',6,3,0), ('trail_running',6,3,0), ('gravel_cycling',5,2,0),
  ('open_water_swimming',4,3,0), ('mountain_biking',6,3,0), ('beach_volleyball',6,4,1), ('football',9,5,3)) p(k, c, r, p);
INSERT INTO sport_popularity_countries SELECT s.id, 'C' || i, i FROM pop JOIN sports s ON s.sport_key = pop.k, generate_series(1, pop.c) i;
INSERT INTO sport_popularity_regions SELECT s.id, 'R' || i, i FROM pop JOIN sports s ON s.sport_key = pop.k, generate_series(1, pop.r) i;
INSERT INTO sport_primary_sport_countries SELECT s.id, 'C' || i, i FROM pop JOIN sports s ON s.sport_key = pop.k, generate_series(1, pop.p) i;

INSERT INTO venues VALUES (u(1), ARRAY['cricket']);
INSERT INTO venue_spaces (id, venue_id, sport_id, sport_variant_keys, capacity)
SELECT u(x.n), u(1), s.id, x.keys, x.cap FROM (VALUES
  (1, 'cricket', ARRAY['tennis_ball_cricket'], 12), (2, 'cricket', ARRAY['cricket_t20', 'tennis_ball_cricket', 'box_cricket'], 22),
  (3, 'basketball', ARRAY['basketball_full_court', 'basketball_half_court'], 10), (4, 'volleyball', ARRAY['volleyball_indoor', 'volleyball_recreational'], 12),
  (5, 'badminton', ARRAY['badminton_singles', 'badminton_doubles', 'badminton_mixed_doubles'], 2), (6, 'running', ARRAY['running_road'], 1),
  (7, 'padel', NULL, NULL), (8, 'padel', '{}', 4), (9, 'football', ARRAY['football_futsal'], 99)) x(n, k, keys, cap) JOIN sports s ON s.sport_key = x.k;
INSERT INTO games (id, sport_variant_id, event_id, series_id, price_aed)
SELECT u(100 + n), v.id, u(100 + n), CASE WHEN n = 1 THEN u(900) END, n FROM generate_series(1, 15) n, sport_variants v WHERE v.variant_key = 'cricket_test';
INSERT INTO games (id, sport_variant_id, event_id) SELECT u(200), id, u(200) FROM sport_variants WHERE variant_key = 'football_futsal';
INSERT INTO games (id, event_id) VALUES (u(201), u(201));
INSERT INTO game_series SELECT u(900), id FROM sport_variants WHERE variant_key = 'padel_doubles';
INSERT INTO notes VALUES (1, 'my first marathon is over', '{"note": "marathon day"}');

-- triggers with the live definitions. Those that could notify are replaced by one that writes to fired.
CREATE TABLE fired (trg text);
CREATE FUNCTION log_fired() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN INSERT INTO public.fired VALUES (TG_NAME); RETURN NULL; END $$;
CREATE FUNCTION kan711_assign_event_id() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN IF NEW.event_id IS NULL THEN NEW.event_id := NEW.id; END IF; RETURN NEW; END $$;
CREATE CONSTRAINT TRIGGER trg_games_event_link_check AFTER INSERT OR UPDATE OF id, event_id ON games DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION log_fired();
CREATE CONSTRAINT TRIGGER trg_games_series_occurrence_check AFTER INSERT OR UPDATE OF series_id, event_id ON games DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION log_fired();
CREATE TRIGGER trg_kan711_games_assign_event_id BEFORE INSERT OR UPDATE ON games FOR EACH ROW EXECUTE FUNCTION kan711_assign_event_id();
CREATE TRIGGER trg_kan718_games_series_occurrence AFTER INSERT OR UPDATE OF series_id, event_id ON games FOR EACH ROW EXECUTE FUNCTION log_fired();
CREATE TRIGGER trg_kan950_games_listing_nudge_ins AFTER INSERT ON games FOR EACH ROW EXECUTE FUNCTION log_fired();
CREATE TRIGGER trg_kan950_games_listing_nudge_upd AFTER UPDATE OF event_changed_at ON games FOR EACH ROW WHEN (NEW.event_changed_at IS DISTINCT FROM OLD.event_changed_at) EXECUTE FUNCTION log_fired();
CREATE FUNCTION trgfn_set_venue_space_capacity() RETURNS trigger LANGUAGE plpgsql SET search_path TO 'public', 'pg_temp' AS $$ BEGIN
  IF new.sport_variant_keys IS NOT NULL AND array_length(new.sport_variant_keys, 1) > 0 THEN
    SELECT required_players INTO new.capacity FROM public.sport_variants WHERE variant_key = new.sport_variant_keys[1];
  END IF;
  RETURN new; END $$;
CREATE FUNCTION trg_touch_updated_at() RETURNS trigger LANGUAGE plpgsql AS $$ begin new.updated_at = clock_timestamp(); return new; end $$;
CREATE TRIGGER trg_set_venue_space_capacity BEFORE INSERT OR UPDATE OF sport_variant_keys ON venue_spaces FOR EACH ROW EXECUTE FUNCTION trgfn_set_venue_space_capacity();
CREATE TRIGGER trg_spaces_touch BEFORE UPDATE ON venue_spaces FOR EACH ROW EXECUTE FUNCTION trg_touch_updated_at();

ALTER TABLE sport_variants ENABLE ROW LEVEL SECURITY;
CREATE POLICY sport_variants_read_active ON sport_variants FOR SELECT USING (is_active = true);
CREATE POLICY sport_variants_no_write ON sport_variants FOR ALL USING (false);
GRANT SELECT ON sport_variants TO anon, authenticated;

CREATE FUNCTION state() RETURNS TABLE (part text, h text) LANGUAGE sql AS $$
  SELECT 'sports', md5(string_agg(to_jsonb(x)::text, E'\n' ORDER BY id)) FROM public.sports x
  UNION ALL SELECT 'variants', md5(string_agg(to_jsonb(x)::text, E'\n' ORDER BY id)) FROM public.sport_variants x
  UNION ALL SELECT 'spaces', md5(string_agg((to_jsonb(x) - 'updated_at')::text, E'\n' ORDER BY id)) FROM public.venue_spaces x
  UNION ALL SELECT 'games', md5(string_agg(to_jsonb(x)::text, E'\n' ORDER BY id)) FROM public.games x
  UNION ALL SELECT 'series', md5(string_agg(to_jsonb(x)::text, E'\n' ORDER BY id)) FROM public.game_series x
  UNION ALL SELECT 'profiles', md5(string_agg(to_jsonb(x)::text, E'\n' ORDER BY id)) FROM public.profiles x
  UNION ALL SELECT 'countries', md5(string_agg(to_jsonb(x)::text, E'\n' ORDER BY sport_id, country_code)) FROM public.sport_popularity_countries x
  UNION ALL SELECT 'regions', md5(string_agg(to_jsonb(x)::text, E'\n' ORDER BY sport_id, region_key_text)) FROM public.sport_popularity_regions x
  UNION ALL SELECT 'primary', md5(string_agg(to_jsonb(x)::text, E'\n' ORDER BY sport_id, country_code)) FROM public.sport_primary_sport_countries x
  UNION ALL SELECT 'schemas', string_agg(nspname, ',' ORDER BY nspname) FROM pg_namespace WHERE nspname !~ '^pg_' $$;
CREATE SCHEMA t;
CREATE TABLE t.state0 AS SELECT * FROM state();
CREATE TABLE t.games0 AS SELECT * FROM games;
CREATE TABLE t.spaces0 AS SELECT * FROM venue_spaces;
TRUNCATE fired;
