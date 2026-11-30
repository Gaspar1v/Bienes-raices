#!/usr/bin/env bash
set -euo pipefail

ARCHIVO="${1:?Indique el archivo .sql.gz a restaurar}"
: "${BR_ADMIN_USER:?Defina BR_ADMIN_USER}"
: "${BR_ADMIN_PASSWORD:?Defina BR_ADMIN_PASSWORD}"
BASE="${BR_DB_NOMBRE:-bienes_raices}"

sha256sum -c "$ARCHIVO.sha256"
gunzip -c "$ARCHIVO" | MYSQL_PWD="$BR_ADMIN_PASSWORD" mysql --user="$BR_ADMIN_USER" --default-character-set=utf8mb4 "$BASE"
echo "$(date '+%F %T') base $BASE restaurada desde $ARCHIVO"
