-- Rollback of 20261231121000_kan1147_class_variants.sql. Run before the rollback of file 1; files 3 and 4 do not matter.
-- The six functions get their old arguments and columns back, all nine their old bodies; the column, with the variants that
-- partners chose since, is dropped. An app that already sends p_variant_key must be taken back first.

SET LOCAL lock_timeout = '3s';

-- Patches one function from its live definition: md5 before, every fragment found exactly once, md5 after. With
-- p_recreate it is dropped first (its arguments or result columns change) and gets the same owner and grants again.
CREATE FUNCTION pg_temp.kan1147_patch(p_fn text, p_before text, p_after text, p_recreate boolean, p_pairs text[])
RETURNS void LANGUAGE plpgsql AS $patch$
DECLARE v_old oid := to_regprocedure(p_fn); v_name text; v_def text; v_acl text[]; v_owner oid; v_new oid; i integer;
BEGIN
  SELECT p.proname, pg_get_functiondef(p.oid), ARRAY(SELECT x::text FROM unnest(p.proacl) x ORDER BY 1), p.proowner
    INTO v_name, v_def, v_acl, v_owner FROM pg_proc p WHERE p.oid = v_old AND md5(p.prosrc) = p_before;
  IF v_def IS NULL THEN RAISE EXCEPTION 'kan1147: % changed or is missing, re-author from pg_get_functiondef', p_fn; END IF;
  FOR i IN 1 .. cardinality(p_pairs) / 2 LOOP
    IF length(v_def) - length(replace(v_def, p_pairs[2*i-1], '')) <> length(p_pairs[2*i-1]) THEN
      RAISE EXCEPTION 'kan1147: %: fragment % is not there exactly once', p_fn, i;
    END IF;
    v_def := replace(v_def, p_pairs[2*i-1], p_pairs[2*i]);
  END LOOP;
  IF p_recreate THEN EXECUTE format('DROP FUNCTION %s', v_old::regprocedure); END IF;
  EXECUTE v_def;
  SELECT p.oid INTO STRICT v_new FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = v_name;  -- no overload
  IF p_recreate THEN
    EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC, anon, authenticated, service_role', v_new::regprocedure);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', v_new::regprocedure);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_proc p WHERE p.oid = v_new AND md5(p.prosrc) = p_after AND p.proowner = v_owner
                    AND ARRAY(SELECT x::text FROM unnest(p.proacl) x ORDER BY 1) = v_acl) THEN
    RAISE EXCEPTION 'kan1147 result: % has another body, owner or grants than expected', p_fn;
  END IF;
END
$patch$;

SELECT pg_temp.kan1147_patch('public.rpc_partner_profile(uuid)', '9f94b7a35d4b24fc761e072c57ffb844', 'd0f0c23013b54e15ae8c8f00af88f800', false, ARRAY[
  $t$      JOIN public.sports sp ON sp.id = k.sport_id
      LEFT JOIN public.sport_variants sv ON sv.variant_key = k.variant_key
      LEFT JOIN LATERAL$t$,
  $t$      JOIN public.sports sp ON sp.id = k.sport_id
      LEFT JOIN LATERAL$t$,
  $t$public.kan1082_booked_count(k.id))
    || jsonb_build_object('sport_short_name_en', sp.short_name_en, 'sport_short_name_ar', sp.short_name_ar,
    'variant_key', k.variant_key, 'variant_name_en', sv.name_en, 'variant_name_ar', sv.name_ar) AS j
$t$,
  $t$public.kan1082_booked_count(k.id)) AS j
$t$,
  $t$      JOIN public.sports sp ON sp.id = k.sport_id
      LEFT JOIN public.sport_variants sv ON sv.variant_key = k.variant_key
      LEFT JOIN public.courses co$t$,
  $t$      JOIN public.sports sp ON sp.id = k.sport_id
      LEFT JOIN public.courses co$t$,
  $t$COALESCE(co.is_published, true))
    || jsonb_build_object('sport_short_name_en', sp.short_name_en, 'sport_short_name_ar', sp.short_name_ar,
    'variant_key', k.variant_key, 'variant_name_en', sv.name_en, 'variant_name_ar', sv.name_ar) AS j
$t$,
  $t$COALESCE(co.is_published, true)) AS j
