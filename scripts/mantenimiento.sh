#!/usr/bin/env bash
set -uo pipefail

LOGS="${LOG_DIR:-/var/log/bienes_raices}"
RESPALDOS="${BR_RESPALDOS:-/var/backups/bienes_raices}"
DIAS=7
DIAS_LOGS=90
DIAS_MONITOREO=30
MINIMO_LIBRE=15
MAXIMO_HORAS_RESPALDO=26
REPORTES="$LOGS/reportes"
REPORTE="$REPORTES/mantenimiento_$(date +%Y%m%d_%H%M).txt"
DESDE=$(date -d "-$DIAS days" +%F)
PROBLEMAS=()

mkdir -p "$REPORTES"
{
echo "Reporte de mantenimiento - $(date '+%F %H:%M') (ultimos $DIAS dias)"
echo
echo "1. Limpieza de logs"
echo "   Archivos comprimidos de mas de $DIAS_LOGS dias eliminados: $(find "$LOGS" -name '*.gz' -mtime +"$DIAS_LOGS" -print -delete | wc -l)"
if [ -f "$LOGS/monitoreo.log" ]; then
    ANTES=$(wc -l < "$LOGS/monitoreo.log")
    awk -v limite="$(date -d "-$DIAS_MONITOREO days" +%F)" '$1 >= limite' "$LOGS/monitoreo.log" > "$LOGS/monitoreo.tmp" && mv "$LOGS/monitoreo.tmp" "$LOGS/monitoreo.log"
    echo "   Lineas de monitoreo.log con mas de $DIAS_MONITOREO dias eliminadas: $(( ANTES - $(wc -l < "$LOGS/monitoreo.log") ))"
fi

echo
echo "2. Espacio en disco"
LIBRE=$(( 100 - $(df --output=pcent "$RESPALDOS" | tail -n 1 | tr -dc '0-9') ))
echo "   $(df -h --output=target,avail "$RESPALDOS" | tail -n 1 | awk '{print $1": "$2}') libres ($LIBRE %)"
[ "$LIBRE" -ge "$MINIMO_LIBRE" ] || PROBLEMAS+=("disco con menos de $MINIMO_LIBRE % libre")

echo
echo "3. Respaldos"
ULTIMO=$(ls -t "$RESPALDOS"/*.sql.gz 2>/dev/null | head -n 1)
if [ -z "$ULTIMO" ]; then
    echo "   No se encontro ningun respaldo"; PROBLEMAS+=("no hay respaldos")
else
    HORAS=$(( ($(date +%s) - $(stat -c %Y "$ULTIMO")) / 3600 ))
    echo "   Ultimo respaldo: $(basename "$ULTIMO") (hace $HORAS h)"
    if (cd "$RESPALDOS" && sha256sum -c --quiet "$(basename "$ULTIMO").sha256"); then echo "   Suma SHA-256: correcta"
    else echo "   Suma SHA-256: NO COINCIDE"; PROBLEMAS+=("el ultimo respaldo esta danado"); fi
    [ "$HORAS" -le "$MAXIMO_HORAS_RESPALDO" ] || PROBLEMAS+=("el ultimo respaldo tiene mas de $MAXIMO_HORAS_RESPALDO horas")
    echo "   Respaldos fallidos en el periodo: $(awk -v d="$DESDE" '$1 >= d && $3 == "ERROR"' "$RESPALDOS/respaldos.log" 2>/dev/null | wc -l)"
fi

echo
echo "4. Disponibilidad (monitoreo.log)"
awk -v d="$DESDE" '$1 >= d { n++; if ($3 == "OK") ok++; if (match($0, /tiempoMs=[0-9]+/)) { t = substr($0, RSTART + 9, RLENGTH - 9) + 0; s += t; if (t > m) m = t } }
    END { if (n) printf "   Verificaciones: %d; OK: %d; alertas: %d; disponibilidad: %.2f %%\n   Tiempo de respuesta de /salud: promedio %d ms, maximo %d ms\n", n, ok, n - ok, ok * 100 / n, s / n, m
          else print "   Sin verificaciones en el periodo" }' "$LOGS/monitoreo.log" 2>/dev/null
DISPONIBILIDAD=$(awk -v d="$DESDE" '$1 >= d { n++; if ($3 == "OK") ok++ } END { printf "%d", n ? ok * 100 / n : 100 }' "$LOGS/monitoreo.log" 2>/dev/null || echo 100)
[ "$DISPONIBILIDAD" -ge 99 ] || PROBLEMAS+=("disponibilidad menor a 99 %")

echo
echo "5. Registro de la aplicacion (archivo actual inmobiliaria.json)"
for NIVEL in DEBUG INFO WARN ERROR; do echo "   $NIVEL: $(grep -c "\"level\":\"$NIVEL\"" "$LOGS/inmobiliaria.json" 2>/dev/null)"; done
for ACCION in LOGIN_FALLIDO CUENTA_BLOQUEADA ACCESO_DENEGADO; do echo "   $ACCION: $(grep -c "accion=$ACCION " "$LOGS/inmobiliaria.json" 2>/dev/null)"; done
[ "$(grep -c '"level":"ERROR"' "$LOGS/inmobiliaria.json" 2>/dev/null)" = "0" ] || PROBLEMAS+=("hay errores en el registro de la aplicacion")

echo
if [ ${#PROBLEMAS[@]} -eq 0 ]; then echo "Resultado: SIN PROBLEMAS"; else echo "Resultado: REVISAR - $(IFS=';'; echo "${PROBLEMAS[*]}")"; fi
} > "$REPORTE"
cat "$REPORTE"

NIVEL=$( [ ${#PROBLEMAS[@]} -eq 0 ] && echo "INFO " || echo "WARN " )
echo "$(date '+%F %T') $NIVEL reporte=$(basename "$REPORTE") problemas=${#PROBLEMAS[@]}" >> "$LOGS/mantenimiento.log"
[ ${#PROBLEMAS[@]} -eq 0 ]
