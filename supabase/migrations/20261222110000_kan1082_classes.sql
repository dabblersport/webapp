-- KAN-1082: classes and courses. A Partner (actor_is_host) creates an individual class or a course whose
-- sessions are generated as classes; Contributors who pass actor_is_player book them. Payment is outside the app.
-- New objects only, except: msg_conversations gains class_id/course_id and two kinds; msg_evaluate and
-- msg_my_conversations gain a class/course branch (rebuilt from the live definitions).

-- ---------------------------------------------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------------------------------------------
CREATE TABLE public.courses (
  id                 uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  partner_profile_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
  partner_user_id    uuid NOT NULL REFERENCES auth.users(id) ON DELETE RESTRICT,
  sport_id           uuid NOT NULL REFERENCES public.sports(id),
  title              text NOT NULL CHECK (char_length(btrim(title)) BETWEEN 3 AND 80),
  description        text CHECK (description IS NULL OR char_length(description) <= 2000),
  level              text CHECK (level IS NULL OR level IN ('beginner', 'intermediate', 'advanced')),
  venue_space_id     uuid REFERENCES public.venue_spaces(id),
  pin_lat            double precision CHECK (pin_lat IS NULL OR pin_lat BETWEEN -90 AND 90),
  pin_lng            double precision CHECK (pin_lng IS NULL OR pin_lng BETWEEN -180 AND 180),
  pin_label          text CHECK (pin_label IS NULL OR char_length(pin_label) <= 120),
  capacity           integer NOT NULL CHECK (capacity BETWEEN 1 AND 500),
  days_of_week       smallint[] NOT NULL CHECK (cardinality(days_of_week) BETWEEN 1 AND 7
                                                AND days_of_week <@ ARRAY[1,2,3,4,5,6,7]::smallint[]),
  start_time         time NOT NULL,
  duration_minutes   integer NOT NULL CHECK (duration_minutes BETWEEN 15 AND 600),
  start_date         date NOT NULL,
  session_count      integer NOT NULL CHECK (session_count BETWEEN 1 AND 104),
  timezone           text NOT NULL DEFAULT 'Asia/Dubai' CHECK (timezone = 'Asia/Dubai'),
  booking_mode       text NOT NULL CHECK (booking_mode IN ('course_only', 'drop_in_only', 'both')),
  course_price_aed   numeric(10,2) CHECK (course_price_aed IS NULL OR course_price_aed >= 0),
  drop_in_price_aed  numeric(10,2) CHECK (drop_in_price_aed IS NULL OR drop_in_price_aed >= 0),
  is_published       boolean NOT NULL DEFAULT true,
  is_cancelled       boolean NOT NULL DEFAULT false,
  cancelled_at       timestamptz,
  request_id         uuid,
  created_at         timestamptz NOT NULL DEFAULT now(),
  updated_at         timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT courses_location_one CHECK (
    (venue_space_id IS NOT NULL AND pin_lat IS NULL AND pin_lng IS NULL)
    OR (venue_space_id IS NULL AND pin_lat IS NOT NULL AND pin_lng IS NOT NULL)),
  CONSTRAINT courses_prices_match_mode CHECK (
    (booking_mode = 'course_only'  AND course_price_aed IS NOT NULL)
    OR (booking_mode = 'drop_in_only' AND drop_in_price_aed IS NOT NULL)
    OR (booking_mode = 'both' AND course_price_aed IS NOT NULL AND drop_in_price_aed IS NOT NULL)),
  CONSTRAINT courses_request_unique UNIQUE (partner_profile_id, request_id)
);

CREATE TABLE public.classes (
  id                 uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  course_id          uuid REFERENCES public.courses(id) ON DELETE CASCADE,
  session_index      integer CHECK (session_index IS NULL OR session_index >= 1),
  partner_profile_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
  partner_user_id    uuid NOT NULL REFERENCES auth.users(id) ON DELETE RESTRICT,
  sport_id           uuid NOT NULL REFERENCES public.sports(id),
  title              text NOT NULL CHECK (char_length(btrim(title)) BETWEEN 3 AND 80),
  description        text CHECK (description IS NULL OR char_length(description) <= 2000),
  level              text CHECK (level IS NULL OR level IN ('beginner', 'intermediate', 'advanced')),
  venue_space_id     uuid REFERENCES public.venue_spaces(id),
  pin_lat            double precision CHECK (pin_lat IS NULL OR pin_lat BETWEEN -90 AND 90),
  pin_lng            double precision CHECK (pin_lng IS NULL OR pin_lng BETWEEN -180 AND 180),
  pin_label          text CHECK (pin_label IS NULL OR char_length(pin_label) <= 120),
  capacity           integer NOT NULL CHECK (capacity BETWEEN 1 AND 500),
  start_at           timestamptz NOT NULL,
  end_at             timestamptz NOT NULL,
  timezone           text NOT NULL DEFAULT 'Asia/Dubai' CHECK (timezone = 'Asia/Dubai'),
  price_aed          numeric(10,2) CHECK (price_aed IS NULL OR price_aed >= 0),
  is_published       boolean NOT NULL DEFAULT true,
  is_cancelled       boolean NOT NULL DEFAULT false,
  cancelled_at       timestamptz,
  request_id         uuid,
  created_at         timestamptz NOT NULL DEFAULT now(),
  updated_at         timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT classes_end_after_start CHECK (end_at > start_at),
  CONSTRAINT classes_location_one CHECK (
    (venue_space_id IS NOT NULL AND pin_lat IS NULL AND pin_lng IS NULL)
    OR (venue_space_id IS NULL AND pin_lat IS NOT NULL AND pin_lng IS NOT NULL)),
  -- an individual class carries its own price; a course session takes the course's prices
  CONSTRAINT classes_individual_price CHECK (course_id IS NOT NULL OR price_aed IS NOT NULL),
  CONSTRAINT classes_session_index CHECK ((course_id IS NULL) = (session_index IS NULL)),
  CONSTRAINT classes_course_session_unique UNIQUE (course_id, session_index),
  CONSTRAINT classes_request_unique UNIQUE (partner_profile_id, request_id)
);

CREATE TABLE public.class_bookings (
  id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  class_id       uuid NOT NULL REFERENCES public.classes(id) ON DELETE CASCADE,
  course_id      uuid REFERENCES public.courses(id) ON DELETE CASCADE,
  kind           text NOT NULL CHECK (kind IN ('course', 'drop_in')),
  profile_id     uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  user_id        uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  status         text NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'left', 'cancelled')),
  booked_at      timestamptz NOT NULL DEFAULT now(),
  left_at        timestamptz,
  paid_at        timestamptz,
  paid_marked_by uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  created_at     timestamptz NOT NULL DEFAULT now(),
  updated_at     timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT class_bookings_course_kind CHECK ((kind = 'course') = (course_id IS NOT NULL)),
  -- one row per profile and class: a re-booking reactivates the row, so a double booking cannot exist
  CONSTRAINT class_bookings_once UNIQUE (class_id, profile_id)
);

CREATE TABLE public.class_waitlist (
  class_id   uuid NOT NULL REFERENCES public.classes(id) ON DELETE CASCADE,
  profile_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  user_id    uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  kind       text NOT NULL CHECK (kind IN ('course', 'drop_in')),
  position   integer NOT NULL CHECK (position >= 1),
  joined_at  timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (class_id, profile_id)
);

-- Reminder jobs for classes: the notification_jobs contract (rungs, settings, dedupe keys, skip reasons), kept
-- apart because notification_jobs.event_id is a foreign key to events, which classes are not part of.
CREATE TABLE public.class_reminder_jobs (
  id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  class_id      uuid NOT NULL REFERENCES public.classes(id) ON DELETE CASCADE,
  user_id       uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  rung          text NOT NULL CHECK (rung IN ('24h', '09:00', '2h', '30m')),
  start_at      timestamptz NOT NULL,
  due_at        timestamptz NOT NULL,
  expires_at    timestamptz NOT NULL,
  status        text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'claimed', 'sent', 'skipped', 'failed')),
  lease_until   timestamptz,
  attempts      smallint NOT NULL DEFAULT 0,
  retry_at      timestamptz,
  skip_reason   text,
  last_error    text,
  notification_id uuid,
  sent_at       timestamptz,
  dedupe_key    text NOT NULL UNIQUE,
  created_at    timestamptz NOT NULL DEFAULT now(),
  updated_at    timestamptz NOT NULL DEFAULT now(),
  CHECK (expires_at > due_at),
  CHECK (status <> 'claimed' OR lease_until IS NOT NULL)
);

CREATE INDEX courses_partner_idx        ON public.courses (partner_profile_id);
CREATE INDEX courses_sport_idx          ON public.courses (sport_id);
CREATE INDEX classes_course_idx         ON public.classes (course_id);
CREATE INDEX classes_partner_idx        ON public.classes (partner_profile_id);
CREATE INDEX classes_list_idx           ON public.classes (start_at, sport_id) WHERE is_published AND NOT is_cancelled;
CREATE INDEX class_bookings_class_idx   ON public.class_bookings (class_id) WHERE status = 'active';
CREATE INDEX class_bookings_user_idx    ON public.class_bookings (user_id);
CREATE INDEX class_bookings_course_idx  ON public.class_bookings (course_id, profile_id);
CREATE INDEX class_waitlist_user_idx    ON public.class_waitlist (user_id);
CREATE INDEX class_reminder_jobs_due_idx ON public.class_reminder_jobs (due_at) WHERE status IN ('pending', 'claimed');
CREATE INDEX class_reminder_jobs_member_idx ON public.class_reminder_jobs (class_id, user_id);

-- ---------------------------------------------------------------------------------------------------------------
-- Chat: a conversation per course and per individual class
-- ---------------------------------------------------------------------------------------------------------------
ALTER TABLE public.msg_conversations
  ADD COLUMN class_id  uuid REFERENCES public.classes(id) ON DELETE CASCADE,
  ADD COLUMN course_id uuid REFERENCES public.courses(id) ON DELETE CASCADE,
  ADD CONSTRAINT msg_conversations_class_id_key UNIQUE (class_id),
  ADD CONSTRAINT msg_conversations_course_id_key UNIQUE (course_id);
ALTER TABLE public.msg_conversations DROP CONSTRAINT msg_conversations_kind_check;
ALTER TABLE public.msg_conversations ADD CONSTRAINT msg_conversations_kind_check
  CHECK (kind = ANY (ARRAY['game', 'dm', 'meetup', 'class', 'course']));
