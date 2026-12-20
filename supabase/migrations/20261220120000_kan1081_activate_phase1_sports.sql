-- KAN-1081: business decision B2 opens 11 physical sports.
-- Active before: football, padel, cricket, gym_training.
-- Activates: badminton, basketball, road_cycling, running, swimming, tennis, volleyball.
--
-- 1. sports.is_active = true for the 7 (RLS sports_read_active exposes them to the app).
-- 2. Names: road_cycling 'Cycling (Road)' -> 'Cycling' / 'ركوب الدراجات'; gym_training
--    'جيم' -> 'الجيم'; volleyball 'كرة الطائرة' -> 'الكرة الطائرة'. Other Arabic names
--    (الريشة الطائرة, كرة السلة, الجري, السباحة, التنس) read correctly and are unchanged.
-- 3. rpc_create_game / rpc_create_meetup raise invalid_sport_variant without an active
--    variant row, and road_cycling and swimming had none. Three variants each, shaped like
--    running's (solo-friendly: required_players 1, players_per_side 1).
-- sport_key values are unchanged.

BEGIN;

UPDATE public.sports SET is_active = true, updated_at = now()
 WHERE sport_key IN ('badminton','basketball','road_cycling','running','swimming','tennis','volleyball');

UPDATE public.sports SET name_en = 'Cycling', name_ar = 'ركوب الدراجات', updated_at = now()
 WHERE sport_key = 'road_cycling';
UPDATE public.sports SET name_ar = 'الجيم', updated_at = now() WHERE sport_key = 'gym_training';
UPDATE public.sports SET name_ar = 'الكرة الطائرة', updated_at = now() WHERE sport_key = 'volleyball';

INSERT INTO public.sport_variants
  (sport_id, variant_key, name_en, name_ar, required_players, players_per_side, is_indoor, is_outdoor, surface_key, rule_hint)
SELECT s.id, v.variant_key, v.name_en, v.name_ar, 1, 1, v.is_indoor, v.is_outdoor, v.surface_key, v.rule_hint
  FROM public.sports s
  JOIN (VALUES
    ('road_cycling','road_cycling_social_ride','Social ride','جولة دراجات اجتماعية',false,true,'asphalt','Relaxed no-drop pace on road; the group regroups and nobody is left behind'),
    ('road_cycling','road_cycling_training_ride','Training ride','جولة دراجات تدريبية',false,true,'asphalt','Structured ride with intervals or a target pace and distance'),
    ('road_cycling','road_cycling_group_ride','Group ride','جولة دراجات جماعية',false,true,'asphalt','Paceline group ride at a steady agreed pace on a set route'),
    ('swimming','swimming_open_water','Open water','سباحة في المياه المفتوحة',false,true,NULL,'Sea or lake swim on a marked course; swim in pairs or with a spotter'),
    ('swimming','swimming_pool_training','Pool training','تدريب في المسبح',true,true,'swimming_pool','Pool workout with sets, drills and rest intervals'),
    ('swimming','swimming_lane_session','Lane session','حصة سباحة في الحارات',true,true,'swimming_pool','Shared lanes split by pace; circle swimming and lane etiquette apply')
  ) AS v(sport_key, variant_key, name_en, name_ar, is_indoor, is_outdoor, surface_key, rule_hint)
    ON v.sport_key = s.sport_key
ON CONFLICT (variant_key) DO NOTHING;

INSERT INTO supabase_migrations.schema_migrations(version, name)
VALUES ('20261220120000', 'kan1081_activate_phase1_sports') ON CONFLICT DO NOTHING;

COMMIT;
