-- KAN-1081b: make the 7 phase-1 sports visible to UAE users and challenge-eligible.
-- Does NOT touch is_active (kept false until the app ships) or gym-training.
-- Prior values (2026-12-21): none of the 7 had 'AE'; basketball, volleyball is_challenge_sport=false.

update public.sports
   set popularity_countries = array_append(popularity_countries, 'AE')
 where slug in ('badminton','basketball','road-cycling','running','swimming','tennis','volleyball')
   and not ('AE' = any(popularity_countries));

-- Mirror table (no app/DB consumer today; kept in sync: AE appended at the end).
insert into public.sport_popularity_countries (sport_id, country_code, sort_order)
select s.id, 'AE', coalesce((select max(p.sort_order) from public.sport_popularity_countries p where p.sport_id = s.id), 0) + 1
  from public.sports s
 where s.slug in ('badminton','basketball','road-cycling','running','swimming','tennis','volleyball')
on conflict (sport_id, country_code) do nothing;

update public.sports
   set is_challenge_sport = true
 where slug in ('basketball','volleyball');