ALTER TABLE public.msg_conversations DROP CONSTRAINT msg_conversations_kind_game_check;
ALTER TABLE public.msg_conversations ADD CONSTRAINT msg_conversations_kind_game_check CHECK (
     (kind = 'game'   AND game_id IS NOT NULL AND meetup_id IS NULL AND class_id IS NULL AND course_id IS NULL)
  OR (kind = 'meetup' AND meetup_id IS NOT NULL AND game_id IS NULL AND class_id IS NULL AND course_id IS NULL)
  OR (kind = 'dm'     AND game_id IS NULL AND meetup_id IS NULL AND class_id IS NULL AND course_id IS NULL)
  OR (kind = 'class'  AND class_id IS NOT NULL AND game_id IS NULL AND meetup_id IS NULL AND course_id IS NULL)
  OR (kind = 'course' AND course_id IS NOT NULL AND game_id IS NULL AND meetup_id IS NULL AND class_id IS NULL));

-- ---------------------------------------------------------------------------------------------------------------
-- Notification kinds
-- ---------------------------------------------------------------------------------------------------------------
INSERT INTO public.notification_kinds
  (key, label_en, label_ar, default_priority, default_channels, route_template, timing, is_active,
   title_template_en, title_template_ar, body_template_en, body_template_ar, breaks_quiet, can_mute, category, channel_key)
VALUES
  ('class.booked', 'Class booked', 'تم حجز الحصة', 'normal', '{inapp,push}', NULL, NULL, true,
   'You''re booked for {title}', 'تم حجزك في {title}',
   'See the time and place. Payment is arranged with the partner.', 'اطّلع على الموعد والمكان. الدفع يتم مع الشريك مباشرةً.',
   false, true, 'booking', 'booking.confirmations'),
  ('class.waitlist_promoted', 'Waitlist place', 'مكان من قائمة الانتظار', 'normal', '{inapp,push}', NULL, NULL, true,
   'You got a place in {title}', 'حصلت على مكان في {title}',
   'A place opened and it''s yours. Can''t make it? Leave up to 12 hours before it starts.',
   'توفّر مكان وأصبح لك. لا تستطيع الحضور؟ يمكنك الانسحاب حتى 12 ساعة قبل البدء.',
   true, true, 'booking', 'booking.confirmations'),
  ('class.cancelled', 'Class cancelled', 'تم إلغاء الحصة', 'high', '{inapp,push}', NULL, NULL, true,
   '{title} was cancelled', 'تم إلغاء {title}',
   'The partner cancelled this class.', 'ألغى الشريك هذه الحصة.',
   true, true, 'booking', 'booking.confirmations'),
  ('class.course_cancelled', 'Course cancelled', 'تم إلغاء الدورة', 'high', '{inapp,push}', NULL, NULL, true,
   '{title} was cancelled', 'تم إلغاء {title}',
   'The partner cancelled this course and all its sessions.', 'ألغى الشريك هذه الدورة وكل حصصها.',
   true, true, 'booking', 'booking.confirmations'),
  ('class.reminder', 'Class reminder', 'تذكير بالحصة', 'high', '{inapp,push}', NULL,
   '{"rungs": ["24h", "09:00", "2h", "30m"], "sender": "class_reminder_worker_run"}'::jsonb, true,
   '{title} starts {when}', 'تبدأ {title} {when}',
   'Get ready and check the time and place.', 'استعد وتحقق من الوقت والمكان.',
   true, true, 'booking', 'booking.confirmations');

-- ---------------------------------------------------------------------------------------------------------------
-- Internal helpers (no grants: callable only from the RPCs and triggers below)
-- ---------------------------------------------------------------------------------------------------------------
CREATE FUNCTION public.kan1082_assert_profile(p_profile_id uuid)
RETURNS uuid LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO '' AS $$
DECLARE v_uid uuid := auth.uid(); v_owner uuid;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION USING errcode = '42501', message = 'not_authenticated';
  END IF;
  SELECT p.user_id INTO v_owner FROM public.profiles p WHERE p.id = p_profile_id;
  IF v_owner IS NULL OR v_owner <> v_uid THEN
    RAISE EXCEPTION USING errcode = '42501', message = 'profile_not_owned';
  END IF;
  RETURN v_uid;
END $$;

CREATE FUNCTION public.kan1082_booked_count(p_class_id uuid)
RETURNS integer LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO '' AS $$
  SELECT count(*)::int FROM public.class_bookings b WHERE b.class_id = p_class_id AND b.status = 'active';
$$;

CREATE FUNCTION public.kan1082_notify(p_to uuid, p_kind text, p_title text, p_entity_type text, p_entity_id uuid,
                                      p_actor uuid, p_dedupe_key text, p_extra jsonb DEFAULT '{}'::jsonb)
RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path TO '' AS $$
BEGIN
  IF p_to IS NULL THEN RETURN NULL; END IF;
  RETURN public.notify_v2(p_to, p_kind,
    jsonb_build_object('title', p_title, 'title_en', p_title, 'title_ar', p_title,
                       'entity_type', p_entity_type, 'entity_id', p_entity_id) || COALESCE(p_extra, '{}'::jsonb),
    p_entity_type, p_entity_id, p_actor, NULL, p_dedupe_key, NULL,
    CASE WHEN p_entity_type = 'course' THEN '/courses/' ELSE '/classes/' END || p_entity_id::text);
EXCEPTION WHEN OTHERS THEN
  RAISE WARNING 'kan1082_notify % to %: % (%)', p_kind, p_to, SQLERRM, SQLSTATE;
  RETURN NULL;
END $$;

-- The conversation a class's bookings belong to: the course's for a session, the class's own otherwise.
CREATE FUNCTION public.kan1082_conversation_for_class(p_class_id uuid)
RETURNS uuid LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO '' AS $$
  SELECT c.id FROM public.classes k
    JOIN public.msg_conversations c
      ON (k.course_id IS NOT NULL AND c.course_id = k.course_id) OR (k.course_id IS NULL AND c.class_id = k.id)
   WHERE k.id = p_class_id;
$$;

-- Chat membership for one user: a member while they hold any active booking in the conversation's scope.
CREATE FUNCTION public.kan1082_sync_chat_member(p_class_id uuid, p_user_id uuid)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path TO '' AS $$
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
END $$;

-- Reminders: the reminder_plan_member contract for one class member (rungs from reminder_rung_times, the
-- dedupe key reminder:class:<user>:<class>:<start epoch>:<rung>; a moved start gets new keys).
CREATE FUNCTION public.class_reminder_plan_member(p_class_id uuid, p_user_id uuid, p_now timestamptz DEFAULT now())
RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path TO '' AS $$
DECLARE k record; n integer := 0;
BEGIN
  IF p_class_id IS NULL OR p_user_id IS NULL THEN RETURN 0; END IF;
  DELETE FROM public.class_reminder_jobs j
   WHERE j.class_id = p_class_id AND j.user_id = p_user_id AND j.status = 'pending';
  SELECT c.id, c.start_at, c.is_cancelled, c.timezone INTO k FROM public.classes c WHERE c.id = p_class_id;
  IF k.id IS NULL OR k.is_cancelled OR k.start_at <= p_now THEN RETURN 0; END IF;
  IF NOT EXISTS (SELECT 1 FROM public.class_bookings b
                  WHERE b.class_id = p_class_id AND b.user_id = p_user_id AND b.status = 'active') THEN
    RETURN 0;
  END IF;
  INSERT INTO public.class_reminder_jobs (class_id, user_id, rung, start_at, due_at, expires_at, dedupe_key)
  SELECT p_class_id, p_user_id, t.rung, k.start_at, t.due_at, t.expires_at,
         format('reminder:class:%s:%s:%s:%s', p_user_id, p_class_id, extract(epoch FROM k.start_at)::bigint, t.rung)
    FROM public.reminder_rung_times(k.start_at, k.timezone) t
   WHERE t.due_at > p_now
  ON CONFLICT (dedupe_key) DO NOTHING;
  GET DIAGNOSTICS n = ROW_COUNT;
  RETURN n;
END $$;

CREATE FUNCTION public.class_reminder_plan_class(p_class_id uuid, p_now timestamptz DEFAULT now())
RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path TO '' AS $$
DECLARE u uuid; n integer := 0;
BEGIN
  DELETE FROM public.class_reminder_jobs j WHERE j.class_id = p_class_id AND j.status = 'pending';
  FOR u IN SELECT DISTINCT b.user_id FROM public.class_bookings b WHERE b.class_id = p_class_id AND b.status = 'active' LOOP
    n := n + public.class_reminder_plan_member(p_class_id, u, p_now);
  END LOOP;
  RETURN n;
END $$;

CREATE FUNCTION public.class_reminder_job_process(p_job_id bigint, p_now timestamptz DEFAULT now())
RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path TO '' AS $$
DECLARE
  j public.class_reminder_jobs%ROWTYPE; k record; v_reason text; v_local timestamp;
  v_time_en text; v_time_ar text; v_when_en text; v_when_ar text; v_args jsonb; v_id uuid;
