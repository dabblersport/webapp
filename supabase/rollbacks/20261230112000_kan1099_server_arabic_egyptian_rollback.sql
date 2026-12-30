-- Rollback of 20261230112000_kan1099_server_arabic_egyptian.sql: the function bodies as 20261230110000 (KAN-1104) left
-- them and the exact Arabic of 30 Dec 2026. Run this one before the KAN-1104 rollback.

DO $guard$
BEGIN
  IF (SELECT md5(p.prosrc) FROM pg_proc p WHERE p.oid = 'public.reminder_job_process(bigint,timestamptz)'::regprocedure)
        IS DISTINCT FROM '38b3fc35871203ae12a6eb01fdce3f0a'
     OR (SELECT md5(p.prosrc) FROM pg_proc p WHERE p.oid = 'public.class_reminder_job_process(bigint,timestamptz)'::regprocedure)
        IS DISTINCT FROM 'd8b9d53cad403529c461162860e6fe97'
     OR (SELECT md5(p.prosrc) FROM pg_proc p WHERE p.oid = 'public.kan1088_booked_args(numeric)'::regprocedure)
        IS DISTINCT FROM '488d61ccb6b5ea85ab24ecc77d669a46'
     OR (SELECT md5(p.prosrc) FROM pg_proc p WHERE p.oid = 'public.kan981_consume_event_changes(timestamptz,interval,interval)'::regprocedure)
        IS DISTINCT FROM 'd779db2581065ce7671870ab96516def'
     OR (SELECT md5(p.prosrc) FROM pg_proc p WHERE p.oid = 'public.kan981_event_title(uuid,text)'::regprocedure)
        IS DISTINCT FROM '6c781278237d6280cb9b4da4fcee7206'
     OR (SELECT md5(p.prosrc) FROM pg_proc p WHERE p.oid = 'public.kan981_fmt_span(timestamptz,timestamptz,text,text)'::regprocedure)
        IS DISTINCT FROM '2d8c0a385b32b8f53c1ad5eb8734d185'
     OR (SELECT md5(p.prosrc) FROM pg_proc p WHERE p.oid = 'public.kan981_place_name(uuid,uuid,text)'::regprocedure)
        IS DISTINCT FROM 'f79545adc1cdcd45e9cbfa406e84651a'
     OR (SELECT md5(p.prosrc) FROM pg_proc p WHERE p.oid = 'public.kan981_value_label(text,text,text)'::regprocedure)
        IS DISTINCT FROM 'ee9cfa8b49383eaf9c47bb8808547aee'
     OR (SELECT md5(p.prosrc) FROM pg_proc p WHERE p.oid = 'public.live_activity_enqueue(uuid,text,text,jsonb)'::regprocedure)
        IS DISTINCT FROM '92b99a3f8acad2cf0a365230019de62c'
     OR (SELECT md5(p.prosrc) FROM pg_proc p WHERE p.oid = 'public.notification_aggregate_actor_phrase(text,integer,text)'::regprocedure)
        IS DISTINCT FROM '681bf82948bcea2a67e6b66dcfdf58a7'
     OR (SELECT md5(p.prosrc) FROM pg_proc p WHERE p.oid = 'public.notification_aggregate_add(uuid,text,text,uuid,uuid,jsonb,text,text,text,timestamp with time zone)'::regprocedure)
        IS DISTINCT FROM '47344842339dd8e258a361fd5506f892'
     OR (SELECT md5(p.prosrc) FROM pg_proc p WHERE p.oid = 'public.notify_v2(uuid,text,jsonb,text,uuid,uuid,text,text,text,text)'::regprocedure)
        IS DISTINCT FROM '4fa86fa86b48c48ec2af0822782afd3e' THEN
    RAISE EXCEPTION 'kan1099 rollback: a live body changed, re-author from pg_get_functiondef';
  END IF;
  IF (SELECT md5(string_agg(concat_ws('|', key, title_template_en, title_template_ar, body_template_en, body_template_ar, label_ar),
                            E'\n' ORDER BY key COLLATE "C"))
        FROM public.notification_kinds) IS DISTINCT FROM '28853fcda810cfece4573f9f1fc4a9da' THEN
    RAISE EXCEPTION 'kan1099 rollback: notification_kinds changed, re-author from the live rows';
  END IF;
  IF (SELECT count(*) FROM public.notification_channels
       WHERE (key, label_ar) IN (('messages.direct', 'الدردشات المباشرة'), ('messages.threads', 'دردشات الماتشات واللقاءات'), ('social.follows', 'المتابعين الجداد'), ('social.mentions', 'المنشن'), ('social.reactions', 'اللايكات والتعليقات'))) <> 5 THEN
    RAISE EXCEPTION 'kan1099 rollback: notification_channels labels changed, re-author from the live rows';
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

CREATE OR REPLACE FUNCTION public.kan1088_booked_args(p_price numeric)
 RETURNS jsonb
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
  SELECT CASE WHEN p_price = 0
              THEN jsonb_build_object('is_free', 'true',
                                      'body_line_en', 'See the time and place.',
                                      'body_line_ar', 'شوف الميعاد والمكان.')
              ELSE jsonb_build_object('body_line_en', 'See the time and place. Payment is arranged with the partner.',
                                      'body_line_ar', 'اطّلع على الموعد والمكان. الدفع يتم مع الشريك مباشرةً.') END;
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

CREATE OR REPLACE FUNCTION public.kan981_event_title(p_event_id uuid, p_lang text)
 RETURNS text
 LANGUAGE sql
 STABLE
 SET search_path TO ''
AS $function$
  SELECT coalesce(
    nullif(btrim(e.title), ''),
    CASE WHEN e.event_type = 'game' THEN
      CASE WHEN p_lang = 'ar' THEN 'مباراة ' || coalesce(nullif(btrim(sp.name_ar), ''), sp.name_en)
           ELSE sp.name_en || ' game' END
    END,
    CASE WHEN e.event_type = 'game' THEN CASE WHEN p_lang = 'ar' THEN 'مباراتك' ELSE 'Your game' END
         ELSE CASE WHEN p_lang = 'ar' THEN 'لقاؤك' ELSE 'Your meet-up' END END)
    FROM public.events e
    LEFT JOIN public.sports sp ON sp.id = e.sport_id
   WHERE e.id = p_event_id
$function$;

CREATE OR REPLACE FUNCTION public.kan981_fmt_span(p_start timestamp with time zone, p_end timestamp with time zone, p_tz text, p_lang text)
 RETURNS text
 LANGUAGE sql
 STABLE
 SET search_path TO ''
