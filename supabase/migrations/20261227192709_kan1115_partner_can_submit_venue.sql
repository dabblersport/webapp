-- KAN-1115: a Partner can submit a venue.
-- venue_submissions.organiser_profile_id was NOT NULL and points to public.organiser, which only accepts contributor
-- profiles, so no partner could ever save a submission. Ownership never used it: RLS, submit and approve all read
-- submitted_by_user_id. The column stays for contributors and is empty for partners.
-- Applied 2026-12-27 on the CEO's approval. Rollback: supabase/rollbacks/20261227192709_kan1115_partner_can_submit_venue_rollback.sql
ALTER TABLE public.venue_submissions ALTER COLUMN organiser_profile_id DROP NOT NULL;
