-- Rollback of KAN-1115 (partner venue submissions). Fails while any partner submission exists (organiser_profile_id
-- empty): decide what happens to those rows first; this file does not delete them.
ALTER TABLE public.venue_submissions ALTER COLUMN organiser_profile_id SET NOT NULL;
