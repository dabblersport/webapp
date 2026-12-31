-- KAN-1145 probes, on the local harness only. search_old() is the previous body under another name.
-- Every row must have pass = true. P1 to P4 must fail when run with old as the function under test.
\pset format unaligned
CREATE OR REPLACE FUNCTION pg_temp.s(uid uuid, lim int, old bool DEFAULT false) RETURNS jsonb LANGUAGE plpgsql AS $$
BEGIN
  PERFORM set_config('test.uid', coalesce(uid::text, ''), true);
  RETURN CASE WHEN old THEN public.search_old('padel', NULL, NULL, NULL, NULL, lim)
              ELSE public.rpc_unified_search_sectioned('padel', NULL, NULL, NULL, NULL, lim) END;
END $$;
-- owner numbers returned in a section
CREATE OR REPLACE FUNCTION pg_temp.owners(j jsonb, sec text) RETURNS int[] LANGUAGE sql AS $$
  SELECT coalesce(array_agg((regexp_match(r->>'title', '(\d+)'))[1]::int ORDER BY ord), '{}') FROM jsonb_array_elements(j->sec) WITH ORDINALITY e(r, ord) $$;
-- the two new venue keys taken off
CREATE OR REPLACE FUNCTION pg_temp.strip(j jsonb) RETURNS jsonb LANGUAGE sql AS $$
  SELECT jsonb_set(j, '{venues}', (SELECT coalesce(jsonb_agg(r - 'title_ar' - 'subtitle_ar' ORDER BY ord), '[]') FROM jsonb_array_elements(j->'venues') WITH ORDINALITY e(r, ord))) $$;

WITH sec(s) AS (VALUES ('posts'), ('profiles'), ('games'), ('meetups')),
v1 AS (SELECT s, pg_temp.owners(pg_temp.s(u(1), 100, :old), s) o FROM sec),
v2 AS (SELECT s, pg_temp.owners(pg_temp.s(u(2), 100, :old), s) o FROM sec),
v3 AS (SELECT s, pg_temp.owners(pg_temp.s(u(3), 100, :old), s) o FROM sec)
SELECT 'P1 viewer 1 misses 2 (blocked by them) and 3 (blocked them), 39 left' p, bool_and(NOT o && ARRAY[2,3] AND cardinality(o) = 39) pass FROM v1
UNION ALL SELECT 'P2 the blocked person misses the blocker', bool_and(NOT 1 = ANY (o) AND cardinality(o) = 40) FROM v2
UNION ALL SELECT 'P3 the blocker misses the blocked person', bool_and(NOT 1 = ANY (o) AND cardinality(o) = 40) FROM v3
UNION ALL SELECT 'P4 filtered before the LIMIT: 10 rows even with blocks', bool_and(cardinality(x) = 10 AND NOT x && ARRAY[2,3])
   FROM (SELECT pg_temp.owners(pg_temp.s(u(1), 10, :old), s) x FROM sec WHERE s IN ('games', 'meetups', 'profiles')) q
UNION ALL SELECT 'P5 own content and the null owner stay', bool_and(o @> ARRAY[1,41]) FROM v1
UNION ALL SELECT 'P6 squads and challenges unchanged', cardinality(pg_temp.owners(pg_temp.s(u(1), 100), 'squads')) = 41 AND cardinality(pg_temp.owners(pg_temp.s(u(1), 100), 'challenges')) = 41
UNION ALL SELECT 'P7 same as old: unrelated viewer 4, limit 100 and 10',
   pg_temp.strip(pg_temp.s(u(4), 100)) = pg_temp.s(u(4), 100, true) AND pg_temp.strip(pg_temp.s(u(4), 10)) = pg_temp.s(u(4), 10, true)
UNION ALL SELECT 'P8 same as old: signed out, limit 100 and 10',
   pg_temp.strip(pg_temp.s(NULL, 100)) = pg_temp.s(NULL, 100, true) AND pg_temp.strip(pg_temp.s(NULL, 10)) = pg_temp.s(NULL, 10, true)
UNION ALL SELECT 'P9 same as old: short query', public.rpc_unified_search_sectioned('p') = public.search_old('p')
UNION ALL SELECT 'P10 agrees with is_blocked for every viewer and owner',
   (SELECT bool_and((n = ANY (seen)) = NOT public.is_blocked_as(vu, uid))
      FROM (SELECT vv.uid vu, pg_temp.owners(pg_temp.s(vv.uid, 100, :old), 'games') seen FROM o vv WHERE vv.n <= 6) a, o WHERE uid IS NOT NULL)
UNION ALL SELECT 'P11 venue Arabic keys', (SELECT jsonb_agg(jsonb_build_array(r->>'title_ar', r->>'subtitle_ar') ORDER BY ord)
     FROM jsonb_array_elements(pg_temp.s(u(4), 100)->'venues') WITH ORDINALITY e(r, ord))
   = '[["بادل واحد","القوز"],["بادل اتنين","القوز"],["بادل تلاتة",null],["بادل أربعة",null],[null,null],["بادل ستة",null]]'::jsonb
UNION ALL SELECT 'P12 anon and authenticated execute; definer, search_path, volatile', bool_and(prosecdef AND provolatile = 'v' AND proconfig = ARRAY['search_path=public']
     AND has_function_privilege('anon', oid, 'EXECUTE') AND has_function_privilege('authenticated', oid, 'EXECUTE')) FROM pg_proc WHERE proname = 'rpc_unified_search_sectioned';
