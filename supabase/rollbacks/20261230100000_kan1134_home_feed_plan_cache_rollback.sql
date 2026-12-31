-- Rollback for KAN-1134 (20261230100000_kan1134_home_feed_plan_cache.sql).
-- Restores the state captured 2026-12-30: proconfig {search_path=public}, no index on venues(created_at).
BEGIN;
SET LOCAL lock_timeout = '3s';
ALTER FUNCTION public.get_home_feed(integer, timestamptz, uuid, uuid[], uuid, text) RESET plan_cache_mode;
DROP INDEX IF EXISTS public.idx_venues_active_created_at;
DO $post$
DECLARE v_cfg text[];
BEGIN
  SELECT proconfig INTO v_cfg FROM pg_proc
   WHERE oid = 'public.get_home_feed(integer,timestamptz,uuid,uuid[],uuid,text)'::regprocedure;
  IF v_cfg IS DISTINCT FROM ARRAY['search_path=public'] THEN
    RAISE EXCEPTION 'KAN-1134 rollback post-assert failed: cfg=%', v_cfg;
  END IF;
END $post$;
COMMIT;
