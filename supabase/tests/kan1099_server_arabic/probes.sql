-- KAN-1099 checks. Read only: run after 20261230112000 as postgres. Every row must have pass = true.
WITH k AS (
  SELECT key, concat_ws(' ', title_template_ar, body_template_ar, label_ar) AS ar,
         (SELECT array_agg(DISTINCT m[1] ORDER BY m[1]) FROM regexp_matches(title_template_en, '\{(\w+)\}', 'g') m) AS te,
         (SELECT array_agg(DISTINCT m[1] ORDER BY m[1]) FROM regexp_matches(title_template_ar, '\{(\w+)\}', 'g') m) AS ta
    FROM public.notification_kinds
)
SELECT 'K1 no standard-Arabic marker left in the kinds' AS probe, count(*) = 0 AS pass, string_agg(key, ', ') AS detail FROM k
 WHERE ar ~ '(مباراة|مباراتك|مباريات|منشور|الملف الشخصي|كلمة المرور|البريد|الآن|سوف|يمكنك|لعرض|أُلغي|الدورة|تم إلغاء|انتهى|غادر )'
UNION ALL SELECT 'K2 Arabic and English titles use the same placeholders', count(*) = 0, string_agg(key, ', ') FROM k
 WHERE te IS DISTINCT FROM ta
UNION ALL SELECT 'F1 no standard-Arabic marker left in the text functions', count(*) = 0, string_agg(p.proname, ', ') FROM pg_proc p
 WHERE p.pronamespace = 'public'::regnamespace
   AND p.proname IN ('reminder_job_process', 'class_reminder_job_process', 'kan1088_booked_args', 'kan981_consume_event_changes',
                     'kan981_event_title', 'kan981_fmt_span', 'kan981_place_name', 'kan981_value_label', 'live_activity_enqueue',
                     'notification_aggregate_actor_phrase', 'notification_aggregate_add', 'notify_v2')
   AND p.prosrc ~ '(مباراة|مباراتك|لقاؤك|غدًا|اليوم الساعة|شخص ما|آخرين|سيُحدَّد|يمكنه|الثلاثاء)'
UNION ALL SELECT 'F2 grouped names', public.notification_aggregate_actor_phrase('سارة', 3, 'ar') = 'سارة و3 تانيين',
       public.notification_aggregate_actor_phrase('سارة', 3, 'ar')
UNION ALL SELECT 'F3 English did not move', public.notification_aggregate_actor_phrase('Sara', 3, 'en') = 'Sara and 3 others',
       public.notification_aggregate_actor_phrase('Sara', 3, 'en');