$t$]);

SELECT pg_temp.kan1147_patch('public.rpc_get_course(uuid)', '42f9ab8eba7883fba4510ef8beda2013', 'b655d56d0fcceb4e1bf885bd04e898af', false, ARRAY[
  $t$k.course_id = co.id), '[]'::jsonb))
    || jsonb_build_object('sport_short_name_en', s.short_name_en, 'sport_short_name_ar', s.short_name_ar,
    'variant_key', co.variant_key, 'variant_name_en', sv.name_en, 'variant_name_ar', sv.name_ar)
    FROM public.courses co JOIN public.sports s ON s.id = co.sport_id
    LEFT JOIN public.sport_variants sv ON sv.variant_key = co.variant_key WHERE$t$,
  $t$k.course_id = co.id), '[]'::jsonb))
    FROM public.courses co JOIN public.sports s ON s.id = co.sport_id WHERE$t$]);

SELECT pg_temp.kan1147_patch('public.kan1082_class_json(uuid)', '0a55e42c8b1fa8f6e676ecc174ac4d88', 'e1125ba26a5e41a5b388d705b3ce72ae', false, ARRAY[
  $t$'coach_bio', k.coach_bio)
    -- KAN-1147: apart, because one call takes at most 100 arguments
    || jsonb_build_object('sport_short_name_en', s.short_name_en, 'sport_short_name_ar', s.short_name_ar,
    'variant_key', k.variant_key, 'variant_name_en', sv.name_en, 'variant_name_ar', sv.name_ar)
  FROM public.classes k JOIN public.sports s ON s.id = k.sport_id
  LEFT JOIN public.sport_variants sv ON sv.variant_key = k.variant_key
$t$,
  $t$'coach_bio', k.coach_bio)
  FROM public.classes k JOIN public.sports s ON s.id = k.sport_id
$t$]);

SELECT pg_temp.kan1147_patch('public.rpc_my_classes(text, text, integer, timestamptz)', '3110154bfd110c9f692b8464702c0f8b', '2ec9f07f246245dcfc13bfa4d0f5b103', true, ARRAY[
  $t$    LEFT JOIN public.courses co ON co.id = k.course_id
    LEFT JOIN public.sport_variants sv ON sv.variant_key = k.variant_key
$t$,
  $t$    LEFT JOIN public.courses co ON co.id = k.course_id
$t$,
  $t$         hp.display_name, hp.avatar_url,
         k.variant_key, sv.name_en, sv.name_ar
$t$,
  $t$         hp.display_name, hp.avatar_url
$t$,
  $t$partner_name text, partner_avatar_url text, variant_key text, variant_name_en text, variant_name_ar text)
 LANGUAGE$t$,
  $t$partner_name text, partner_avatar_url text)
 LANGUAGE$t$]);

SELECT pg_temp.kan1147_patch('public.rpc_list_classes(uuid[], timestamptz, timestamptz, text)', '73c4973c8f409cc3fe617cdd9412a01a', '01665d7d855317a7ee98c2c43eee8468', true, ARRAY[
  $t$    LEFT JOIN public.courses co ON co.id = k.course_id
    LEFT JOIN public.sport_variants sv ON sv.variant_key = k.variant_key
$t$,
  $t$    LEFT JOIN public.courses co ON co.id = k.course_id
$t$,
  $t$                THEN 'waitlisted' END,
         k.variant_key, sv.name_en, sv.name_ar
    FROM public.classes k$t$,
  $t$                THEN 'waitlisted' END
    FROM public.classes k$t$,
  $t$drop_in_price_aed numeric, my_status text, variant_key text, variant_name_en text, variant_name_ar text)
 LANGUAGE$t$,
  $t$drop_in_price_aed numeric, my_status text)
 LANGUAGE$t$]);

