#!/usr/bin/env bash
set -euo pipefail

: "${BR_RESPALDO_USER:?Defina BR_RESPALDO_USER}"
: "${BR_RESPALDO_PASSWORD:?Defina BR_RESPALDO_PASSWORD}"
DESTINO="${BR_RESPALDOS:-/var/backups/bienes_raices}"
DIAS="${BR_DIAS_RETENCION:-30}"
BASE="${BR_DB_NOMBRE:-bienes_raices}"
ARCHIVO="$DESTINO/${BASE}_$(date +%Y%m%d_%H%M%S).sql.gz"

mkdir -p "$DESTINO"
MYSQL_PWD="$BR_RESPALDO_PASSWORD" mysqldump --user="$BR_RESPALDO_USER" --single-transaction --no-tablespaces \
    --default-character-set=utf8mb4 "$BASE" | gzip > "$ARCHIVO"
gzip -t "$ARCHIVO"
sha256sum "$ARCHIVO" > "$ARCHIVO.sha256"
find "$DESTINO" -name "${BASE}_*" -mtime +"$DIAS" -delete
echo "$(date '+%F %T') respaldo correcto: $ARCHIVO" >> "$DESTINO/respaldos.log"
