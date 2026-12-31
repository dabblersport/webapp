-- KAN-1147, file 4 of 4. gym_training is shown as "Gym & Fitness" / "جيم ولياقة", short "Fitness" / "لياقة".
-- Only names change; sport_key, slug, id and practitioner labels do not. No function or view finds a sport by its name.
-- Kept apart from files 1 to 3 because app 1.8.1 picks the icon and photo of a class (and some lists) from the English
-- name: "Gym" is known to it, "Gym & Fitness" is not, so it falls back to the plain icon there. Nothing else waits for it.
-- posts.sport keeps the text it was written with ("🏋️‍♂️ Gym" on 1 post); nothing matches on that text.
-- No BEGIN/COMMIT inside: send the file as it is through apply_migration.

SET LOCAL lock_timeout = '3s';

DO $body$
DECLARE n integer;
BEGIN
  UPDATE public.sports SET name_en = 'Gym & Fitness', name_ar = 'جيم ولياقة', short_name_en = 'Fitness', short_name_ar = 'لياقة'
   WHERE id = '91554c52-47b4-40e2-bf45-5f3b1e67f64a' AND sport_key = 'gym_training'
     AND name_en = 'Gym' AND name_ar = 'الجيم' AND short_name_en IS NULL AND short_name_ar IS NULL;
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n <> 1 THEN RAISE EXCEPTION 'kan1147: the gym name is not what this file was written for'; END IF;
  IF (SELECT count(*) FROM public.sports s WHERE s.short_name_en IS NOT NULL OR s.short_name_ar IS NOT NULL) <> 1 THEN
    RAISE EXCEPTION 'kan1147 result: another sport has a short name';
  END IF;
END
$body$;
