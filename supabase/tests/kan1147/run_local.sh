#!/usr/bin/env bash
# KAN-1147: builds a throwaway database on a local Postgres and runs everything. Needs a superuser called postgres.
# Usage: PGHOST=/path/to/socket PGPORT=5433 PGUSER=postgres ./run_local.sh
set -u
cd "$(dirname "$0")"; M=../../migrations R=../../rollbacks; DB=kan1147_local
q() { psql -X -q -v ON_ERROR_STOP=1 -d "$DB" "$@"; }
files=(20261231120000_kan1147_gym_catalogue 20261231121000_kan1147_class_variants 20261231122000_kan1147_gym_venues 20261231123000_kan1147_gym_name)
up() { q -1 -f "$M/$1.sql" >/dev/null 2>"/tmp/kan1147.err" && echo "ok    $1" || echo "FAIL  $1: $(grep -m1 ERROR /tmp/kan1147.err)"; }
down() { q -1 -f "$R/$1_rollback.sql" >/dev/null 2>"/tmp/kan1147.err" && echo "ok    rollback $1" || echo "FAIL  rollback $1: $(grep -m1 ERROR /tmp/kan1147.err)"; }
fresh() { psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $DB" -c "CREATE DATABASE $DB" 2>/dev/null; q -f local_harness.sql >/dev/null || exit 1; }
diffstate() { q -At -c "SELECT coalesce(string_agg(part, ', '), 'nothing') FROM (SELECT * FROM t.state0 EXCEPT SELECT * FROM state()) x"; }

fresh
echo "== files out of order (each must FAIL)"; up "${files[1]}"; up "${files[2]}"; up "${files[3]}"
echo "differs from the start: $(diffstate)"
q -At -F' = ' -c "\i kan1147_counts.sql" >/tmp/kan1147.before
echo "== forward"; for f in "${files[@]}"; do up "$f"; done
q -At -F' = ' -c "\i kan1147_counts.sql" >/tmp/kan1147.after
echo "== second run (each must FAIL)"; for f in "${files[@]}"; do up "$f"; done
echo "== rollback in the wrong order (must FAIL)"; down "${files[0]}"
echo "== rollback"; for i in 3 1 2 0; do down "${files[$i]}"; done
echo "differs from the start: $(diffstate)"
echo "== second rollback (each must FAIL)"; for i in 3 2 1 0; do down "${files[$i]}"; done
echo "== forward again, probes"; for f in "${files[@]}"; do up "$f"; done
q -f probes.sql
echo "== rollback of file 3 refuses when a new area is in use or a space was edited"
q -c "INSERT INTO opening_hours SELECT id FROM venue_spaces WHERE name_en = 'Fitness Area' LIMIT 1"; down "${files[2]}"
q -c "DELETE FROM opening_hours" -c "UPDATE venue_spaces SET sport_variant_keys = '{zumba}' WHERE id = (SELECT id FROM venue_spaces WHERE original_sport_id IS NOT NULL LIMIT 1)"; down "${files[2]}"
echo "== drift: one more hiit space (file 3 must FAIL)"
fresh; q -c "ALTER TABLE venue_spaces DISABLE TRIGGER USER" -c "INSERT INTO venue_spaces (venue_id, sport_id, sport_variant_keys) SELECT u(1001), id, '{}' FROM sports WHERE sport_key = 'hiit'" -c "ALTER TABLE venue_spaces ENABLE TRIGGER USER"
up "${files[0]}"; up "${files[2]}"
echo "== counts: before = after"; diff /tmp/kan1147.before /tmp/kan1147.after
psql -X -q -d postgres -c "DROP DATABASE $DB"