AS $function$
  SELECT CASE WHEN p_start IS NULL THEN NULL
    WHEN p_lang = 'ar' THEN
      (ARRAY['الأحد','الاثنين','الثلاثاء','الأربعاء','الخميس','الجمعة','السبت'])[extract(dow FROM l.s)::int + 1]
      || ' ' || extract(day FROM l.s)::int || ' '
      || (ARRAY['يناير','فبراير','مارس','أبريل','مايو','يونيو','يوليو','أغسطس','سبتمبر','أكتوبر','نوفمبر','ديسمبر'])[extract(month FROM l.s)::int]
      || '، ' || to_char(l.s, 'HH24:MI') || coalesce('–' || to_char(l.e, 'HH24:MI'), '')
    ELSE
      (ARRAY['Sun','Mon','Tue','Wed','Thu','Fri','Sat'])[extract(dow FROM l.s)::int + 1]
      || ' ' || extract(day FROM l.s)::int || ' '
      || (ARRAY['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'])[extract(month FROM l.s)::int]
      || ', ' || to_char(l.s, 'HH24:MI') || coalesce('–' || to_char(l.e, 'HH24:MI'), '')
    END
    FROM (SELECT p_start AT TIME ZONE coalesce(p_tz, 'Asia/Dubai') AS s,
                 p_end   AT TIME ZONE coalesce(p_tz, 'Asia/Dubai') AS e) l
$function$;

CREATE OR REPLACE FUNCTION public.kan981_place_name(p_venue_id uuid, p_area_id uuid, p_lang text)
 RETURNS text
 LANGUAGE sql
 STABLE
 SET search_path TO ''
AS $function$
  SELECT coalesce(
    (SELECT CASE WHEN p_lang = 'ar' THEN coalesce(nullif(btrim(v.name_ar), ''), v.name_en) ELSE v.name_en END
       FROM public.venues v WHERE v.id = p_venue_id),
    (SELECT a.name FROM public.areas a WHERE a.id = p_area_id),
    CASE WHEN p_lang = 'ar' THEN 'الموقع سيُحدَّد' ELSE 'Location to be confirmed' END)
$function$;

CREATE OR REPLACE FUNCTION public.kan981_value_label(p_field text, p_value text, p_lang text)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
  SELECT CASE p_field
    WHEN 'field' THEN CASE p_value
        WHEN 'time'         THEN CASE WHEN p_lang = 'ar' THEN 'الموعد'           ELSE 'Time' END
        WHEN 'place'        THEN CASE WHEN p_lang = 'ar' THEN 'المكان'           ELSE 'Venue' END
        WHEN 'capacity'     THEN CASE WHEN p_lang = 'ar' THEN 'العدد'            ELSE 'Places' END
        WHEN 'join_policy'  THEN CASE WHEN p_lang = 'ar' THEN 'من يمكنه الانضمام' ELSE 'Who can join' END
        WHEN 'joining_rule' THEN CASE WHEN p_lang = 'ar' THEN 'شروط الانضمام'    ELSE 'Joining rule' END
        WHEN 'skill'        THEN CASE WHEN p_lang = 'ar' THEN 'مستوى المهارة'    ELSE 'Skill level' END
        ELSE p_value END
    WHEN 'capacity' THEN coalesce(p_value, CASE WHEN p_lang = 'ar' THEN 'بلا حد' ELSE 'No limit' END)
    WHEN 'join_policy' THEN CASE p_value
        WHEN 'open'    THEN CASE WHEN p_lang = 'ar' THEN 'مفتوح للجميع'     ELSE 'Open to everyone' END
        WHEN 'request' THEN CASE WHEN p_lang = 'ar' THEN 'بطلب انضمام'      ELSE 'Request to join' END
        WHEN 'invite'  THEN CASE WHEN p_lang = 'ar' THEN 'بالدعوة فقط'      ELSE 'Invite only' END
        WHEN 'link'    THEN CASE WHEN p_lang = 'ar' THEN 'لمن لديه الرابط'  ELSE 'Anyone with the link' END
        WHEN 'closed'  THEN CASE WHEN p_lang = 'ar' THEN 'مغلق'             ELSE 'Closed' END
        ELSE p_value END
    WHEN 'joining_rule' THEN CASE p_value
        WHEN 'free'         THEN CASE WHEN p_lang = 'ar' THEN 'مجاني'        ELSE 'Free' END
        WHEN 'members_only' THEN CASE WHEN p_lang = 'ar' THEN 'للأعضاء فقط'  ELSE 'Members only' END
        WHEN 'paid'         THEN CASE WHEN p_lang = 'ar' THEN 'مدفوع'        ELSE 'Paid' END
        ELSE p_value END
    ELSE p_value END
$function$;

CREATE OR REPLACE FUNCTION public.live_activity_enqueue(p_session_id uuid, p_la_event text, p_state text, p_content jsonb)
 RETURNS bigint
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE s public.live_activity_sessions%ROWTYPE; v_ver int; v_payload jsonb; v_id bigint; v_c jsonb; v_mode text;
        v_status text; v_aps jsonb; v_ar boolean; v_title text; v_body text;
