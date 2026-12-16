-- Rollback KAN-1076. The unique constraint re-add fails if a founder now has an active and a
-- deleted squad for the same sport; remove the deleted row's duplicate first if so.
BEGIN;
CREATE OR REPLACE FUNCTION public.notification_settings_guard()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_bad text;
BEGIN
  IF TG_OP = 'INSERT' OR NEW.tz IS DISTINCT FROM OLD.tz THEN
    IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_timezone_names WHERE name = NEW.tz) THEN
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
DROP TABLE IF EXISTS public.tz_names;
DROP INDEX IF EXISTS public.squads_owner_user_id_sport_active_uq;
ALTER TABLE public.squads ADD CONSTRAINT squads_owner_user_id_sport_key UNIQUE (owner_user_id, sport);
DELETE FROM supabase_migrations.schema_migrations WHERE version = '20261216120000';
COMMIT;
