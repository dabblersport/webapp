-- Rollback of 20261230111100_kan1110_area_arabic_names.sql. The app falls back to the English names.
-- Any Arabic name edited by hand after the migration is lost with the column.

DO $guard$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_attribute WHERE attrelid = 'public.areas'::regclass AND attname = 'name_ar' AND NOT attisdropped) THEN
    RAISE EXCEPTION 'kan1110 rollback: areas.name_ar is not there';
  END IF;
END
$guard$;

ALTER TABLE public.areas DROP COLUMN name_ar;
