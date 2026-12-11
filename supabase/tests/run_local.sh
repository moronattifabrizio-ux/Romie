#!/usr/bin/env bash
# Valida migraciones + seed + pruebas en un PostgreSQL local "pelón" (sin Docker).
# Cada archivo tests/*_test.sql corre en una base temporal limpia con el stub
# de Supabase y todas las migraciones aplicadas.
#
# Uso:
#   PGUSER=postgres ./supabase/tests/run_local.sh          # todas las pruebas
#   PGUSER=postgres ./supabase/tests/run_local.sh --seed   # migraciones + seed
set -euo pipefail
cd "$(dirname "$0")/.."

fresh_db() {
  local db="$1"
  createdb "$db"
  psql -X -q -v ON_ERROR_STOP=1 -d "$db" -f tests/_local_supabase_stub.sql
  for f in migrations/*.sql; do
    psql -X -q -v ON_ERROR_STOP=1 -d "$db" -f "$f"
  done
}

DBS=()
trap 'for d in "${DBS[@]}"; do dropdb --if-exists "$d"; done' EXIT

if [[ "${1:-}" == "--seed" ]]; then
  db="romie_seed_$$"; DBS+=("$db"); fresh_db "$db"
  psql -X -q -v ON_ERROR_STOP=1 -d "$db" -f seed.sql
  psql -X -q -d "$db" -c "select z.colonia, count(*) as publicaciones from listings l join zones z on z.id = l.zone_id group by 1 order by 2 desc;"
  exit 0
fi

for t in tests/*_test.sql; do
  echo "→ $t"
  db="romie_test_$$_$(basename "$t" .sql)"; DBS+=("$db"); fresh_db "$db"
  psql -X -q -v ON_ERROR_STOP=1 -d "$db" -f "$t"
done
