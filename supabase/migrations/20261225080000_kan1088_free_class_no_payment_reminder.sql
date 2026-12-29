-- KAN-1088 (CEO decision): a free class has no payment wording, so its Partner gets no "Mark payments" notice.
-- kan1082c_payments_pending_run no longer counts a booking whose own price is 0:
--   single class -> classes.price_aed; course booking -> courses.course_price_aed; course drop-in -> drop_in_price_aed.
-- Body taken from the live catalogue. CREATE OR REPLACE keeps the owner and the grants.

DO $guard$
BEGIN
  IF (SELECT md5(p.prosrc) FROM pg_proc p
       WHERE p.oid = 'public.kan1082c_payments_pending_run(timestamptz,integer)'::regprocedure) <> 'd4ac38c58e13cdef8ac87e96d358c72d' THEN
    RAISE EXCEPTION 'kan1088: the live body changed, re-author from pg_get_functiondef';
  END IF;
END
$guard$;

CREATE OR REPLACE FUNCTION public.kan1082c_payments_pending_run(p_now timestamp with time zone DEFAULT now(), p_limit integer DEFAULT 200)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE k record; v_unpaid integer; n integer := 0;
BEGIN
  FOR k IN SELECT c.id, c.title, c.partner_user_id, c.course_id, c.price_aed FROM public.classes c
            WHERE c.payments_checked_at IS NULL AND NOT c.is_cancelled
              AND c.end_at <= p_now - interval '15 minutes' AND c.end_at > p_now - interval '2 days'
            ORDER BY c.end_at LIMIT p_limit FOR UPDATE SKIP LOCKED LOOP
    -- KAN-1088: a booking whose own price is 0 has nothing to pay. A NULL price is not free.
    SELECT count(*)::int INTO v_unpaid FROM public.class_bookings b
      LEFT JOIN public.courses co ON co.id = k.course_id
     WHERE b.class_id = k.id AND b.status = 'active' AND b.paid_at IS NULL
       AND (CASE WHEN k.course_id IS NULL THEN k.price_aed
                 WHEN b.kind = 'course' THEN co.course_price_aed
                 ELSE co.drop_in_price_aed END) IS DISTINCT FROM 0;
    IF v_unpaid > 0 THEN
      PERFORM public.kan1082_notify(k.partner_user_id, 'class.payments_pending', k.title, 'class', k.id, NULL,
                                    'class.payments_pending:' || k.id,
                                    jsonb_build_object('n', v_unpaid::text, 'class_id', k.id, 'course_id', k.course_id,
                                                       'players_en', CASE WHEN v_unpaid = 1 THEN 'player' ELSE 'players' END));
      n := n + 1;
    END IF;
    UPDATE public.classes SET payments_checked_at = p_now WHERE id = k.id;
  END LOOP;
  RETURN n;
END $function$;
