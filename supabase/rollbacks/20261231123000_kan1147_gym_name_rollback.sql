-- Rollback of 20261231123000_kan1147_gym_name.sql: "Gym" / "الجيم" again, no short names.

SET LOCAL lock_timeout = '3s';

DO $body$
DECLARE n integer;
BEGIN
  UPDATE public.sports SET name_en = 'Gym', name_ar = 'الجيم', short_name_en = NULL, short_name_ar = NULL
   WHERE id = '91554c52-47b4-40e2-bf45-5f3b1e67f64a' AND sport_key = 'gym_training'
     AND name_en = 'Gym & Fitness' AND name_ar = 'جيم ولياقة' AND short_name_en = 'Fitness' AND short_name_ar = 'لياقة';
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n <> 1 THEN RAISE EXCEPTION 'kan1147 rollback: the gym name is not what this file was written for'; END IF;
END
$body$;