BEGIN
  SELECT * INTO j FROM public.class_reminder_jobs WHERE id = p_job_id FOR UPDATE;
  IF NOT FOUND THEN RETURN 'missing'; END IF;
  IF j.status <> 'claimed' THEN RETURN 'not_claimed:' || j.status; END IF;
  IF j.attempts > 5 THEN
    UPDATE public.class_reminder_jobs SET status = 'failed', skip_reason = 'max_attempts', lease_until = NULL, updated_at = now()
     WHERE id = j.id;
    RETURN 'failed:max_attempts';
  END IF;
  SELECT c.id, c.title, c.start_at, c.is_cancelled, c.timezone, c.course_id INTO k FROM public.classes c WHERE c.id = j.class_id;
  v_reason := CASE
                WHEN k.id IS NULL              THEN 'event_missing'
                WHEN k.is_cancelled            THEN 'event_cancelled'
                WHEN k.start_at <> j.start_at  THEN 'revision_changed'
                WHEN p_now >= j.expires_at     THEN 'expired'
                WHEN p_now >= k.start_at       THEN 'started'
                WHEN NOT EXISTS (SELECT 1 FROM public.class_bookings b
                                  WHERE b.class_id = j.class_id AND b.user_id = j.user_id AND b.status = 'active')
                                               THEN 'not_participant'
                WHEN NOT public.reminder_rung_enabled(j.user_id, 'going', j.rung) THEN 'rung_disabled'
              END;
  IF v_reason IS NOT NULL THEN
    UPDATE public.class_reminder_jobs SET status = 'skipped', skip_reason = v_reason, lease_until = NULL, updated_at = now()
     WHERE id = j.id;
    RETURN 'skipped:' || v_reason;
  END IF;
  v_local   := k.start_at AT TIME ZONE k.timezone;
  v_time_en := to_char(v_local, 'FMHH12:MI AM');
  v_time_ar := to_char(v_local, 'FMHH12:MI') || CASE WHEN extract(hour FROM v_local) < 12 THEN ' ص' ELSE ' م' END;
  v_when_en := CASE j.rung WHEN '24h' THEN 'tomorrow at ' || v_time_en WHEN '09:00' THEN 'today at ' || v_time_en
                           WHEN '2h' THEN 'in 2 hours' ELSE 'in 30 minutes' END;
  v_when_ar := CASE j.rung WHEN '24h' THEN 'غدًا الساعة ' || v_time_ar WHEN '09:00' THEN 'اليوم الساعة ' || v_time_ar
                           WHEN '2h' THEN 'خلال ساعتين' ELSE 'خلال 30 دقيقة' END;
  v_args := jsonb_build_object('title', k.title, 'title_en', k.title, 'title_ar', k.title,
              'time_en', v_time_en, 'time_ar', v_time_ar, 'when_en', v_when_en, 'when_ar', v_when_ar,
              'rung', j.rung, 'class_id', k.id, 'course_id', k.course_id, 'starts_at', k.start_at);
  v_id := public.notify_v2(j.user_id, 'class.reminder', v_args, 'class', k.id, NULL,
                           'class_reminder_jobs:' || j.id, j.dedupe_key, NULL, '/classes/' || k.id::text);
  IF v_id IS NULL THEN
    UPDATE public.class_reminder_jobs SET status = 'skipped', skip_reason = 'not_written', lease_until = NULL, updated_at = now()
     WHERE id = j.id;
    RETURN 'skipped:not_written';
  END IF;
  UPDATE public.class_reminder_jobs
     SET status = 'sent', notification_id = v_id, sent_at = now(), lease_until = NULL, skip_reason = NULL,
         last_error = NULL, updated_at = now()
   WHERE id = j.id;
  RETURN 'sent';
END $$;

CREATE FUNCTION public.class_reminder_worker_run(p_limit integer DEFAULT 200, p_now timestamptz DEFAULT now())
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path TO '' AS $$
DECLARE v_ids bigint[]; v_id bigint; v_res text; v_sent int := 0; v_skipped int := 0; v_failed int := 0; v_retry int := 0;
BEGIN
  WITH due AS (
    SELECT j.id FROM public.class_reminder_jobs j
     WHERE (j.status = 'pending' AND coalesce(j.retry_at, j.due_at) <= p_now)
        OR (j.status = 'claimed' AND j.lease_until < p_now)
     ORDER BY j.due_at LIMIT p_limit FOR UPDATE SKIP LOCKED)
  , upd AS (
    UPDATE public.class_reminder_jobs j
       SET status = 'claimed', lease_until = p_now + interval '2 minutes', attempts = j.attempts + 1, updated_at = now()
      FROM due WHERE j.id = due.id RETURNING j.id)
  SELECT array_agg(id) INTO v_ids FROM upd;

  FOREACH v_id IN ARRAY coalesce(v_ids, '{}'::bigint[]) LOOP
    BEGIN
      v_res := public.class_reminder_job_process(v_id, p_now);
      IF v_res = 'sent' THEN v_sent := v_sent + 1;
      ELSIF v_res LIKE 'skipped:%' THEN v_skipped := v_skipped + 1;
      ELSIF v_res LIKE 'failed:%' THEN v_failed := v_failed + 1;
      END IF;
    EXCEPTION WHEN OTHERS THEN
      UPDATE public.class_reminder_jobs j
         SET status = CASE WHEN j.attempts >= 5 THEN 'failed' ELSE 'pending' END,
             skip_reason = CASE WHEN j.attempts >= 5 THEN 'max_attempts' END,
             retry_at = p_now + make_interval(mins => j.attempts), lease_until = NULL,
             last_error = left(SQLERRM, 500), updated_at = now()
       WHERE j.id = v_id;
      v_retry := v_retry + 1;
    END;
  END LOOP;
  RETURN jsonb_build_object('claimed', coalesce(cardinality(v_ids), 0), 'sent', v_sent, 'skipped', v_skipped,
                            'failed', v_failed, 'errored', v_retry);
END $$;

-- Waitlist promotion, the kan982_promote_waitlist approach: first in line, while there is room.
CREATE FUNCTION public.kan1082_promote_waitlist(p_class_id uuid)
RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path TO '' AS $$
DECLARE k record; w record; n integer := 0;
BEGIN
  SELECT c.id, c.title, c.capacity, c.start_at, c.is_cancelled, c.course_id, c.partner_user_id
    INTO k FROM public.classes c WHERE c.id = p_class_id FOR UPDATE;
  IF k.id IS NULL OR k.is_cancelled OR k.start_at <= now() THEN RETURN 0; END IF;
  FOR w IN SELECT * FROM public.class_waitlist WHERE class_id = p_class_id ORDER BY position, joined_at LOOP
    EXIT WHEN public.kan1082_booked_count(p_class_id) >= k.capacity;
    BEGIN
      INSERT INTO public.class_bookings (class_id, course_id, kind, profile_id, user_id, status)
      VALUES (p_class_id, CASE WHEN w.kind = 'course' THEN k.course_id END, w.kind, w.profile_id, w.user_id, 'active')
      ON CONFLICT (class_id, profile_id) DO UPDATE
         SET status = 'active', left_at = NULL, kind = EXCLUDED.kind, course_id = EXCLUDED.course_id,
             booked_at = now(), paid_at = NULL, paid_marked_by = NULL, updated_at = now();
      DELETE FROM public.class_waitlist WHERE class_id = p_class_id AND profile_id = w.profile_id;
      PERFORM public.kan1082_notify(w.user_id, 'class.waitlist_promoted', k.title, 'class', p_class_id, k.partner_user_id,
        'class.waitlist_promoted:' || p_class_id || ':' || w.profile_id || ':' || extract(epoch FROM w.joined_at)::bigint);
      n := n + 1;
    EXCEPTION WHEN OTHERS THEN
      RAISE WARNING 'kan1082_promote_waitlist: could not promote % in %: %', w.profile_id, p_class_id, SQLERRM;
    END;
  END LOOP;
  RETURN n;
END $$;

-- After a booking changes: chat membership, reminders, and promotion when a place frees up.
CREATE FUNCTION public.kan1082_bookings_after()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path TO '' AS $$
BEGIN
  PERFORM public.kan1082_sync_chat_member(NEW.class_id, NEW.user_id);
  BEGIN
    PERFORM public.class_reminder_plan_member(NEW.class_id, NEW.user_id);
  EXCEPTION WHEN OTHERS THEN
    RAISE WARNING 'kan1082 reminders: % (%)', SQLERRM, SQLSTATE;
  END;
  IF TG_OP = 'UPDATE' AND OLD.status = 'active' AND NEW.status = 'left' THEN
    PERFORM public.kan1082_promote_waitlist(NEW.class_id);
  END IF;
  RETURN NULL;
END $$;

CREATE TRIGGER trg_kan1082_bookings_after
AFTER INSERT OR UPDATE OF status ON public.class_bookings
FOR EACH ROW EXECUTE FUNCTION public.kan1082_bookings_after();

-- Book one class for one profile: booked if there is room and nobody is waiting, else waitlisted.
CREATE FUNCTION public.kan1082_book_one(p_class_id uuid, p_profile_id uuid, p_user_id uuid, p_kind text)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path TO '' AS $$
DECLARE k record; v_booking uuid; v_pos integer; v_existing text;
BEGIN
  SELECT c.* INTO k FROM public.classes c WHERE c.id = p_class_id FOR UPDATE;
  SELECT b.status INTO v_existing FROM public.class_bookings b WHERE b.class_id = p_class_id AND b.profile_id = p_profile_id;
  IF v_existing = 'active' THEN
    SELECT b.id INTO v_booking FROM public.class_bookings b WHERE b.class_id = p_class_id AND b.profile_id = p_profile_id;
    RETURN jsonb_build_object('class_id', p_class_id, 'status', 'already_booked', 'booking_id', v_booking);
  END IF;
  IF EXISTS (SELECT 1 FROM public.class_waitlist w WHERE w.class_id = p_class_id AND w.profile_id = p_profile_id) THEN
    SELECT w.position INTO v_pos FROM public.class_waitlist w WHERE w.class_id = p_class_id AND w.profile_id = p_profile_id;
    RETURN jsonb_build_object('class_id', p_class_id, 'status', 'already_waitlisted', 'position', v_pos);
  END IF;
  IF public.kan1082_booked_count(p_class_id) < k.capacity
     AND NOT EXISTS (SELECT 1 FROM public.class_waitlist w WHERE w.class_id = p_class_id) THEN
    INSERT INTO public.class_bookings (class_id, course_id, kind, profile_id, user_id, status)
    VALUES (p_class_id, CASE WHEN p_kind = 'course' THEN k.course_id END, p_kind, p_profile_id, p_user_id, 'active')
    ON CONFLICT (class_id, profile_id) DO UPDATE
       SET status = 'active', left_at = NULL, kind = EXCLUDED.kind, course_id = EXCLUDED.course_id,
           booked_at = now(), paid_at = NULL, paid_marked_by = NULL, updated_at = now()
    RETURNING id INTO v_booking;
    RETURN jsonb_build_object('class_id', p_class_id, 'status', 'booked', 'booking_id', v_booking);
  END IF;
  SELECT coalesce(max(w.position), 0) + 1 INTO v_pos FROM public.class_waitlist w WHERE w.class_id = p_class_id;
  INSERT INTO public.class_waitlist (class_id, profile_id, user_id, kind, position)
  VALUES (p_class_id, p_profile_id, p_user_id, p_kind, v_pos);
  RETURN jsonb_build_object('class_id', p_class_id, 'status', 'waitlisted', 'position', v_pos);
