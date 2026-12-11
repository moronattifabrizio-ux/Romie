#!/usr/bin/env bash
# Valida migraciones + seed + pruebas RLS en un PostgreSQL local "pelón"
# (sin Docker). Crea una base temporal, aplica el stub de Supabase, todas las
# migraciones en orden, el seed y las pruebas; al final la elimina.
#
# Uso:  PGUSER=postgres ./supabase/tests/run_local.sh
set -euo pipefail
cd "$(dirname "$0")/.."

DB="romie_test_$$"
PSQL=(psql -X -q -v ON_ERROR_STOP=1 -d "$DB")

createdb "$DB"
trap 'dropdb --if-exists "$DB"' EXIT

"${PSQL[@]}" -f tests/_local_supabase_stub.sql
for f in migrations/*.sql; do
  echo "→ $f"
  "${PSQL[@]}" -f "$f"
done

if [[ "${1:-}" == "--seed" ]]; then
  echo "→ seed.sql"
  "${PSQL[@]}" -f seed.sql
  "${PSQL[@]}" -c "select z.colonia, count(*) as publicaciones from listings l join zones z on z.id = l.zone_id group by 1 order by 2 desc;"
else
  "${PSQL[@]}" -f tests/rls_test.sql
fi
