-- KAN-1110 item 6. Areas have no Arabic name, so an Arabic screen shows "Al Quoz" and a search for "القوز" finds nothing.
-- public.areas gets one nullable column, name_ar, filled for the 180 names in use today. The app reads it with the
-- area list and falls back to the English name while it is empty, so a new area (upsert_area_from_mapbox) simply shows in
-- English until somebody names it.
-- Reading: areas already grants SELECT on the whole table to anon and authenticated with a "true" policy, and neither
-- role can write it; the new column follows that. No grant changes here.
-- "-- ?" marks the 20 names whose Arabic needs a person's eye before this is applied.

DO $guard$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute WHERE attrelid = 'public.areas'::regclass AND attname = 'name_ar' AND NOT attisdropped) THEN
    RAISE EXCEPTION 'kan1110: areas.name_ar already exists';
  END IF;
END
$guard$;

ALTER TABLE public.areas ADD COLUMN name_ar text
  CONSTRAINT areas_name_ar_not_blank CHECK (name_ar IS NULL OR btrim(name_ar) <> '');
COMMENT ON COLUMN public.areas.name_ar IS 'KAN-1110: the area''s Arabic name. NULL = the app shows name.';

UPDATE public.areas a SET name_ar = v.ar
  FROM (VALUES
  ('Abu Dhabi', 'Al Forsan', 'الفرسان'),
  ('Abu Dhabi', 'Al Maryah Island', 'جزيرة الماريه'),
  ('Abu Dhabi', 'Bani Yas', 'بني ياس'),
  ('Abu Dhabi', 'Hudayriyat Island', 'جزيرة الحديريات'),
  ('Abu Dhabi', 'Khalifa City', 'مدينة خليفة'),
  ('Abu Dhabi', 'Khalifa City (SW17)', 'مدينة خليفة (SW17)'),
  ('Abu Dhabi', 'Masdar City', 'مدينة مصدر'),
  ('Abu Dhabi', 'Sas Al Nakhl, Khalifa City', 'ساس النخل، مدينة خليفة'),
  ('Abu Dhabi', 'Sheikha Fatima Bint Mubarak Street', 'شارع الشيخة فاطمة بنت مبارك'),
  ('Abu Dhabi', 'Yas Acres', 'ياس إيكرز'),
  ('Abu Dhabi', 'Yas Island', 'جزيرة ياس'),
  ('Abu Dhabi', 'Zayed Sports City', 'مدينة زايد الرياضية'),
  ('Ajman', 'Ajman', 'عجمان'),
  ('Ajman', 'Ajman Academy', 'أكاديمية عجمان'),
  ('Ajman', 'Ajman City Centre', 'سيتي سنتر عجمان'),
  ('Ajman', 'Ajman Downtown', 'وسط مدينة عجمان'),  -- ?
  ('Ajman', 'Ajman Oval Area', 'منطقة عجمان أوفال'),  -- ?
  ('Ajman', 'Al Jerf Industrial 1', 'الجرف الصناعية 1'),
  ('Ajman', 'Al Jurf 1, Mid Sector', 'الجرف 1، القطاع الأوسط'),  -- ?
  ('Ajman', 'Al Jurf 2', 'الجرف 2'),
  ('Ajman', 'City Centre Ajman', 'سيتي سنتر عجمان'),
  ('Dubai', 'Abu Hail', 'أبو هيل'),
  ('Dubai', 'Al Barsha', 'البرشاء'),
  ('Dubai', 'Al Barsha 1', 'البرشاء 1'),
  ('Dubai', 'Al Barsha 2', 'البرشاء 2'),
  ('Dubai', 'Al Barsha South', 'البرشاء جنوب'),
  ('Dubai', 'Al Fahidi', 'الفهيدي'),
  ('Dubai', 'Al Furjan', 'الفرجان'),
  ('Dubai', 'Al Garhoud', 'القرهود'),
  ('Dubai', 'Al Habtoor City', 'مدينة الحبتور'),
  ('Dubai', 'Al Habtoor City / Al Meydan Road', 'مدينة الحبتور / شارع الميدان'),
  ('Dubai', 'Al Hamriya', 'الحمرية'),
  ('Dubai', 'Al Jaddaf', 'الجداف'),
  ('Dubai', 'Al Karama', 'الكرامة'),
  ('Dubai', 'Al Khail Gate', 'بوابة الخيل'),
  ('Dubai', 'Al Khawaneej', 'الخوانيج'),
  ('Dubai', 'Al Khawaneej 2', 'الخوانيج 2'),
  ('Dubai', 'Al Kheeran', 'الخيران'),
  ('Dubai', 'Al Mamzar', 'الممزر'),
  ('Dubai', 'Al Manara', 'المنارة'),
  ('Dubai', 'Al Mankhool', 'المنخول'),
  ('Dubai', 'Al Manzil', 'المنزل'),
  ('Dubai', 'Al Mina', 'الميناء'),
  ('Dubai', 'Al Mizhar 1', 'المزهر 1'),
  ('Dubai', 'Al Muraqqabat', 'المرقبات'),
  ('Dubai', 'Al Muteena', 'المطينة'),
  ('Dubai', 'Al Nahda / Olympia Gym area', 'النهدة / منطقة أولمبيا جيم'),  -- ?
  ('Dubai', 'Al Nahda 1', 'النهدة 1'),
  ('Dubai', 'Al Nahda 2', 'النهدة 2'),
  ('Dubai', 'Al Quoz', 'القوز'),
  ('Dubai', 'Al Quoz 3', 'القوز 3'),
  ('Dubai', 'Al Quoz Industrial 1', 'القوز الصناعية 1'),
  ('Dubai', 'Al Quoz Industrial 3', 'القوز الصناعية 3'),
  ('Dubai', 'Al Quoz Industrial 4', 'القوز الصناعية 4'),
  ('Dubai', 'Al Quoz Industrial Area 1', 'القوز الصناعية 1'),
  ('Dubai', 'Al Quoz Industrial Area 2', 'القوز الصناعية 2'),
  ('Dubai', 'Al Quoz Industrial Area 3', 'القوز الصناعية 3'),
  ('Dubai', 'Al Quoz Industrial Area 4', 'القوز الصناعية 4'),
  ('Dubai', 'Al Quoz Pond Park', 'حديقة بحيرة القوز'),  -- ?
  ('Dubai', 'Al Qusais', 'القصيص'),
  ('Dubai', 'Al Qusais 2', 'القصيص 2'),
  ('Dubai', 'Al Qusais Industrial 1', 'القصيص الصناعية 1'),
  ('Dubai', 'Al Qusais Industrial Area', 'القصيص الصناعية'),
  ('Dubai', 'Al Raffa', 'الرفاعة'),  -- ?
  ('Dubai', 'Al Rashidiya', 'الراشدية'),
  ('Dubai', 'Al Rigga', 'الرقة'),
  ('Dubai', 'Al Safa', 'الصفا'),
  ('Dubai', 'Al Satwa', 'السطوة'),
  ('Dubai', 'Al Sufouh', 'الصفوح'),
  ('Dubai', 'Al Twar', 'الطوار'),
  ('Dubai', 'Al Warqa', 'الورقاء'),
  ('Dubai', 'Al Warqa 1', 'الورقاء 1'),
  ('Dubai', 'Al Wasl', 'الوصل'),
  ('Dubai', 'Arabian Ranches 2', 'المرابع العربية 2'),
  ('Dubai', 'Arjan', 'أرجان'),
  ('Dubai', 'Barsha Heights', 'برشا هايتس'),
  ('Dubai', 'Bluewaters Island', 'جزيرة بلوواترز'),
  ('Dubai', 'Bur Dubai', 'بر دبي'),
  ('Dubai', 'Business Bay', 'الخليج التجاري'),
  ('Dubai', 'City Walk', 'سيتي ووك'),
  ('Dubai', 'DAMAC Hills', 'داماك هيلز'),
  ('Dubai', 'Deira', 'ديرة'),
  ('Dubai', 'Deira - Al Garhoud', 'ديرة - القرهود'),
  ('Dubai', 'Deira City Centre', 'ديرة سيتي سنتر'),
  ('Dubai', 'DIFC', 'مركز دبي المالي العالمي'),
  ('Dubai', 'Discovery Gardens', 'ديسكفري جاردنز'),
  ('Dubai', 'Downtown Dubai', 'وسط مدينة دبي'),
  ('Dubai', 'Dubai Design District', 'حي دبي للتصميم'),
  ('Dubai', 'Dubai Hills Estate', 'دبي هيلز استيت'),
  ('Dubai', 'Dubai Investment Park', 'مجمع دبي للاستثمار'),
  ('Dubai', 'Dubai Investment Park 1', 'مجمع دبي للاستثمار 1'),
  ('Dubai', 'Dubai Investment Park 2', 'مجمع دبي للاستثمار 2'),
  ('Dubai', 'Dubai Ladies Club', 'نادي دبي للسيدات'),
  ('Dubai', 'Dubai Marina', 'دبي مارينا'),
  ('Dubai', 'Dubai Media City', 'مدينة دبي للإعلام'),
  ('Dubai', 'Dubai Production City', 'مدينة دبي للإنتاج'),
  ('Dubai', 'Dubai Science Park', 'مجمع دبي للعلوم'),
  ('Dubai', 'Dubai Silicon Oasis', 'واحة دبي للسيليكون'),
  ('Dubai', 'Dubai South', 'دبي الجنوب'),
  ('Dubai', 'Dubai Sports City', 'مدينة دبي الرياضية'),
  ('Dubai', 'Dubai Sports City - Sports Village', 'مدينة دبي الرياضية - القرية الرياضية'),  -- ?
  ('Dubai', 'Dubai Sports City (Al Hebiah 4)', 'مدينة دبي الرياضية (الحبية 4)'),
  ('Dubai', 'Dubai Studio City', 'مدينة دبي للاستوديوهات'),
  ('Dubai', 'Dubai World Trade Centre', 'مركز دبي التجاري العالمي'),
  ('Dubai', 'Dubailand', 'دبي لاند'),
  ('Dubai', 'Falcon City', 'فالكون سيتي'),
  ('Dubai', 'Falcon City of Wonders, Wadi Al Safa 2', 'فالكون سيتي، وادي الصفا 2'),
  ('Dubai', 'Hor Al Anz', 'هور العنز'),
  ('Dubai', 'Ibn Battuta', 'ابن بطوطة'),
  ('Dubai', 'International City', 'المدينة العالمية'),
  ('Dubai', 'Jebel Ali Industrial 1', 'جبل علي الصناعية 1'),
  ('Dubai', 'Jebel Ali Village', 'قرية جبل علي'),
  ('Dubai', 'JLT', 'أبراج بحيرات جميرا'),
  ('Dubai', 'Jumeirah 1', 'جميرا 1'),
  ('Dubai', 'Jumeirah 2', 'جميرا 2'),
  ('Dubai', 'Jumeirah 3', 'جميرا 3'),
  ('Dubai', 'Jumeirah Beach Residence', 'جميرا بيتش ريزيدنس'),
  ('Dubai', 'Jumeirah Golf Estates', 'عقارات جميرا للجولف'),  -- ?
  ('Dubai', 'Jumeirah Islands', 'جزر جميرا'),
  ('Dubai', 'Jumeirah Park', 'جميرا بارك'),
  ('Dubai', 'Jumeirah Village Circle', 'قرية جميرا الدائرية'),
  ('Dubai', 'Jumeirah Village Triangle', 'قرية جميرا المثلثة'),
  ('Dubai', 'Kite Beach', 'كايت بيتش'),
  ('Dubai', 'Madinat Hind', 'مدينة هند'),
  ('Dubai', 'Madinat Hind 2', 'مدينة هند 2'),
  ('Dubai', 'Meydan', 'ميدان'),
  ('Dubai', 'Mina Rashid', 'ميناء راشد'),
  ('Dubai', 'Mirdif', 'مردف'),
  ('Dubai', 'Motor City', 'موتور سيتي'),
  ('Dubai', 'Mudon', 'مدن'),  -- ?
  ('Dubai', 'Muhaisnah 1', 'المحيصنة 1'),
  ('Dubai', 'Muhaisnah 4', 'المحيصنة 4'),
  ('Dubai', 'Nad Al Sheba', 'ند الشبا'),
  ('Dubai', 'Nad Al Sheba / Hartland', 'ند الشبا / هارتلاند'),
  ('Dubai', 'Nad Al Sheba 1', 'ند الشبا 1'),
  ('Dubai', 'Nad Al Sheba 2', 'ند الشبا 2'),
  ('Dubai', 'Nadd Al Hamar', 'ند الحمر'),
  ('Dubai', 'Naif', 'نايف'),
  ('Dubai', 'One Central / DWTC', 'وان سنترال / مركز دبي التجاري العالمي'),
  ('Dubai', 'Oud Metha', 'عود ميثاء'),
  ('Dubai', 'Pace International School area', 'منطقة مدرسة بيس الدولية'),  -- ?
  ('Dubai', 'Palm Jumeirah', 'نخلة جميرا'),
  ('Dubai', 'Pearl Jumeirah', 'جميرا بيرل'),  -- ?
  ('Dubai', 'Port Rashid', 'ميناء راشد'),
  ('Dubai', 'Port Rashid / Marina Cubes Street', 'ميناء راشد / شارع مارينا كيوبز'),  -- ?
  ('Dubai', 'Port Saeed', 'بورسعيد'),
  ('Dubai', 'Ras Al Khor Industrial Area 3', 'رأس الخور الصناعية 3'),
  ('Dubai', 'Riggat Al Buteen', 'رقة البطين'),
  ('Dubai', 'Silicon Oasis', 'واحة السيليكون'),
  ('Dubai', 'Sobha Hartland', 'شوبا هارتلاند'),
  ('Dubai', 'Sports Village, Dubai Sports City', 'القرية الرياضية، مدينة دبي الرياضية'),  -- ?
  ('Dubai', 'The Greens', 'الروضة'),  -- ?
  ('Dubai', 'The Lakes', 'البحيرات'),
  ('Dubai', 'The Meadows', 'المروج'),  -- ?
  ('Dubai', 'Tilal Al Ghaf', 'تلال الغاف'),
  ('Dubai', 'Town Square', 'تاون سكوير'),
  ('Dubai', 'Trade Centre 2', 'المركز التجاري 2'),
  ('Dubai', 'Umm Al Sheif', 'أم الشيف'),
  ('Dubai', 'Umm Hurair 2', 'أم هرير 2'),
  ('Dubai', 'Umm Ramool', 'أم رمول'),
  ('Dubai', 'Umm Suqeim 1 / Kite Beach', 'أم سقيم 1 / كايت بيتش'),
  ('Dubai', 'Umm Suqeim 3', 'أم سقيم 3'),
  ('Dubai', 'Wadi Al Safa 7', 'وادي الصفا 7'),
  ('Dubai', 'Warsan 2', 'ورسان 2'),
  ('Dubai', 'Zabeel 1', 'زعبيل 1'),
  ('Dubai', 'Zabeel 2', 'زعبيل 2'),
  ('Dubai', 'Zabeel Park / Ripe Market', 'حديقة زعبيل / سوق رايب'),  -- ?
  ('Sharjah', 'Al Majaz', 'المجاز'),
  ('Sharjah', 'Al Majaz 1', 'المجاز 1'),
  ('Sharjah', 'Al Montazah', 'المنتزه'),
  ('Sharjah', 'Al Montazah Park', 'حديقة المنتزه'),
  ('Sharjah', 'Al Zahia', 'الزاهية'),
  ('Sharjah', 'Al Zahia / Muwaileh Commercial', 'الزاهية / مويلح التجارية'),
  ('Sharjah', 'Industrial Area 5', 'المنطقة الصناعية 5'),
  ('Sharjah', 'Maliha Rd / Warehouses Lands', 'شارع مليحة / أراضي المستودعات'),  -- ?
  ('Sharjah', 'Muweilah', 'مويلح'),
  ('Sharjah', 'Muweilah School Zone', 'مويلح، منطقة المدارس'),  -- ?
  ('Sharjah', 'Sharjah', 'الشارقة'),
  ('Sharjah', 'Sharjah Downtown', 'وسط مدينة الشارقة'),  -- ?
  ('Sharjah', 'Sharjah Stadium Area', 'منطقة استاد الشارقة')  -- ?
  ) AS v(city, name, ar)
 WHERE a.city = v.city AND a.name = v.name;
