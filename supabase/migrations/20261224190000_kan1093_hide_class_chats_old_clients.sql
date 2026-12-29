-- KAN-1093: released 1.7.x clients fail on class/course rows. Old one-arg calls now get no class/course rows;
-- new clients opt in with p_include_classes => true. Body from pg_get_functiondef, attributes and grants unchanged.
BEGIN;
DROP FUNCTION public.msg_my_conversations(integer);
CREATE FUNCTION public.msg_my_conversations(p_limit integer DEFAULT 50, p_include_classes boolean DEFAULT false)
 RETURNS TABLE(conversation_id uuid, game_id uuid, game_title text, sport text, start_at timestamp with time zone, end_at timestamp with time zone, state text, last_activity_at timestamp with time zone, kind text, counterpart_user_id uuid, counterpart_name text, counterpart_avatar text, muted boolean)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT t.conversation_id, t.game_id, t.game_title, t.sport, t.start_at, t.end_at, t.state, t.last_activity_at,
         t.kind, t.counterpart_user_id, t.counterpart_name, t.counterpart_avatar, t.muted
    FROM (
      -- Game chats: the KAN-547 query, unchanged, plus the new columns.
      SELECT c.id AS conversation_id,
             g.id AS game_id,
             e.title AS game_title,
             s.name_en AS sport,
             e.start_at AS start_at,
             e.end_at AS end_at,
             CASE
               WHEN m.status = 'left' THEN 'left'
               WHEN e.is_cancelled OR e.end_at < now() THEN 'read_only'
               ELSE 'send'
             END AS state,
             c.last_activity_at AS last_activity_at,
             'game'::text AS kind,
             NULL::uuid AS counterpart_user_id,
             NULL::text AS counterpart_name,
             NULL::text AS counterpart_avatar,
             EXISTS (SELECT 1 FROM public.msg_conversation_members mm
                      WHERE mm.conversation_id = c.id AND mm.user_id = auth.uid() AND mm.muted_at IS NOT NULL) AS muted
        FROM public.msg_conversations c
        JOIN public.kan714_games_read g ON g.id = c.game_id
        -- KAN-730: title, sport, start, end, cancelled come from the events parent.
        JOIN public.events e ON e.id = g.event_id AND e.event_type = 'game'
        LEFT JOIN public.sports s ON s.id = e.sport_id
        CROSS JOIN LATERAL (
          -- msg_evaluate's rule: one roster row per user and game, an active row wins, then a left row.
          SELECT r.status
            FROM public.game_roster r
           WHERE r.game_id = c.game_id
             AND r.user_id = auth.uid()
             AND r.role IN ('host', 'player', 'sub')
           ORDER BY (r.status = 'active') DESC, (r.status = 'left') DESC, r.joined_at DESC
           LIMIT 1
        ) m
       WHERE c.kind = 'game'
         AND auth.uid() IS NOT NULL
         AND m.status IN ('active', 'left')

      UNION ALL

      -- Direct messages: the caller is a member; the starter sees it at once, the other member once a message exists.
      SELECT c.id,
             NULL::uuid,
             NULL::text,
             NULL::text,
             NULL::timestamptz,
             NULL::timestamptz,
             CASE
               WHEN EXISTS (SELECT 1 FROM public.user_blocks b
                             WHERE (b.blocker_user_id = auth.uid() AND b.blocked_user_id = o.user_id)
                                OR (b.blocker_user_id = o.user_id AND b.blocked_user_id = auth.uid()))
                 OR public.msg_user_unavailable(o.user_id) THEN 'read_only'
               ELSE 'send'
             END,
             c.last_activity_at,
             'dm'::text,
             o.user_id,
             pp.display_name,
             pp.avatar_url,
             me.muted_at IS NOT NULL
        FROM public.msg_conversations c
        JOIN public.msg_dm_pairs d ON d.conversation_id = c.id
        JOIN public.msg_conversation_members me ON me.conversation_id = c.id AND me.user_id = auth.uid()
        JOIN public.msg_conversation_members o ON o.conversation_id = c.id AND o.user_id <> auth.uid()
        LEFT JOIN LATERAL (
          -- the public profile only: the view hides benched and inactive users
          SELECT v.display_name, v.avatar_url
            FROM public.profiles p
            JOIN public.v_profile_public v ON v.id = p.id
           WHERE p.user_id = o.user_id
           ORDER BY (p.profile_type = 'personal') DESC, p.created_at ASC
           LIMIT 1
        ) pp ON true
       WHERE c.kind = 'dm'
         AND auth.uid() IS NOT NULL
         AND (d.started_by = auth.uid() OR c.last_activity_at > c.created_at)

      UNION ALL

      -- KAN-558: meetup chats. The organiser and 'going' RSVPs are members; a 'cancelled' RSVP is a leaver ('left');
      -- cancelled or ended (end_at, or start_at when there is no end_at) is read_only. The meetup's title, sport,
      -- start and end fill the same columns a game row uses; game_id and the counterpart columns are NULL.
      SELECT c.id,
             mt.id,
             e.title,
             ms.name_en,
             e.start_at,
             e.end_at,
             CASE
               WHEN e.creator_user_id <> auth.uid() AND mr.status = 'cancelled' THEN 'left'
               WHEN e.is_cancelled OR COALESCE(e.end_at, e.start_at) < now() THEN 'read_only'
               ELSE 'send'
             END,
             c.last_activity_at,
             'meetup'::text,
             NULL::uuid,
             NULL::text,
             NULL::text,
             EXISTS (SELECT 1 FROM public.msg_conversation_members mm
                      WHERE mm.conversation_id = c.id AND mm.user_id = auth.uid() AND mm.muted_at IS NOT NULL)
        FROM public.msg_conversations c
        JOIN public.kan714_meetups_read mt ON mt.id = c.meetup_id
        -- KAN-730: title, sport, start, end, cancelled, organiser come from the events parent.
        JOIN public.events e ON e.id = mt.event_id AND e.event_type = 'meetup'
        LEFT JOIN public.sports ms ON ms.id = e.sport_id
        LEFT JOIN public.meetup_rsvps mr ON mr.meetup_id = mt.id AND mr.user_id = auth.uid()
       WHERE c.kind = 'meetup'
         AND auth.uid() IS NOT NULL
         AND (e.creator_user_id = auth.uid() OR mr.status IN ('going', 'cancelled'))

      UNION ALL

      -- KAN-1082: class and course chats. Members are the msg_conversation_members registry. game_id carries the
      -- class id (kind 'class') or the course id (kind 'course').
      SELECT c.id,
             COALESCE(c.class_id, c.course_id),
             COALESCE(k.title, co.title),
             cs.name_en,
             COALESCE(k.start_at, cx.first_start),
             COALESCE(k.end_at, cx.last_end),
             CASE
               WHEN COALESCE(k.is_cancelled, co.is_cancelled) OR COALESCE(k.end_at, cx.last_end) < now() THEN 'read_only'
               ELSE 'send'
             END,
             c.last_activity_at,
             c.kind,
             NULL::uuid,
             NULL::text,
             NULL::text,
             me.muted_at IS NOT NULL
        FROM public.msg_conversations c
        JOIN public.msg_conversation_members me ON me.conversation_id = c.id AND me.user_id = auth.uid()
        LEFT JOIN public.classes k ON k.id = c.class_id
        LEFT JOIN public.courses co ON co.id = c.course_id
        LEFT JOIN LATERAL (SELECT min(s.start_at) AS first_start, max(s.end_at) AS last_end
                             FROM public.classes s WHERE s.course_id = c.course_id) cx ON c.course_id IS NOT NULL
        LEFT JOIN public.sports cs ON cs.id = COALESCE(k.sport_id, co.sport_id)
       WHERE c.kind IN ('class', 'course')
         AND auth.uid() IS NOT NULL
    ) t
   WHERE p_include_classes OR t.kind NOT IN ('class', 'course')
   ORDER BY t.last_activity_at DESC, t.start_at DESC NULLS LAST
   LIMIT least(greatest(coalesce(p_limit, 50), 1), 100);
$function$;
REVOKE ALL ON FUNCTION public.msg_my_conversations(integer, boolean) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.msg_my_conversations(integer, boolean) TO authenticated, service_role;
COMMIT;
