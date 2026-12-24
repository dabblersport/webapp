-- KAN-1093 (design frame 2A): class detail players card, host avatar/verified, favourite.
-- Reuses the existing generic public.favorites table (one-target CHECK) with a new class_id column.

ALTER TABLE public.favorites ADD COLUMN IF NOT EXISTS class_id uuid
  REFERENCES public.classes(id) ON DELETE CASCADE;
ALTER TABLE public.favorites DROP CONSTRAINT favorites_one_target;
ALTER TABLE public.favorites ADD CONSTRAINT favorites_one_target
  CHECK (num_nonnulls(game_id, meetup_id, venue_id, class_id) = 1);
CREATE UNIQUE INDEX IF NOT EXISTS favorites_user_class_uidx ON public.favorites (user_id, class_id) WHERE class_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS favorites_class_idx ON public.favorites (class_id) WHERE class_id IS NOT NULL;
-- RLS unchanged: favorites_select/insert/delete already restrict rows to user_id = auth.uid().

CREATE OR REPLACE FUNCTION public.rpc_toggle_class_favourite(p_class_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_deleted integer;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'not authenticated' USING ERRCODE = '28000';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.classes k WHERE k.id = p_class_id) THEN
    RAISE EXCEPTION 'class not found' USING ERRCODE = 'P0002';
  END IF;
  DELETE FROM public.favorites WHERE user_id = v_uid AND class_id = p_class_id;
  GET DIAGNOSTICS v_deleted = ROW_COUNT;
  IF v_deleted = 0 THEN
    INSERT INTO public.favorites (user_id, class_id) VALUES (v_uid, p_class_id);
  END IF;
  RETURN jsonb_build_object('is_favourite', v_deleted = 0);
END;
$function$;
REVOKE ALL ON FUNCTION public.rpc_toggle_class_favourite(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.rpc_toggle_class_favourite(uuid) TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.kan1082_class_json(p_class_id uuid)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  SELECT jsonb_build_object(
    'class_id', k.id, 'course_id', k.course_id, 'session_index', k.session_index,
    'kind', CASE WHEN k.course_id IS NULL THEN 'individual' ELSE 'course' END,
    'title', k.title, 'description', k.description, 'level', k.level,
    'sport_id', k.sport_id, 'sport_name_en', s.name_en, 'sport_name_ar', s.name_ar, 'sport_emoji', s.emoji,
    'partner_profile_id', k.partner_profile_id, 'partner_name', public.kan1082_partner_name(k.partner_profile_id),
    'venue_space_id', k.venue_space_id, 'place_label', public.kan1082_place_label(k.venue_space_id, k.pin_label),
    'pin_lat', k.pin_lat, 'pin_lng', k.pin_lng, 'start_at', k.start_at, 'end_at', k.end_at, 'timezone', k.timezone,
    'capacity', k.capacity, 'spots_left', greatest(k.capacity - public.kan1082_booked_count(k.id), 0),
    'price_aed', k.price_aed, 'is_published', k.is_published, 'is_cancelled', k.is_cancelled,
    'cancelled_at', k.cancelled_at, 'cancel_reason', k.cancel_reason,  -- KAN-1082c
    'my_status', CASE WHEN EXISTS (SELECT 1 FROM public.class_bookings b WHERE b.class_id = k.id AND b.user_id = auth.uid()
                                     AND b.status = 'active') THEN 'booked'
                      WHEN EXISTS (SELECT 1 FROM public.class_waitlist w WHERE w.class_id = k.id AND w.user_id = auth.uid())
                        THEN 'waitlisted' END,
    'my_booking_id', (SELECT b.id FROM public.class_bookings b WHERE b.class_id = k.id AND b.user_id = auth.uid()
                        AND b.status = 'active' LIMIT 1),
    'my_waitlist_position', (SELECT w.position FROM public.class_waitlist w WHERE w.class_id = k.id AND w.user_id = auth.uid() LIMIT 1),
    'is_owner', k.partner_user_id = auth.uid(),
    'conversation_id', public.kan1082_conversation_for_class(k.id),
    -- KAN-1093 design frame 2A
    'booked_count', public.kan1082_booked_count(k.id),
    'players', COALESCE((
      SELECT jsonb_agg(jsonb_build_object('profile_id', x.profile_id, 'display_name', x.display_name,
                                          'avatar_url', x.avatar_url) ORDER BY x.booked_at, x.id)
      FROM (SELECT b.id, b.booked_at, b.profile_id, p.display_name, p.avatar_url
              FROM public.class_bookings b JOIN public.profiles p ON p.id = b.profile_id
             WHERE b.class_id = k.id AND b.status = 'active'
               AND NOT public.is_blocked(auth.uid(), b.user_id)
             ORDER BY b.booked_at, b.id LIMIT 6) x), '[]'::jsonb),
    'partner_avatar_url', hp.avatar_url,
    'partner_verified', COALESCE(hp.verified, false),
    'is_favourite', EXISTS (SELECT 1 FROM public.favorites f WHERE f.class_id = k.id AND f.user_id = auth.uid()))
  FROM public.classes k JOIN public.sports s ON s.id = k.sport_id
  LEFT JOIN public.profiles hp ON hp.id = k.partner_profile_id
  WHERE k.id = p_class_id;
$function$;