END $$;

-- ---------------------------------------------------------------------------------------------------------------
-- RPCs
-- ---------------------------------------------------------------------------------------------------------------
CREATE FUNCTION public.kan1082_check_common(p_profile_id uuid, p_sport_id uuid, p_level text, p_venue_space_id uuid,
                                            p_lat double precision, p_lng double precision)
RETURNS uuid LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO '' AS $$
DECLARE v_uid uuid;
BEGIN
  v_uid := public.kan1082_assert_profile(p_profile_id);
  IF NOT public.actor_is_host(p_profile_id) THEN
    RAISE EXCEPTION USING errcode = '42501', message = 'not_partner';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.sports s WHERE s.id = p_sport_id AND s.is_active) THEN
    RAISE EXCEPTION USING errcode = '22023', message = 'sport_not_active';
  END IF;
  IF p_level IS NOT NULL AND p_level NOT IN ('beginner', 'intermediate', 'advanced') THEN
    RAISE EXCEPTION USING errcode = '22023', message = 'invalid_level';
  END IF;
  IF (p_venue_space_id IS NULL) = (p_lat IS NULL OR p_lng IS NULL) THEN
    RAISE EXCEPTION USING errcode = '22023', message = 'location_venue_space_or_pin';
  END IF;
  IF p_venue_space_id IS NOT NULL
     AND NOT EXISTS (SELECT 1 FROM public.venue_spaces v WHERE v.id = p_venue_space_id AND v.is_active) THEN
    RAISE EXCEPTION USING errcode = '22023', message = 'venue_space_not_found';
  END IF;
  RETURN v_uid;
END $$;

CREATE FUNCTION public.rpc_create_class(
  p_profile_id uuid, p_sport_id uuid, p_title text, p_start_at timestamptz, p_end_at timestamptz, p_capacity integer,
  p_price_aed numeric, p_level text DEFAULT NULL, p_description text DEFAULT NULL, p_venue_space_id uuid DEFAULT NULL,
  p_pin_lat double precision DEFAULT NULL, p_pin_lng double precision DEFAULT NULL, p_pin_label text DEFAULT NULL,
  p_request_id uuid DEFAULT NULL)
RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path TO '' AS $$
DECLARE v_uid uuid; v_id uuid;
BEGIN
  v_uid := public.kan1082_check_common(p_profile_id, p_sport_id, p_level, p_venue_space_id, p_pin_lat, p_pin_lng);
  IF p_request_id IS NOT NULL THEN
    PERFORM pg_advisory_xact_lock(hashtextextended('rpc_create_class:' || p_profile_id || ':' || p_request_id, 0));
    SELECT c.id INTO v_id FROM public.classes c WHERE c.partner_profile_id = p_profile_id AND c.request_id = p_request_id;
    IF FOUND THEN RETURN v_id; END IF;
  END IF;
  IF p_start_at IS NULL OR p_start_at <= now() THEN
    RAISE EXCEPTION USING errcode = '22023', message = 'start_in_past';
  END IF;
  INSERT INTO public.classes (partner_profile_id, partner_user_id, sport_id, title, description, level, venue_space_id,
                              pin_lat, pin_lng, pin_label, capacity, start_at, end_at, price_aed, request_id)
  VALUES (p_profile_id, v_uid, p_sport_id, btrim(p_title), p_description, p_level, p_venue_space_id,
          p_pin_lat, p_pin_lng, p_pin_label, p_capacity, p_start_at, p_end_at, p_price_aed, p_request_id)
  RETURNING id INTO v_id;
  INSERT INTO public.msg_conversations (kind, class_id) VALUES ('class', v_id);
  INSERT INTO public.msg_conversation_members (conversation_id, user_id)
  SELECT c.id, v_uid FROM public.msg_conversations c WHERE c.class_id = v_id;
  RETURN v_id;
END $$;

CREATE FUNCTION public.rpc_create_course(
  p_profile_id uuid, p_sport_id uuid, p_title text, p_days_of_week smallint[], p_start_time time,
  p_duration_minutes integer, p_start_date date, p_session_count integer, p_capacity integer, p_booking_mode text,
  p_course_price_aed numeric DEFAULT NULL, p_drop_in_price_aed numeric DEFAULT NULL, p_level text DEFAULT NULL,
  p_description text DEFAULT NULL, p_venue_space_id uuid DEFAULT NULL, p_pin_lat double precision DEFAULT NULL,
  p_pin_lng double precision DEFAULT NULL, p_pin_label text DEFAULT NULL, p_request_id uuid DEFAULT NULL)
RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path TO '' AS $$
DECLARE v_uid uuid; v_id uuid; d date; i integer := 0; v_start timestamptz; v_guard integer := 0;
BEGIN
  v_uid := public.kan1082_check_common(p_profile_id, p_sport_id, p_level, p_venue_space_id, p_pin_lat, p_pin_lng);
  IF p_request_id IS NOT NULL THEN
    PERFORM pg_advisory_xact_lock(hashtextextended('rpc_create_course:' || p_profile_id || ':' || p_request_id, 0));
    SELECT c.id INTO v_id FROM public.courses c WHERE c.partner_profile_id = p_profile_id AND c.request_id = p_request_id;
    IF FOUND THEN RETURN v_id; END IF;
  END IF;
  IF p_start_date IS NULL OR p_start_date < (now() AT TIME ZONE 'Asia/Dubai')::date THEN
    RAISE EXCEPTION USING errcode = '22023', message = 'start_in_past';
  END IF;
  INSERT INTO public.courses (partner_profile_id, partner_user_id, sport_id, title, description, level, venue_space_id,
                              pin_lat, pin_lng, pin_label, capacity, days_of_week, start_time, duration_minutes,
                              start_date, session_count, booking_mode, course_price_aed, drop_in_price_aed, request_id)
  VALUES (p_profile_id, v_uid, p_sport_id, btrim(p_title), p_description, p_level, p_venue_space_id,
          p_pin_lat, p_pin_lng, p_pin_label, p_capacity, p_days_of_week, p_start_time, p_duration_minutes,
          p_start_date, p_session_count, p_booking_mode,
          CASE WHEN p_booking_mode <> 'drop_in_only' THEN p_course_price_aed END,
          CASE WHEN p_booking_mode <> 'course_only' THEN p_drop_in_price_aed END, p_request_id)
  RETURNING id INTO v_id;

  d := p_start_date;
  WHILE i < p_session_count LOOP
    v_guard := v_guard + 1;
    IF v_guard > 800 THEN RAISE EXCEPTION 'session generation did not terminate'; END IF;
    IF extract(isodow FROM d)::smallint = ANY (p_days_of_week) THEN
      v_start := (d + p_start_time) AT TIME ZONE 'Asia/Dubai';
      IF v_start > now() THEN
        i := i + 1;
        INSERT INTO public.classes (course_id, session_index, partner_profile_id, partner_user_id, sport_id, title,
                                    description, level, venue_space_id, pin_lat, pin_lng, pin_label, capacity,
                                    start_at, end_at)
        VALUES (v_id, i, p_profile_id, v_uid, p_sport_id, btrim(p_title), p_description, p_level, p_venue_space_id,
                p_pin_lat, p_pin_lng, p_pin_label, p_capacity, v_start,
                v_start + make_interval(mins => p_duration_minutes));
      END IF;
    END IF;
    d := d + 1;
  END LOOP;

  INSERT INTO public.msg_conversations (kind, course_id) VALUES ('course', v_id);
  INSERT INTO public.msg_conversation_members (conversation_id, user_id)
  SELECT c.id, v_uid FROM public.msg_conversations c WHERE c.course_id = v_id;
  RETURN v_id;
END $$;

-- Safe fields only. A NULL argument keeps the current value. Capacity cannot drop below the booked count;
-- a capacity increase promotes from the waitlist. Times are editable for a future individual class or session.
CREATE FUNCTION public.rpc_update_class(
  p_class_id uuid, p_title text DEFAULT NULL, p_description text DEFAULT NULL, p_level text DEFAULT NULL,
  p_capacity integer DEFAULT NULL, p_start_at timestamptz DEFAULT NULL, p_end_at timestamptz DEFAULT NULL,
  p_price_aed numeric DEFAULT NULL, p_is_published boolean DEFAULT NULL, p_clear_level boolean DEFAULT false)
RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path TO '' AS $$
DECLARE k public.classes%ROWTYPE; v_uid uuid := auth.uid();
BEGIN
  SELECT * INTO k FROM public.classes WHERE id = p_class_id FOR UPDATE;
  IF k.id IS NULL OR v_uid IS NULL OR k.partner_user_id <> v_uid THEN
    RAISE EXCEPTION USING errcode = '42501', message = 'not_owner';
  END IF;
  PERFORM public.kan1082_assert_profile(k.partner_profile_id);
  IF k.is_cancelled THEN RAISE EXCEPTION USING errcode = '22023', message = 'cancelled'; END IF;
  IF p_level IS NOT NULL AND p_level NOT IN ('beginner', 'intermediate', 'advanced') THEN
    RAISE EXCEPTION USING errcode = '22023', message = 'invalid_level';
  END IF;
  IF p_capacity IS NOT NULL AND p_capacity < public.kan1082_booked_count(p_class_id) THEN
    RAISE EXCEPTION USING errcode = '22023', message = 'capacity_below_booked';
  END IF;
  IF (p_start_at IS NOT NULL OR p_end_at IS NOT NULL) AND COALESCE(p_start_at, k.start_at) <= now() THEN
    RAISE EXCEPTION USING errcode = '22023', message = 'start_in_past';
  END IF;
  IF p_price_aed IS NOT NULL AND k.course_id IS NOT NULL THEN
    RAISE EXCEPTION USING errcode = '22023', message = 'price_is_on_course';
  END IF;
  UPDATE public.classes SET
    title        = COALESCE(btrim(p_title), title),
    description  = COALESCE(p_description, description),
    level        = CASE WHEN p_clear_level THEN NULL ELSE COALESCE(p_level, level) END,
    capacity     = COALESCE(p_capacity, capacity),
    start_at     = COALESCE(p_start_at, start_at),
    end_at       = COALESCE(p_end_at, end_at),
    price_aed    = COALESCE(p_price_aed, price_aed),
    is_published = COALESCE(p_is_published, is_published),
    updated_at   = now()
  WHERE id = p_class_id;
  IF p_start_at IS NOT NULL AND p_start_at <> k.start_at THEN
    PERFORM public.class_reminder_plan_class(p_class_id);
  END IF;
  IF p_capacity IS NOT NULL AND p_capacity > k.capacity THEN
    PERFORM public.kan1082_promote_waitlist(p_class_id);
  END IF;
  RETURN p_class_id;
