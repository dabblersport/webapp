-- KAN-1093 (CEO 2026-12-24): a partner persona may create games and meetups.
-- Gates found: choose_actor (a partner has no 'player'/'organiser' profile, so the app's
-- p_actor_type 'player'/'organiser' raised no_profile_of_requested_type), the KAN-440 persona
-- gate in rpc_create_game_legacy_v2, and can_create_meetup (used by rpc_create_meetup_legacy_v2).
-- No RLS insert policy or trigger on games/meetups checks persona (meetups_no_direct_insert
-- blocks all direct inserts; creation is RPC-only).
-- Function bodies are edited from pg_get_functiondef on the live catalogue, so SECURITY,
-- search_path and grants stay as they are. choose_actor itself is unchanged.

CREATE OR REPLACE FUNCTION public.kan1093_create_actor(p_actor_type text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_pid uuid;
BEGIN
  BEGIN
    RETURN public.choose_actor(p_actor_type);
  EXCEPTION WHEN SQLSTATE 'P0001' THEN
    IF SQLERRM <> 'no_profile_of_requested_type' OR p_actor_type NOT IN ('player', 'organiser') THEN
      RAISE;
    END IF;
  END;
  -- KAN-1093: a partner creates as its own partner profile.
  SELECT p.id INTO v_pid FROM public.profiles p
   WHERE p.user_id = public.effective_actor_uid() AND p.persona_type = 'partner' AND p.is_active = true
   ORDER BY p.created_at LIMIT 1;
  IF v_pid IS NULL THEN
    RAISE EXCEPTION USING errcode='P0001', message='no_profile_of_requested_type';
  END IF;
  RETURN v_pid;
END;
$function$;
REVOKE ALL ON FUNCTION public.kan1093_create_actor(text) FROM PUBLIC, anon, authenticated;

DO $mig$
DECLARE
  r record; d text; n text;
BEGIN
  FOR r IN SELECT p.oid, p.proname FROM pg_proc p
            WHERE p.pronamespace = 'public'::regnamespace
              AND p.proname IN ('rpc_create_game','rpc_create_meetup','rpc_create_game_legacy_v2',
                                'rpc_create_meetup_legacy_v2','can_create_meetup')
  LOOP
    d := pg_get_functiondef(r.oid);
    n := replace(d, 'public.choose_actor(p_actor_type)', 'public.kan1093_create_actor(p_actor_type)');
    n := replace(n, 'AND (persona_type IN (''player'', ''organiser'')',
                    'AND (persona_type IN (''player'', ''organiser'', ''partner'')');
    n := replace(n, 'pp.persona_type in (''player'', ''organiser'')',
                    'pp.persona_type in (''player'', ''organiser'', ''partner'')');
    IF n = d THEN RAISE EXCEPTION 'kan1093: % unchanged', r.proname; END IF;
    EXECUTE n;
  END LOOP;
END
$mig$;
