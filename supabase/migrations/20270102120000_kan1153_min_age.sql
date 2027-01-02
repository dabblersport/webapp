-- KAN-1153: a class or course can have a minimum age, and a younger player can't book it.
-- classes.min_age and courses.min_age (1 to 99, null = no minimum). The ages text stays, because app 1.8.1 sends p_ages and
-- shows ages. kan1153_min_age(text) reads a minimum from that text only when it clearly states one ("16+", "6-12",
-- "18 and over", Arabic words and digits too); it fills the column here, and later for every call that sends p_ages alone.
-- rpc_create_class, rpc_create_course, rpc_update_class and rpc_update_course get p_min_age as last argument, the two
-- updates also p_clear_min_age. p_min_age = 16 writes ages '16+'. They are dropped and created again, because an overload
-- would make old calls ambiguous. A course passes its value to its future sessions.
-- Refusal: P0001 under_min_age, DETAIL = the minimum age. Raised by rpc_book_class, rpc_book_course and the guard trigger on
-- class_bookings and class_waitlist, so booking, the waitlist and a manual promotion are all covered. A profile without an
-- age is not refused. Nobody who is already booked is touched.
-- Waitlist: a player under the age is passed over, keeps their place in the queue and doesn't hold a free place.
-- rpc_get_class, rpc_get_course and everything else built on kan1082_class_json also return min_age.
-- No BEGIN/COMMIT inside: send the file as it is through apply_migration.

SET LOCAL lock_timeout = '3s';

-- The minimum age a free text clearly states, else null. One number needs a word or sign for "and over"; two numbers must be
-- a range. Anything else ("adults", "12", "under 16", "6-12 and 16+", months) is not clear.
CREATE FUNCTION public.kan1153_min_age(p_ages text)
 RETURNS smallint
 LANGUAGE plpgsql
 IMMUTABLE
 SET search_path TO ''
AS $function$
DECLARE
  -- Arabic and Persian digits, one shape for alef, yeh and teh marbuta, one dash; tatweel and bidi marks dropped
  t text := regexp_replace(translate(lower(p_ages),
              '٠١٢٣٤٥٦٧٨٩۰۱۲۳۴۵۶۷۸۹أإآىة–—−ـ' || chr(8206) || chr(8207),
              '01234567890123456789اااي' || 'ه---'), '\s+', ' ', 'g');
  n text[] := ARRAY(SELECT m[1] FROM regexp_matches(t, '(\d+)', 'g') m);
BEGIN
  IF cardinality(n) NOT IN (1, 2) OR length(n[1]) > 2 OR n[1]::int < 1 OR t ~ '(month|شهر|شهور)' THEN RETURN NULL; END IF;
  IF cardinality(n) = 2 THEN
    IF length(n[2]) <= 3 AND n[1]::int < n[2]::int
       AND t ~ '\d ?(years?|yrs?|سنه|سنين)? ?(-|to|until|الي|حتي|لحد|لغايه|ل) ?\d' THEN
      RETURN n[1]::smallint;
    END IF;
    RETURN NULL;
  END IF;
  IF t ~ '(\mnot?\M|\mmax|\munder\M|\mbelow\M|\mless\M|\myounger\M|\mup to\M|اقل من|اصغر من|تحت|لحد|لغايه|حتي|اقصي|بالكتير|مش )' THEN
    RETURN NULL;
  END IF;
  IF t ~ '\d ?\+' OR t ~ '\+ ?\d'
     OR t ~ '\d ?(years?|yrs?|y/?o)?( old)? ?(and|or|&)? ?(over|older|above|up)\M'
     OR t ~ '\m(from|over|above|at least|min|min\.|minimum|minimum age|min age|min\. age)( of)?( age)?:? ?\d'
     OR t ~ '\d ?(سنه|سنين|عام)? ?(فاكثر|فاكتر|فاكبر|واكثر|واكتر|واكبر|و اكثر|و اكتر|و اكبر|او اكثر|او اكتر|او اكبر|فما فوق|وما فوق|فيما فوق|وفوق|و فوق|وطالع|و طالع)'
     OR t ~ '(من|من سن|فوق|فوق سن|اكبر من|اقل سن|الحد الادني|الحد الادني للسن|علي الاقل):? ?\d' THEN
    RETURN n[1]::smallint;
  END IF;
  RETURN NULL;
END $function$;

