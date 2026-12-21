-- Rollback KAN-1081b: restore exact prior values.
update public.sports
   set popularity_countries = array_remove(popularity_countries, 'AE')
 where slug in ('badminton','basketball','road-cycling','running','swimming','tennis','volleyball');

delete from public.sport_popularity_countries p
 using public.sports s
 where p.sport_id = s.id and p.country_code = 'AE'
   and s.slug in ('badminton','basketball','road-cycling','running','swimming','tennis','volleyball');

update public.sports set is_challenge_sport = false where slug in ('basketball','volleyball');

delete from supabase_migrations.schema_migrations where version = '20261221120000';