END $$;

-- Safe fields only; title, description, level and capacity carry to the course's future sessions.
CREATE FUNCTION public.rpc_update_course(
  p_course_id uuid, p_title text DEFAULT NULL, p_description text DEFAULT NULL, p_level text DEFAULT NULL,
  p_capacity integer DEFAULT NULL, p_course_price_aed numeric DEFAULT NULL, p_drop_in_price_aed numeric DEFAULT NULL,
  p_is_published boolean DEFAULT NULL, p_clear_level boolean DEFAULT false)
RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path TO '' AS $$
DECLARE c public.courses%ROWTYPE; v_uid uuid := auth.uid(); s uuid;
BEGIN
  SELECT * INTO c FROM public.courses WHERE id = p_course_id FOR UPDATE;
  IF c.id IS NULL OR v_uid IS NULL OR c.partner_user_id <> v_uid THEN
    RAISE EXCEPTION USING errcode = '42501', message = 'not_owner';
  END IF;
  PERFORM public.kan1082_assert_profile(c.partner_profile_id);
  IF c.is_cancelled THEN RAISE EXCEPTION USING errcode = '22023', message = 'cancelled'; END IF;
  IF p_level IS NOT NULL AND p_level NOT IN ('beginner', 'intermediate', 'advanced') THEN
    RAISE EXCEPTION USING errcode = '22023', message = 'invalid_level';
  END IF;
  IF p_capacity IS NOT NULL AND EXISTS (
       SELECT 1 FROM public.classes k WHERE k.course_id = p_course_id AND k.start_at > now()
          AND public.kan1082_booked_count(k.id) > p_capacity) THEN
    RAISE EXCEPTION USING errcode = '22023', message = 'capacity_below_booked';
  END IF;
  UPDATE public.courses SET
    title             = COALESCE(btrim(p_title), title),
    description       = COALESCE(p_description, description),
    level             = CASE WHEN p_clear_level THEN NULL ELSE COALESCE(p_level, level) END,
    capacity          = COALESCE(p_capacity, capacity),
    course_price_aed  = CASE WHEN booking_mode <> 'drop_in_only' THEN COALESCE(p_course_price_aed, course_price_aed) END,
    drop_in_price_aed = CASE WHEN booking_mode <> 'course_only' THEN COALESCE(p_drop_in_price_aed, drop_in_price_aed) END,
    is_published      = COALESCE(p_is_published, is_published),
    updated_at        = now()
  WHERE id = p_course_id;
  UPDATE public.classes k SET
    title       = COALESCE(btrim(p_title), k.title),
    description = COALESCE(p_description, k.description),
    level       = CASE WHEN p_clear_level THEN NULL ELSE COALESCE(p_level, k.level) END,
    capacity    = COALESCE(p_capacity, k.capacity),
    is_published = COALESCE(p_is_published, k.is_published),
    updated_at  = now()
  WHERE k.course_id = p_course_id AND k.start_at > now() AND NOT k.is_cancelled;
  IF p_capacity IS NOT NULL AND p_capacity > c.capacity THEN
    FOR s IN SELECT k.id FROM public.classes k WHERE k.course_id = p_course_id AND k.start_at > now() AND NOT k.is_cancelled LOOP
      PERFORM public.kan1082_promote_waitlist(s);
    END LOOP;
  END IF;
  RETURN p_course_id;
END $$;

CREATE FUNCTION public.kan1082_cancel_class_rows(p_class_id uuid)
RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path TO '' AS $$
BEGIN
  UPDATE public.classes SET is_cancelled = true, cancelled_at = now(), updated_at = now()
   WHERE id = p_class_id AND NOT is_cancelled;
  UPDATE public.class_reminder_jobs SET status = 'skipped', skip_reason = 'event_cancelled', lease_until = NULL, updated_at = now()
   WHERE class_id = p_class_id AND status = 'pending';
  DELETE FROM public.class_waitlist WHERE class_id = p_class_id;
  RETURN 1;
END $$;

-- Cancels one class (an individual class, or one session of a course). Everyone booked is notified.
CREATE FUNCTION public.rpc_cancel_class(p_class_id uuid)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path TO '' AS $$
DECLARE k public.classes%ROWTYPE; v_uid uuid := auth.uid(); b record; n integer := 0;
BEGIN
  SELECT * INTO k FROM public.classes WHERE id = p_class_id FOR UPDATE;
  IF k.id IS NULL OR v_uid IS NULL OR k.partner_user_id <> v_uid THEN
    RAISE EXCEPTION USING errcode = '42501', message = 'not_owner';
  END IF;
  PERFORM public.kan1082_assert_profile(k.partner_profile_id);
  IF k.is_cancelled THEN RETURN jsonb_build_object('class_id', p_class_id, 'notified', 0, 'already_cancelled', true); END IF;
  PERFORM public.kan1082_cancel_class_rows(p_class_id);
  FOR b IN SELECT DISTINCT x.user_id FROM public.class_bookings x WHERE x.class_id = p_class_id AND x.status = 'active' LOOP
    PERFORM public.kan1082_notify(b.user_id, 'class.cancelled', k.title, 'class', p_class_id, v_uid,
                                  'class.cancelled:' || p_class_id || ':' || b.user_id);
    n := n + 1;
  END LOOP;
  RETURN jsonb_build_object('class_id', p_class_id, 'notified', n, 'already_cancelled', false);
END $$;

-- Cancels a course and all its sessions not yet started. Everyone with a booking in it is notified once.
CREATE FUNCTION public.rpc_cancel_course(p_course_id uuid)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path TO '' AS $$
DECLARE c public.courses%ROWTYPE; v_uid uuid := auth.uid(); s uuid; b record; n integer := 0;
BEGIN
  SELECT * INTO c FROM public.courses WHERE id = p_course_id FOR UPDATE;
  IF c.id IS NULL OR v_uid IS NULL OR c.partner_user_id <> v_uid THEN
    RAISE EXCEPTION USING errcode = '42501', message = 'not_owner';
  END IF;
  PERFORM public.kan1082_assert_profile(c.partner_profile_id);
  IF c.is_cancelled THEN RETURN jsonb_build_object('course_id', p_course_id, 'notified', 0, 'already_cancelled', true); END IF;
  UPDATE public.courses SET is_cancelled = true, cancelled_at = now(), updated_at = now() WHERE id = p_course_id;
  FOR b IN SELECT DISTINCT x.user_id FROM public.class_bookings x JOIN public.classes k ON k.id = x.class_id
            WHERE k.course_id = p_course_id AND x.status = 'active' AND k.start_at > now() AND NOT k.is_cancelled LOOP
    PERFORM public.kan1082_notify(b.user_id, 'class.course_cancelled', c.title, 'course', p_course_id, v_uid,
                                  'class.course_cancelled:' || p_course_id || ':' || b.user_id);
    n := n + 1;
  END LOOP;
  FOR s IN SELECT k.id FROM public.classes k WHERE k.course_id = p_course_id AND k.start_at > now() LOOP
    PERFORM public.kan1082_cancel_class_rows(s);
  END LOOP;
  RETURN jsonb_build_object('course_id', p_course_id, 'notified', n, 'already_cancelled', false);
END $$;

CREATE FUNCTION public.kan1082_assert_booker(p_profile_id uuid)
RETURNS uuid LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO '' AS $$
DECLARE v_uid uuid;
BEGIN
  v_uid := public.kan1082_assert_profile(p_profile_id);
  IF NOT public.actor_is_player(p_profile_id) THEN
    RAISE EXCEPTION USING errcode = '42501', message = 'not_player';
  END IF;
  RETURN v_uid;
END $$;

-- Drop-in booking of one class: an individual class, or a course session when the course allows drop-ins.
CREATE FUNCTION public.rpc_book_class(p_class_id uuid, p_profile_id uuid)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path TO '' AS $$
DECLARE v_uid uuid; k record; v_mode text; r jsonb;
BEGIN
  v_uid := public.kan1082_assert_booker(p_profile_id);
  SELECT c.id, c.title, c.is_cancelled, c.is_published, c.start_at, c.course_id, c.partner_user_id INTO k
    FROM public.classes c WHERE c.id = p_class_id;
  IF k.id IS NULL OR NOT k.is_published THEN RAISE EXCEPTION USING errcode = 'P0002', message = 'not_found'; END IF;
  IF k.is_cancelled THEN RAISE EXCEPTION USING errcode = '22023', message = 'cancelled'; END IF;
  IF k.start_at <= now() THEN RAISE EXCEPTION USING errcode = '22023', message = 'started'; END IF;
  IF k.partner_user_id = v_uid THEN RAISE EXCEPTION USING errcode = '22023', message = 'own_class'; END IF;
  IF k.course_id IS NOT NULL THEN
    SELECT co.booking_mode INTO v_mode FROM public.courses co WHERE co.id = k.course_id;
    IF v_mode = 'course_only' THEN RAISE EXCEPTION USING errcode = '22023', message = 'course_only'; END IF;
  END IF;
  r := public.kan1082_book_one(p_class_id, p_profile_id, v_uid, 'drop_in');
  IF r->>'status' = 'booked' THEN
    PERFORM public.kan1082_notify(v_uid, 'class.booked', k.title, 'class', p_class_id, NULL,
                                  'class.booked:' || (r->>'booking_id') || ':' || extract(epoch FROM now())::bigint);
  END IF;
  RETURN r;
END $$;

