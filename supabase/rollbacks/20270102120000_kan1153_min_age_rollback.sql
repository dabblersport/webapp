-- Rollback of 20270102120000_kan1153_min_age.sql. The functions get their old arguments and bodies back; min_age, with the
-- minimums partners chose since, is dropped (the same minimum stays readable in ages as '16+'). An app that already sends
-- p_min_age must be taken back first.

SET LOCAL lock_timeout = '3s';

-- Patches one function from its live definition: md5 before, every fragment found exactly once, md5 after. With
-- p_recreate it is dropped first (its arguments or result columns change) and gets the same owner and grants again.
CREATE FUNCTION pg_temp.kan1153_patch(p_fn text, p_before text, p_after text, p_recreate boolean, p_pairs text[])
RETURNS void LANGUAGE plpgsql AS $patch$
DECLARE v_old oid := to_regprocedure(p_fn); v_name text; v_def text; v_acl text[]; v_owner oid; v_new oid; i integer;
BEGIN
  SELECT p.proname, pg_get_functiondef(p.oid), ARRAY(SELECT x::text FROM unnest(p.proacl) x ORDER BY 1), p.proowner
    INTO v_name, v_def, v_acl, v_owner FROM pg_proc p WHERE p.oid = v_old AND md5(p.prosrc) = p_before;
  IF v_def IS NULL THEN RAISE EXCEPTION 'kan1153: % changed or is missing, re-author from pg_get_functiondef', p_fn; END IF;
  FOR i IN 1 .. cardinality(p_pairs) / 2 LOOP
    IF length(v_def) - length(replace(v_def, p_pairs[2*i-1], '')) <> length(p_pairs[2*i-1]) THEN
      RAISE EXCEPTION 'kan1153: %: fragment % is not there exactly once', p_fn, i;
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
    RAISE EXCEPTION 'kan1153 result: % has another body, owner or grants than expected', p_fn;
  END IF;
END
$patch$;

SELECT pg_temp.kan1153_patch('public.rpc_create_class(uuid,uuid,text,timestamp with time zone,timestamp with time zone,integer,numeric,text,text,uuid,double precision,double precision,text,uuid,boolean,text,text,text,text,integer)', 'c0f59e59a40ac7f1f5bd693f991c5ded', '28fd3a918e5d4c9fc4775681125ecacf', true, ARRAY[
  $t$true), v_ages, v_min_age, p_what$t$,
  $t$true), p_ages, p_what$t$,
  $t$waitlist_when_full, ages, min_age, what_to_bring, coach_bio, variant_key)$t$,
  $t$waitlist_when_full, ages, what_to_bring, coach_bio, variant_key)$t$,
  $t$DECLARE v_uid uuid; v_id uuid;
        v_ages text := CASE WHEN p_min_age IS NULL THEN p_ages ELSE p_min_age || '+' END;  -- KAN-1153
        v_min_age smallint := COALESCE(p_min_age, public.kan1153_min_age(p_ages));
$t$,
  $t$DECLARE v_uid uuid; v_id uuid;
$t$,
  $t$p_variant_key text DEFAULT NULL::text, p_min_age integer DEFAULT NULL::integer)$t$,
  $t$p_variant_key text DEFAULT NULL::text)$t$]);

SELECT pg_temp.kan1153_patch('public.rpc_create_course(uuid,uuid,text,smallint[],time without time zone,integer,date,integer,integer,text,numeric,numeric,text,text,uuid,double precision,double precision,text,uuid,boolean,text,text,text,text,integer)', 'fe19ec8182ce8541d2b2ef0a3fe5b1de', '008c8981dd4457364e20bd3fdfa4ec18', true, ARRAY[
  $t$v_wl, v_ages, v_min_age, p_what$t$,
  $t$v_wl, p_ages, p_what$t$,
  $t$start_at, end_at, waitlist_when_full, ages, min_age, what$t$,
  $t$start_at, end_at, waitlist_when_full, ages, what$t$,
  $t$          v_ages, v_min_age, p_what_to_bring$t$,
  $t$          p_ages, p_what_to_bring$t$,
  $t$                              waitlist_when_full, ages, min_age, what_to_bring$t$,
  $t$                              waitlist_when_full, ages, what_to_bring$t$,
  $t$        v_wl boolean := COALESCE(p_waitlist_when_full, true);
        v_ages text := CASE WHEN p_min_age IS NULL THEN p_ages ELSE p_min_age || '+' END;  -- KAN-1153
        v_min_age smallint := COALESCE(p_min_age, public.kan1153_min_age(p_ages));
$t$,
  $t$        v_wl boolean := COALESCE(p_waitlist_when_full, true);
$t$,
  $t$p_variant_key text DEFAULT NULL::text, p_min_age integer DEFAULT NULL::integer)$t$,
  $t$p_variant_key text DEFAULT NULL::text)$t$]);

