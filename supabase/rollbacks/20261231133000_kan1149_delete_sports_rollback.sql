-- Rollback of 20261231133000_kan1149_delete_sports.sql. Puts the 14 sports, their variants and popularity rows back from
-- backup_variants_20261231, with their ids, and the interests if file 3 cleared them. Files 1 and 2 do not matter.
-- A column added to one of these tables since then makes the INSERT fail: list the columns in that case.

DO $body$
DECLARE
  c_keys constant text[] := ARRAY['beach_football', 'beach_tennis', 'street_basketball', 'beach_volleyball', 'open_water_swimming',
    'marathon', 'trail_running', 'cross_country_running', 'sprinting', 'race_walking', 'mountain_biking', 'track_cycling',
    'gravel_cycling', 'bmx'];
  v_ids uuid[]; n integer;
BEGIN
  PERFORM set_config('lock_timeout', '3s', true);
  IF EXISTS (SELECT 1 FROM public.sports s WHERE s.sport_key = ANY (c_keys)) THEN
    RAISE EXCEPTION 'kan1149 rollback: file 3 has not run';
  END IF;
  SELECT array_agg(b.id) INTO v_ids FROM backup_variants_20261231.sports b WHERE b.sport_key = ANY (c_keys);
  INSERT INTO public.sports SELECT b.* FROM backup_variants_20261231.sports b WHERE b.id = ANY (v_ids);
  INSERT INTO public.sport_variants SELECT b.* FROM backup_variants_20261231.sport_variants b WHERE b.sport_id = ANY (v_ids);
  INSERT INTO public.sport_popularity_countries SELECT b.* FROM backup_variants_20261231.sport_popularity_countries b WHERE b.sport_id = ANY (v_ids);
  INSERT INTO public.sport_popularity_regions SELECT b.* FROM backup_variants_20261231.sport_popularity_regions b WHERE b.sport_id = ANY (v_ids);
  INSERT INTO public.sport_primary_sport_countries SELECT b.* FROM backup_variants_20261231.sport_primary_sport_countries b WHERE b.sport_id = ANY (v_ids);
  IF to_regclass('backup_variants_20261231.kan1149_interests') IS NOT NULL THEN
    UPDATE public.profiles p SET interests = b.old_interests FROM backup_variants_20261231.kan1149_interests b
     WHERE b.id = p.id AND p.interests = b.new_interests;
    GET DIAGNOSTICS n = ROW_COUNT;
    IF n <> (SELECT count(*) FROM backup_variants_20261231.kan1149_interests) THEN
      RAISE EXCEPTION 'kan1149 rollback: the interests were edited since';
    END IF;
    DROP TABLE backup_variants_20261231.kan1149_interests;
  END IF;
END
$body$;
