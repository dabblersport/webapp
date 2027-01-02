-- KAN-1155: five padel courts at Abu Dhabi Padel Hub carried pickleball_doubles. CEO order, 2 January 2027.
-- Applied live on 2 January 2027.
-- Rollback: supabase/rollbacks/20270102170000_kan1155_padel_hub_formats_rollback.sql
CREATE SCHEMA IF NOT EXISTS backup_release182;
REVOKE ALL ON SCHEMA backup_release182 FROM PUBLIC, anon, authenticated;
CREATE TABLE backup_release182.kan1155_spaces AS
  SELECT v.* FROM public.venue_spaces v JOIN public.sports s ON s.id = v.sport_id
   WHERE s.name_en = 'Padel' AND v.sport_variant_keys = ARRAY['pickleball_doubles'];
DO $$
DECLARE n integer;
BEGIN
  IF (SELECT count(*) FROM backup_release182.kan1155_spaces) <> 5 THEN
    RAISE EXCEPTION 'kan1155: expected 5 spaces';
  END IF;
  UPDATE public.venue_spaces v SET sport_variant_keys = ARRAY['padel_doubles']
    FROM backup_release182.kan1155_spaces b WHERE v.id = b.id;
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n <> 5 OR EXISTS (SELECT 1 FROM public.venue_spaces v JOIN backup_release182.kan1155_spaces b ON b.id = v.id
                        WHERE v.capacity IS DISTINCT FROM b.capacity OR v.sport_id IS DISTINCT FROM b.sport_id
                           OR v.is_active IS DISTINCT FROM b.is_active OR v.name_en IS DISTINCT FROM b.name_en) THEN
    RAISE EXCEPTION 'kan1155: something other than the format changed';
  END IF;
END $$;
