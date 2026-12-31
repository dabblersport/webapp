-- KAN-1134: make each get_home_feed call cheaper. No change to its body, rows, order, visibility or blocking rules.
-- 1. plan_cache_mode = force_generic_plan on the function. Its main query is planned again on every call; measured
--    live 2026-12-30 in one warm session, one viewer: 37 ms per call replanned, 18 ms with the cached plan.
--    The setting is per function, so nothing outside get_home_feed (and what it calls) changes.
-- 2. Index on active venues by created_at. The "venue added in the last 30 days" part walks the whole
--    (name_en, area_id) index once per area in the viewer's city: 1,273 of the query's 2,652 buffer reads.
-- Not a fix for the outages themselves: those are the whole database running short of capacity (see the ticket).
-- Read by: the app (For you) and public.rpc_mark_feed_impressions.
-- Rollback: supabase/rollbacks/20261230100000_kan1134_home_feed_plan_cache_rollback.sql
-- Check:    supabase/tests/kan1134/kan1134_home_feed_same_rows_test.sql (run BEFORE applying; it rolls back)
BEGIN;
SET LOCAL lock_timeout = '3s';
SET LOCAL statement_timeout = '30s';

DO $pre$
DECLARE v_md5 text;
BEGIN
  SELECT md5(prosrc) INTO v_md5 FROM pg_proc
   WHERE oid = 'public.get_home_feed(integer,timestamptz,uuid,uuid[],uuid,text)'::regprocedure;
  IF v_md5 IS DISTINCT FROM 'c5eefac5da9008b90e8b26c2049fedda' THEN
    RAISE EXCEPTION 'KAN-1134 get_home_feed body is not the measured one: %', v_md5;
  END IF;
END $pre$;

-- 384 rows: built in milliseconds, so a plain (transactional) build.
CREATE INDEX IF NOT EXISTS idx_venues_active_created_at
  ON public.venues USING btree (created_at) WHERE (is_active = true);

ALTER FUNCTION public.get_home_feed(integer, timestamptz, uuid, uuid[], uuid, text)
  SET plan_cache_mode = 'force_generic_plan';

DO $post$
DECLARE p pg_proc;
BEGIN
  SELECT * INTO p FROM pg_proc
   WHERE oid = 'public.get_home_feed(integer,timestamptz,uuid,uuid[],uuid,text)'::regprocedure;
  IF md5(p.prosrc) <> 'c5eefac5da9008b90e8b26c2049fedda'
     OR NOT p.prosecdef
     OR NOT p.proconfig @> ARRAY['search_path=public', 'plan_cache_mode=force_generic_plan']
     OR has_function_privilege('anon', p.oid, 'EXECUTE')
     OR NOT has_function_privilege('authenticated', p.oid, 'EXECUTE')
     OR NOT has_function_privilege('service_role', p.oid, 'EXECUTE') THEN
    RAISE EXCEPTION 'KAN-1134 post-assert failed: secdef=% cfg=% acl=%', p.prosecdef, p.proconfig, p.proacl;
  END IF;
  IF to_regclass('public.idx_venues_active_created_at') IS NULL THEN
    RAISE EXCEPTION 'KAN-1134 index missing';
  END IF;
END $post$;
COMMIT;
