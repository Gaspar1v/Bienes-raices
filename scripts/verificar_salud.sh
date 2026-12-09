#!/usr/bin/env bash
set -uo pipefail

URL="${BR_URL_SALUD:-http://localhost:8080/inmobiliaria/salud}"
REGISTRO="${BR_LOG_MONITOREO:-/var/log/bienes_raices/monitoreo.log}"
LIMITE_RESPUESTA_MS=2000
LIMITE_BASE_DATOS_MS=1000
LIMITE_MEMORIA=85
LIMITE_POOL=80

mkdir -p "$(dirname "$REGISTRO")"
SALIDA="$(curl -s -m 15 -w '\n%{http_code} %{time_total}' "$URL" || true)"
CUERPO="$(echo "$SALIDA" | head -n 1)"
CODIGO="$(echo "$SALIDA" | tail -n 1 | cut -d' ' -f1)"
MS="$(echo "$SALIDA" | tail -n 1 | awk '{printf "%d", $2 * 1000}')"
campo() { echo "$CUERPO" | grep -o "\"$1\":[^,}]*" | head -n 1 | cut -d: -f2 | tr -d '"'; }

MOTIVOS=()
DATOS="codigo=$CODIGO tiempoMs=$MS"
if [ "$CODIGO" = "200" ] || [ "$CODIGO" = "503" ]; then
    MEMORIA=$(( $(campo memoriaUsadaMb) * 100 / $(campo memoriaMaximaMb) ))
    POOL=$(( $(campo activas) * 100 / $(campo maximo) ))
    DATOS="$DATOS estado=$(campo estado) baseDatosMs=$(campo msBaseDatos) memoria=$MEMORIA% pool=$POOL% esperando=$(campo esperando)"
    [ "$(campo estado)" = "UP" ] || MOTIVOS+=("estado $(campo estado)")
    [ "$(campo msBaseDatos)" -le "$LIMITE_BASE_DATOS_MS" ] || MOTIVOS+=("base de datos lenta")
    [ "$MEMORIA" -le "$LIMITE_MEMORIA" ] || MOTIVOS+=("memoria alta")
    [ "$POOL" -lt "$LIMITE_POOL" ] && [ "$(campo esperando)" = "0" ] || MOTIVOS+=("pool saturado")
else
    MOTIVOS+=("sin respuesta")
fi
[ "$MS" -le "$LIMITE_RESPUESTA_MS" ] || MOTIVOS+=("respuesta lenta")

if [ ${#MOTIVOS[@]} -eq 0 ]; then
    printf '%s %-6s %s\n' "$(date '+%F %T')" OK "$DATOS" >> "$REGISTRO"
else
    MOTIVO=$(IFS=,; echo "${MOTIVOS[*]}" | sed 's/,/, /g')
    printf '%s %-6s %s motivo="%s"\n' "$(date '+%F %T')" ALERTA "$DATOS" "$MOTIVO" >> "$REGISTRO"
    exit 1
fi