BEGIN
  SELECT * INTO s FROM public.live_activity_sessions WHERE id = p_session_id FOR UPDATE;
  v_ver := s.last_state_version + 1;
  v_c := jsonb_strip_nulls(p_content || jsonb_build_object('state_version', v_ver, 'lang', public.live_activity_lang(s.user_id, s.installation_id)));
  v_mode := s.start_mode;
  IF p_la_event = 'start' THEN
    v_mode := CASE WHEN s.platform = 'android' THEN 'android'
                   WHEN EXISTS (SELECT 1 FROM public.live_activity_push_to_start t
                                 WHERE t.user_id = s.user_id AND t.installation_id = s.installation_id) THEN 'push_to_start'
                   ELSE 'local' END;
  END IF;
  UPDATE public.live_activity_sessions SET last_state_version = v_ver, last_state = p_state, last_content = v_c,
         last_updated_at = now(), start_mode = v_mode,
         status = CASE WHEN status = 'planned' THEN 'active' ELSE status END
   WHERE id = s.id;
  IF p_la_event = 'start' AND v_mode = 'local' THEN RETURN NULL; END IF;

  IF s.platform = 'iOS' THEN
    v_aps := jsonb_build_object('timestamp', floor(extract(epoch FROM now()))::bigint, 'event', p_la_event,
                                'content-state', v_c);
    IF p_la_event = 'start' THEN
      v_ar := coalesce((SELECT f.locale FROM public.fcm_tokens f WHERE f.user_id = s.user_id
                          AND f.installation_id = s.installation_id LIMIT 1),
                       (SELECT p.language FROM public.profiles p WHERE p.user_id = s.user_id
                         ORDER BY p.is_original DESC NULLS LAST, p.created_at LIMIT 1), 'en') ILIKE 'ar%';
      v_title := coalesce(v_c->>'title', CASE WHEN v_c->>'event_type' = 'meetup'
                   THEN CASE WHEN v_ar THEN 'لقاء' ELSE 'Meetup' END
                   ELSE CASE WHEN v_ar THEN 'مباراة' ELSE 'Game' END END);
      v_body := CASE p_state
        WHEN 'checkin_open' THEN CASE WHEN v_ar THEN 'تسجيل الحضور مفتوح' ELSE 'Check-in is open' END
        WHEN 'checked_in'   THEN CASE WHEN v_ar THEN 'تم تسجيل حضورك' ELSE 'You are checked in' END
        ELSE CASE WHEN v_ar THEN 'بدأ الموعد' ELSE 'It is time' END END;
      v_aps := v_aps || jsonb_build_object(
        'attributes-type', 'DabblerActivityAttributes',
        'attributes', jsonb_strip_nulls(jsonb_build_object('event_id', v_c->>'event_id', 'event_type', v_c->>'event_type',
                                                           'title', v_c->>'title', 'lang', v_c->>'lang')),
        'alert', jsonb_build_object('title', v_title, 'body', v_body),
        'input-push-token', 1);
    ELSIF p_la_event = 'end' THEN
      v_aps := v_aps || jsonb_build_object('dismissal-date', floor(extract(epoch FROM now() + interval '1 hour'))::bigint);
    END IF;
    v_payload := jsonb_build_object('apns', jsonb_build_object(
        'headers', jsonb_build_object('apns-push-type', 'liveactivity', 'apns-priority', '10', 'apns-topic', 'app.dabbler.pro.push-type.liveactivity'),
        'payload', jsonb_build_object('aps', v_aps)));
    v_status := CASE WHEN s.status = 'stale' THEN 'unsent: stale'
                     WHEN p_la_event <> 'start' AND s.push_token IS NULL THEN 'unsent: no token'
                     ELSE 'queued' END;
  ELSE
    v_payload := jsonb_build_object('android', jsonb_build_object('priority', 'high', 'ttl', '3600s', 'collapse_key', 'la:' || s.id::text),
        'data', jsonb_build_object('type', 'live_activity', 'la_event', p_la_event, 'session_id', s.id::text,
          'state_version', v_ver::text, 'lang', v_c->>'lang', 'content', v_c::text));
    v_status := CASE WHEN s.status = 'stale' THEN 'unsent: stale' ELSE 'queued' END;
  END IF;
  INSERT INTO public.live_activity_sends (session_id, state_version, la_event, state, payload, status)
  VALUES (s.id, v_ver, p_la_event, p_state, v_payload, v_status)
  RETURNING id INTO v_id;
  IF v_status = 'queued' THEN PERFORM public.live_activity_send(v_id); END IF;
  RETURN v_id;
END;
$function$;

CREATE OR REPLACE FUNCTION public.notification_aggregate_actor_phrase(p_lead text, p_others integer, p_lang text)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
  -- "{actor}" for a group: the newest actor's name plus how many others (EN and AR).
  SELECT CASE
    WHEN COALESCE(p_others, 0) <= 0 THEN p_lead
    WHEN p_lang = 'ar' THEN CASE
      WHEN p_others = 1 THEN p_lead || ' وشخص آخر'
      WHEN p_others = 2 THEN p_lead || ' وشخصان آخران'
      ELSE p_lead || ' و' || p_others || ' آخرين' END
    ELSE CASE
      WHEN p_others = 1 THEN p_lead || ' and 1 other'
      ELSE p_lead || ' and ' || p_others || ' others' END
  END;
$function$;

CREATE OR REPLACE FUNCTION public.notification_aggregate_add(p_to_user_id uuid, p_kind_key text, p_entity_type text, p_entity_id uuid, p_actor_user_id uuid, p_args jsonb, p_lang text, p_action_route text, p_source_event_id text, p_now timestamp with time zone DEFAULT now())
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_rule   public.notification_aggregation_rules%ROWTYPE;
  v_kind   public.notification_kinds%ROWTYPE;
  v_agg    public.notification_aggregates%ROWTYPE;
  v_lang   text := CASE WHEN p_lang = 'ar' THEN 'ar' ELSE 'en' END;
  v_family text;
  v_group  text;
  v_new    boolean := false;
  v_rowkind text;
  v_push   boolean;
  v_lead   text;
  v_args   jsonb;
  v_title  text;
  v_body   text;
  v_route  text;
  v_ctx    jsonb;
  v_id     uuid;
