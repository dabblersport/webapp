-- KAN-1104 checks. Read only: run after 20261230110000 as postgres. Every row must have pass = true.
-- Seen failing before the migration (on a local copy of the live bodies): R1, T1, T2, T3, T4.
WITH a AS (
  SELECT public.kan1123_rescheduled_args('2027-01-05 15:00+00', '2027-01-06 16:30+00', true) AS j
), f AS (
  SELECT p.proname, p.prosrc, p.prosecdef, p.proconfig, p.proacl::text AS acl FROM pg_proc p
   WHERE p.pronamespace = 'public'::regnamespace
     AND p.proname IN ('reminder_job_process', 'class_reminder_job_process', 'kan1123_rescheduled_args', 'kan981_consume_event_changes')
)
SELECT 'R1 class.rescheduled args carry the raw times' AS probe,
       (j->>'when_at')::timestamptz = '2027-01-06 16:30+00' AND (j->>'old_when_at')::timestamptz = '2027-01-05 15:00+00'
       AND j->>'tz' = 'Asia/Dubai' AS pass FROM a
UNION ALL SELECT 'R2 and the same text as before',
       j->>'when_en' = 'Wed 6 Jan, 8:30 PM' AND j->>'old_when_en' = 'Tue 5 Jan, 7:00 PM' AND j ? 'leave_line_ar' FROM a
UNION ALL SELECT 'T1 game / meetup reminder sends tz', prosrc LIKE '%''tz'', v_tz%' FROM f WHERE proname = 'reminder_job_process'
UNION ALL SELECT 'T2 class reminder sends tz', prosrc LIKE '%''tz'', k.timezone%' FROM f WHERE proname = 'class_reminder_job_process'
UNION ALL SELECT 'T3 time change sends old and new', prosrc LIKE '%''old_at'', o_start%' AND prosrc LIKE '%''new_at'', ev.start_at%'
       FROM f WHERE proname = 'kan981_consume_event_changes'
UNION ALL SELECT 'T4 a cancelled occurrence sends when_at', prosrc LIKE '%''when_at'', ev.start_at%'
       FROM f WHERE proname = 'kan981_consume_event_changes'
UNION ALL SELECT 'G1 grants, definer and search_path unchanged',
       count(*) = 4 AND bool_and(acl NOT LIKE '%anon=%' AND acl NOT LIKE '%authenticated=%' AND acl NOT LIKE '{=X%')
       AND bool_and(prosecdef = (proname <> 'kan1123_rescheduled_args')) AND bool_and(proconfig = ARRAY['search_path=""']) FROM f;

-- An hour or more later: every new reminder must have tz (missing_tz = 0).
SELECT kind_key, count(*) AS sent, count(*) FILTER (WHERE NOT args ? 'tz') AS missing_tz
  FROM public.notifications
 WHERE created_at > now() - interval '1 hour'
   AND kind_key IN ('game.reminder', 'meetup.reminder', 'meetup.confirm_attendance', 'class.reminder', 'class.rescheduled',
                    'game.time_changed', 'meetup.time_changed')
 GROUP BY 1 ORDER BY 1;