-- Course booking: a place in every future, non-cancelled session; a full session puts the booker on its waitlist.
CREATE FUNCTION public.rpc_book_course(p_course_id uuid, p_profile_id uuid)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path TO '' AS $$
DECLARE v_uid uuid; c record; s uuid; r jsonb; v_out jsonb := '[]'::jsonb; nb int := 0; nw int := 0;
BEGIN
  v_uid := public.kan1082_assert_booker(p_profile_id);
  SELECT co.* INTO c FROM public.courses co WHERE co.id = p_course_id FOR UPDATE;
  IF c.id IS NULL OR NOT c.is_published THEN RAISE EXCEPTION USING errcode = 'P0002', message = 'not_found'; END IF;
  IF c.is_cancelled THEN RAISE EXCEPTION USING errcode = '22023', message = 'cancelled'; END IF;
  IF c.booking_mode = 'drop_in_only' THEN RAISE EXCEPTION USING errcode = '22023', message = 'drop_in_only'; END IF;
  IF c.partner_user_id = v_uid THEN RAISE EXCEPTION USING errcode = '22023', message = 'own_class'; END IF;
  FOR s IN SELECT k.id FROM public.classes k
            WHERE k.course_id = p_course_id AND k.start_at > now() AND NOT k.is_cancelled ORDER BY k.start_at LOOP
    r := public.kan1082_book_one(s, p_profile_id, v_uid, 'course');
    IF r->>'status' = 'booked' THEN nb := nb + 1; ELSIF r->>'status' = 'waitlisted' THEN nw := nw + 1; END IF;
    v_out := v_out || jsonb_build_array(r);
  END LOOP;
  IF jsonb_array_length(v_out) = 0 THEN RAISE EXCEPTION USING errcode = '22023', message = 'no_future_sessions'; END IF;
  IF nb > 0 THEN
    PERFORM public.kan1082_notify(v_uid, 'class.booked', c.title, 'course', p_course_id, NULL,
                                  'class.booked:course:' || p_course_id || ':' || p_profile_id || ':' || extract(epoch FROM now())::bigint);
  END IF;
  RETURN jsonb_build_object('course_id', p_course_id, 'booked', nb, 'waitlisted', nw, 'sessions', v_out);
END $$;

-- Leave one class (booking or waitlist). A booking can be left up to 12 hours before the start.
CREATE FUNCTION public.rpc_leave_class(p_class_id uuid, p_profile_id uuid)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path TO '' AS $$
DECLARE v_uid uuid; k record;
BEGIN
  v_uid := public.kan1082_assert_profile(p_profile_id);
  SELECT c.id, c.start_at INTO k FROM public.classes c WHERE c.id = p_class_id;
  IF k.id IS NULL THEN RAISE EXCEPTION USING errcode = 'P0002', message = 'not_found'; END IF;
  IF EXISTS (SELECT 1 FROM public.class_waitlist w WHERE w.class_id = p_class_id AND w.profile_id = p_profile_id) THEN
    DELETE FROM public.class_waitlist WHERE class_id = p_class_id AND profile_id = p_profile_id;
    RETURN jsonb_build_object('class_id', p_class_id, 'status', 'left_waitlist');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.class_bookings b WHERE b.class_id = p_class_id AND b.profile_id = p_profile_id
                    AND b.status = 'active') THEN
    RAISE EXCEPTION USING errcode = 'P0002', message = 'not_booked';
  END IF;
  IF k.start_at - interval '12 hours' < now() THEN
    RAISE EXCEPTION USING errcode = '22023', message = 'too_late_to_leave';
  END IF;
  UPDATE public.class_bookings SET status = 'left', left_at = now(), updated_at = now()
   WHERE class_id = p_class_id AND profile_id = p_profile_id AND status = 'active';
  RETURN jsonb_build_object('class_id', p_class_id, 'status', 'left');
END $$;

-- Leave a course: every waitlist place, and every booked session starting more than 12 hours from now.
-- Sessions inside the 12 hours stay booked; refused outright when nothing could be released.
CREATE FUNCTION public.rpc_leave_course(p_course_id uuid, p_profile_id uuid)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path TO '' AS $$
DECLARE v_uid uuid; s uuid; n_left int := 0; n_wait int := 0; n_kept int := 0;
BEGIN
  v_uid := public.kan1082_assert_profile(p_profile_id);
  IF NOT EXISTS (SELECT 1 FROM public.courses c WHERE c.id = p_course_id) THEN
    RAISE EXCEPTION USING errcode = 'P0002', message = 'not_found';
  END IF;
  DELETE FROM public.class_waitlist w USING public.classes k
   WHERE w.class_id = k.id AND k.course_id = p_course_id AND w.profile_id = p_profile_id;
  GET DIAGNOSTICS n_wait = ROW_COUNT;
  SELECT count(*) INTO n_kept FROM public.class_bookings b JOIN public.classes k ON k.id = b.class_id
   WHERE k.course_id = p_course_id AND b.profile_id = p_profile_id AND b.status = 'active'
     AND k.start_at > now() AND k.start_at - interval '12 hours' < now();
  FOR s IN SELECT b.class_id FROM public.class_bookings b JOIN public.classes k ON k.id = b.class_id
            WHERE k.course_id = p_course_id AND b.profile_id = p_profile_id AND b.status = 'active'
              AND k.start_at - interval '12 hours' >= now() ORDER BY k.start_at LOOP
    UPDATE public.class_bookings SET status = 'left', left_at = now(), updated_at = now()
     WHERE class_id = s AND profile_id = p_profile_id AND status = 'active';
    n_left := n_left + 1;
  END LOOP;
  IF n_left = 0 AND n_wait = 0 THEN
    IF n_kept > 0 THEN RAISE EXCEPTION USING errcode = '22023', message = 'too_late_to_leave'; END IF;
    RAISE EXCEPTION USING errcode = 'P0002', message = 'not_booked';
  END IF;
  RETURN jsonb_build_object('course_id', p_course_id, 'left_sessions', n_left, 'left_waitlist', n_wait,
                            'kept_within_12h', n_kept);
END $$;

-- The Partner marks a booking paid or unpaid. For a course booking, every session of that profile in the
-- course is marked together (one payment covers the course).
CREATE FUNCTION public.rpc_class_mark_paid(p_booking_id uuid, p_paid boolean)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path TO '' AS $$
DECLARE v_uid uuid := auth.uid(); b record; n int;
BEGIN
  SELECT x.id, x.kind, x.course_id, x.profile_id, k.partner_user_id, k.partner_profile_id INTO b
    FROM public.class_bookings x JOIN public.classes k ON k.id = x.class_id WHERE x.id = p_booking_id;
  IF b.id IS NULL OR v_uid IS NULL OR b.partner_user_id <> v_uid THEN
    RAISE EXCEPTION USING errcode = '42501', message = 'not_owner';
  END IF;
  PERFORM public.kan1082_assert_profile(b.partner_profile_id);
  UPDATE public.class_bookings x
     SET paid_at = CASE WHEN p_paid THEN now() END, paid_marked_by = CASE WHEN p_paid THEN v_uid END, updated_at = now()
   WHERE (b.kind = 'course' AND x.course_id = b.course_id AND x.profile_id = b.profile_id AND x.kind = 'course')
      OR x.id = p_booking_id;
  GET DIAGNOSTICS n = ROW_COUNT;
  RETURN jsonb_build_object('booking_id', p_booking_id, 'paid', p_paid, 'rows', n);
END $$;

CREATE FUNCTION public.kan1082_partner_name(p_profile_id uuid)
RETURNS text LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO '' AS $$
  SELECT p.display_name FROM public.profiles p WHERE p.id = p_profile_id;
$$;

CREATE FUNCTION public.kan1082_place_label(p_venue_space_id uuid, p_pin_label text)
RETURNS text LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO '' AS $$
  SELECT CASE WHEN p_venue_space_id IS NULL THEN p_pin_label ELSE
           (SELECT concat_ws(' · ', v.name_en, s.name_en) FROM public.venue_spaces s
              JOIN public.venues v ON v.id = s.venue_id WHERE s.id = p_venue_space_id) END;
$$;

-- The Partner's roster of one class: booked players with paid state, then the waitlist in order.
CREATE FUNCTION public.rpc_class_roster(p_class_id uuid)
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO '' AS $$
DECLARE v_uid uuid := auth.uid(); k record;
BEGIN
  SELECT c.id, c.partner_user_id, c.capacity INTO k FROM public.classes c WHERE c.id = p_class_id;
  IF k.id IS NULL OR v_uid IS NULL OR k.partner_user_id <> v_uid THEN
    RAISE EXCEPTION USING errcode = '42501', message = 'not_owner';
  END IF;
  RETURN jsonb_build_object(
    'class_id', p_class_id, 'capacity', k.capacity, 'booked_count', public.kan1082_booked_count(p_class_id),
    'booked', COALESCE((SELECT jsonb_agg(jsonb_build_object(
                 'booking_id', b.id, 'profile_id', b.profile_id, 'user_id', b.user_id, 'display_name', p.display_name,
                 'avatar_url', p.avatar_url, 'kind', b.kind, 'booked_at', b.booked_at,
                 'paid', b.paid_at IS NOT NULL, 'paid_at', b.paid_at) ORDER BY b.booked_at)
               FROM public.class_bookings b JOIN public.profiles p ON p.id = b.profile_id
              WHERE b.class_id = p_class_id AND b.status = 'active'), '[]'::jsonb),
    'waitlist', COALESCE((SELECT jsonb_agg(jsonb_build_object(
                 'profile_id', w.profile_id, 'user_id', w.user_id, 'display_name', p.display_name,
                 'avatar_url', p.avatar_url, 'kind', w.kind, 'position', w.position, 'joined_at', w.joined_at)
                 ORDER BY w.position, w.joined_at)
               FROM public.class_waitlist w JOIN public.profiles p ON p.id = w.profile_id
              WHERE w.class_id = p_class_id), '[]'::jsonb));
END $$;

-- List and calendar: published, non-cancelled classes in [p_from, p_to). p_kind: 'individual', 'course' or NULL.
CREATE FUNCTION public.rpc_list_classes(p_sport_ids uuid[] DEFAULT NULL, p_from timestamptz DEFAULT now(),
                                        p_to timestamptz DEFAULT NULL, p_kind text DEFAULT NULL)
