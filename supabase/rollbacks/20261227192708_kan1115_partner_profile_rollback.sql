-- Rollback of KAN-1115: drop the Partner profile read. Nothing else was changed.
DROP FUNCTION IF EXISTS public.rpc_partner_profile(uuid);
