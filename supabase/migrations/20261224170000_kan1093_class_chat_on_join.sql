-- KAN-1093: a class/course chat is created on first join when none exists, plus a backfill.
CREATE OR REPLACE FUNCTION public.kan1082_sync_chat_member(p_class_id uuid, p_user_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v_conv uuid; v_course uuid; v_partner uuid; v_member boolean;
BEGIN
  SELECT k.course_id, k.partner_user_id INTO v_course, v_partner FROM public.classes k WHERE k.id = p_class_id;
  IF p_user_id = v_partner THEN RETURN; END IF;
  v_conv := public.kan1082_conversation_for_class(p_class_id);
  v_member := EXISTS (SELECT 1 FROM public.class_bookings b
                       JOIN public.classes k ON k.id = b.class_id
                      WHERE b.user_id = p_user_id AND b.status = 'active'
                        AND ((v_course IS NOT NULL AND k.course_id = v_course) OR (v_course IS NULL AND k.id = p_class_id)));
  IF v_conv IS NULL THEN
    IF NOT v_member OR v_partner IS NULL THEN RETURN; END IF;
    IF v_course IS NOT NULL THEN
      INSERT INTO public.msg_conversations (kind, course_id) VALUES ('course', v_course) RETURNING id INTO v_conv;
    ELSE
      INSERT INTO public.msg_conversations (kind, class_id) VALUES ('class', p_class_id) RETURNING id INTO v_conv;
    END IF;
    INSERT INTO public.msg_conversation_members (conversation_id, user_id) VALUES (v_conv, v_partner)
    ON CONFLICT (conversation_id, user_id) DO NOTHING;
  END IF;
  IF v_member THEN
    INSERT INTO public.msg_conversation_members (conversation_id, user_id) VALUES (v_conv, p_user_id)
    ON CONFLICT (conversation_id, user_id) DO NOTHING;
  ELSE
    DELETE FROM public.msg_conversation_members m WHERE m.conversation_id = v_conv AND m.user_id = p_user_id;
  END IF;
EXCEPTION WHEN OTHERS THEN
  RAISE WARNING 'kan1082_sync_chat_member: % (%)', SQLERRM, SQLSTATE;
END $function$;

REVOKE ALL ON FUNCTION public.kan1082_sync_chat_member(uuid, uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.kan1082_sync_chat_member(uuid, uuid) TO service_role;

-- Backfill: one chat per course (kind 'course') or standalone class (kind 'class'), host + active bookers.
WITH missing AS (
  SELECT DISTINCT k.course_id, CASE WHEN k.course_id IS NULL THEN k.id END AS class_id, k.partner_user_id
    FROM public.classes k
   WHERE public.kan1082_conversation_for_class(k.id) IS NULL
), conv AS (
  INSERT INTO public.msg_conversations (kind, class_id, course_id)
  SELECT CASE WHEN course_id IS NULL THEN 'class' ELSE 'course' END, class_id, course_id FROM missing
  RETURNING id, class_id, course_id
)
INSERT INTO public.msg_conversation_members (conversation_id, user_id)
SELECT c.id, m.partner_user_id FROM conv c
  JOIN missing m ON m.class_id IS NOT DISTINCT FROM c.class_id AND m.course_id IS NOT DISTINCT FROM c.course_id
UNION
SELECT c.id, b.user_id FROM conv c
  JOIN public.classes k ON (c.course_id IS NOT NULL AND k.course_id = c.course_id) OR (c.course_id IS NULL AND k.id = c.class_id)
  JOIN public.class_bookings b ON b.class_id = k.id AND b.status = 'active'
ON CONFLICT (conversation_id, user_id) DO NOTHING;