BEGIN
  IF p_to_user_id IS NULL OR p_actor_user_id IS NULL THEN
    RAISE EXCEPTION USING errcode = '22004', message = 'notification_aggregate_add: recipient and actor are required';
  END IF;
  SELECT * INTO v_rule FROM public.notification_aggregation_rules WHERE kind_key = p_kind_key AND enabled;
  IF NOT FOUND THEN
    RAISE EXCEPTION USING errcode = '22023', message = format('notification_aggregate_add: no enabled rule for %s', p_kind_key);
  END IF;

  v_family := COALESCE(v_rule.group_family, p_kind_key);
  v_group  := v_family || ':' || COALESCE(p_entity_type, '-') || ':' || COALESCE(p_entity_id::text, '-');
  -- one writer per (recipient, group) at a time
  PERFORM pg_advisory_xact_lock(hashtextextended(p_to_user_id::text || '|' || v_group, 980));

  SELECT a.* INTO v_agg
    FROM public.notification_aggregates a
    JOIN public.notifications n ON n.id = a.notification_id
   WHERE a.to_user_id = p_to_user_id AND a.group_key = v_group
     AND a.window_expires_at > p_now
   ORDER BY a.window_started_at DESC
   LIMIT 1
   FOR UPDATE OF a;

  IF FOUND THEN
    IF p_actor_user_id = ANY (v_agg.actors) THEN
      RETURN v_agg.notification_id;          -- the same person counts once (a like and a reaction too)
    END IF;
    v_agg.actors := p_actor_user_id || v_agg.actors;     -- newest first
    IF NOT (p_kind_key = ANY (v_agg.kinds)) THEN
      v_agg.kinds := v_agg.kinds || p_kind_key;
    END IF;
    UPDATE public.notification_aggregates
       SET actors = v_agg.actors, kinds = v_agg.kinds, total_count = cardinality(v_agg.actors),
           updated_at = p_now, push_pending = push_enabled, is_flushed = false
     WHERE id = v_agg.id
    RETURNING * INTO v_agg;
  ELSE
    v_new := true;
    SELECT * INTO v_kind FROM public.notification_kinds WHERE key = p_kind_key;
    v_push := v_rule.push_enabled AND 'push' = ANY (v_kind.default_channels::text[]);
    INSERT INTO public.notification_aggregates (
      to_user_id, kind_key, entity_type, entity_id, actors, total_count, window_started_at, window_expires_at,
      is_flushed, created_at, updated_at, group_key, kinds, args, lang, push_enabled, push_pending,
      push_cap_seconds, last_push_at, push_count)
    VALUES (
      p_to_user_id, p_kind_key, COALESCE(p_entity_type, '-'), COALESCE(p_entity_id, p_to_user_id),
      ARRAY[p_actor_user_id], 1, p_now, p_now + make_interval(secs => v_rule.aggregation_window_seconds),
      false, p_now, p_now, v_group, ARRAY[p_kind_key], COALESCE(p_args, '{}'::jsonb), v_lang, v_push, false,
      v_rule.push_cap_seconds,
      CASE WHEN v_push THEN p_now END,      -- the insert push (trg_push_on_notification_insert) is the t0 push
      CASE WHEN v_push THEN 1 ELSE 0 END)
    RETURNING * INTO v_agg;
  END IF;

  -- render the row from the kind templates, in the recipient's language
  v_rowkind := CASE WHEN cardinality(v_agg.kinds) > 1 THEN COALESCE(v_rule.mixed_kind_key, v_agg.kinds[1])
                    ELSE v_agg.kinds[1] END;
  SELECT * INTO v_kind FROM public.notification_kinds WHERE key = v_rowkind;
  SELECT p.display_name INTO v_lead FROM public.profiles p
   WHERE p.user_id = v_agg.actors[1] AND p.is_active = true
   ORDER BY p.updated_at DESC NULLS LAST LIMIT 1;
  v_lead := COALESCE(v_lead, CASE WHEN v_agg.lang = 'ar' THEN 'شخص ما' ELSE 'Someone' END);
  v_args := v_agg.args || jsonb_build_object(
              'actor', public.notification_aggregate_actor_phrase(v_lead, v_agg.total_count - 1, v_agg.lang),
              'actor_count', v_agg.total_count, 'others_count', v_agg.total_count - 1,
              'actor_user_ids', to_jsonb(v_agg.actors));
  v_title := COALESCE(public.notify_v2_render(
               CASE WHEN v_agg.lang = 'ar' THEN v_kind.title_template_ar ELSE v_kind.title_template_en END,
               v_args, v_agg.lang),
             CASE WHEN v_agg.lang = 'ar' THEN v_kind.label_ar ELSE v_kind.label_en END);
  v_body  := public.notify_v2_render(
               CASE WHEN v_agg.lang = 'ar' THEN v_kind.body_template_ar ELSE v_kind.body_template_en END,
               v_args, v_agg.lang);
  v_route := COALESCE(p_action_route, CASE
               WHEN v_family = 'post'    THEN '/social-post-detail/' || v_agg.entity_id::text
               WHEN v_family IN ('follow', 'circle') THEN '/user-profile/' || v_agg.actors[1]::text
               WHEN v_agg.entity_type = 'meetup' THEN '/meetups/' || v_agg.entity_id::text || '/manage'
               ELSE NULL END);
  v_ctx := jsonb_build_object(
             'entity_type', v_agg.entity_type, 'entity_id', v_agg.entity_id,
             'actor_user_id', v_agg.actors[1], 'actor_display_name', v_lead,
             'actor_user_ids', to_jsonb(v_agg.actors), 'total_count', v_agg.total_count,
             'aggregated', true, 'group_key', v_group, 'kinds', to_jsonb(v_agg.kinds))
           || CASE WHEN v_family = 'post' THEN jsonb_build_object('post_id', v_agg.entity_id) ELSE '{}'::jsonb END
           || CASE WHEN v_family = 'follow' THEN jsonb_build_object('follower_user_ids', to_jsonb(v_agg.actors))
                   ELSE '{}'::jsonb END;

  IF NOT v_new THEN
    -- grows in place: unread again, on top
    UPDATE public.notifications
       SET kind_key = v_rowkind, template_key = v_rowkind, title = v_title, body = v_body, action_route = v_route,
           context = v_ctx, args = v_args, is_read = false, read_at = NULL, created_at = p_now
     WHERE id = v_agg.notification_id
    RETURNING id INTO v_id;
    RETURN v_id;
  END IF;

  INSERT INTO public.notifications (
    to_user_id, kind_key, title, body, action_route, context, priority, is_read, created_at,
    template_key, args, source_event_id, dedupe_key, group_key, schema_version)
  VALUES (
    p_to_user_id, v_rowkind, v_title, v_body, v_route, v_ctx, v_kind.default_priority, false, p_now,
    v_rowkind, v_args, p_source_event_id, 'agg:' || v_agg.id::text, v_group, 2)
  RETURNING id INTO v_id;

  UPDATE public.notification_aggregates SET notification_id = v_id WHERE id = v_agg.id;
  RETURN v_id;
END;
$function$;

