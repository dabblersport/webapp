-- KAN-1145 / KAN-1144 local harness. THROWAWAY DATABASE ONLY, never the live project.
-- Creates just what rpc_unified_search_sectioned reads. Owners are nullable here on purpose (they are NOT NULL live) so
-- that the null-owner rule can be probed. Next: load the function body of the rollback file, then the migration.
DO $$ BEGIN IF current_database() <> 'kan1145_local' THEN RAISE EXCEPTION 'local database only'; END IF; END $$;
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='anon') THEN CREATE ROLE anon; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='authenticated') THEN CREATE ROLE authenticated; END IF;
END $$;
CREATE EXTENSION unaccent; CREATE EXTENSION citext;
CREATE SCHEMA auth;
CREATE FUNCTION auth.uid() RETURNS uuid LANGUAGE sql STABLE AS $$ SELECT nullif(current_setting('test.uid', true), '')::uuid $$;
GRANT USAGE ON SCHEMA auth TO anon, authenticated;
CREATE TABLE user_blocks(blocker_user_id uuid, blocked_user_id uuid, UNIQUE (blocker_user_id, blocked_user_id));
CREATE FUNCTION public.is_blocked(user_a uuid, user_b uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp' AS $$
  SELECT CASE
    WHEN auth.uid() IS NULL THEN false
    WHEN auth.uid() IS DISTINCT FROM user_a AND auth.uid() IS DISTINCT FROM user_b THEN false
    ELSE EXISTS (SELECT 1 FROM public.user_blocks
      WHERE (blocker_user_id = user_a AND blocked_user_id = user_b) OR (blocker_user_id = user_b AND blocked_user_id = user_a))
  END $$;
CREATE TABLE hashtags(id uuid DEFAULT gen_random_uuid(), tag text, display_tag text, usage_count int, is_banned bool, is_searchable bool, is_approved bool);
CREATE TABLE comments(parent_activity_id uuid, author_user_id uuid, search_tsv tsvector, is_deleted bool DEFAULT false, is_hidden_admin bool DEFAULT false);
CREATE TABLE posts(id uuid, author_user_id uuid, body text, author_display_name text, priority_score int, visibility text DEFAULT 'public',
  is_deleted bool DEFAULT false, is_hidden_admin bool DEFAULT false, is_active bool DEFAULT true,
  search_tsv tsvector GENERATED ALWAYS AS (to_tsvector('simple', body)) STORED);
CREATE TABLE profiles(id uuid DEFAULT gen_random_uuid(), user_id uuid, display_name text, username citext, avatar_url text, persona_type text,
  is_active bool DEFAULT true, search_tsv tsvector GENERATED ALWAYS AS (to_tsvector('simple', display_name)) STORED);
CREATE TABLE events(id uuid, event_type text, title text, creator_user_id uuid, start_at timestamptz, listing_visibility text DEFAULT 'public',
  is_cancelled bool DEFAULT false, search_tsv tsvector GENERATED ALWAYS AS (to_tsvector('simple', title)) STORED);
CREATE VIEW kan714_games_read AS SELECT id AS event_id, is_cancelled FROM events WHERE event_type = 'game';
CREATE VIEW kan714_meetups_read AS SELECT id, id AS event_id, 'Court 1'::text AS location_name, search_tsv, listing_visibility, is_cancelled
  FROM events WHERE event_type = 'meetup';
CREATE TABLE areas(id uuid PRIMARY KEY, city text, name text, name_ar text);
CREATE TABLE venues(id uuid DEFAULT gen_random_uuid(), name_en text, name_ar text, area text, area_id uuid, rating numeric, is_active bool DEFAULT true,
  search_tsv tsvector GENERATED ALWAYS AS (to_tsvector('simple', name_en)) STORED);
CREATE TABLE squads(id uuid DEFAULT gen_random_uuid(), name text, city text, logo_url text, owner_user_id uuid, is_active bool DEFAULT true,
  search_tsv tsvector GENERATED ALWAYS AS (to_tsvector('simple', name)) STORED);
CREATE TABLE challenges(id uuid DEFAULT gen_random_uuid(), title text, status text, owner_user_id uuid, is_active bool DEFAULT true,
  search_tsv tsvector GENERATED ALWAYS AS (to_tsvector('simple', title)) STORED);

-- users 1..40 (uuid ...00NN) and one NULL owner; every one owns a post, a profile, a game, a meetup, a squad, a challenge
CREATE FUNCTION u(n int) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$ SELECT ('00000000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid $$;
CREATE TABLE o AS SELECT n, CASE WHEN n = 41 THEN NULL ELSE u(n) END AS uid FROM generate_series(1, 41) n;
INSERT INTO posts(id, author_user_id, body, author_display_name, priority_score) SELECT u(1000+n), uid, 'padel post '||n, 'U'||n, n FROM o;
INSERT INTO profiles(user_id, display_name, username) SELECT uid, 'Padel Person '||n||repeat(' x', n), 'user'||n FROM o;
INSERT INTO events(id, event_type, title, creator_user_id, start_at) SELECT u(2000+n), 'game', 'Padel game '||n, uid, now() + n * interval '1 hour' FROM o;
INSERT INTO events(id, event_type, title, creator_user_id, start_at) SELECT u(3000+n), 'meetup', 'Padel meetup '||n, uid, now() + n * interval '1 hour' FROM o;
INSERT INTO squads(name, owner_user_id) SELECT 'Padel squad '||n, uid FROM o;
INSERT INTO challenges(title, status, owner_user_id) SELECT 'Padel challenge '||n, 'open', uid FROM o;
INSERT INTO comments(parent_activity_id, author_user_id, search_tsv) VALUES (u(1005), u(2), to_tsvector('simple', 'padel'));
INSERT INTO hashtags(tag, display_tag, usage_count) VALUES ('padel', 'Padel', 5);
INSERT INTO areas VALUES (u(1), 'Dubai', 'Al Quoz', 'القوز'), (u(2), 'Dubai', 'Al Quoz 3', 'القوز 3'),
  (u(3), 'Sharjah', 'Elsewhere', 'مكان تاني'), (u(4), 'Dubai', 'No Arabic', NULL), (u(5), 'Abu Dhabi', 'Al Maryah Island', 'جزيرة الماريه');
INSERT INTO venues(name_en, name_ar, area, area_id, rating) VALUES
  ('Padel same', 'بادل واحد', 'Al Quoz', u(1), 5), ('Padel text differs', 'بادل اتنين', 'Al Quoz', u(2), 4),
  ('Padel other city', 'بادل تلاتة', 'Elsewhere', u(1), 3), ('Padel no text', 'بادل أربعة', NULL, u(1), 2),
  ('Padel no arabic', NULL, 'No Arabic', u(4), 1), ('Padel unknown text', 'بادل ستة', 'Al Quoz / JLT', u(1), 0);
-- viewer 1 blocked 2; 3 blocked viewer 1; 5 and 6 are in a block that does not concern viewer 1; 4 has no block
INSERT INTO user_blocks VALUES (u(1), u(2)), (u(3), u(1)), (u(5), u(6));
-- is_blocked() answers only for the signed-in user, so the probe sets the viewer first
CREATE FUNCTION public.is_blocked_as(viewer uuid, other uuid) RETURNS boolean LANGUAGE plpgsql AS $$
BEGIN PERFORM set_config('test.uid', viewer::text, true); RETURN public.is_blocked(viewer, other); END $$;