SELECT pg_temp.kan1153_patch('public.rpc_update_class(uuid,text,text,text,integer,timestamp with time zone,timestamp with time zone,numeric,boolean,boolean,boolean,text,text,text,text,integer,boolean)', 'ead6cd6512d13808a89571f99b732565', '0b234b4e1faf50c6fae45d4a826c7630', true, ARRAY[
  $t$IF (p_capacity IS NOT NULL AND p_capacity > k.capacity)
     OR p_clear_min_age OR p_min_age IS NOT NULL OR p_ages IS NOT NULL THEN  -- KAN-1153: a lower minimum lets waiting players in
$t$,
  $t$IF p_capacity IS NOT NULL AND p_capacity > k.capacity THEN
$t$,
  $t$ages          = CASE WHEN p_clear_min_age THEN NULL WHEN p_min_age IS NOT NULL THEN p_min_age || '+' ELSE COALESCE(p_ages, ages) END,
    min_age       = CASE WHEN p_clear_min_age THEN NULL WHEN p_min_age IS NOT NULL THEN p_min_age
                         WHEN p_ages IS NOT NULL THEN public.kan1153_min_age(p_ages) ELSE min_age END,
$t$,
  $t$ages          = COALESCE(p_ages, ages),
$t$,
  $t$p_variant_key text DEFAULT NULL::text, p_min_age integer DEFAULT NULL::integer, p_clear_min_age boolean DEFAULT false)$t$,
  $t$p_variant_key text DEFAULT NULL::text)$t$]);

SELECT pg_temp.kan1153_patch('public.rpc_update_course(uuid,text,text,text,integer,numeric,numeric,boolean,boolean,boolean,text,text,text,text,integer,boolean)', '28ae7289769027ddd29770b05936b8d5', '6cd9c23b234f89ca330702ee116a2b10', true, ARRAY[
  $t$IF (p_capacity IS NOT NULL AND p_capacity > c.capacity)
     OR p_clear_min_age OR p_min_age IS NOT NULL OR p_ages IS NOT NULL THEN  -- KAN-1153: a lower minimum lets waiting players in
$t$,
  $t$IF p_capacity IS NOT NULL AND p_capacity > c.capacity THEN
$t$,
  $t$ages          = CASE WHEN p_clear_min_age THEN NULL WHEN p_min_age IS NOT NULL THEN p_min_age || '+' ELSE COALESCE(p_ages, k.ages) END,
    min_age       = CASE WHEN p_clear_min_age THEN NULL WHEN p_min_age IS NOT NULL THEN p_min_age
                         WHEN p_ages IS NOT NULL THEN public.kan1153_min_age(p_ages) ELSE k.min_age END,
$t$,
  $t$ages          = COALESCE(p_ages, k.ages),
$t$,
  $t$ages              = CASE WHEN p_clear_min_age THEN NULL WHEN p_min_age IS NOT NULL THEN p_min_age || '+' ELSE COALESCE(p_ages, ages) END,
    min_age           = CASE WHEN p_clear_min_age THEN NULL WHEN p_min_age IS NOT NULL THEN p_min_age
                             WHEN p_ages IS NOT NULL THEN public.kan1153_min_age(p_ages) ELSE min_age END,
$t$,
  $t$ages              = COALESCE(p_ages, ages),
$t$,
  $t$p_variant_key text DEFAULT NULL::text, p_min_age integer DEFAULT NULL::integer, p_clear_min_age boolean DEFAULT false)$t$,
  $t$p_variant_key text DEFAULT NULL::text)$t$]);

SELECT pg_temp.kan1153_patch('public.rpc_book_class(uuid,uuid)', '817213ee11bd943de52740220d6f57be', '764bb99c6599900ba2f6f6627016e434', false, ARRAY[
  $t$  PERFORM public.kan1153_assert_min_age(p_profile_id, k.min_age);
  v_price := k.price_aed;$t$,
  $t$  v_price := k.price_aed;$t$,
  $t$c.capacity, c.price_aed, c.min_age INTO k$t$,
  $t$c.capacity, c.price_aed INTO k$t$]);

