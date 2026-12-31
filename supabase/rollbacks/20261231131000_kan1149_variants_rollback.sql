-- Rollback of 20261231131000_kan1149_variants.sql. Run after the rollback of file 2.
-- Removes the 11 new variants and puts the old names back. It stops if a game, series, space or class uses a new variant.

DO $body$
DECLARE
  c_new constant text[] := ARRAY['football_beach', 'tennis_beach', 'running_sprint', 'running_5k', 'running_10k', 'running_half_marathon',
    'running_marathon', 'running_race_walking', 'cycling_road', 'cycling_mountain', 'cycling_track'];
  n integer;
BEGIN
  PERFORM set_config('lock_timeout', '3s', true);
  LOCK TABLE public.venue_spaces, public.game_series IN SHARE ROW EXCLUSIVE MODE;
  PERFORM 1 FROM public.sport_variants v WHERE v.variant_key = ANY (c_new) ORDER BY v.id FOR UPDATE;
  IF to_regclass('backup_variants_20261231.kan1149_games') IS NOT NULL THEN RAISE EXCEPTION 'kan1149 rollback: roll back file 2 first'; END IF;
  IF EXISTS (SELECT 1 FROM public.sport_variants v WHERE v.variant_key = ANY (c_new) AND (
         EXISTS (SELECT 1 FROM public.games x WHERE x.sport_variant_id = v.id)
      OR EXISTS (SELECT 1 FROM public.game_series x WHERE x.sport_variant_id = v.id)
      OR EXISTS (SELECT 1 FROM public.venue_spaces x WHERE v.variant_key = ANY (x.sport_variant_keys)))) THEN
    RAISE EXCEPTION 'kan1149 rollback: a game, series or space uses a new variant';
  END IF;
  DELETE FROM public.sport_variants v WHERE v.variant_key = ANY (c_new);
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n <> 11 THEN RAISE EXCEPTION 'kan1149 rollback: file 1 has not run'; END IF;
  UPDATE public.sport_variants v
     SET name_en = b.name_en, name_ar = b.name_ar, players_per_side = b.players_per_side, required_players = b.required_players,
         is_active = b.is_active, search_aliases = b.search_aliases, updated_at = b.updated_at
    FROM backup_variants_20261231.sport_variants b JOIN public.sports s ON s.id = b.sport_id
   WHERE v.id = b.id AND v.updated_at <> b.updated_at AND s.sport_key IN ('football', 'padel', 'tennis', 'badminton', 'basketball',
         'volleyball', 'cricket', 'swimming', 'running', 'road_cycling');
  UPDATE public.sports s SET category = b.category, name_ar = b.name_ar, updated_at = b.updated_at
    FROM backup_variants_20261231.sports b WHERE b.id = s.id AND s.sport_key IN ('padel', 'road_cycling');
END
$body$;
