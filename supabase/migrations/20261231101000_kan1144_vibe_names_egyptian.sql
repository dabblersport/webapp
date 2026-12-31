-- KAN-1144. The Arabic vibe names (vibes.label_ar) were formal Arabic; 91 of the 119 become everyday Egyptian, the
-- other 28 already read well and stay. Only label_ar changes; keys, English, order and contexts do not.
-- No trigger sits on vibes and nothing uses label_ar as a key. _post_search_vector() copies it into posts.search_tsv when a
-- post is written, so the few existing posts with a vibe keep the old Arabic word in search until their text is edited.
-- They are not refreshed here: that would update the posts and their activity rows.
-- Also corrects the Arabic spelling of Al Maryah Island in areas.

DO $guard$
BEGIN
  IF (SELECT md5(string_agg(v.key || '=' || coalesce(v.label_ar, ''), E'\n' ORDER BY v.key COLLATE "C")) FROM public.vibes v)
        IS DISTINCT FROM 'e85788bb768a1eb8584909afad6b7a19' THEN
    RAISE EXCEPTION 'kan1144: vibes.label_ar is not what this file was written for';
  END IF;
  IF (SELECT array_agg(a.name_ar) FROM public.areas a WHERE a.city = 'Abu Dhabi' AND a.name = 'Al Maryah Island')
        IS DISTINCT FROM ARRAY['جزيرة الماريه'] THEN
    RAISE EXCEPTION 'kan1144: the Al Maryah Island name is not what this file was written for';
  END IF;
END
$guard$;

UPDATE public.vibes v SET label_ar = n.ar
  FROM (VALUES
  ('all_in', 'بكل قوتي'),
  ('almost_full', 'قرّب يكتمل'),
  ('angry', 'غضبان'),
  ('annoyed', 'متضايق'),
  ('awake', 'صاحي'),
  ('blessed', 'في نعمة'),
  ('boiling_over', 'دمي بيغلي'),
  ('boomerang_thoughts', 'أفكار بترجع تاني'),
  ('bring_it_on', 'وريني اللي عندك'),
  ('broken', 'قلبي مكسور'),
  ('burned_out', 'طاقتي خلصت'),
  ('calm', 'هادي'),
  ('caring', 'حنيّن'),
  ('celestial', 'وسط النجوم'),
  ('clashing', 'مواجهة قوية'),
  ('determined', 'عندي إصرار'),
  ('disappointed', 'أملي خاب'),
  ('disconnected', 'فاصل'),
  ('drained', 'هلكان'),
  ('empowered', 'ثقتي عالية'),
  ('energetic', 'كلي طاقة'),
  ('exploring', 'بستكشف'),
  ('fading', 'بختفي شوية شوية'),
  ('fed_up', 'جبت آخري'),
  ('final_whistle', 'صافرة النهاية'),
  ('flat', 'ماليش مزاج'),
  ('game_on', 'يلا نلعب'),
  ('game_time', 'وقت الماتش'),
  ('get_moving', 'اتحرّك'),
  ('grounded', 'رجلي على الأرض'),
  ('happy', 'مبسوط'),
  ('heard', 'صوتي مسموع'),
  ('heated', 'أعصابي مولّعة'),
  ('heavy', 'الحمل تقيل'),
  ('hopeful', 'عندي أمل'),
  ('hustle_up', 'شدّ حيلك'),
  ('inspired', 'جالي إلهام'),
  ('irritated', 'متنرفز'),
  ('jittery', 'مش على بعضي'),
  ('kickoff_ready', 'جاهز للبداية'),
  ('last_call', 'آخر فرصة'),
  ('layered', 'مشاعر فوق بعض'),
  ('left_out', 'برّه الشلة'),
  ('let_s_go', 'يلا بينا'),
  ('let_s_rally', 'يلا نتجمّع'),
  ('locking_in', 'بنثبّت التشكيلة'),
  ('lonely', 'حاسس بالوحدة'),
  ('longing', 'مشتاق'),
  ('loving', 'كلي حب'),
  ('lunar', 'مزاج قمري'),
  ('manifesting', 'حلمي هيتحقق'),
  ('misty_eyed', 'عيني دمّعت'),
  ('motivated', 'عندي حافز'),
  ('muted', 'صوتي واطي'),
  ('nostalgic', 'حنين لزمان'),
  ('numb', 'مش حاسس بحاجة'),
  ('off_day', 'مش يومي'),
  ('on_edge', 'على أعصابي'),
  ('open_slot', 'فيه مكان فاضي'),
  ('orbiting', 'في مداري'),
  ('overloaded', 'فوق طاقتي'),
  ('overthinking', 'بفكّر زيادة'),
  ('recognized', 'تعبي متقدّر'),
  ('reflective', 'بتأمّل'),
  ('regretful', 'ندمان'),
  ('relaxed', 'رايق'),
  ('resentful', 'شايل في قلبي'),
  ('restless', 'مش قادر أهدى'),
  ('rusty', 'مش في الفورمة'),
  ('salty', 'مقموص'),
  ('shaky', 'مش ثابت'),
  ('short_fused', 'بتعصّب بسرعة'),
  ('slipping', 'مستوايا بينزل'),
  ('sluggish', 'كسلان'),
  ('snappy', 'خلقي ضيّق'),
  ('solar', 'مزاج مشمس'),
  ('stellar', 'بلمع زي النجوم'),
  ('still', 'هدوء تام'),
  ('stressed', 'مضغوط'),
  ('supported', 'عندي سند'),
  ('supportive', 'في ضهرك'),
  ('surprised', 'متفاجئ'),
  ('thankful', 'شاكر'),
  ('tilted', 'دماغي مش معايا'),
  ('together', 'مع بعض'),
  ('uncertain', 'مش متأكد'),
  ('underway', 'شغّال دلوقتي'),
  ('unearthly', 'مش من الكوكب ده'),
  ('warming_up', 'بسخّن'),
  ('wilting', 'دبلان'),
  ('wishing', 'بتمنّى')
  ) AS n(key, ar)
 WHERE v.key = n.key;

UPDATE public.areas SET name_ar = 'جزيرة المارية' WHERE city = 'Abu Dhabi' AND name = 'Al Maryah Island';

DO $guard$
BEGIN
  IF (SELECT md5(string_agg(v.key || '=' || coalesce(v.label_ar, ''), E'\n' ORDER BY v.key COLLATE "C")) FROM public.vibes v)
        IS DISTINCT FROM 'f4b7ab0b2fbe79133cd0e155c6737245' THEN
    RAISE EXCEPTION 'kan1144 result: vibes.label_ar is not what this file was written for';
  END IF;
  IF (SELECT array_agg(a.name_ar) FROM public.areas a WHERE a.city = 'Abu Dhabi' AND a.name = 'Al Maryah Island')
        IS DISTINCT FROM ARRAY['جزيرة المارية'] THEN
    RAISE EXCEPTION 'kan1144 result: the Al Maryah Island name is not what this file was written for';
  END IF;
END
$guard$;
