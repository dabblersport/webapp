-- Rollback of KAN-1093 partner create: reverse the text edits, then drop the helper.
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
    n := replace(d, 'public.kan1093_create_actor(p_actor_type)', 'public.choose_actor(p_actor_type)');
    n := replace(n, 'AND (persona_type IN (''player'', ''organiser'', ''partner'')',
                    'AND (persona_type IN (''player'', ''organiser'')');
    n := replace(n, 'pp.persona_type in (''player'', ''organiser'', ''partner'')',
                    'pp.persona_type in (''player'', ''organiser'')');
    IF n <> d THEN EXECUTE n; END IF;
  END LOOP;
END
$mig$;
DROP FUNCTION IF EXISTS public.kan1093_create_actor(text);