CREATE FUNCTION public.kan1153_under_min_age(p_profile_id uuid, p_min_age smallint)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  SELECT COALESCE((SELECT p.age < p_min_age FROM public.profiles p WHERE p.id = p_profile_id), false);
$function$;

CREATE FUNCTION public.kan1153_assert_min_age(p_profile_id uuid, p_min_age smallint)
 RETURNS void
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
  IF public.kan1153_under_min_age(p_profile_id, p_min_age) THEN
    RAISE EXCEPTION USING errcode = 'P0001', message = 'under_min_age', detail = p_min_age::text;
  END IF;
END $function$;

REVOKE ALL ON FUNCTION public.kan1153_min_age(text), public.kan1153_under_min_age(uuid, smallint),
  public.kan1153_assert_min_age(uuid, smallint) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.kan1153_min_age(text), public.kan1153_under_min_age(uuid, smallint),
  public.kan1153_assert_min_age(uuid, smallint) TO service_role;

ALTER TABLE public.classes ADD COLUMN min_age smallint CONSTRAINT classes_min_age_check CHECK (min_age BETWEEN 1 AND 99);
ALTER TABLE public.courses ADD COLUMN min_age smallint CONSTRAINT courses_min_age_check CHECK (min_age BETWEEN 1 AND 99);
UPDATE public.classes SET min_age = public.kan1153_min_age(ages) WHERE public.kan1153_min_age(ages) IS NOT NULL;
UPDATE public.courses SET min_age = public.kan1153_min_age(ages) WHERE public.kan1153_min_age(ages) IS NOT NULL;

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

SELECT pg_temp.kan1153_patch('public.rpc_create_class(uuid,uuid,text,timestamp with time zone,timestamp with time zone,integer,numeric,text,text,uuid,double precision,double precision,text,uuid,boolean,text,text,text,text)', '28fd3a918e5d4c9fc4775681125ecacf', 'c0f59e59a40ac7f1f5bd693f991c5ded', true, ARRAY[
  $t$p_variant_key text DEFAULT NULL::text)$t$,
  $t$p_variant_key text DEFAULT NULL::text, p_min_age integer DEFAULT NULL::integer)$t$,
  $t$DECLARE v_uid uuid; v_id uuid;
$t$,
  $t$DECLARE v_uid uuid; v_id uuid;
        v_ages text := CASE WHEN p_min_age IS NULL THEN p_ages ELSE p_min_age || '+' END;  -- KAN-1153
        v_min_age smallint := COALESCE(p_min_age, public.kan1153_min_age(p_ages));
$t$,
  $t$waitlist_when_full, ages, what_to_bring, coach_bio, variant_key)$t$,
  $t$waitlist_when_full, ages, min_age, what_to_bring, coach_bio, variant_key)$t$,
  $t$true), p_ages, p_what$t$,
  $t$true), v_ages, v_min_age, p_what$t$]);

SELECT pg_temp.kan1153_patch('public.rpc_create_course(uuid,uuid,text,smallint[],time without time zone,integer,date,integer,integer,text,numeric,numeric,text,text,uuid,double precision,double precision,text,uuid,boolean,text,text,text,text)', '008c8981dd4457364e20bd3fdfa4ec18', 'fe19ec8182ce8541d2b2ef0a3fe5b1de', true, ARRAY[
  $t$p_variant_key text DEFAULT NULL::text)$t$,
  $t$p_variant_key text DEFAULT NULL::text, p_min_age integer DEFAULT NULL::integer)$t$,
  $t$        v_wl boolean := COALESCE(p_waitlist_when_full, true);
$t$,
  $t$        v_wl boolean := COALESCE(p_waitlist_when_full, true);
        v_ages text := CASE WHEN p_min_age IS NULL THEN p_ages ELSE p_min_age || '+' END;  -- KAN-1153
        v_min_age smallint := COALESCE(p_min_age, public.kan1153_min_age(p_ages));
$t$,
  $t$                              waitlist_when_full, ages, what_to_bring$t$,
  $t$                              waitlist_when_full, ages, min_age, what_to_bring$t$,
  $t$          p_ages, p_what_to_bring$t$,
  $t$          v_ages, v_min_age, p_what_to_bring$t$,
  $t$start_at, end_at, waitlist_when_full, ages, what$t$,
  $t$start_at, end_at, waitlist_when_full, ages, min_age, what$t$,
  $t$v_wl, p_ages, p_what$t$,
  $t$v_wl, v_ages, v_min_age, p_what$t$]);