RETURNS TABLE(class_id uuid, course_id uuid, kind text, title text, course_title text, session_index integer,
              session_count integer, sport_id uuid, sport_name_en text, sport_name_ar text, sport_emoji text,
              level text, partner_profile_id uuid, partner_name text, venue_space_id uuid, place_label text,
              pin_lat double precision, pin_lng double precision, start_at timestamptz, end_at timestamptz,
              capacity integer, spots_left integer, booking_mode text, price_aed numeric, course_price_aed numeric,
              drop_in_price_aed numeric, my_status text)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO '' AS $$
  SELECT k.id, k.course_id, CASE WHEN k.course_id IS NULL THEN 'individual' ELSE 'course' END,
         k.title, co.title, k.session_index, co.session_count,
         k.sport_id, s.name_en, s.name_ar, s.emoji, k.level, k.partner_profile_id,
         public.kan1082_partner_name(k.partner_profile_id), k.venue_space_id,
         public.kan1082_place_label(k.venue_space_id, k.pin_label), k.pin_lat, k.pin_lng, k.start_at, k.end_at,
         k.capacity, greatest(k.capacity - public.kan1082_booked_count(k.id), 0),
         co.booking_mode, k.price_aed, co.course_price_aed, co.drop_in_price_aed,
         CASE WHEN EXISTS (SELECT 1 FROM public.class_bookings b WHERE b.class_id = k.id AND b.user_id = auth.uid()
                             AND b.status = 'active') THEN 'booked'
              WHEN EXISTS (SELECT 1 FROM public.class_waitlist w WHERE w.class_id = k.id AND w.user_id = auth.uid())
                THEN 'waitlisted' END
    FROM public.classes k
    JOIN public.sports s ON s.id = k.sport_id
    LEFT JOIN public.courses co ON co.id = k.course_id
   WHERE k.is_published AND NOT k.is_cancelled AND (co.id IS NULL OR (co.is_published AND NOT co.is_cancelled))
     AND k.start_at >= COALESCE(p_from, now())
     AND (p_to IS NULL OR k.start_at < p_to)
     AND (p_sport_ids IS NULL OR cardinality(p_sport_ids) = 0 OR k.sport_id = ANY (p_sport_ids))
     AND (p_kind IS NULL OR (p_kind = 'individual' AND k.course_id IS NULL) OR (p_kind = 'course' AND k.course_id IS NOT NULL))
   ORDER BY k.start_at
   LIMIT 500;
$$;

CREATE FUNCTION public.kan1082_class_json(p_class_id uuid)
RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO '' AS $$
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
    'my_status', CASE WHEN EXISTS (SELECT 1 FROM public.class_bookings b WHERE b.class_id = k.id AND b.user_id = auth.uid()
                                     AND b.status = 'active') THEN 'booked'
                      WHEN EXISTS (SELECT 1 FROM public.class_waitlist w WHERE w.class_id = k.id AND w.user_id = auth.uid())
                        THEN 'waitlisted' END,
    'my_booking_id', (SELECT b.id FROM public.class_bookings b WHERE b.class_id = k.id AND b.user_id = auth.uid()
                        AND b.status = 'active' LIMIT 1),
    'my_waitlist_position', (SELECT w.position FROM public.class_waitlist w WHERE w.class_id = k.id AND w.user_id = auth.uid() LIMIT 1),
    'is_owner', k.partner_user_id = auth.uid(),
    'conversation_id', public.kan1082_conversation_for_class(k.id))
  FROM public.classes k JOIN public.sports s ON s.id = k.sport_id WHERE k.id = p_class_id;
$$;

