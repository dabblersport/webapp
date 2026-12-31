-- Rollback of 20261231101000_kan1144_vibe_names_egyptian.sql: the labels and the area name of 31 Dec 2026.

DO $guard$
BEGIN
  IF (SELECT md5(string_agg(v.key || '=' || coalesce(v.label_ar, ''), E'\n' ORDER BY v.key COLLATE "C")) FROM public.vibes v)
        IS DISTINCT FROM 'f4b7ab0b2fbe79133cd0e155c6737245' THEN
    RAISE EXCEPTION 'kan1144 rollback: vibes.label_ar is not what this file was written for';
  END IF;
  IF (SELECT array_agg(a.name_ar) FROM public.areas a WHERE a.city = 'Abu Dhabi' AND a.name = 'Al Maryah Island')
        IS DISTINCT FROM ARRAY['جزيرة المارية'] THEN
    RAISE EXCEPTION 'kan1144 rollback: the Al Maryah Island name is not what this file was written for';
  END IF;
END
$guard$;

UPDATE public.vibes v SET label_ar = n.ar
  FROM (VALUES
  ('all_in', 'كله على بعضه'),
  ('almost_full', 'يكاد يكتمل'),
  ('angry', 'غاضب'),
  ('annoyed', 'منزعج'),
  ('awake', 'مستيقظ'),
  ('blessed', 'مبارك'),
  ('boiling_over', 'يفور غضبًا'),
  ('boomerang_thoughts', 'أفكار تعود باستمرار'),
  ('bring_it_on', 'فلنبدأ'),
  ('broken', 'منكسر'),
  ('burned_out', 'محترق/منهك'),
  ('calm', 'هادئ'),
  ('caring', 'حنون'),
  ('celestial', 'سماوي'),
  ('clashing', 'في صدام'),
  ('determined', 'مصمّم'),
  ('disappointed', 'مخيّب الأمل'),
  ('disconnected', 'منفصل'),
  ('drained', 'مستنزَف'),
  ('empowered', 'واثق ومتمكّن'),
  ('energetic', 'مليء بالطاقة'),
  ('exploring', 'يستكشف'),
  ('fading', 'يتلاشى'),
  ('fed_up', 'طفح الكيل'),
  ('final_whistle', 'الصفارة الأخيرة'),
  ('flat', 'باهت'),
  ('game_on', 'العب الآن'),
  ('game_time', 'وقت اللعب'),
  ('get_moving', 'تحرّك'),
  ('grounded', 'ثابت'),
  ('happy', 'سعيد'),
  ('heard', 'مسموع'),
  ('heated', 'مشتعل غضبًا'),
  ('heavy', 'مثقل'),
  ('hopeful', 'مفعم بالأمل'),
  ('hustle_up', 'اسرع'),
  ('inspired', 'مُلهم'),
  ('irritated', 'مستاء'),
  ('jittery', 'متوتر بخفة'),
  ('kickoff_ready', 'جاهز للانطلاق'),
  ('last_call', 'الفرصة الأخيرة'),
  ('layered', 'متعدد الطبقات شعوريًا'),
  ('left_out', 'مستبعَد'),
  ('let_s_go', 'لننطلق'),
  ('let_s_rally', 'فلنلتفّ'),
  ('locking_in', 'تثبيت التشكيلة'),
  ('lonely', 'وحيد'),
  ('longing', 'مشْتاق'),
  ('loving', 'محب'),
  ('lunar', 'قمري'),
  ('manifesting', 'يُحقق رغباته'),
  ('misty_eyed', 'دامع العينين'),
  ('motivated', 'متحفّز'),
  ('muted', 'خافت'),
  ('nostalgic', 'شَعور بالحنين'),
  ('numb', 'مخدّر شعوريًا'),
  ('off_day', 'يوم غير موفق'),
  ('on_edge', 'على الحافة'),
  ('open_slot', 'مقعد متاح'),
  ('orbiting', 'منسجم في الدوران'),
  ('overloaded', 'مثقل بالمهام'),
  ('overthinking', 'يفكر بإفراط'),
  ('recognized', 'مقدَّر'),
  ('reflective', 'متأمل'),
  ('regretful', 'نادم'),
  ('relaxed', 'مسترخٍ'),
  ('resentful', 'ساخط'),
  ('restless', 'قلق'),
  ('rusty', 'غير جاهز بعد'),
  ('salty', 'متضايق (بمزاح)'),
  ('shaky', 'غير ثابت'),
  ('short_fused', 'سريع الانفجار'),
  ('slipping', 'ينزلق أداؤه'),
  ('sluggish', 'كسول/بطيء'),
  ('snappy', 'حاد المزاج'),
  ('solar', 'شمسي'),
  ('stellar', 'لامع كالنجم'),
  ('still', 'ساكن'),
  ('stressed', 'متوتر'),
  ('supported', 'مدعوم'),
  ('supportive', 'داعم'),
  ('surprised', 'مندهش'),
  ('thankful', 'ممتن'),
  ('tilted', 'مضطرب ذهنيًا'),
  ('together', 'معًا'),
  ('uncertain', 'غير متأكد'),
  ('underway', 'قيد التنفيذ'),
  ('unearthly', 'غير أرضي'),
  ('warming_up', 'يسخّن'),
  ('wilting', 'ذابل'),
  ('wishing', 'متمنّي')
  ) AS n(key, ar)
 WHERE v.key = n.key;

UPDATE public.areas SET name_ar = 'جزيرة الماريه' WHERE city = 'Abu Dhabi' AND name = 'Al Maryah Island';

DO $guard$
BEGIN
  IF (SELECT md5(string_agg(v.key || '=' || coalesce(v.label_ar, ''), E'\n' ORDER BY v.key COLLATE "C")) FROM public.vibes v)
        IS DISTINCT FROM 'e85788bb768a1eb8584909afad6b7a19' THEN
    RAISE EXCEPTION 'kan1144 rollback result: vibes.label_ar is not what this file was written for';
  END IF;
  IF (SELECT array_agg(a.name_ar) FROM public.areas a WHERE a.city = 'Abu Dhabi' AND a.name = 'Al Maryah Island')
        IS DISTINCT FROM ARRAY['جزيرة الماريه'] THEN
    RAISE EXCEPTION 'kan1144 rollback result: the Al Maryah Island name is not what this file was written for';
  END IF;
END
$guard$;
