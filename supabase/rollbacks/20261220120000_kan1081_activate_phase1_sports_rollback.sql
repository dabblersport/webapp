-- Rollback KAN-1081. Restores the exact previous values. Variant deletion fails (FK) once a
-- game or meetup uses one of the new variants; deactivate those rows instead if so.
BEGIN;

DELETE FROM public.sport_variants WHERE variant_key IN (
  'road_cycling_social_ride','road_cycling_training_ride','road_cycling_group_ride',
  'swimming_open_water','swimming_pool_training','swimming_lane_session');

UPDATE public.sports SET name_en = 'Cycling (Road)', name_ar = 'ركوب الدراجات على الطرق' WHERE sport_key = 'road_cycling';
UPDATE public.sports SET name_ar = 'جيم' WHERE sport_key = 'gym_training';
UPDATE public.sports SET name_ar = 'كرة الطائرة' WHERE sport_key = 'volleyball';

UPDATE public.sports SET is_active = false
 WHERE sport_key IN ('badminton','basketball','road_cycling','running','swimming','tennis','volleyball');

DELETE FROM supabase_migrations.schema_migrations WHERE version = '20261220120000';

COMMIT;
