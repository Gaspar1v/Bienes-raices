#!/usr/bin/env bash
set -euo pipefail

DESTINO="${BR_RESPALDOS:-/var/backups/bienes_raices}"
CREDENCIALES="${BR_RESPALDO_CNF:-/etc/bienes_raices/respaldo.cnf}"
DIAS="${BR_DIAS_RETENCION:-30}"
BASE="${BR_DB_NOMBRE:-bienes_raices}"
ARCHIVO="$DESTINO/${BASE}_$(date +%Y%m%d_%H%M%S).sql.gz"
REGISTRO="$DESTINO/respaldos.log"

mkdir -p "$DESTINO"
registrar() { echo "$(date '+%F %T') $1 $2" >> "$REGISTRO"; }
fallo() { rm -f "$ARCHIVO"; registrar "ERROR" "$1"; exit 1; }
trap 'fallo "el respaldo termino con error en la linea $LINENO"' ERR

[ -r "$CREDENCIALES" ] || fallo "no existe el archivo de credenciales $CREDENCIALES"
INICIO=$(date +%s%3N)
mysqldump --defaults-extra-file="$CREDENCIALES" --single-transaction --no-tablespaces --skip-triggers \
    --default-character-set=utf8mb4 "$BASE" | gzip > "$ARCHIVO"
gzip -t "$ARCHIVO"
zcat "$ARCHIVO" | tail -n 1 | grep -q "Dump completed" || fallo "el respaldo quedo incompleto"
TABLAS=$(zcat "$ARCHIVO" | grep -c "CREATE TABLE")
(cd "$DESTINO" && sha256sum "$(basename "$ARCHIVO")" > "$(basename "$ARCHIVO").sha256")
ELIMINADOS=$(find "$DESTINO" -name "${BASE}_*" -mtime +"$DIAS" -print -delete | wc -l)
registrar "INFO " "respaldo=$(basename "$ARCHIVO") tablas=$TABLAS tamanoKb=$(( ($(stat -c %s "$ARCHIVO") + 1023) / 1024 )) duracionMs=$(( $(date +%s%3N) - INICIO )) sha256=$(cut -c1-16 "$ARCHIVO.sha256") eliminados=$ELIMINADOS"
