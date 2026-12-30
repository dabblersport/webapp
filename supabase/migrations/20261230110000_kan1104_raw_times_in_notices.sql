-- KAN-1104. Reminders and change notices carry their time as text made here with to_char, so the app's 12h/24h choice
-- cannot reach them. These four functions now also send the raw times and the event's time zone:
--   game.reminder, meetup.reminder, meetup.confirm_attendance, class.reminder    tz (starts_at was already there)
--   class.rescheduled                                                            when_at, old_when_at, tz
--   *.time_changed (only when the time changed)            old_at, old_end_at, new_at, new_end_at, tz
--   *.occurrence_cancelled                                                       when_at, when_end_at, tz
-- Every existing key keeps its text: push and app versions that do not know the new keys show what they show today.
-- The new keys are not called start_at / starts_at on purpose: the inbox row would print those as an extra line.
-- Bodies come from pg_get_functiondef. CREATE OR REPLACE keeps the owner, the grants, SECURITY DEFINER and search_path.
-- Apply before 20261230112000 (KAN-1099), which rewrites the Arabic words of the same functions.

DO $guard$
BEGIN
  IF (SELECT md5(p.prosrc) FROM pg_proc p WHERE p.oid = 'public.reminder_job_process(bigint,timestamptz)'::regprocedure)
        IS DISTINCT FROM '0dd89c0b2f8ce41cd7c875c8ce7a832e'
     OR (SELECT md5(p.prosrc) FROM pg_proc p WHERE p.oid = 'public.class_reminder_job_process(bigint,timestamptz)'::regprocedure)
        IS DISTINCT FROM '47f5ca62460000348652f1433f5cfad4'
     OR (SELECT md5(p.prosrc) FROM pg_proc p WHERE p.oid = 'public.kan1123_rescheduled_args(timestamptz,timestamptz,boolean)'::regprocedure)
        IS DISTINCT FROM 'd473c2cc71fb399ed6b9954d95202c0f'
     OR (SELECT md5(p.prosrc) FROM pg_proc p WHERE p.oid = 'public.kan981_consume_event_changes(timestamptz,interval,interval)'::regprocedure)
        IS DISTINCT FROM '798ae98984920579a774eceafc56b33a' THEN
    RAISE EXCEPTION 'kan1104: a live body changed, re-author from pg_get_functiondef';
  END IF;
END
$guard$;

CREATE OR REPLACE FUNCTION public.reminder_job_process(p_job_id bigint, p_now timestamp with time zone DEFAULT now())
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  j         public.notification_jobs%ROWTYPE;
  e         record;
  v_aud     text;
  v_reason  text;
  v_kind    text;
  v_tz      text;
  v_local   timestamp;
  v_title_en text;
  v_title_ar text;
  v_time_en text;
  v_time_ar text;
  v_when_en text;
  v_when_ar text;
  v_args    jsonb;
  v_id      uuid;
