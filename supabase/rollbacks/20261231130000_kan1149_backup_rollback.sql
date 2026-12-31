-- Rollback of 20261231130000_kan1149_backup.sql. Run last. After it the other files cannot be rolled back any more.

DO $body$
BEGIN
  IF to_regclass('backup_variants_20261231.kan1149_games') IS NOT NULL
     OR EXISTS (SELECT 1 FROM backup_variants_20261231.sport_variants b WHERE NOT EXISTS (SELECT 1 FROM public.sport_variants v WHERE v.id = b.id))
     OR EXISTS (SELECT 1 FROM public.sport_variants v WHERE v.variant_key = 'football_beach') THEN
    RAISE EXCEPTION 'kan1149 rollback: roll back files 3, 2 and 1 first';
  END IF;
  DROP SCHEMA backup_variants_20261231 CASCADE;
END
$body$;
