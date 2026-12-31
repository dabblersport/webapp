-- KAN-1149, file 0 of 3. Copies of everything the next files touch, in a schema that only postgres can open.
-- games_variants and game_series_variants hold ids only. No function is changed by this ticket, so none is copied.
-- No BEGIN/COMMIT inside: send the file as it is through apply_migration.

SET LOCAL lock_timeout = '3s';

CREATE SCHEMA backup_variants_20261231;
REVOKE ALL ON SCHEMA backup_variants_20261231 FROM PUBLIC, anon, authenticated, service_role;

CREATE TABLE backup_variants_20261231.sports AS SELECT * FROM public.sports;
CREATE TABLE backup_variants_20261231.sport_variants AS SELECT * FROM public.sport_variants;
CREATE TABLE backup_variants_20261231.sport_aliases AS SELECT * FROM public.sport_aliases;
CREATE TABLE backup_variants_20261231.venue_spaces AS SELECT * FROM public.venue_spaces;
CREATE TABLE backup_variants_20261231.venues_sports AS SELECT id, sports FROM public.venues;
CREATE TABLE backup_variants_20261231.games_variants AS SELECT id, sport_variant_id FROM public.games;
CREATE TABLE backup_variants_20261231.game_series_variants AS SELECT id, sport_variant_id FROM public.game_series;
CREATE TABLE backup_variants_20261231.sport_popularity_countries AS SELECT * FROM public.sport_popularity_countries;
CREATE TABLE backup_variants_20261231.sport_popularity_regions AS SELECT * FROM public.sport_popularity_regions;
CREATE TABLE backup_variants_20261231.sport_primary_sport_countries AS SELECT * FROM public.sport_primary_sport_countries;

REVOKE ALL ON ALL TABLES IN SCHEMA backup_variants_20261231 FROM PUBLIC, anon, authenticated, service_role;
