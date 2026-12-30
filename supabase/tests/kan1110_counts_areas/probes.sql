-- KAN-1110 checks. Read only: run after 20261230111000 and 20261230111100 as postgres. Every row must have pass = true.
WITH c AS (
  SELECT s.id, s.player_count,
         (SELECT count(DISTINCT sp.profile_id) FROM public.sport_profiles sp JOIN public.profiles p ON p.id = sp.profile_id
           WHERE sp.sport_id = s.id AND sp.hidden_at IS NULL AND p.is_active AND p.persona_type = 'contributor') AS want
    FROM public.sports s
)
SELECT 'P1 sports.player_count = active contributors with a visible card' AS probe,
       bool_and(player_count = want) AS pass, count(*) FILTER (WHERE player_count <> want)::text AS detail FROM c
UNION ALL SELECT 'P2 both functions filter on contributor', count(*) = 2, string_agg(p.proname, ', ') FROM pg_proc p
   WHERE p.pronamespace = 'public'::regnamespace AND p.proname IN ('recompute_sport_user_counts', 'rpc_sport_overview')
     AND p.prosrc LIKE '%p.persona_type = ''contributor''%'
UNION ALL SELECT 'P3 rpc_sport_overview: authenticated yes, anon no',
       has_function_privilege('authenticated', 'public.rpc_sport_overview(uuid,text)', 'EXECUTE')
       AND NOT has_function_privilege('anon', 'public.rpc_sport_overview(uuid,text)', 'EXECUTE'), NULL
UNION ALL SELECT 'A1 every area a venue uses has an Arabic name', count(*) = 0, string_agg(DISTINCT a.name, ', ')
   FROM public.venues v JOIN public.areas a ON a.id = v.area_id WHERE a.name_ar IS NULL
UNION ALL SELECT 'A2 the app can read it and cannot write it',
       has_column_privilege('authenticated', 'public.areas', 'name_ar', 'SELECT')
       AND has_column_privilege('anon', 'public.areas', 'name_ar', 'SELECT')
       AND NOT has_column_privilege('authenticated', 'public.areas', 'name_ar', 'UPDATE')
       AND NOT has_column_privilege('anon', 'public.areas', 'name_ar', 'UPDATE'), NULL
UNION ALL SELECT 'A3 one English name has one Arabic name', count(*) = 0, string_agg(name, ', ')
   FROM (SELECT name FROM public.areas GROUP BY city, name HAVING count(DISTINCT name_ar) > 1) d;
