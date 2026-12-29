-- Rollback for 20261224150000_kan1093_class_optional_details.sql
-- 1. Re-apply the previous bodies of kan1082_class_json and rpc_get_course from
--    20261224120000_kan1093_waitlist_toggle_my_classes_fields.sql (or the latest migration defining them).
-- 2. Drop the 18/23/14/13-arg RPCs and recreate the prior signatures from that same migration,
--    then: REVOKE ALL ... FROM PUBLIC, anon; GRANT EXECUTE ... TO authenticated, service_role.
DROP FUNCTION IF EXISTS public.rpc_create_class(uuid,uuid,text,timestamptz,timestamptz,integer,numeric,text,text,uuid,double precision,double precision,text,uuid,boolean,text,text,text);
DROP FUNCTION IF EXISTS public.rpc_create_course(uuid,uuid,text,smallint[],time,integer,date,integer,integer,text,numeric,numeric,text,text,uuid,double precision,double precision,text,uuid,boolean,text,text,text);
DROP FUNCTION IF EXISTS public.rpc_update_class(uuid,text,text,text,integer,timestamptz,timestamptz,numeric,boolean,boolean,boolean,text,text,text);
DROP FUNCTION IF EXISTS public.rpc_update_course(uuid,text,text,text,integer,numeric,numeric,boolean,boolean,boolean,text,text,text);
-- (recreate prior functions here, per step 2)
ALTER TABLE public.classes DROP COLUMN IF EXISTS ages, DROP COLUMN IF EXISTS what_to_bring, DROP COLUMN IF EXISTS coach_bio;
ALTER TABLE public.courses DROP COLUMN IF EXISTS ages, DROP COLUMN IF EXISTS what_to_bring, DROP COLUMN IF EXISTS coach_bio;
