-- Rollback of KAN-1088 free class: restore the KAN-1082c body, which counts every unpaid booking.
CREATE OR REPLACE FUNCTION public.kan1082c_payments_pending_run(p_now timestamp with time zone DEFAULT now(), p_limit integer DEFAULT 200)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE k record; v_unpaid integer; n integer := 0;
BEGIN
  FOR k IN SELECT c.id, c.title, c.partner_user_id, c.course_id FROM public.classes c
            WHERE c.payments_checked_at IS NULL AND NOT c.is_cancelled
              AND c.end_at <= p_now - interval '15 minutes' AND c.end_at > p_now - interval '2 days'
            ORDER BY c.end_at LIMIT p_limit FOR UPDATE SKIP LOCKED LOOP
    SELECT count(*)::int INTO v_unpaid FROM public.class_bookings b
     WHERE b.class_id = k.id AND b.status = 'active' AND b.paid_at IS NULL;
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