SELECT pg_temp.kan1153_patch('public.rpc_update_class(uuid,text,text,text,integer,timestamp with time zone,timestamp with time zone,numeric,boolean,boolean,boolean,text,text,text,text)', '0b234b4e1faf50c6fae45d4a826c7630', 'ead6cd6512d13808a89571f99b732565', true, ARRAY[
  $t$p_variant_key text DEFAULT NULL::text)$t$,
  $t$p_variant_key text DEFAULT NULL::text, p_min_age integer DEFAULT NULL::integer, p_clear_min_age boolean DEFAULT false)$t$,
  $t$ages          = COALESCE(p_ages, ages),
$t$,
  $t$ages          = CASE WHEN p_clear_min_age THEN NULL WHEN p_min_age IS NOT NULL THEN p_min_age || '+' ELSE COALESCE(p_ages, ages) END,
    min_age       = CASE WHEN p_clear_min_age THEN NULL WHEN p_min_age IS NOT NULL THEN p_min_age
                         WHEN p_ages IS NOT NULL THEN public.kan1153_min_age(p_ages) ELSE min_age END,
$t$,
  $t$IF p_capacity IS NOT NULL AND p_capacity > k.capacity THEN
$t$,
  $t$IF (p_capacity IS NOT NULL AND p_capacity > k.capacity)
     OR p_clear_min_age OR p_min_age IS NOT NULL OR p_ages IS NOT NULL THEN  -- KAN-1153: a lower minimum lets waiting players in
$t$]);

SELECT pg_temp.kan1153_patch('public.rpc_update_course(uuid,text,text,text,integer,numeric,numeric,boolean,boolean,boolean,text,text,text,text)', '6cd9c23b234f89ca330702ee116a2b10', '28ae7289769027ddd29770b05936b8d5', true, ARRAY[
  $t$p_variant_key text DEFAULT NULL::text)$t$,
  $t$p_variant_key text DEFAULT NULL::text, p_min_age integer DEFAULT NULL::integer, p_clear_min_age boolean DEFAULT false)$t$,
  $t$ages              = COALESCE(p_ages, ages),
$t$,
  $t$ages              = CASE WHEN p_clear_min_age THEN NULL WHEN p_min_age IS NOT NULL THEN p_min_age || '+' ELSE COALESCE(p_ages, ages) END,
    min_age           = CASE WHEN p_clear_min_age THEN NULL WHEN p_min_age IS NOT NULL THEN p_min_age
                             WHEN p_ages IS NOT NULL THEN public.kan1153_min_age(p_ages) ELSE min_age END,
$t$,
  $t$ages          = COALESCE(p_ages, k.ages),
$t$,
  $t$ages          = CASE WHEN p_clear_min_age THEN NULL WHEN p_min_age IS NOT NULL THEN p_min_age || '+' ELSE COALESCE(p_ages, k.ages) END,
    min_age       = CASE WHEN p_clear_min_age THEN NULL WHEN p_min_age IS NOT NULL THEN p_min_age
                         WHEN p_ages IS NOT NULL THEN public.kan1153_min_age(p_ages) ELSE k.min_age END,
$t$,
  $t$IF p_capacity IS NOT NULL AND p_capacity > c.capacity THEN
$t$,
  $t$IF (p_capacity IS NOT NULL AND p_capacity > c.capacity)
     OR p_clear_min_age OR p_min_age IS NOT NULL OR p_ages IS NOT NULL THEN  -- KAN-1153: a lower minimum lets waiting players in
$t$]);

SELECT pg_temp.kan1153_patch('public.rpc_book_class(uuid,uuid)', '764bb99c6599900ba2f6f6627016e434', '817213ee11bd943de52740220d6f57be', false, ARRAY[
  $t$c.capacity, c.price_aed INTO k$t$,
  $t$c.capacity, c.price_aed, c.min_age INTO k$t$,
  $t$  v_price := k.price_aed;$t$,
  $t$  PERFORM public.kan1153_assert_min_age(p_profile_id, k.min_age);
  v_price := k.price_aed;$t$]);

SELECT pg_temp.kan1153_patch('public.rpc_book_course(uuid,uuid)', 'ed00be846859f8940cbad6b3ee75bb30', '2488e39acb7c0b962ea9e94feee5ee73', false, ARRAY[
  $t$  FOR s IN SELECT k.id FROM public.classes k
$t$,
  $t$  PERFORM public.kan1153_assert_min_age(p_profile_id, c.min_age);
  FOR s IN SELECT k.id FROM public.classes k
$t$]);