BEGIN
  SELECT * INTO j FROM public.notification_jobs WHERE id = p_job_id FOR UPDATE;
  IF NOT FOUND THEN
    RETURN 'missing';
  END IF;
  IF j.status <> 'claimed' THEN
    RETURN 'not_claimed:' || j.status;
  END IF;
  IF j.attempts > 5 THEN
    UPDATE public.notification_jobs
       SET status = 'failed', skip_reason = 'max_attempts', lease_until = NULL, updated_at = now()
     WHERE id = j.id;
    RETURN 'failed:max_attempts';
  END IF;

  SELECT ev.id, ev.event_type, ev.title, ev.start_at, ev.is_cancelled, ev.schedule_revision
    INTO e
    FROM public.events ev
   WHERE ev.id = j.event_id;

  v_reason := CASE
                WHEN e.id IS NULL                                THEN 'event_missing'
                WHEN e.is_cancelled                              THEN 'event_cancelled'
                WHEN e.schedule_revision <> j.schedule_revision  THEN 'revision_changed'
                WHEN p_now >= j.expires_at                       THEN 'expired'
                WHEN p_now >= e.start_at                         THEN 'started'
              END;
  IF v_reason IS NULL THEN
    v_aud := public.reminder_audience(j.event_id, j.user_id);
    IF v_aud IS NULL THEN
      v_reason := 'not_participant';
    ELSIF NOT public.reminder_rung_enabled(j.user_id, v_aud, j.rung) THEN
      v_reason := 'rung_disabled';
    END IF;
  END IF;

  IF v_reason IS NOT NULL THEN
    UPDATE public.notification_jobs
       SET status = 'skipped', skip_reason = v_reason, lease_until = NULL, updated_at = now()
     WHERE id = j.id;
    RETURN 'skipped:' || v_reason;
  END IF;

  v_kind  := public.reminder_kind(e.event_type, v_aud, j.rung);
  v_tz    := coalesce(public.event_timezone(e.id), 'Asia/Dubai');
  v_local := e.start_at AT TIME ZONE v_tz;
  v_time_en := to_char(v_local, 'FMHH12:MI AM');
  v_time_ar := to_char(v_local, 'FMHH12:MI') || CASE WHEN extract(hour FROM v_local) < 12 THEN ' ص' ELSE ' م' END;
  v_title_en := coalesce(nullif(btrim(e.title), ''), CASE WHEN e.event_type = 'game' THEN 'Your game' ELSE 'Your meet-up' END);
  v_title_ar := coalesce(nullif(btrim(e.title), ''), CASE WHEN e.event_type = 'game' THEN 'مباراتك' ELSE 'لقاؤك' END);
  v_when_en := CASE j.rung
                 WHEN '24h'   THEN 'tomorrow at ' || v_time_en
                 WHEN '09:00' THEN 'today at ' || v_time_en
                 WHEN '2h'    THEN 'in 2 hours'
                 ELSE              'in 30 minutes'
               END;
  v_when_ar := CASE j.rung
                 WHEN '24h'   THEN 'غدًا الساعة ' || v_time_ar
                 WHEN '09:00' THEN 'اليوم الساعة ' || v_time_ar
                 WHEN '2h'    THEN 'خلال ساعتين'
                 ELSE              'خلال 30 دقيقة'
               END;

  v_args := jsonb_build_object(
              'title_en', v_title_en, 'title_ar', v_title_ar,
              'time_en', v_time_en,   'time_ar', v_time_ar,
              'when_en', v_when_en,   'when_ar', v_when_ar,
              'rung', j.rung, 'audience', v_aud, 'event_id', e.id, 'event_type', e.event_type,
              'starts_at', e.start_at, 'tz', v_tz, 'schedule_revision', e.schedule_revision)
         || CASE WHEN v_kind = 'meetup.confirm_attendance'
                 THEN jsonb_build_object('actions', jsonb_build_array('going', 'not_going'))
                 ELSE '{}'::jsonb END;

  v_id := public.notify_v2(j.user_id, v_kind, v_args, e.event_type, e.id, NULL,
                           'notification_jobs:' || j.id, j.dedupe_key, NULL, NULL);

  IF v_id IS NULL THEN
    UPDATE public.notification_jobs
       SET status = 'skipped', skip_reason = 'not_written', kind_key = v_kind, lease_until = NULL, updated_at = now()
     WHERE id = j.id;
    RETURN 'skipped:not_written';
  END IF;

  UPDATE public.notification_jobs
     SET status = 'sent', notification_id = v_id, kind_key = v_kind, sent_at = now(), lease_until = NULL,
         skip_reason = NULL, last_error = NULL, updated_at = now()
   WHERE id = j.id;
  RETURN 'sent';
END;
$function$;

CREATE OR REPLACE FUNCTION public.class_reminder_job_process(p_job_id bigint, p_now timestamp with time zone DEFAULT now())
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
              'rung', j.rung, 'class_id', k.id, 'course_id', k.course_id, 'starts_at', k.start_at, 'tz', k.timezone);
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
END $function$;

CREATE OR REPLACE FUNCTION public.kan1123_rescheduled_args(p_old timestamp with time zone, p_new timestamp with time zone, p_booked boolean)
 RETURNS jsonb
 LANGUAGE sql
 STABLE
 SET search_path TO ''
