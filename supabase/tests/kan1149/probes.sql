-- KAN-1149 probes, on kan1149_local after files 0, 1 and 2. Each line prints ok or FAIL.
\pset tuples_only on
\pset format unaligned
SELECT CASE WHEN count(*) = 0 THEN 'ok    no game trigger that can notify has fired' ELSE 'FAIL  fired: ' || string_agg(DISTINCT trg, ', ') END FROM fired;
SELECT CASE WHEN count(*) = 15 AND bool_and(to_jsonb(g) - 'sport_variant_id' = to_jsonb(o) - 'sport_variant_id') THEN 'ok    ' ELSE 'FAIL  ' END || count(*) || ' games on T20, same in every other column'
  FROM games g JOIN t.games0 o USING (id) JOIN sport_variants v ON v.id = g.sport_variant_id WHERE v.variant_key = 'cricket_t20';
SELECT CASE WHEN string_agg(coalesce(sport_variant_keys::text, 'null') || ':' || coalesce(capacity::text, 'null'), ' ' ORDER BY id) =
  '{cricket_t20}:12 {cricket_t20,box_cricket}:22 {basketball_full_court,basketball_triples}:10 {volleyball_indoor,volleyball_recreational}:12 {badminton_singles,badminton_doubles}:2 {}:1 null:null {}:4 {football_futsal}:99'
  THEN 'ok    ' ELSE 'FAIL  ' END || 'spaces: order kept, no repeats, capacity kept' FROM venue_spaces;
-- what the n8n node "Create event, game and host roster" picks for its three sports
SELECT CASE WHEN string_agg(k || '=' || p.variant_key, ' ' ORDER BY k) = 'cricket=cricket_t20 football=football_futsal padel=padel_doubles' THEN 'ok    ' ELSE 'FAIL  ' END
       || 'n8n picks ' || string_agg(k || '=' || p.variant_key, ' ' ORDER BY k)
  FROM (VALUES ('football', 10), ('padel', 4), ('cricket', 22)) x(k, cap) JOIN sports s ON s.sport_key = x.k
  JOIN LATERAL (SELECT sv.variant_key FROM sport_variants sv WHERE sv.sport_id = s.id AND sv.is_active AND sv.required_players = x.cap ORDER BY sv.id LIMIT 1) p ON true;
SET ROLE authenticated;
SELECT CASE WHEN count(*) FILTER (WHERE variant_key IN ('football_beach', 'tennis_beach')) = 0 AND count(*) FILTER (WHERE variant_key = 'running_5k') = 1 THEN 'ok    ' ELSE 'FAIL  ' END
       || 'a signed-in reader sees the open variants only' FROM sport_variants;
RESET ROLE;
SELECT CASE WHEN has_schema_privilege('authenticated', 'backup_variants_20261231', 'USAGE') OR has_schema_privilege('service_role', 'backup_variants_20261231', 'USAGE')
       OR has_table_privilege('anon', 'backup_variants_20261231.sports', 'SELECT') THEN 'FAIL  ' ELSE 'ok    ' END || 'the backup schema is closed';
-- the probes themselves can fail: the nudge trigger does fire when event_changed_at moves
BEGIN; UPDATE games SET event_changed_at = now() WHERE id = u(101);
SELECT CASE WHEN count(*) = 1 THEN 'ok    ' ELSE 'FAIL  ' END || 'the trigger log works' FROM fired; ROLLBACK;