SELECT pg_temp.kan1153_patch('public.kan1082_book_one(uuid,uuid,uuid,text)', '034c1b110235f2289f505a67ba065053', '613518bc09ad6e640632dc67da8378e9', false, ARRAY[
  $t$     AND NOT EXISTS (SELECT 1 FROM public.class_waitlist w WHERE w.class_id = p_class_id) THEN
$t$,
  $t$     -- KAN-1153: a waiting player under the minimum age cannot be promoted, so they do not hold the free place.
     AND NOT EXISTS (SELECT 1 FROM public.class_waitlist w WHERE w.class_id = p_class_id
                        AND NOT public.kan1153_under_min_age(w.profile_id, k.min_age)) THEN
$t$]);

SELECT pg_temp.kan1153_patch('public.kan1082_promote_waitlist(uuid)', 'b238d0fcc404b4e76539b471f7f74cbd', '84aace9edca31d5a38aaa2cd60a1e267', false, ARRAY[
  $t$c.course_id, c.partner_user_id
$t$,
  $t$c.course_id, c.partner_user_id, c.min_age
$t$,
  $t$    BEGIN
      PERFORM public.kan1082_promote_one$t$,
  $t$    -- KAN-1153: under the minimum age (set or raised after they queued): passed over, the next person gets the place.
    -- They keep their place in the queue, because the Partner can lower the minimum again.
    CONTINUE WHEN public.kan1153_under_min_age(w.profile_id, k.min_age);
    BEGIN
      PERFORM public.kan1082_promote_one$t$]);

SELECT pg_temp.kan1153_patch('public.kan1082b_booking_guard()', '20fdff3168ee6b3704429b46d6f2bb20', '76b406932670bcd9cc1a346629ae56a4', false, ARRAY[
  $t$DECLARE v_partner uuid; v_refusal text;$t$,
  $t$DECLARE v_partner uuid; v_refusal text; v_min_age smallint;  -- KAN-1153$t$,
  $t$SELECT k.partner_user_id INTO v_partner$t$,
  $t$SELECT k.partner_user_id, k.min_age INTO v_partner, v_min_age$t$,
  $t$  END IF;
  RETURN NEW;
END$t$,
  $t$  END IF;
  PERFORM public.kan1153_assert_min_age(NEW.profile_id, v_min_age);
  RETURN NEW;
END$t$]);

SELECT pg_temp.kan1153_patch('public.kan1082_class_json(uuid)', '0a55e42c8b1fa8f6e676ecc174ac4d88', 'feafefb2e62d54783c24a8913a09d855', false, ARRAY[
  $t$|| jsonb_build_object('sport_short_name_en'$t$,
  $t$|| jsonb_build_object('min_age', k.min_age, 'sport_short_name_en'$t$]);

SELECT pg_temp.kan1153_patch('public.rpc_get_course(uuid)', '42f9ab8eba7883fba4510ef8beda2013', '4a12d760c6d35f2ef2889c667411997b', false, ARRAY[
  $t$|| jsonb_build_object('sport_short_name_en'$t$,
  $t$|| jsonb_build_object('min_age', co.min_age, 'sport_short_name_en'$t$]);

DROP FUNCTION pg_temp.kan1153_patch(text, text, text, boolean, text[]);

DO $guard$
BEGIN
  -- the parser does what the columns now rely on
  IF public.kan1153_min_age('16+') IS DISTINCT FROM 16 OR public.kan1153_min_age('6-12') IS DISTINCT FROM 6
     OR public.kan1153_min_age('18 and over') IS DISTINCT FROM 18 OR public.kan1153_min_age('من ١٦ سنة') IS DISTINCT FROM 16
     OR public.kan1153_min_age('under 16') IS NOT NULL OR public.kan1153_min_age('adults') IS NOT NULL OR public.kan1153_min_age('') IS NOT NULL THEN
    RAISE EXCEPTION 'kan1153 result: kan1153_min_age does not read the texts it was written for';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname ~ '^kan1153_'
                AND (has_function_privilege('anon', p.oid, 'execute') OR has_function_privilege('authenticated', p.oid, 'execute'))) THEN
    RAISE EXCEPTION 'kan1153 result: a helper is open to clients';
  END IF;
END
$guard$;

NOTIFY pgrst, 'reload schema';
