-- KAN-1147. Puts the foreign key back. This breaks the venue page of app 1.8.1 again: use it only with an app that names its link.
SET LOCAL lock_timeout = '3s';
ALTER TABLE public.venue_spaces ADD CONSTRAINT venue_spaces_original_sport_id_fkey FOREIGN KEY (original_sport_id) REFERENCES public.sports(id);
NOTIFY pgrst, 'reload schema';
