#!/usr/bin/env bash
set -euo pipefail

ARCHIVO="${1:?Indique el archivo .sql.gz a restaurar}"
BASE="${2:-bienes_raices_prueba}"
CREDENCIALES="${BR_RESTAURAR_CNF:-/etc/bienes_raices/restaurar.cnf}"

if [ "$BASE" = "bienes_raices" ] && [ "${BR_PRODUCCION:-no}" != "si" ]; then
    echo "Para restaurar sobre la base de produccion defina BR_PRODUCCION=si" >&2
    exit 1
fi
(cd "$(dirname "$ARCHIVO")" && sha256sum -c "$(basename "$ARCHIVO").sha256")
gunzip -c "$ARCHIVO" | mysql --defaults-extra-file="$CREDENCIALES" --default-character-set=utf8mb4 "$BASE"
CONSULTA=$(mysql --defaults-extra-file="$CREDENCIALES" -N -e \
    "SELECT GROUP_CONCAT(CONCAT('SELECT ''', table_name, ''' AS tabla, COUNT(*) AS filas FROM \`', table_name, '\`') SEPARATOR ' UNION ALL ') FROM information_schema.tables WHERE table_schema = '$BASE'")
mysql --defaults-extra-file="$CREDENCIALES" --table -e "$CONSULTA" "$BASE"
echo "$(date '+%F %T') base $BASE restaurada desde $(basename "$ARCHIVO")"
