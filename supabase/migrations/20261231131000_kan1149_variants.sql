-- KAN-1149, file 1 of 3. The final variants of 10 live sports: 11 new ones, new names for the 20 that stay, padel's category
-- racket_paddle -> racket, and the Arabic name of Cycling. Nothing is moved or deleted here (file 2 does that).
-- football_beach and tennis_beach are closed (is_active false): the read policy on sport_variants shows players active rows
-- only, and rpc_create_game, rpc_create_game_series and rpc_create_meetup refuse a closed one with invalid_sport_variant.
-- gym_training is not touched. No BEGIN/COMMIT inside: send the file as it is through apply_migration.

DO $body$
DECLARE
  c_sports constant text[] := ARRAY['football', 'padel', 'tennis', 'badminton', 'basketball', 'volleyball', 'cricket', 'swimming',
                                    'running', 'road_cycling'];
  n integer;
BEGIN
  PERFORM set_config('lock_timeout', '3s', true);

  -- What this file was written for
  IF to_regclass('backup_variants_20261231.sport_variants') IS NULL THEN RAISE EXCEPTION 'kan1149: run file 0 (backup) first'; END IF;
  IF (SELECT md5(string_agg(concat_ws('|', v.variant_key, v.name_en, v.name_ar, v.required_players, v.players_per_side, v.is_active),
                            E'\n' ORDER BY v.variant_key COLLATE "C"))
        FROM public.sport_variants v JOIN public.sports s ON s.id = v.sport_id WHERE s.sport_key = ANY (c_sports))
       IS DISTINCT FROM '49ae00e9b0a32a181f6add04dd5c100b' THEN
    RAISE EXCEPTION 'kan1149: the variants of the 10 sports are not what this file was written for';
  END IF;

  CREATE TEMP TABLE kan1149_final ON COMMIT DROP AS
  SELECT * FROM (VALUES
    -- sport, key, English, Arabic, per side, players, active, new, indoor, outdoor, surface, search aliases
    ('football', 'football_futsal',         '5-a-side',       'خماسي',        5, 10, true,  false, NULL::boolean, NULL::boolean, NULL, ARRAY['futsal', 'فوتسال']),
    ('football', 'football_small_sided',    '7-a-side',       'سباعي',        7, 14, true,  false, NULL, NULL, NULL, '{}'),
    ('football', 'football_standard',       '11-a-side',      '11 لاعب',     11, 22, true,  false, NULL, NULL, NULL, '{}'),
    ('football', 'football_beach',          'Beach Football', 'كرة شاطئية',   5, 10, false, true,  false, true, 'sand', '{}'),
    ('padel', 'padel_doubles',              'Doubles',        'زوجي',         2,  4, true,  false, NULL, NULL, NULL, '{}'),
    ('padel', 'padel_singles',              'Singles',        'فردي',         1,  2, true,  false, NULL, NULL, NULL, '{}'),
    ('tennis', 'tennis_singles',            'Singles',        'فردي',         1,  2, true,  false, NULL, NULL, NULL, '{}'),
    ('tennis', 'tennis_doubles',            'Doubles',        'زوجي',         2,  4, true,  false, NULL, NULL, NULL, '{}'),
    ('tennis', 'tennis_beach',              'Beach Tennis',   'تنس شاطئي',    2,  4, false, true,  false, true, 'sand', '{}'),
    ('badminton', 'badminton_singles',      'Singles',        'فردي',         1,  2, true,  false, NULL, NULL, NULL, '{}'),
    ('badminton', 'badminton_doubles',      'Doubles',        'زوجي',         2,  4, true,  false, NULL, NULL, NULL, '{}'),
    ('basketball', 'basketball_full_court', 'Full court',     'ملعب كامل',    5, 10, true,  false, NULL, NULL, NULL, '{}'),
    ('basketball', 'basketball_triples',    'Triples',        'ثلاثي',        3,  6, true,  false, NULL, NULL, NULL, '{}'),
    ('volleyball', 'volleyball_indoor',       'Sixes',        'سداسي',        6, 12, true,  false, NULL, NULL, NULL, '{}'),
    ('volleyball', 'volleyball_recreational', 'Quads',        'رباعي',        4,  8, true,  false, NULL, NULL, NULL, '{}'),
    ('volleyball', 'volleyball_beach_2v2',    'Doubles',      'زوجي',         2,  4, true,  false, NULL, NULL, NULL, ARRAY['beach volleyball']),
    ('cricket', 'cricket_t10',              'T10',            'T10',         11, 22, true,  false, NULL, NULL, NULL, '{}'),
    ('cricket', 'cricket_t20',              'T20',            'T20',         11, 22, true,  false, NULL, NULL, NULL, '{}'),
    ('cricket', 'cricket_one_day',          'One Day',        'يوم واحد',    11, 22, true,  false, NULL, NULL, NULL, '{}'),
    ('cricket', 'box_cricket',              'Box Cricket',    'بوكس',         6, 12, true,  false, NULL, NULL, NULL, '{}'),
    ('swimming', 'swimming_open_water',     'Open water',     'مياه مفتوحة',  1,  1, true,  false, NULL, NULL, NULL, '{}'),
    ('swimming', 'swimming_pool_training',  'Pool',           'حمام سباحة',   1,  1, true,  false, NULL, NULL, NULL, '{}'),
    ('running', 'running_sprint',           'Sprint',         'سرعة',         1,  1, true,  true,  false, true, 'asphalt', '{}'),
    ('running', 'running_5k',               '5K',             '5K',           1,  1, true,  true,  false, true, 'asphalt', '{}'),
    ('running', 'running_10k',              '10K',            '10K',          1,  1, true,  true,  false, true, 'asphalt', '{}'),
    ('running', 'running_half_marathon',    'Half Marathon',  'نص ماراثون',   1,  1, true,  true,  false, true, 'asphalt', '{}'),
    ('running', 'running_marathon',         'Marathon',       'ماراثون',      1,  1, true,  true,  false, true, 'asphalt', '{}'),
    ('running', 'running_race_walking',     'Race Walking',   'مشي سريع',     1,  1, true,  true,  false, true, 'asphalt', '{}'),
    ('road_cycling', 'cycling_road',        'Road',           'عجل طريق',     1,  1, true,  true,  false, true, 'asphalt', '{}'),
    ('road_cycling', 'cycling_mountain',    'Mountain',       'عجل جبلي',     1,  1, true,  true,  false, true, NULL, '{}'),
    ('road_cycling', 'cycling_track',       'Track',          'مضمار',        1,  1, true,  true,  NULL, NULL, NULL, '{}')
  ) AS f(sport_key, variant_key, name_en, name_ar, per_side, players, active, is_new, indoor, outdoor, surface, aliases);

  UPDATE public.sport_variants v
     SET name_en = f.name_en, name_ar = f.name_ar, players_per_side = f.per_side, required_players = f.players,
         is_active = f.active, search_aliases = f.aliases, updated_at = now()
    FROM kan1149_final f JOIN public.sports s ON s.sport_key = f.sport_key
   WHERE NOT f.is_new AND v.variant_key = f.variant_key AND v.sport_id = s.id;
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n <> 20 THEN RAISE EXCEPTION 'kan1149: % variants renamed, expected 20', n; END IF;

  INSERT INTO public.sport_variants (sport_id, variant_key, name_en, name_ar, required_players, players_per_side,
                                     is_indoor, is_outdoor, is_active, surface_key, search_aliases)
  SELECT s.id, f.variant_key, f.name_en, f.name_ar, f.players, f.per_side, f.indoor, f.outdoor, f.active, f.surface, f.aliases
    FROM kan1149_final f JOIN public.sports s ON s.sport_key = f.sport_key WHERE f.is_new;
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n <> 11 THEN RAISE EXCEPTION 'kan1149: % variants added, expected 11', n; END IF;

  UPDATE public.sports SET category = 'racket', updated_at = now() WHERE sport_key = 'padel' AND category = 'racket_paddle';
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n <> 1 OR EXISTS (SELECT 1 FROM public.sports s WHERE s.category = 'racket_paddle') THEN
    RAISE EXCEPTION 'kan1149: padel was expected to be the only racket_paddle sport';
  END IF;
  UPDATE public.sports SET name_ar = 'دراجات', updated_at = now()
   WHERE sport_key = 'road_cycling' AND name_en = 'Cycling' AND name_ar = 'ركوب الدراجات';
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n <> 1 THEN RAISE EXCEPTION 'kan1149: the name of road_cycling is not what this file was written for'; END IF;

  SELECT count(*) INTO n FROM kan1149_final f JOIN public.sports s ON s.sport_key = f.sport_key
    JOIN public.sport_variants v ON v.sport_id = s.id AND v.variant_key = f.variant_key
   WHERE (v.name_en, v.name_ar, v.players_per_side, v.required_players, v.is_active, v.search_aliases)
         = (f.name_en, f.name_ar, f.per_side, f.players, f.active, f.aliases);
  IF n <> 31 THEN RAISE EXCEPTION 'kan1149 result: % of 31 variants are right', n; END IF;
END
$body$;
