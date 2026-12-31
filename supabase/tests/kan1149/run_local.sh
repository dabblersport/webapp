#!/usr/bin/env bash
# KAN-1149: builds a throwaway database on a local Postgres and runs everything. Needs a superuser called postgres.
# Usage: PGHOST=/path/to/socket PGUSER=postgres ./run_local.sh
set -u
cd "$(dirname "$0")"; M=../../migrations R=../../rollbacks; DB=kan1149_local; TMP=$(mktemp -d)
q() { psql -X -q -v ON_ERROR_STOP=1 -d "$DB" "$@"; }
F=(20261231130000_kan1149_backup 20261231131000_kan1149_variants 20261231132000_kan1149_moves 20261231133000_kan1149_delete_sports)
run() { q -1 -f "$2" >/dev/null 2>"$TMP/err" && echo "ok    $1" || echo "FAIL  $1: $(grep -m1 ERROR "$TMP/err" | sed 's/.*ERROR: *//')"; }
# The flag is true in file 3 since the CEO agreed; the tests below run it with false, except up_yes.
up() { sed 's/c_clear_interests constant boolean := true/c_clear_interests constant boolean := false/' "$M/$1.sql" >"$TMP/up.sql"; run "$1" "$TMP/up.sql"; }
up_yes() { run "${F[3]} with interests cleared" "$M/${F[3]}.sql"; }
down() { run "rollback $1" "$R/$1_rollback.sql"; }
fresh() { psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $DB" -c "CREATE DATABASE $DB" 2>/dev/null; q -f local_harness.sql >/dev/null || exit 1; }
counts() { q -At -F' = ' -f kan1149_counts.sql >"$TMP/$1"; }
diffstate() { q -At -c "SELECT 'differs from the start: ' || coalesce(string_agg(part, ', '), 'nothing') FROM (SELECT * FROM t.state0 EXCEPT SELECT * FROM state()) x"; }
interest="INSERT INTO profiles SELECT u(1), array_agg(id ORDER BY sport_key) FROM sports WHERE sport_key IN ('football', 'track_cycling', 'trail_running', 'padel')"

fresh; counts c0
echo "== files 1, 2, 3 without the backup, and 2 before 1 (each must FAIL)"; up "${F[1]}"; up "${F[2]}"; up "${F[3]}"
up "${F[0]}"; up "${F[2]}"
echo "== forward"; up "${F[1]}"; counts c1; up "${F[2]}"; counts c2; q -f probes.sql; up "${F[3]}"; counts c3
echo "== second run (each must FAIL)"; for f in "${F[@]}"; do up "$f"; done
echo "== rollback in the wrong order (must FAIL)"; down "${F[0]}"; down "${F[1]}"
echo "== rollback"; for i in 3 2 1 0; do down "${F[$i]}"; done; diffstate
echo "== second rollback (each must FAIL)"; for i in 3 2 1 0; do down "${F[$i]}"; done
echo "== a 16th cricket game made by App traffic before file 2: it moves too"
up "${F[0]}"; up "${F[1]}"; q -c "INSERT INTO games (id, sport_variant_id) SELECT u(300), id FROM sport_variants WHERE variant_key = 'cricket_test'"; up "${F[2]}"
q -At -c "SELECT count(*) || ' games on T20, ' || (SELECT count(*) FROM games WHERE sport_variant_id IS NULL) || ' without a variant' FROM games g JOIN sport_variants v ON v.id = g.sport_variant_id WHERE v.variant_key = 'cricket_t20'"
echo "== rollback of file 2 refuses when a moved space or game was edited"
q -c "UPDATE venue_spaces SET capacity = 13 WHERE id = u(1)"; down "${F[2]}"; q -c "UPDATE venue_spaces SET capacity = 12 WHERE id = u(1)"
q -c "UPDATE games SET sport_variant_id = NULL WHERE id = u(101)"; down "${F[2]}"
echo "== rollback of file 1 refuses when a new variant is in use"
fresh; up "${F[0]}"; up "${F[1]}"; q -c "INSERT INTO games (id, sport_variant_id) SELECT u(301), id FROM sport_variants WHERE variant_key = 'running_5k'"; down "${F[1]}"
echo "== live moved: a game, a series, a space, a name (each must FAIL)"
fresh; up "${F[0]}"; up "${F[1]}"
q -c "INSERT INTO games (id, sport_variant_id) SELECT u(302), id FROM sport_variants WHERE variant_key = 'cricket_odi'"; up "${F[2]}"; q -c "DELETE FROM games WHERE id = u(302)"
q -c "INSERT INTO game_series SELECT u(901), id FROM sport_variants WHERE variant_key = 'cricket_test'"; up "${F[2]}"; q -c "DELETE FROM game_series WHERE id = u(901)"
q -c "UPDATE venue_spaces SET sport_variant_keys = '{running_track}' WHERE id = u(6)"; up "${F[2]}"
fresh; up "${F[0]}"; q -c "UPDATE sport_variants SET name_en = 'x' WHERE variant_key = 'cricket_t20'"; up "${F[1]}"
echo "== file 3 stops on a reference in a profile, a text, a json, an alias and a function (each must FAIL)"
fresh; q -c "$interest"; q -c "DROP TABLE t.state0" -c "CREATE TABLE t.state0 AS SELECT * FROM state()"; up "${F[0]}"; up "${F[3]}"
echo "== with c_clear_interests, then back"; up_yes; q -At -c "SELECT cardinality(interests) || ' interests left' FROM profiles"; down "${F[3]}"; down "${F[0]}"; diffstate
fresh; up "${F[0]}"
q -c "INSERT INTO notes VALUES (2, 'sprinting', NULL)"; up "${F[3]}"; q -c "DELETE FROM notes WHERE id = 2"
q -c "INSERT INTO notes VALUES (3, NULL, '{\"sport\": \"race_walking\"}')"; up "${F[3]}"; q -c "DELETE FROM notes WHERE id = 3"
q -c "INSERT INTO sport_aliases SELECT 'x', id FROM sports WHERE sport_key = 'bmx'"; up "${F[3]}"; q -c "DELETE FROM sport_aliases"
q -c "CREATE FUNCTION f() RETURNS text LANGUAGE sql AS \$\$ SELECT 'marathon' \$\$"; up "${F[3]}"
echo "== counts: start | file 1 | file 2 | file 3 (rows that move)"
paste -d'|' <(sed 's/ = [^=]*$//' "$TMP/c0") <(sed 's/.* = //' "$TMP/c0") <(sed 's/.* = //' "$TMP/c1") <(sed 's/.* = //' "$TMP/c2") <(sed 's/.* = //' "$TMP/c3") | awk -F'|' 'NF<5 || $(NF-3)!=$(NF-2) || $(NF-2)!=$(NF-1) || $(NF-1)!=$NF'
psql -X -q -d postgres -c "DROP DATABASE $DB"; rm -r "$TMP"