SELECT pg_temp.kan1147_patch('public.rpc_update_course(uuid, text, text, text, integer, numeric, numeric, boolean, boolean, boolean, text, text, text, text)', '6cd9c23b234f89ca330702ee116a2b10', 'b5645c59aea5480710853540d0ef2f74', true, ARRAY[
  $t$    coach_bio     = COALESCE(p_coach_bio, k.coach_bio),
    variant_key   = COALESCE(p_variant_key, k.variant_key),
$t$,
  $t$    coach_bio     = COALESCE(p_coach_bio, k.coach_bio),
$t$,
  $t$    coach_bio         = COALESCE(p_coach_bio, coach_bio),
    variant_key       = COALESCE(p_variant_key, variant_key),
$t$,
  $t$    coach_bio         = COALESCE(p_coach_bio, coach_bio),
$t$,
  $t$p_coach_bio text DEFAULT NULL::text, p_variant_key text DEFAULT NULL::text)
 RETURNS uuid$t$,
  $t$p_coach_bio text DEFAULT NULL::text)
 RETURNS uuid$t$]);

SELECT pg_temp.kan1147_patch('public.rpc_update_class(uuid, text, text, text, integer, timestamptz, timestamptz, numeric, boolean, boolean, boolean, text, text, text, text)', '0b234b4e1faf50c6fae45d4a826c7630', '8516ba757e2138ae2dac7d07fc268960', true, ARRAY[
  $t$    coach_bio     = COALESCE(p_coach_bio, coach_bio),
    variant_key   = COALESCE(p_variant_key, variant_key),
$t$,
  $t$    coach_bio     = COALESCE(p_coach_bio, coach_bio),
$t$,
  $t$p_coach_bio text DEFAULT NULL::text, p_variant_key text DEFAULT NULL::text)
 RETURNS uuid$t$,
  $t$p_coach_bio text DEFAULT NULL::text)
 RETURNS uuid$t$]);

SELECT pg_temp.kan1147_patch('public.rpc_create_course(uuid, uuid, text, smallint[], time, integer, date, integer, integer, text, numeric, numeric, text, text, uuid, double precision, double precision, text, uuid, boolean, text, text, text, text)', '008c8981dd4457364e20bd3fdfa4ec18', '21fec91af1ceb673db1fcdac4e173c47', true, ARRAY[
  $t$p_ages, p_what_to_bring, p_coach_bio, p_variant_key);$t$,
  $t$p_ages, p_what_to_bring, p_coach_bio);$t$,
  $t$ages, what_to_bring, coach_bio, variant_key)
        VALUES$t$,
  $t$ages, what_to_bring, coach_bio)
        VALUES$t$,
  $t$p_what_to_bring, p_coach_bio, p_variant_key)
  RETURNING$t$,
  $t$p_what_to_bring, p_coach_bio)
  RETURNING$t$,
  $t$ages, what_to_bring, coach_bio, variant_key)
  VALUES$t$,
  $t$ages, what_to_bring, coach_bio)
  VALUES$t$,
  $t$p_coach_bio text DEFAULT NULL::text, p_variant_key text DEFAULT NULL::text)
 RETURNS uuid$t$,
  $t$p_coach_bio text DEFAULT NULL::text)
 RETURNS uuid$t$]);

SELECT pg_temp.kan1147_patch('public.rpc_create_class(uuid, uuid, text, timestamptz, timestamptz, integer, numeric, text, text, uuid, double precision, double precision, text, uuid, boolean, text, text, text, text)', '28fd3a918e5d4c9fc4775681125ecacf', '5e48ea81fc386c3da669af8321fd6340', true, ARRAY[
  $t$p_what_to_bring, p_coach_bio, p_variant_key)
  RETURNING$t$,
  $t$p_what_to_bring, p_coach_bio)
  RETURNING$t$,
  $t$ages, what_to_bring, coach_bio, variant_key)
  VALUES$t$,
  $t$ages, what_to_bring, coach_bio)
  VALUES$t$,
  $t$p_coach_bio text DEFAULT NULL::text, p_variant_key text DEFAULT NULL::text)
 RETURNS uuid$t$,
  $t$p_coach_bio text DEFAULT NULL::text)
 RETURNS uuid$t$]);

DROP FUNCTION pg_temp.kan1147_patch(text, text, text, boolean, text[]);

DROP TRIGGER trg_kan1147_class_variant ON public.classes;
DROP TRIGGER trg_kan1147_course_variant ON public.courses;
DROP FUNCTION public.kan1147_class_variant();
ALTER TABLE public.classes DROP COLUMN variant_key;
ALTER TABLE public.courses DROP COLUMN variant_key;
