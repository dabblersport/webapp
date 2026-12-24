-- KAN-1093: venue coordinates for class/course maps. kan1082_class_json (rpc_get_class, the class
-- lists, and rpc_get_course's sessions) and rpc_get_course gain venue_lat / venue_lng from
-- venues.lat / venues.lng through venue_spaces.venue_id. Edited from pg_get_functiondef on the
-- live catalogue, so SECURITY, search_path and grants stay as they are.
DO $mig$
DECLARE d text; n text;
BEGIN
  d := pg_get_functiondef('public.kan1082_class_json(uuid)'::regprocedure);
  n := replace(d, '''pin_lat'', k.pin_lat, ''pin_lng'', k.pin_lng,',
    '''pin_lat'', k.pin_lat, ''pin_lng'', k.pin_lng,
    ''venue_lat'', (SELECT v.lat FROM public.venue_spaces vs JOIN public.venues v ON v.id = vs.venue_id WHERE vs.id = k.venue_space_id),
    ''venue_lng'', (SELECT v.lng FROM public.venue_spaces vs JOIN public.venues v ON v.id = vs.venue_id WHERE vs.id = k.venue_space_id),');
  IF n = d THEN RAISE EXCEPTION 'kan1093: kan1082_class_json unchanged'; END IF;
  EXECUTE n;

  d := pg_get_functiondef('public.rpc_get_course(uuid)'::regprocedure);
  n := replace(d, '''pin_lat'', co.pin_lat, ''pin_lng'', co.pin_lng,',
    '''pin_lat'', co.pin_lat, ''pin_lng'', co.pin_lng,
    ''venue_lat'', (SELECT v.lat FROM public.venue_spaces vs JOIN public.venues v ON v.id = vs.venue_id WHERE vs.id = co.venue_space_id),
    ''venue_lng'', (SELECT v.lng FROM public.venue_spaces vs JOIN public.venues v ON v.id = vs.venue_id WHERE vs.id = co.venue_space_id),');
  IF n = d THEN RAISE EXCEPTION 'kan1093: rpc_get_course unchanged'; END IF;
  EXECUTE n;
END
$mig$;