SELECT pg_temp.kan1153_patch('public.rpc_book_course(uuid,uuid)', '2488e39acb7c0b962ea9e94feee5ee73', 'ed00be846859f8940cbad6b3ee75bb30', false, ARRAY[
  $t$  PERFORM public.kan1153_assert_min_age(p_profile_id, c.min_age);
  FOR s IN SELECT k.id FROM public.classes k
$t$,
  $t$  FOR s IN SELECT k.id FROM public.classes k
$t$]);

SELECT pg_temp.kan1153_patch('public.kan1082_book_one(uuid,uuid,uuid,text)', '613518bc09ad6e640632dc67da8378e9', '034c1b110235f2289f505a67ba065053', false, ARRAY[
  $t$     -- KAN-1153: a waiting player under the minimum age cannot be promoted, so they do not hold the free place.
     AND NOT EXISTS (SELECT 1 FROM public.class_waitlist w WHERE w.class_id = p_class_id
                        AND NOT public.kan1153_under_min_age(w.profile_id, k.min_age)) THEN
$t$,
  $t$     AND NOT EXISTS (SELECT 1 FROM public.class_waitlist w WHERE w.class_id = p_class_id) THEN
$t$]);

SELECT pg_temp.kan1153_patch('public.kan1082_promote_waitlist(uuid)', '84aace9edca31d5a38aaa2cd60a1e267', 'b238d0fcc404b4e76539b471f7f74cbd', false, ARRAY[
  $t$    -- KAN-1153: under the minimum age (set or raised after they queued): passed over, the next person gets the place.
    -- They keep their place in the queue, because the Partner can lower the minimum again.
    CONTINUE WHEN public.kan1153_under_min_age(w.profile_id, k.min_age);
    BEGIN
      PERFORM public.kan1082_promote_one$t$,
  $t$    BEGIN
      PERFORM public.kan1082_promote_one$t$,
  $t$c.course_id, c.partner_user_id, c.min_age
$t$,
  $t$c.course_id, c.partner_user_id
$t$]);

SELECT pg_temp.kan1153_patch('public.kan1082b_booking_guard()', '76b406932670bcd9cc1a346629ae56a4', '20fdff3168ee6b3704429b46d6f2bb20', false, ARRAY[
  $t$  END IF;
  PERFORM public.kan1153_assert_min_age(NEW.profile_id, v_min_age);
  RETURN NEW;
END$t$,
  $t$  END IF;
  RETURN NEW;
END$t$,
  $t$SELECT k.partner_user_id, k.min_age INTO v_partner, v_min_age$t$,
  $t$SELECT k.partner_user_id INTO v_partner$t$,
  $t$DECLARE v_partner uuid; v_refusal text; v_min_age smallint;  -- KAN-1153$t$,
  $t$DECLARE v_partner uuid; v_refusal text;$t$]);

SELECT pg_temp.kan1153_patch('public.kan1082_class_json(uuid)', 'feafefb2e62d54783c24a8913a09d855', '0a55e42c8b1fa8f6e676ecc174ac4d88', false, ARRAY[
  $t$|| jsonb_build_object('min_age', k.min_age, 'sport_short_name_en'$t$,
  $t$|| jsonb_build_object('sport_short_name_en'$t$]);

SELECT pg_temp.kan1153_patch('public.rpc_get_course(uuid)', '4a12d760c6d35f2ef2889c667411997b', '42f9ab8eba7883fba4510ef8beda2013', false, ARRAY[
  $t$|| jsonb_build_object('min_age', co.min_age, 'sport_short_name_en'$t$,
  $t$|| jsonb_build_object('sport_short_name_en'$t$]);

DROP FUNCTION pg_temp.kan1153_patch(text, text, text, boolean, text[]);

DROP FUNCTION public.kan1153_assert_min_age(uuid, smallint);
DROP FUNCTION public.kan1153_under_min_age(uuid, smallint);
DROP FUNCTION public.kan1153_min_age(text);
ALTER TABLE public.classes DROP COLUMN min_age;
ALTER TABLE public.courses DROP COLUMN min_age;

NOTIFY pgrst, 'reload schema';