AS $function$
  SELECT jsonb_build_object(
           'when_en', public.kan1123_when(p_new, 'en'), 'when_ar', public.kan1123_when(p_new, 'ar'),
           'old_when_en', public.kan1123_when(p_old, 'en'), 'old_when_ar', public.kan1123_when(p_old, 'ar'),
           -- KAN-1104: kan1123_when writes Dubai time
           'when_at', p_new, 'old_when_at', p_old, 'tz', 'Asia/Dubai')
         || CASE
              WHEN NOT p_booked THEN jsonb_build_object(
                'leave_line_en', 'You''re still on the waitlist and can leave it any time.',
                'leave_line_ar', 'لسه مكانك في قايمة الانتظار، وتقدر تخرج منها في أي وقت.')
              WHEN p_new - interval '12 hours' < now() THEN jsonb_build_object(
                'leave_line_en', 'It starts in less than 12 hours, so leaving is closed. Message the partner if you can''t make it.',
                'leave_line_ar', 'فاضل أقل من 12 ساعة على البداية، فالانسحاب اتقفل. لو مش هتقدر تحضر ابعت للشريك.')
              ELSE jsonb_build_object(
                'leave_line_en', 'Can''t make it? Leave up to 12 hours before it starts.',
                'leave_line_ar', 'مش هتقدر تحضر؟ تقدر تنسحب لحد 12 ساعة قبل البداية.')
            END
$function$;

CREATE OR REPLACE FUNCTION public.kan981_consume_event_changes(p_now timestamp with time zone DEFAULT now(), p_settle interval DEFAULT '00:01:00'::interval, p_max_wait interval DEFAULT '00:05:00'::interval)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_mark     jsonb := jsonb_build_object('w1_b3', p_now);
  v_sent     int := 0;
  v_notices  int := 0;
  v_silent   int := 0;
  v_series_n int := 0;
  v_all_cancelled boolean;
  v_series_kind   text;
  v_series_title  text;
  s          record;
  ev         public.events;
  v_ids      bigint[];
  v_max      bigint;
  v_actors   uuid[];
  v_c        jsonb;
  v_tz       text;
  v_series   uuid;
  v_title_en text;  v_title_ar text;
  f_en text[]; f_ar text[]; o_en text[]; o_ar text[]; n_en text[]; n_ar text[];
  v_time boolean; v_place boolean;
  o_start timestamptz; o_end timestamptz; o_venue uuid; o_area uuid;
  v_o text; v_n text;
  v_kind     text;
  v_args     jsonb;
  v_ec       bigint;
  u          uuid;
  v_id       uuid;
