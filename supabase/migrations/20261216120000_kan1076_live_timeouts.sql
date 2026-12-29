-- KAN-1076: live timeouts + deleted squad blocking create.
--
-- 1. notification_settings_guard (BEFORE INSERT OR UPDATE) validated tz with
--    `pg_catalog.pg_timezone_names`, which reads ~1,200 zone files from disk on every call
--    (measured 50 ms warm, ~500 ms cold on this Micro instance). The trigger fires on every
--    rpc_get_my_notification_settings (its INSERT .. ON CONFLICT DO NOTHING fires BEFORE INSERT)
--    and every rpc_set_my_notification_timezone, i.e. on each app cold start, and those
--    reads compete for the instance's small disk/CPU budget with get_home_feed.
--    Replaced by an indexed lookup table filled once from pg_timezone_names (same set of names).
-- 2. squads_owner_user_id_sport_key counted soft-deleted squads (is_active=false), so a founder
--    could not create again after rpc_squad_delete. Replaced by a partial unique index on
--    active squads only (rpc_squad_create's founder_limit_reached check already filters is_active).

BEGIN;

CREATE TABLE IF NOT EXISTS public.tz_names (name text PRIMARY KEY);
INSERT INTO public.tz_names(name) SELECT name FROM pg_catalog.pg_timezone_names ON CONFLICT DO NOTHING;
ALTER TABLE public.tz_names ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS tz_names_read ON public.tz_names;
CREATE POLICY tz_names_read ON public.tz_names FOR SELECT TO authenticated, service_role USING (true);
REVOKE ALL ON public.tz_names FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.tz_names TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.notification_settings_guard()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_bad text;
BEGIN
  IF TG_OP = 'INSERT' OR NEW.tz IS DISTINCT FROM OLD.tz THEN
    -- KAN-1076: indexed table, not pg_timezone_names (a disk scan of every zone file per call).
    IF NOT EXISTS (SELECT 1 FROM public.tz_names WHERE name = NEW.tz) THEN
      RAISE EXCEPTION 'unknown timezone: %', NEW.tz USING ERRCODE = '22023';
    END IF;
  END IF;

  IF TG_OP = 'INSERT' OR NEW.muted_kinds IS DISTINCT FROM OLD.muted_kinds THEN
    SELECT string_agg(k, ', ') INTO v_bad
      FROM unnest(COALESCE(NEW.muted_kinds, '{}')) k
     WHERE public.notification_kind_is_unmutable(k);
    IF v_bad IS NOT NULL THEN
      RAISE EXCEPTION 'security notices cannot be muted: %', v_bad USING ERRCODE = '22023';
    END IF;
  END IF;

  RETURN NEW;
END;
$function$;

ALTER TABLE public.squads DROP CONSTRAINT IF EXISTS squads_owner_user_id_sport_key;
CREATE UNIQUE INDEX IF NOT EXISTS squads_owner_user_id_sport_active_uq
  ON public.squads (owner_user_id, sport) WHERE is_active;

INSERT INTO supabase_migrations.schema_migrations(version, name)
VALUES ('20261216120000', 'kan1076_live_timeouts') ON CONFLICT DO NOTHING;

COMMIT;
