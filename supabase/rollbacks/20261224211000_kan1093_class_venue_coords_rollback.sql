-- Rollback of KAN-1093 class venue coords: strip the two added keys.
DO $mig$
DECLARE d text; n text;
BEGIN
  d := pg_get_functiondef('public.kan1082_class_json(uuid)'::regprocedure);
  n := replace(d, '
    ''venue_lat'', (SELECT v.lat FROM public.venue_spaces vs JOIN public.venues v ON v.id = vs.venue_id WHERE vs.id = k.venue_space_id),
    ''venue_lng'', (SELECT v.lng FROM public.venue_spaces vs JOIN public.venues v ON v.id = vs.venue_id WHERE vs.id = k.venue_space_id),', '');
  IF n <> d THEN EXECUTE n; END IF;
  d := pg_get_functiondef('public.rpc_get_course(uuid)'::regprocedure);
  n := replace(d, '
    ''venue_lat'', (SELECT v.lat FROM public.venue_spaces vs JOIN public.venues v ON v.id = vs.venue_id WHERE vs.id = co.venue_space_id),
    ''venue_lng'', (SELECT v.lng FROM public.venue_spaces vs JOIN public.venues v ON v.id = vs.venue_id WHERE vs.id = co.venue_space_id),', '');
  IF n <> d THEN EXECUTE n; END IF;
END
$mig$;