CREATE OR REPLACE FUNCTION public.notify_v2(p_to_user_id uuid, p_kind_key text, p_args jsonb DEFAULT '{}'::jsonb, p_entity_type text DEFAULT NULL::text, p_entity_id uuid DEFAULT NULL::uuid, p_actor_user_id uuid DEFAULT NULL::uuid, p_source_event_id text DEFAULT NULL::text, p_dedupe_key text DEFAULT NULL::text, p_group_key text DEFAULT NULL::text, p_action_route text DEFAULT NULL::text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_kind   public.notification_kinds%ROWTYPE;
  v_args   jsonb := COALESCE(p_args, '{}'::jsonb);
  v_lang   text;
  v_actor  text;
  v_title  text;
  v_body   text;
  v_route  text;
  v_id     uuid;
BEGIN
  IF p_to_user_id IS NULL THEN
    RAISE EXCEPTION USING errcode = '22004', message = 'notify_v2: recipient is required';
  END IF;
  IF p_dedupe_key IS NULL OR btrim(p_dedupe_key) = '' THEN
    RAISE EXCEPTION USING errcode = '22004', message = 'notify_v2: dedupe_key is required';
  END IF;
  IF jsonb_typeof(v_args) <> 'object' THEN
    RAISE EXCEPTION USING errcode = '22023', message = 'notify_v2: args must be a jsonb object';
  END IF;

  SELECT * INTO v_kind FROM public.notification_kinds WHERE key = p_kind_key;
  IF NOT FOUND THEN
    RAISE EXCEPTION USING errcode = '22023', message = format('notify_v2: unknown kind %s', p_kind_key);
  END IF;

  -- inactive kind: nothing is written (each producer ticket activates its own kind)
  IF NOT v_kind.is_active THEN
    RETURN NULL;
  END IF;

  -- block, either direction, between the actor and the recipient
  IF p_actor_user_id IS NOT NULL AND p_actor_user_id <> p_to_user_id AND EXISTS (
       SELECT 1 FROM public.user_blocks b
        WHERE (b.blocker_user_id = p_to_user_id AND b.blocked_user_id = p_actor_user_id)
           OR (b.blocker_user_id = p_actor_user_id AND b.blocked_user_id = p_to_user_id)) THEN
    RETURN NULL;
  END IF;

  -- KAN-974c (design PUSH-12): a muted kind still writes the inbox row; the push trigger skips its push.

  -- recipient's language: the active profile's language, then user_settings.locale, then English
  SELECT CASE WHEN lower(left(COALESCE(
                 (SELECT p.language FROM public.profiles p
                   WHERE p.user_id = p_to_user_id AND p.language IS NOT NULL
                   ORDER BY p.is_active DESC NULLS LAST, p.updated_at DESC NULLS LAST LIMIT 1),
                 (SELECT us.locale FROM public.user_settings us WHERE us.user_id = p_to_user_id),
                 'en'), 2)) = 'ar' THEN 'ar' ELSE 'en' END
    INTO v_lang;

  -- actor display name, unless the producer passed one
  IF p_actor_user_id IS NOT NULL THEN
    SELECT p.display_name INTO v_actor FROM public.profiles p
     WHERE p.user_id = p_actor_user_id AND p.is_active = true
     ORDER BY p.updated_at DESC NULLS LAST LIMIT 1;
  END IF;
  IF NOT (v_args ? 'actor') THEN
    v_args := v_args || jsonb_build_object('actor',
                COALESCE(v_actor, CASE WHEN v_lang = 'ar' THEN 'شخص ما' ELSE 'Someone' END));
  END IF;

  v_title := public.notify_v2_render(
               CASE WHEN v_lang = 'ar' THEN v_kind.title_template_ar ELSE v_kind.title_template_en END, v_args, v_lang);
  v_body  := public.notify_v2_render(
               CASE WHEN v_lang = 'ar' THEN v_kind.body_template_ar ELSE v_kind.body_template_en END, v_args, v_lang);
  v_title := COALESCE(v_title, CASE WHEN v_lang = 'ar' THEN v_kind.label_ar ELSE v_kind.label_en END);

  -- same deep links as process_notification_event when the producer passes none
  v_route := COALESCE(p_action_route, CASE
    WHEN p_entity_type = 'game' AND p_entity_id IS NOT NULL THEN
      '/sports/games/' || p_entity_id::text || CASE WHEN p_kind_key = 'game.join_request' THEN '?focus=requests' ELSE '' END
    WHEN p_entity_type = 'meetup' AND p_entity_id IS NOT NULL THEN
      '/meetups/' || p_entity_id::text ||
      CASE WHEN p_kind_key IN ('meetup.request_received', 'meetup.rsvp_received') THEN '/manage' ELSE '' END
    ELSE NULL END);

  -- KAN-980: a kind with an enabled rule grows one row per group for the rule's window (1 hour).
  IF EXISTS (SELECT 1 FROM public.notification_aggregation_rules r
              WHERE r.kind_key = p_kind_key AND r.enabled = true) THEN
    RETURN public.notification_aggregate_add(p_to_user_id, p_kind_key, p_entity_type, p_entity_id,
                                             p_actor_user_id, p_args, v_lang, p_action_route, p_source_event_id);
  END IF;

  INSERT INTO public.notifications (
    to_user_id, kind_key, title, body, action_route, context, priority, is_read, created_at,
    template_key, args, source_event_id, dedupe_key, group_key, schema_version)
  VALUES (
    p_to_user_id, p_kind_key, v_title, v_body, v_route,
    jsonb_build_object('entity_type', p_entity_type, 'entity_id', p_entity_id,
                       'actor_user_id', p_actor_user_id,
                       'actor_display_name', COALESCE(v_actor, CASE WHEN v_lang = 'ar' THEN 'شخص ما' ELSE 'Someone' END)),
    v_kind.default_priority, false, now(),
    v_kind.key, v_args, p_source_event_id, p_dedupe_key, p_group_key, 2)
  ON CONFLICT (to_user_id, dedupe_key) WHERE dedupe_key IS NOT NULL DO NOTHING
  RETURNING id INTO v_id;

  IF v_id IS NULL THEN
    SELECT n.id INTO v_id FROM public.notifications n
     WHERE n.to_user_id = p_to_user_id AND n.dedupe_key = p_dedupe_key;
  END IF;

  RETURN v_id;
END;
$function$;

UPDATE public.notification_kinds k SET title_template_ar = v.t, body_template_ar = v.b, label_ar = v.l
  FROM (VALUES
  ('activity.attendance_corrected',
   'تم تعديل حضورك في {title}', 'غيّره {organiser} إلى {status}.',
   'تم تعديل الحضور'),
  ('activity.auto_closed',
   'تم إغلاق {title}', 'انتهى الوقت المحدد.',
   'أُغلق تلقائيًا'),
  ('activity.checked_in',
   'سجّلت حضورك في {title}', 'نتمنى لك وقتًا ممتعًا.',
   'تم تسجيل الحضور'),
  ('activity.checkin_closing',
   'تسجيل الحضور لـ {title} يُغلق قريبًا', 'سجّل حضورك الآن ليتم احتسابك.',
   'تسجيل الحضور يُغلق قريبًا'),
  ('activity.confirm_end',
   'هل انتهى {title}؟', 'أكّد الانتهاء ليتمكن اللاعبون من إدخال النتيجة.',
   'أكّد الانتهاء'),
  ('activity.confirm_end_reminder',
   'تذكير: أكّد انتهاء {title}', 'وإلا سيُغلق على أنه «انتهى الوقت المحدد».',
   'تذكير بتأكيد الانتهاء'),
  ('activity.ended',
   'انتهى {title}', 'شكرًا لمشاركتك.',
   'انتهى النشاط'),
  ('activity.no_show_confirmed',
   'تم تأكيد غيابك في {title}', 'يُحتسب الآن في نسبة حضورك.',
   'تم تأكيد الغياب'),
  ('activity.no_show_pending',
   'تم تسجيلك كغائب في {title}', 'يتم التأكيد خلال 48 ساعة ما لم تطلب مراجعة.',
   'تم تسجيلك كغائب'),
  ('activity.post_activity',
   'كيف كان {title}؟', 'أدخل النتيجة وقيّم اللاعبين. يُغلق خلال 48 ساعة.',
   'أدخل النتيجة وقيّم'),
  ('activity.rating_reminder',
   'قيّم {title} قبل الإغلاق', 'تقييماتك تساعد الجميع. تُغلق الفترة قريبًا.',
   'تذكير بالتقييم'),
  ('activity.result_closed',
   'أُغلق {title} بدون نتيجة', 'لم يتم إدخال نتيجة نهائية في الوقت المحدد.',
   'أُغلق بدون نتيجة'),
  ('activity.result_confirmed',
   'النتيجة النهائية لـ {title}: {score}', 'اضغط لعرض النتيجة.',
   'تم تأكيد النتيجة'),
  ('activity.result_corrected',
   'حدّد المنظّم النتيجة النهائية لـ {title}: {score}', 'اضغط لعرض النتيجة.',
   'حدّد المنظّم النتيجة'),
  ('activity.result_enter_final',
   'أدخل النتيجة النهائية لـ {title}', 'لم يتفق اللاعبون على نتيجة. لديك 24 ساعة.',
   'أدخل النتيجة النهائية'),
  ('activity.review_accepted',
   'تم تصحيح حضورك في {title}', 'قبل المنظّم طلب المراجعة.',
   'تم تصحيح الحضور بعد المراجعة'),
  ('activity.review_kept',
   'تم تثبيت غيابك في {title}', 'أبقى المنظّم على القرار الأصلي.',
   'تم تثبيت الغياب بعد المراجعة'),
  ('activity.review_requested',
   '{actor} طلب مراجعة حضوره في {title}', 'اقبل التصحيح أو أبقِ على قرارك.',
   'طلب مراجعة الحضور'),
  ('activity.showup_rate_updated',
   'نسبة حضورك الآن {rate}%', 'بناءً على {count} من المباريات واللقاءات المؤكدة.',
   'تم تحديث نسبة الحضور'),
  ('activity.summary',
   'ملخصك لـ {title} جاهز', 'اطّلع على نتيجتك وتقييماتك.',
   'ملخص النشاط'),
  ('arena.payment_required',
   'مطلوب الدفع لحجزك', 'أكمل الدفع للاحتفاظ بحجزك.',
   'الدفع مطلوب'),
  ('auth.welcome',
   'أهلًا بك في دابلر', 'أكمل ملفك الشخصي لتجد مباريات بالقرب منك.',
   'أهلًا بك'),
  ('booking.cancelled',
   'أُلغي حجزك في {venue}', 'يظهر أي استرداد بشكل منفصل.',
   'أُلغي الحجز'),
  ('booking.changed',
   'تغيّر حجزك في {venue}', 'كان {old}، والآن {new}.',
   'تغيّر الحجز'),
  ('booking.confirmed',
   'أكّد {venue} حجزك', 'اطّلع على حجزك لموعد {slot}.',
   'تم تأكيد الحجز'),
  ('booking.hold_expiring',
   'ينتهي حجزك المؤقت في {venue} {when}', 'أكمل الحجز للاحتفاظ بالموعد.',
   'الحجز المؤقت على وشك الانتهاء'),
  ('booking.pending',
   'تم إرسال طلب الحجز إلى {venue}', 'سنخبرك عندما يتم التأكيد.',
   'تم إرسال طلب الحجز'),
  ('booking.rejected',
   'تعذّر على {venue} قبول حجزك', 'ابحث عن موعد آخر.',
   'لم يتم قبول الحجز'),
  ('class.booked',
   'تم حجزك في {title}', '{body_line}',
   'تم حجز الحصة'),
  ('class.cancelled',
   'تم إلغاء {title}', 'ألغى الشريك هذه الحصة. {reason_line}',
   'تم إلغاء الحصة'),
  ('class.course_cancelled',
   'تم إلغاء {title}', 'ألغى الشريك هذه الدورة وكل حصصها. {reason_line}',
   'تم إلغاء الدورة'),
  ('class.full',
   'اكتمل العدد في {title}', 'في قائمة الانتظار: {n}',
   'اكتمل العدد في حصتك'),
  ('class.joined',
   'حجز {actor} في {title}', 'المحجوز {booked}/{capacity}.',
   'حجز أحدهم في حصتك'),
  ('class.left',
   'انسحب {actor} من {title}', 'أصبح هناك مكان شاغر في حصتك.',
   'انسحب أحدهم من حصتك'),
  ('class.partner_waitlist_moved',
   '{title}: انسحب {actor}', 'انتقل {moved} من قائمة الانتظار.',
   'تقدّم من قائمة الانتظار'),
  ('class.payments_pending',
   '{title}', 'انتهت الحصة · لم يُسجَّل دفع {n} من اللاعبين',
   'مدفوعات لم تُسجَّل'),
  ('class.reminder',
   'تبدأ {title} {when}', 'استعد وتحقق من الوقت والمكان.',
   'تذكير بالحصة'),
  ('class.waitlist_promoted',
   'حصلت على مكان في {title}', 'توفّر مكان وأصبح لك. لا تستطيع الحضور؟ يمكنك الانسحاب حتى 12 ساعة قبل البدء.',
   'مكان من قائمة الانتظار'),
  ('friend.accepted',
   '{actor} تابعك أيضًا', 'اضغط لعرض ملفه الشخصي.',
   'تمت المزامنة'),
  ('friend.requested',
   '{actor} يريد التواصل معك', 'اضغط لعرض ملفه الشخصي.',
   'طلب صداقة'),
  ('game.cancelled',
   'تم إلغاء {title}', 'ألغى المنظّم هذه المباراة.',
   'تم إلغاء المباراة'),
  ('game.details_changed',
   'تم تحديث {title}', 'تغيّر {field} من {old} إلى {new}.',
   'تغيّرت تفاصيل المباراة'),
  ('game.full',
   'اكتمل العدد في {title}', 'تم شغل جميع الأماكن في مباراتك.',
   'اكتمل عدد المباراة'),
  ('game.invite_accepted',
   '{actor} قبل دعوتك إلى {title}', 'اطّلع على قائمة اللاعبين.',
   'تم قبول الدعوة'),
  ('game.invite_declined',
   '{actor} رفض دعوتك إلى {title}', 'يمكنك دعوة شخص آخر.',
   'تم رفض الدعوة'),
  ('game.invite_expired',
   'انتهت صلاحية دعوتك إلى {title}', 'لم تعد الدعوة صالحة.',
   'انتهت صلاحية الدعوة'),
  ('game.invite_withdrawn',
   'تم سحب دعوتك إلى {title}', 'سحب المنظّم الدعوة.',
   'تم سحب الدعوة'),
  ('game.invited',
   '{actor} دعاك إلى {title}', 'اضغط لعرض المباراة والرد.',
   'دعوة مباراة'),
  ('game.join_accepted',
   'تم قبول طلب انضمامك إلى {title}', 'أنت مشارك الآن. اطّلع على تفاصيل المباراة.',
   'تم قبول طلب الانضمام'),
  ('game.join_declined',
   'تم رفض طلب انضمامك إلى {title}', 'ابحث عن مباراة أخرى بالقرب منك.',
   'تم رفض طلب الانضمام'),
  ('game.join_request',
   '{actor} يريد الانضمام إلى مباراتك', 'راجع الطلب.',
   'طلب انضمام للعبة'),
  ('game.occurrence_cancelled',
   'تم إلغاء {title} يوم {when}', 'أُلغي هذا الموعد فقط، وتستمر السلسلة.',
   'تم إلغاء موعد المباراة'),
  ('game.player_joined',
   '{actor} انضم إلى {title}', 'اطّلع على قائمة اللاعبين.',
   'انضم لاعب إلى مباراتك'),
  ('game.player_left',
   '{actor} غادر {title}', 'أصبح هناك مكان شاغر في مباراتك.',
   'غادر لاعب مباراتك'),
  ('game.reminder',
   'تبدأ {title} {when}', 'استعد وتحقق من الوقت والمكان.',
   'المباراة تبدأ قريبًا'),
  ('game.removed',
   'تمت إزالتك من {title}', 'أزالك {organiser}{reason_line}',
   'تمت إزالتك من المباراة'),
  ('game.series_cancelled',
   'أُلغيت جميع مباريات {title} القادمة', 'ألغى المنظّم السلسلة بالكامل.',
   'أُلغيت السلسلة'),
  ('game.series_changed',
   'تم تحديث سلسلة {title}', 'اضغط لمعرفة ما تغيّر في المواعيد القادمة.',
   'تغيّرت سلسلة المباريات'),
  ('game.time_changed',
   'تغيّر موعد {title}', 'كان {old}، والآن {new}.',
   'تغيّر موعد المباراة'),
  ('game.updated',
   'تم تحديث مباراة انضممت إليها', 'اضغط لمعرفة ما تغيّر.',
   'تم تحديث المباراة'),
  ('game.venue_changed',
   'تغيّر مكان {title}', 'كان {old}، والآن {new}.',
   'تغيّر مكان المباراة'),
  ('game.waitlist_joined',
   'أنت في قائمة الانتظار لـ {title}', 'سنخبرك إذا توفر مكان.',
   'انضممت إلى قائمة الانتظار'),
  ('game.waitlist_position_changed',
   'تقدّمت في قائمة الانتظار لـ {title}', 'ترتيبك الآن {position}.',
   'تغيّر ترتيبك في قائمة الانتظار'),
  ('game.waitlist_promoted',
   'حصلت على مكان في {title}', 'توفّر مكان وأصبح لك. لا تستطيع الحضور؟ ألغِ دون أي عقوبة.',
   'تمت ترقيتك من قائمة الانتظار'),
  ('meetup.cancelled',
   'تم إلغاء لقاء سجّلت فيه', 'اضغط لعرض التفاصيل.',
   'تم إلغاء لقاء كنت قد سجّلت فيه'),
  ('meetup.confirm_attendance',
   '{title} اليوم الساعة {time}', 'هل ستحضر؟',
   'أكّد حضورك'),
  ('meetup.details_changed',
   'تم تحديث {title}', 'تغيّر {field} من {old} إلى {new}.',
   'تغيّرت تفاصيل اللقاء'),
  ('meetup.invite_accepted',
   '{actor} قبل دعوتك إلى {title}', 'اطّلع على قائمة الحضور.',
   'تم قبول الدعوة'),
  ('meetup.invite_declined',
   '{actor} رفض دعوتك إلى {title}', 'يمكنك دعوة شخص آخر.',
   'تم رفض الدعوة'),
  ('meetup.invite_withdrawn',
   'تم سحب دعوتك إلى {title}', 'قام المنظم بسحب الدعوة.',
   'تم سحب الدعوة'),
  ('meetup.invited',
   '{actor} دعاك إلى لقاء', 'اضغط لعرض اللقاء والرد.',
   'دعوة لقاء'),
  ('meetup.occurrence_cancelled',
   'تم إلغاء {title} يوم {when}', 'أُلغي هذا الموعد فقط، وتستمر السلسلة.',
   'تم إلغاء موعد اللقاء'),
  ('meetup.player_joined',
   '{actor} انضم إلى لقائك', 'اطّلع على قائمة الحضور.',
   'انضم شخص إلى لقائك'),
  ('meetup.player_left',
   '{actor} غادر {title}', 'أصبح هناك مكان شاغر في لقائك.',
   'غادر شخص لقاءك'),
  ('meetup.reminder',
   '{title} يبدأ {when}', 'اضغط لعرض التفاصيل والاستعداد.',
   'اللقاء يبدأ قريبًا'),
  ('meetup.removed',
   'تمت إزالتك من {title}', 'أزالك {organiser}{reason_line}',
   'تمت إزالتك من اللقاء'),
  ('meetup.request_approved',
   'تمت الموافقة على طلب انضمامك إلى اللقاء', 'أنت مشارك الآن. اطّلع على تفاصيل اللقاء.',
   'تمت الموافقة على طلب انضمامك إلى اللقاء'),
  ('meetup.request_declined',
   'تم رفض طلب انضمامك إلى اللقاء', 'ابحث عن لقاء آخر بالقرب منك.',
   'تم رفض طلب انضمامك إلى اللقاء'),
  ('meetup.request_received',
   '{actor} طلب الانضمام إلى لقائك', 'راجع الطلب.',
   'شخص طلب الانضمام إلى لقائك'),
  ('meetup.rsvp_interested',
   'اهتمام بـ {title} من {actor}', 'اطّلع على المهتمين.',
   'شخص مهتم بلقائك'),
  ('meetup.rsvp_received',
   '{actor} سيحضر لقاءك', 'اطّلع على قائمة الحضور.',
   'شخص سيحضر لقاءك'),
  ('meetup.series_changed',
   'تم تحديث سلسلة {title}', 'اضغط لمعرفة ما تغيّر في المواعيد القادمة.',
   'تغيّرت سلسلة اللقاءات'),
  ('meetup.time_changed',
   'تغيّر موعد {title}', 'كان {old}، والآن {new}.',
   'تغيّر موعد اللقاء'),
  ('meetup.venue_changed',
   'تغيّر مكان {title}', 'كان {old}، والآن {new}.',
   'تغيّر مكان اللقاء'),
  ('meetup.wants_to_join_full',
   'طلب حضور {title} من {actor}، لكنه مكتمل', 'سيحصل على مكان إذا توفّر.',
   'شخص يريد حضور لقائك المكتمل'),
  ('message.received',
   '{actor}{in_group}', 'افتح المحادثة لقراءتها.',
   'رسالة جديدة'),
  ('moderation.user_blocked',
   'تم تسجيل حظر مستخدم', 'قام مستخدم بحظر مستخدم آخر.',
   'تم تسجيل حظر مستخدم'),
  ('payment.failed',
   'لم تتم عملية الدفع · {amount}', 'حاول مرة أخرى أو اطلب المساعدة.',
   'فشلت عملية الدفع'),
  ('payment.pending',
   'مطلوب الدفع لحجزك · {amount}', 'أكمل الدفع للاحتفاظ بحجزك.',
   'الدفع مطلوب'),
  ('payment.succeeded',
   'تم استلام الدفعة · {amount}', 'تم دفع حجزك.',
   'تم استلام الدفعة'),
  ('refund.completed',
   'اكتمل الاسترداد · {amount}', 'أُعيد المبلغ إلى وسيلة الدفع.',
   'اكتمل الاسترداد'),
  ('refund.failed',
   'تعذّر استرداد {amount}', 'تواصل مع الدعم لحل المشكلة.',
   'تعذّر الاسترداد'),
  ('refund.processing',
   'الاسترداد في الطريق · {amount}', 'قد يستغرق البنك بضعة أيام.',
   'الاسترداد قيد المعالجة'),
  ('reward.badge_awarded',
   'حصلت على شارة جديدة!', 'شاهدها في صفحة المكافآت.',
   'شارة جديدة'),
  ('security.email_changed',
   'تم تغيير بريدك الإلكتروني', 'لم تكن أنت؟ أمّن حسابك الآن.',
   'تم تغيير البريد الإلكتروني'),
  ('security.new_signin',
   'تسجيل دخول جديد إلى حسابك في دابلر', 'هل كان هذا أنت؟ اضغط للمراجعة.',
   'تسجيل دخول جديد'),
  ('security.password_changed',
   'تم تغيير كلمة المرور', 'لم تكن أنت؟ أمّن حسابك الآن.',
   'تم تغيير كلمة المرور'),
  ('social.circle_joined',
   'انضمام إلى دائرتك من {actor}', 'قل مرحبًا.',
   'انضم إلى دائرتك'),
  ('social.comment_liked',
   'إعجاب بتعليقك من {actor}', 'اضغط لعرض التعليق.',
   'إعجاب بالتعليق'),
  ('social.comment_replied',
   '{actor} ردّ على تعليقك', 'اضغط لقراءة الرد.',
   'رد على تعليقك'),
  ('social.followed',
   'متابعة جديدة من {actor}', 'اضغط لعرض ملفه الشخصي.',
   'متابع جديد'),
  ('social.friend_accepted',
   '{actor} تابعك أيضًا', 'اضغط لعرض ملفه الشخصي.',
   'تم قبول طلب الصداقة'),
  ('social.friend_request',
   '{actor} يريد التواصل معك', 'اضغط لعرض ملفه الشخصي.',
   'طلب صداقة'),
  ('social.mentioned_in_comment',
   '{actor} أشار إليك في تعليق', 'اضغط لعرض التعليق.',
   'تم ذكرك في تعليق'),
  ('social.mentioned_in_post',
   '{actor} أشار إليك في منشور', 'اضغط لعرض المنشور.',
   'تم ذكرك في منشور'),
  ('social.post_commented',
   '{actor} علّق على منشورك', 'اضغط لقراءة التعليق.',
   'تعليق جديد'),
  ('social.post_liked',
   'إعجاب بمنشورك من {actor}', 'اضغط لعرض المنشور.',
   'إعجاب بالمنشور'),
  ('social.post_reacted',
   'تفاعل مع منشورك من {actor}', 'اضغط لعرض المنشور.',
   'تفاعل على المنشور'),
  ('social.post_reposted',
   '{actor} أعاد نشر منشورك', 'اضغط لعرض المنشور.',
   'إعادة نشر منشورك'),
  ('squad.invited',
   '{actor} دعاك إلى فريق', 'اضغط لعرض الفريق والرد.',
   'دعوة فريق'),
  ('system.announcement',
   'إعلان من دابلر', 'اضغط لقراءته.',
   'إعلان'),
  ('venue.feedback_request',
   'كيف كانت تجربتك في {venue}؟', 'قيّم زيارتك.',
   'قيّم زيارتك')
  ) AS v(key, t, b, l)
 WHERE k.key = v.key;

UPDATE public.notification_channels c SET label_ar = v.l
  FROM (VALUES
  ('messages.direct', 'المحادثات المباشرة'),
  ('messages.threads', 'محادثات المباريات واللقاءات'),
  ('social.follows', 'المتابعون الجدد'),
  ('social.mentions', 'الإشارات'),
  ('social.reactions', 'الإعجابات والتعليقات')
  ) AS v(key, l)
 WHERE c.key = v.key;
