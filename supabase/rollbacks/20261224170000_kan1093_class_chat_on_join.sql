-- Rollback KAN-1093: restore the previous function body. Backfilled chats are kept (data, not dropped).
CREATE OR REPLACE FUNCTION public.kan1082_sync_chat_member(p_class_id uuid, p_user_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v_conv uuid; v_course uuid; v_partner uuid; v_member boolean;
BEGIN
  SELECT k.course_id, k.partner_user_id INTO v_course, v_partner FROM public.classes k WHERE k.id = p_class_id;
  v_conv := public.kan1082_conversation_for_class(p_class_id);
  IF v_conv IS NULL OR p_user_id = v_partner THEN RETURN; END IF;
  v_member := EXISTS (SELECT 1 FROM public.class_bookings b
                       JOIN public.classes k ON k.id = b.class_id
                      WHERE b.user_id = p_user_id AND b.status = 'active'
                        AND ((v_course IS NOT NULL AND k.course_id = v_course) OR (v_course IS NULL AND k.id = p_class_id)));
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