CREATE FUNCTION public.kan1082_can_view_class(p_class_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO '' AS $$
  SELECT EXISTS (SELECT 1 FROM public.classes k LEFT JOIN public.courses co ON co.id = k.course_id
                  WHERE k.id = p_class_id
                    AND ((k.is_published AND NOT k.is_cancelled AND (co.id IS NULL OR co.is_published))
                         OR k.partner_user_id = auth.uid()
                         OR EXISTS (SELECT 1 FROM public.class_bookings b WHERE b.class_id = k.id AND b.user_id = auth.uid())
                         OR EXISTS (SELECT 1 FROM public.class_waitlist w WHERE w.class_id = k.id AND w.user_id = auth.uid())));
$$;

CREATE FUNCTION public.kan1082_can_view_course(p_course_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO '' AS $$
  SELECT EXISTS (SELECT 1 FROM public.courses co WHERE co.id = p_course_id
                    AND ((co.is_published AND NOT co.is_cancelled) OR co.partner_user_id = auth.uid()
                         OR EXISTS (SELECT 1 FROM public.class_bookings b WHERE b.course_id = co.id AND b.user_id = auth.uid())
                         OR EXISTS (SELECT 1 FROM public.class_waitlist w JOIN public.classes k ON k.id = w.class_id
                                     WHERE k.course_id = co.id AND w.user_id = auth.uid())));
$$;

-- Detail of one class. A cancelled class stays readable to its Partner and to whoever booked it.
CREATE FUNCTION public.rpc_get_class(p_class_id uuid)
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO '' AS $$
DECLARE v jsonb; v_course uuid;
BEGIN
  IF NOT public.kan1082_can_view_class(p_class_id) THEN
    RAISE EXCEPTION USING errcode = 'P0002', message = 'not_found';
  END IF;
  v := public.kan1082_class_json(p_class_id);
  v_course := (v->>'course_id')::uuid;
  IF v_course IS NOT NULL THEN
    v := v || (SELECT jsonb_build_object('course_title', co.title, 'booking_mode', co.booking_mode,
                                         'course_price_aed', co.course_price_aed, 'drop_in_price_aed', co.drop_in_price_aed,
                                         'session_count', co.session_count)
                 FROM public.courses co WHERE co.id = v_course);
  END IF;
  RETURN v;
END $$;

-- Detail of one course with its sessions (each with spots left and the caller's status).
CREATE FUNCTION public.rpc_get_course(p_course_id uuid)
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO '' AS $$
BEGIN
  IF NOT public.kan1082_can_view_course(p_course_id) THEN
    RAISE EXCEPTION USING errcode = 'P0002', message = 'not_found';
  END IF;
  RETURN (SELECT jsonb_build_object(
    'course_id', co.id, 'title', co.title, 'description', co.description, 'level', co.level,
    'sport_id', co.sport_id, 'sport_name_en', s.name_en, 'sport_name_ar', s.name_ar, 'sport_emoji', s.emoji,
    'partner_profile_id', co.partner_profile_id, 'partner_name', public.kan1082_partner_name(co.partner_profile_id),
    'venue_space_id', co.venue_space_id, 'place_label', public.kan1082_place_label(co.venue_space_id, co.pin_label),
    'pin_lat', co.pin_lat, 'pin_lng', co.pin_lng, 'capacity', co.capacity, 'days_of_week', co.days_of_week,
    'start_time', co.start_time, 'duration_minutes', co.duration_minutes, 'start_date', co.start_date,
    'session_count', co.session_count, 'timezone', co.timezone, 'booking_mode', co.booking_mode,
    'course_price_aed', co.course_price_aed, 'drop_in_price_aed', co.drop_in_price_aed,
    'is_published', co.is_published, 'is_cancelled', co.is_cancelled, 'is_owner', co.partner_user_id = auth.uid(),
    'conversation_id', (SELECT c.id FROM public.msg_conversations c WHERE c.course_id = co.id),
    'my_course_booked', EXISTS (SELECT 1 FROM public.class_bookings b WHERE b.course_id = co.id AND b.user_id = auth.uid()
                                  AND b.status = 'active' AND b.kind = 'course'),
    'sessions', COALESCE((SELECT jsonb_agg(public.kan1082_class_json(k.id) ORDER BY k.start_at)
                            FROM public.classes k WHERE k.course_id = co.id), '[]'::jsonb))
    FROM public.courses co JOIN public.sports s ON s.id = co.sport_id WHERE co.id = p_course_id);
END $$;

-- ---------------------------------------------------------------------------------------------------------------
-- RLS and grants. Writes go through the RPCs only; no table write grant to anon or authenticated.
-- ---------------------------------------------------------------------------------------------------------------
ALTER TABLE public.courses             ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.classes             ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.class_bookings      ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.class_waitlist      ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.class_reminder_jobs ENABLE ROW LEVEL SECURITY;

CREATE POLICY courses_select ON public.courses FOR SELECT TO authenticated
  USING ((is_published AND NOT is_cancelled) OR partner_user_id = auth.uid());
CREATE POLICY classes_select ON public.classes FOR SELECT TO authenticated
  USING ((is_published AND NOT is_cancelled) OR partner_user_id = auth.uid());
CREATE POLICY class_bookings_select ON public.class_bookings FOR SELECT TO authenticated
  USING (user_id = auth.uid()
         OR EXISTS (SELECT 1 FROM public.classes k WHERE k.id = class_id AND k.partner_user_id = auth.uid()));
CREATE POLICY class_waitlist_select ON public.class_waitlist FOR SELECT TO authenticated
  USING (user_id = auth.uid()
         OR EXISTS (SELECT 1 FROM public.classes k WHERE k.id = class_id AND k.partner_user_id = auth.uid()));
-- class_reminder_jobs: no policy, no grant (server-only, like notification_jobs).

REVOKE ALL ON public.courses, public.classes, public.class_bookings, public.class_waitlist, public.class_reminder_jobs
  FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.courses, public.classes, public.class_bookings, public.class_waitlist TO authenticated;
GRANT ALL ON public.courses, public.classes, public.class_bookings, public.class_waitlist, public.class_reminder_jobs
  TO service_role;

DO $$
DECLARE f regprocedure;
BEGIN
  FOR f IN SELECT p.oid::regprocedure FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
            WHERE n.nspname = 'public'
              AND (p.proname LIKE 'kan1082\_%' OR p.proname LIKE 'class\_reminder\_%'
                   OR p.proname IN ('rpc_create_class', 'rpc_create_course', 'rpc_update_class', 'rpc_update_course',
                                    'rpc_cancel_class', 'rpc_cancel_course', 'rpc_book_class', 'rpc_book_course',
                                    'rpc_leave_class', 'rpc_leave_course', 'rpc_class_mark_paid', 'rpc_class_roster',
                                    'rpc_list_classes', 'rpc_get_class', 'rpc_get_course')) LOOP
    EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO service_role', f);
    IF f::text LIKE 'rpc\_%' THEN
      EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated', f);
    END IF;
  END LOOP;
END $$;

SELECT cron.schedule('kan1082_class_reminders_worker', '* * * * *', 'SELECT public.class_reminder_worker_run();');

-- ---------------------------------------------------------------------------------------------------------------
-- Messaging: class/course branches, rebuilt from the live pg_get_functiondef of msg_evaluate and msg_my_conversations
-- ---------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.msg_evaluate(p_conversation_id uuid, p_user_id uuid, p_access_mode text DEFAULT 'allowlist'::text)
 RETURNS TABLE(allowed_action text, reason text, left_at_seq bigint, game_id uuid)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_game_id   uuid;
  v_cancelled boolean;
  v_end_at    timestamptz;
  v_role      text;
  v_status    text;
  v_left_seq  bigint;
  v_kind      text;
  v_other     uuid;
  v_meetup_id uuid;
  v_m_cancel  boolean;
  v_m_end_at  timestamptz;
  v_m_owner   uuid;
  v_m_status  text;
  v_srv_mode  text;
BEGIN
  IF p_user_id IS NULL THEN
    RETURN QUERY SELECT NULL::text, 'not_authenticated'::text, NULL::bigint, NULL::uuid;
    RETURN;
  END IF;

  -- KAN-942: the server setting caps the mode. A missing row fails closed (off). The caller argument may only narrow.
  SELECT c.mode INTO v_srv_mode FROM public.msg_access_config c WHERE c.id;
  v_srv_mode := COALESCE(v_srv_mode, 'off');

  IF p_access_mode IS NULL OR p_access_mode NOT IN ('allowlist', 'all')
     OR v_srv_mode NOT IN ('allowlist', 'all') THEN
    RETURN QUERY SELECT NULL::text, 'messaging_off'::text, NULL::bigint, NULL::uuid;
    RETURN;
  END IF;

  IF (p_access_mode = 'allowlist' OR v_srv_mode = 'allowlist')
     AND NOT EXISTS (SELECT 1 FROM public.msg_access_allowlist a WHERE a.user_id = p_user_id) THEN
    RETURN QUERY SELECT NULL::text, 'not_in_pilot'::text, NULL::bigint, NULL::uuid;
    RETURN;
  END IF;

  -- KAN-560: a one-to-one DM has no roster, no end time and no game state. Both members may read and send
  -- while neither has blocked the other; a block in either direction, or a counterpart who is deleted or
  -- banned, makes it read-only for BOTH (history stays readable, nothing is deleted). Game chats skip this branch.
  SELECT c.kind INTO v_kind FROM public.msg_conversations c WHERE c.id = p_conversation_id;
  IF v_kind = 'dm' THEN
    SELECT o.user_id INTO v_other
      FROM public.msg_conversation_members me
      JOIN public.msg_conversation_members o
        ON o.conversation_id = me.conversation_id AND o.user_id <> me.user_id
     WHERE me.conversation_id = p_conversation_id
       AND me.user_id = p_user_id;
    IF v_other IS NULL THEN
      RETURN QUERY SELECT NULL::text, 'not_member'::text, NULL::bigint, NULL::uuid;
      RETURN;
    END IF;
    IF EXISTS (SELECT 1 FROM public.user_blocks b
                WHERE (b.blocker_user_id = p_user_id AND b.blocked_user_id = v_other)
                   OR (b.blocker_user_id = v_other AND b.blocked_user_id = p_user_id)) THEN
      RETURN QUERY SELECT 'read'::text, 'blocked'::text, NULL::bigint, NULL::uuid;
      RETURN;
    END IF;
    IF public.msg_user_unavailable(v_other) THEN
      RETURN QUERY SELECT 'read'::text, 'suspended'::text, NULL::bigint, NULL::uuid;
      RETURN;
    END IF;
    RETURN QUERY SELECT 'send'::text, NULL::text, NULL::bigint, NULL::uuid;
    RETURN;
  END IF;

  -- KAN-558: a meetup chat. Membership comes from the meetup, not a roster: the organiser (creator_user_id) is always
  -- a member; an RSVP with status 'going' is a member; an RSVP with status 'cancelled' is a voluntary leaver (read
  -- up to left_at_seq, exactly the game 'left' rule); any other RSVP status, or none, is not a member. Lifecycle is
  -- the game rule with the game's reason strings: cancelled wins (game_cancelled), then ended (game_ended). A meetup
  -- with no end_at ends at its start_at (fails closed). game_id is returned NULL: a meetup is not a game.
  IF v_kind = 'meetup' THEN
    -- KAN-730: the shared facts (cancelled, start/end, organiser) come from the events parent.
    SELECT c.meetup_id, e.is_cancelled, COALESCE(e.end_at, e.start_at), e.creator_user_id
      INTO v_meetup_id, v_m_cancel, v_m_end_at, v_m_owner
      FROM public.msg_conversations c
      JOIN public.kan714_meetups_read mt ON mt.id = c.meetup_id
      JOIN public.events e ON e.id = mt.event_id AND e.event_type = 'meetup'
     WHERE c.id = p_conversation_id;
    IF v_meetup_id IS NULL THEN
      RETURN QUERY SELECT NULL::text, 'not_member'::text, NULL::bigint, NULL::uuid;
      RETURN;
    END IF;
    IF v_m_owner = p_user_id THEN
      v_m_status := 'going';
    ELSE
      SELECT r.status INTO v_m_status
        FROM public.meetup_rsvps r
       WHERE r.meetup_id = v_meetup_id
         AND r.user_id = p_user_id;
    END IF;
    IF v_m_status = 'going' THEN
      IF v_m_cancel THEN
        RETURN QUERY SELECT 'read'::text, 'game_cancelled'::text, NULL::bigint, NULL::uuid;
      ELSIF v_m_end_at >= now() THEN
        RETURN QUERY SELECT 'send'::text, NULL::text, NULL::bigint, NULL::uuid;
      ELSE
        RETURN QUERY SELECT 'read'::text, 'game_ended'::text, NULL::bigint, NULL::uuid;
      END IF;
      RETURN;
    END IF;
    IF v_m_status = 'cancelled' THEN
      SELECT m.left_at_seq INTO v_left_seq
        FROM public.msg_conversation_members m
       WHERE m.conversation_id = p_conversation_id
         AND m.user_id = p_user_id;
      RETURN QUERY SELECT 'read'::text, 'left'::text, COALESCE(v_left_seq, 0), NULL::uuid;
      RETURN;
    END IF;
    RETURN QUERY SELECT NULL::text, 'not_member'::text, NULL::bigint, NULL::uuid;
    RETURN;
  END IF;

  -- KAN-1082: a class or course chat. Membership is the msg_conversation_members registry, which the
  -- class_bookings trigger keeps (the Partner is added at creation; a booker on booking; removed on leaving).
  -- Lifecycle is the game rule with the game's reason strings: cancelled wins, then ended.
  IF v_kind IN ('class', 'course') THEN
    SELECT CASE WHEN v_kind = 'class' THEN k.is_cancelled ELSE co.is_cancelled END,
           CASE WHEN v_kind = 'class' THEN k.end_at
                ELSE (SELECT max(s.end_at) FROM public.classes s WHERE s.course_id = co.id) END
      INTO v_cancelled, v_end_at
      FROM public.msg_conversations c
      LEFT JOIN public.classes k ON k.id = c.class_id
      LEFT JOIN public.courses co ON co.id = c.course_id
     WHERE c.id = p_conversation_id;
    IF NOT EXISTS (SELECT 1 FROM public.msg_conversation_members m
                    WHERE m.conversation_id = p_conversation_id AND m.user_id = p_user_id) THEN
      RETURN QUERY SELECT NULL::text, 'not_member'::text, NULL::bigint, NULL::uuid;
      RETURN;
    END IF;
    IF v_cancelled THEN
      RETURN QUERY SELECT 'read'::text, 'game_cancelled'::text, NULL::bigint, NULL::uuid;
    ELSIF v_end_at >= now() THEN
      RETURN QUERY SELECT 'send'::text, NULL::text, NULL::bigint, NULL::uuid;
    ELSE
      RETURN QUERY SELECT 'read'::text, 'game_ended'::text, NULL::bigint, NULL::uuid;
    END IF;
    RETURN;
  END IF;

  -- KAN-730: the shared facts (cancelled, end) come from the events parent.
  SELECT c.game_id, e.is_cancelled, e.end_at
    INTO v_game_id, v_cancelled, v_end_at
    FROM public.msg_conversations c
    JOIN public.kan714_games_read g ON g.id = c.game_id
    JOIN public.events e ON e.id = g.event_id AND e.event_type = 'game'
   WHERE c.id = p_conversation_id;

  IF v_game_id IS NULL THEN
    RETURN QUERY SELECT NULL::text, 'not_member'::text, NULL::bigint, NULL::uuid;
    RETURN;
  END IF;

  -- One user may hold more than one roster row (one per profile): an active row wins.
  SELECT r.role, r.status
    INTO v_role, v_status
    FROM public.game_roster r
   WHERE r.game_id = v_game_id
     AND r.user_id = p_user_id
     AND r.role IN ('host', 'player', 'sub')
   ORDER BY (r.status = 'active') DESC, (r.status = 'left') DESC, r.joined_at DESC
   LIMIT 1;

  IF v_status IS NULL THEN
    RETURN QUERY SELECT NULL::text, 'not_member'::text, NULL::bigint, NULL::uuid;
    RETURN;
  END IF;

  IF v_status = 'active' THEN
    IF v_cancelled THEN
      -- Cancelled wins over ended: a cancelled game past its end time is still game_cancelled.
      RETURN QUERY SELECT 'read'::text, 'game_cancelled'::text, NULL::bigint, v_game_id;
    ELSIF v_end_at >= now() THEN
      RETURN QUERY SELECT 'send'::text, NULL::text, NULL::bigint, v_game_id;
    ELSE
      RETURN QUERY SELECT 'read'::text, 'game_ended'::text, NULL::bigint, v_game_id;
    END IF;
    RETURN;
  END IF;

  IF v_status = 'left' THEN
    SELECT m.left_at_seq INTO v_left_seq
      FROM public.msg_conversation_members m
     WHERE m.conversation_id = p_conversation_id
       AND m.user_id = p_user_id;
    -- No recorded left_at_seq fails closed: read up to 0, i.e. nothing.
    RETURN QUERY SELECT 'read'::text, 'left'::text, COALESCE(v_left_seq, 0), v_game_id;
    RETURN;
  END IF;

  -- 'kicked' and every other non-active status read nothing.
  RETURN QUERY SELECT NULL::text, 'removed'::text, NULL::bigint, NULL::uuid;
END;
$function$;

CREATE OR REPLACE FUNCTION public.msg_my_conversations(p_limit integer DEFAULT 50)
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
   ORDER BY t.last_activity_at DESC, t.start_at DESC NULLS LAST
   LIMIT least(greatest(coalesce(p_limit, 50), 1), 100);
$function$;