BEGIN
  IF NOT pg_try_advisory_xact_lock(hashtext('kan981_consume_event_changes')) THEN
    RETURN jsonb_build_object('skipped', 'locked');
  END IF;

  -- (a) series batches: one transaction touched two or more occurrences of one game series.
  FOR s IN
    WITH ready AS (
      SELECT x.event_id FROM public.event_changes x
       WHERE NOT (x.consumed_by ? 'w1_b3') AND x.occurred_at <= p_now
       GROUP BY x.event_id
      HAVING max(x.occurred_at) <= p_now - p_settle OR min(x.occurred_at) <= p_now - p_max_wait)
    SELECT g.series_id, x.occurred_at, array_agg(DISTINCT x.event_id) AS events,
           array_agg(x.id) AS ids, max(x.id) AS max_id,
           array_agg(DISTINCT x.actor_user_id) FILTER (WHERE x.actor_user_id IS NOT NULL) AS actors
      FROM public.event_changes x
      JOIN ready r ON r.event_id = x.event_id
      JOIN public.games g ON g.event_id = x.event_id
     WHERE NOT (x.consumed_by ? 'w1_b3') AND g.series_id IS NOT NULL
     GROUP BY g.series_id, x.occurred_at
    HAVING count(DISTINCT x.event_id) >= 2
  LOOP
    -- KAN-1015: every occurrence in the batch was cancelled in this transaction (rpc_cancel_game_series) ->
    -- game.series_cancelled; anything else (an edit, or an edit that also cancels some dates) -> game.series_changed.
    SELECT bool_and(e.is_cancelled AND EXISTS (
             SELECT 1 FROM public.event_changes x
              WHERE x.id = ANY (s.ids) AND x.event_id = e.id AND x.field = 'is_cancelled' AND x.new_value = 'true'::jsonb))
      INTO v_all_cancelled
      FROM public.events e WHERE e.id = ANY (s.events);
    -- KAN-1015b: and only when the series itself is over: status 'ended' (rpc_cancel_game_series), or no future
    -- occurrence that is not cancelled remains. An edit-future that shortens the series cancels the dates after the
    -- new end date but keeps the earlier ones, so it stays game.series_changed.
    IF coalesce(v_all_cancelled, false) THEN
      v_all_cancelled := coalesce((SELECT gs.status = 'ended' FROM public.game_series gs WHERE gs.id = s.series_id), false)
                      OR NOT EXISTS (SELECT 1 FROM public.games g2
                                       JOIN public.events e2 ON e2.id = g2.event_id AND e2.event_type = 'game'
                                      WHERE g2.series_id = s.series_id AND NOT e2.is_cancelled AND e2.start_at > p_now);
    END IF;
    v_series_kind := CASE WHEN coalesce(v_all_cancelled, false) THEN 'game.series_cancelled' ELSE 'game.series_changed' END;
    v_series_title := nullif(btrim((SELECT gs.title FROM public.game_series gs WHERE gs.id = s.series_id)), '');

    v_title_en := coalesce(v_series_title, public.kan981_event_title(s.events[1], 'en'));
    v_title_ar := coalesce(v_series_title, public.kan981_event_title(s.events[1], 'ar'));
    IF v_series_kind = 'game.series_cancelled' AND v_series_title IS NULL THEN
      -- "All upcoming {title} games": the sport fallback 'Football game' / 'مباراة كرة القدم' loses its own noun.
      v_title_en := regexp_replace(v_title_en, ' game$', '');
      v_title_ar := regexp_replace(v_title_ar, '^مباراة ', '');
    END IF;
    v_args := jsonb_build_object('title_en', v_title_en, 'title_ar', v_title_ar,
                                 'occurrences', cardinality(s.events), 'series_id', s.series_id);
    FOR u IN SELECT DISTINCT r FROM unnest(s.events) AS e(id), LATERAL public.kan981_recipients(e.id) AS r
              WHERE r <> ALL (coalesce(s.actors, '{}')) LOOP
      v_id := public.notify_v2(u, v_series_kind, v_args, 'game', s.events[1], s.actors[1],
                               'event_changes:' || s.max_id,
                               CASE WHEN v_series_kind = 'game.series_cancelled'
                                    THEN 'w1_b3:series_cancel:' ELSE 'w1_b3:series:' END || s.series_id || ':' || s.max_id,
                               'series:' || s.series_id, NULL);
      IF v_id IS NOT NULL THEN v_sent := v_sent + 1; END IF;
    END LOOP;
    UPDATE public.event_changes x SET consumed_by = x.consumed_by || v_mark WHERE x.id = ANY (s.ids);
    v_series_n := v_series_n + 1;
  END LOOP;

  -- (b) one event at a time.
  FOR s IN
    SELECT x.event_id, array_agg(x.id ORDER BY x.id) AS ids, max(x.id) AS max_id,
           array_agg(DISTINCT x.actor_user_id) FILTER (WHERE x.actor_user_id IS NOT NULL) AS actors
      FROM public.event_changes x
     WHERE NOT (x.consumed_by ? 'w1_b3') AND x.occurred_at <= p_now
     GROUP BY x.event_id
    HAVING max(x.occurred_at) <= p_now - p_settle OR min(x.occurred_at) <= p_now - p_max_wait
  LOOP
    v_ids := s.ids; v_max := s.max_id; v_actors := coalesce(s.actors, '{}');
    SELECT * INTO ev FROM public.events e WHERE e.id = s.event_id;
    IF NOT FOUND THEN
      UPDATE public.event_changes x SET consumed_by = x.consumed_by || v_mark WHERE x.id = ANY (v_ids);
      CONTINUE;
    END IF;
    v_tz := public.event_timezone(ev.id);
    v_series := NULL;
    IF ev.event_type = 'game' THEN SELECT g.series_id INTO v_series FROM public.games g WHERE g.event_id = ev.id; END IF;
    v_title_en := public.kan981_event_title(ev.id, 'en');
    v_title_ar := public.kan981_event_title(ev.id, 'ar');

    -- collapse: first old, last new, per field; drop fields that ended where they started
    SELECT coalesce(jsonb_object_agg(c.field, jsonb_build_object('o', c.o, 'n', c.n)), '{}'::jsonb) INTO v_c
      FROM (SELECT x.field,
                   (array_agg(x.old_value ORDER BY x.id))[1]      AS o,
                   (array_agg(x.new_value ORDER BY x.id DESC))[1] AS n
              FROM public.event_changes x WHERE x.id = ANY (v_ids) GROUP BY x.field) c
     WHERE c.o IS DISTINCT FROM c.n;

    -- cancel of a series occurrence (single events are sent at once by trg_game_updated_notify)
    IF ev.is_cancelled AND v_c ? 'is_cancelled' THEN
      SELECT max(x.id) INTO v_ec FROM public.event_changes x WHERE x.id = ANY (v_ids) AND x.field = 'is_cancelled';
      v_kind := CASE WHEN v_series IS NOT NULL THEN 'game.occurrence_cancelled' ELSE ev.event_type || '.cancelled' END;
      v_args := jsonb_build_object('title_en', v_title_en, 'title_ar', v_title_ar,
                                   'when_en', public.kan981_fmt_span(ev.start_at, ev.end_at, v_tz, 'en'),
                                   'when_ar', public.kan981_fmt_span(ev.start_at, ev.end_at, v_tz, 'ar'),
                                   -- KAN-1104: the raw times, for the app's clock setting
                                   'when_at', ev.start_at, 'when_end_at', ev.end_at, 'tz', v_tz);
      FOR u IN SELECT r FROM public.kan981_recipients(ev.id) AS r WHERE r <> ALL (v_actors) LOOP
        v_id := public.notify_v2(u, v_kind, v_args, ev.event_type, ev.id, coalesce(v_actors[1], ev.creator_user_id),
                                 'event_changes:' || v_ec, 'w1_b3:cancel:' || v_ec, 'event:' || ev.id, NULL);
        IF v_id IS NOT NULL THEN v_sent := v_sent + 1; END IF;
      END LOOP;
      v_notices := v_notices + 1;
      UPDATE public.event_changes x SET consumed_by = x.consumed_by || v_mark WHERE x.id = ANY (v_ids);
      CONTINUE;
    END IF;

    -- a cancelled event gets no change notice; a past event neither
    IF ev.is_cancelled
       OR (ev.start_at < p_now AND coalesce((v_c #>> '{start_at,o}')::timestamptz, ev.start_at) < p_now) THEN
      UPDATE public.event_changes x SET consumed_by = x.consumed_by || v_mark WHERE x.id = ANY (v_ids);
      v_silent := v_silent + 1;
      CONTINUE;
    END IF;

    f_en := '{}'; f_ar := '{}'; o_en := '{}'; o_ar := '{}'; n_en := '{}'; n_ar := '{}';
    v_time := false; v_place := false;

    IF v_c ? 'start_at' OR v_c ? 'end_at' THEN
      o_start := CASE WHEN v_c ? 'start_at' THEN (v_c #>> '{start_at,o}')::timestamptz ELSE ev.start_at END;
      o_end   := CASE WHEN v_c ? 'end_at'   THEN (v_c #>> '{end_at,o}')::timestamptz   ELSE ev.end_at   END;
      v_time := true;
      f_en := f_en || public.kan981_value_label('field', 'time', 'en');
      f_ar := f_ar || public.kan981_value_label('field', 'time', 'ar');
      o_en := o_en || public.kan981_fmt_span(o_start, o_end, v_tz, 'en');
      o_ar := o_ar || public.kan981_fmt_span(o_start, o_end, v_tz, 'ar');
      n_en := n_en || public.kan981_fmt_span(ev.start_at, ev.end_at, v_tz, 'en');
      n_ar := n_ar || public.kan981_fmt_span(ev.start_at, ev.end_at, v_tz, 'ar');
    END IF;

    IF v_c ? 'venue_id' OR v_c ? 'area_id' OR v_c ? 'geo_location_id' THEN
      o_venue := CASE WHEN v_c ? 'venue_id' THEN (v_c #>> '{venue_id,o}')::uuid ELSE ev.venue_id END;
      o_area  := CASE WHEN v_c ? 'area_id'  THEN (v_c #>> '{area_id,o}')::uuid  ELSE ev.area_id  END;
      v_o := public.kan981_place_name(o_venue, o_area, 'en');
      v_n := public.kan981_place_name(ev.venue_id, ev.area_id, 'en');
      IF v_o IS DISTINCT FROM v_n THEN
        v_place := true;
        f_en := f_en || public.kan981_value_label('field', 'place', 'en');
        f_ar := f_ar || public.kan981_value_label('field', 'place', 'ar');
        o_en := o_en || v_o;
        n_en := n_en || v_n;
        o_ar := o_ar || public.kan981_place_name(o_venue, o_area, 'ar');
        n_ar := n_ar || public.kan981_place_name(ev.venue_id, ev.area_id, 'ar');
      END IF;
    END IF;

    IF v_c ? 'capacity' THEN
      f_en := f_en || public.kan981_value_label('field', 'capacity', 'en');
      f_ar := f_ar || public.kan981_value_label('field', 'capacity', 'ar');
      o_en := o_en || public.kan981_value_label('capacity', v_c #>> '{capacity,o}', 'en');
      o_ar := o_ar || public.kan981_value_label('capacity', v_c #>> '{capacity,o}', 'ar');
      n_en := n_en || public.kan981_value_label('capacity', ev.capacity::text, 'en');
      n_ar := n_ar || public.kan981_value_label('capacity', ev.capacity::text, 'ar');
    END IF;

    IF v_c ? 'join_policy' THEN
      f_en := f_en || public.kan981_value_label('field', 'join_policy', 'en');
      f_ar := f_ar || public.kan981_value_label('field', 'join_policy', 'ar');
      o_en := o_en || public.kan981_value_label('join_policy', v_c #>> '{join_policy,o}', 'en');
      o_ar := o_ar || public.kan981_value_label('join_policy', v_c #>> '{join_policy,o}', 'ar');
      n_en := n_en || public.kan981_value_label('join_policy', ev.join_policy, 'en');
      n_ar := n_ar || public.kan981_value_label('join_policy', ev.join_policy, 'ar');
    END IF;

    IF v_c ? 'joining_rule' OR v_c ? 'cost_cover' THEN
      v_o := coalesce(v_c #>> '{joining_rule,o}', ev.joining_rule);
      v_n := coalesce(v_c #>> '{cost_cover,o}', ev.cost_cover);
      f_en := f_en || public.kan981_value_label('field', 'joining_rule', 'en');
      f_ar := f_ar || public.kan981_value_label('field', 'joining_rule', 'ar');
      o_en := o_en || (public.kan981_value_label('joining_rule', v_o, 'en')
                       || CASE WHEN v_n <> v_o THEN ' (' || public.kan981_value_label('joining_rule', v_n, 'en') || ')' ELSE '' END);
      o_ar := o_ar || (public.kan981_value_label('joining_rule', v_o, 'ar')
                       || CASE WHEN v_n <> v_o THEN ' (' || public.kan981_value_label('joining_rule', v_n, 'ar') || ')' ELSE '' END);
      n_en := n_en || (public.kan981_value_label('joining_rule', ev.joining_rule, 'en')
                       || CASE WHEN ev.cost_cover <> ev.joining_rule
                               THEN ' (' || public.kan981_value_label('joining_rule', ev.cost_cover, 'en') || ')' ELSE '' END);
      n_ar := n_ar || (public.kan981_value_label('joining_rule', ev.joining_rule, 'ar')
                       || CASE WHEN ev.cost_cover <> ev.joining_rule
                               THEN ' (' || public.kan981_value_label('joining_rule', ev.cost_cover, 'ar') || ')' ELSE '' END);
    END IF;

    IF v_c ? 'min_skill' OR v_c ? 'max_skill' THEN
      v_o := CASE WHEN coalesce(v_c #>> '{min_skill,o}', ev.min_skill::text) IS NULL
                   AND coalesce(v_c #>> '{max_skill,o}', ev.max_skill::text) IS NULL THEN NULL
                  ELSE coalesce(CASE WHEN v_c ? 'min_skill' THEN v_c #>> '{min_skill,o}' ELSE ev.min_skill::text END, '1')
                       || '–' ||
                       coalesce(CASE WHEN v_c ? 'max_skill' THEN v_c #>> '{max_skill,o}' ELSE ev.max_skill::text END, '10') END;
      v_n := CASE WHEN ev.min_skill IS NULL AND ev.max_skill IS NULL THEN NULL
                  ELSE coalesce(ev.min_skill::text, '1') || '–' || coalesce(ev.max_skill::text, '10') END;
      f_en := f_en || public.kan981_value_label('field', 'skill', 'en');
      f_ar := f_ar || public.kan981_value_label('field', 'skill', 'ar');
      o_en := o_en || coalesce(v_o, 'Any');      o_ar := o_ar || coalesce(v_o, 'أي مستوى');
      n_en := n_en || coalesce(v_n, 'Any');      n_ar := n_ar || coalesce(v_n, 'أي مستوى');
    END IF;

    IF cardinality(f_en) = 0 THEN
      UPDATE public.event_changes x SET consumed_by = x.consumed_by || v_mark WHERE x.id = ANY (v_ids);
      v_silent := v_silent + 1;
      CONTINUE;
    END IF;

    v_kind := ev.event_type || CASE WHEN v_time THEN '.time_changed' WHEN v_place THEN '.venue_changed'
                                    ELSE '.details_changed' END;
    v_args := jsonb_build_object(
      'title_en', v_title_en, 'title_ar', v_title_ar,
      'field_en', array_to_string(f_en, ', '), 'field_ar', array_to_string(f_ar, '، '),
      'old_en', array_to_string(o_en, ' · '), 'old_ar', array_to_string(o_ar, ' · '),
      'new_en', array_to_string(n_en, ' · '), 'new_ar', array_to_string(n_ar, ' · '),
      'changes', (SELECT jsonb_agg(jsonb_build_object('field_en', f_en[i], 'field_ar', f_ar[i],
                                                      'old_en', o_en[i], 'old_ar', o_ar[i],
                                                      'new_en', n_en[i], 'new_ar', n_ar[i]) ORDER BY i)
                    FROM generate_subscripts(f_en, 1) AS i),
      'schedule_revision', ev.schedule_revision)
      -- KAN-1104: the raw times; the time is always the first part of old_* / new_*
      || CASE WHEN v_time THEN jsonb_build_object('old_at', o_start, 'old_end_at', o_end,
                                                  'new_at', ev.start_at, 'new_end_at', ev.end_at, 'tz', v_tz)
              ELSE '{}'::jsonb END;

    FOR u IN SELECT r FROM public.kan981_recipients(ev.id) AS r WHERE r <> ALL (v_actors) LOOP
      v_id := public.notify_v2(u, v_kind, v_args, ev.event_type, ev.id,
                               coalesce(v_actors[array_upper(v_actors, 1)], ev.creator_user_id),
                               'event_changes:' || v_ids[1] || '-' || v_max,
                               'w1_b3:change:' || ev.id || ':' || v_max, 'event:' || ev.id, NULL);
      IF v_id IS NOT NULL THEN v_sent := v_sent + 1; END IF;
    END LOOP;
    v_notices := v_notices + 1;
    UPDATE public.event_changes x SET consumed_by = x.consumed_by || v_mark WHERE x.id = ANY (v_ids);
  END LOOP;

  RETURN jsonb_build_object('notices', v_notices, 'series', v_series_n, 'silent', v_silent, 'sent', v_sent);
END
$function$;
