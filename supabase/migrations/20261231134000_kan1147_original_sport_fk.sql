-- KAN-1147 fix. Drops the foreign key venue_spaces.original_sport_id -> sports. With two links from venue_spaces to sports,
-- the API cannot tell which one the venue page means by sports(...) and answers 300 (PGRST201), so no venue page opens.
-- The column and its values stay.
SET LOCAL lock_timeout = '3s';
ALTER TABLE public.venue_spaces DROP CONSTRAINT venue_spaces_original_sport_id_fkey;
COMMENT ON COLUMN public.venue_spaces.original_sport_id IS 'KAN-1147. The sport of the space before it became a gym_training space; NULL when it was not converted. No foreign key on purpose: a second one to sports breaks sports(...) in the API.';
NOTIFY pgrst, 'reload schema';
