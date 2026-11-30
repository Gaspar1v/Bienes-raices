#!/usr/bin/env bash
set -uo pipefail

URL="${BR_URL_SALUD:-http://localhost:8080/inmobiliaria/salud}"
REGISTRO="${BR_LOG_MONITOREO:-/var/log/bienes_raices/monitoreo.log}"

mkdir -p "$(dirname "$REGISTRO")"
SALIDA="$(curl -s -m 10 -w '\n%{http_code} %{time_total}' "$URL" || true)"
CUERPO="$(echo "$SALIDA" | head -n 1)"
METRICAS="$(echo "$SALIDA" | tail -n 1)"
CODIGO="${METRICAS%% *}"
SEGUNDOS="${METRICAS##* }"
if [ "$CODIGO" = "200" ]; then NIVEL="OK"; else NIVEL="ALERTA"; fi
echo "$(date '+%F %T') $NIVEL codigo=$CODIGO tiempo=${SEGUNDOS}s $CUERPO" >> "$REGISTRO"
[ "$NIVEL" = "OK" ]
