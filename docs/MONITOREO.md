# Plan de monitoreo

| Qué se vigila | Cómo | Umbral de alerta | Frecuencia |
|---|---|---|---|
| Disponibilidad | `scripts/verificar_salud.sh` o `.ps1` sobre `/salud` | Código distinto de 200 | Cada 5 minutos |
| Base de datos | Campo `baseDatos` y `msBaseDatos` de `/salud` | `DOWN` o más de 1000 ms | Cada 5 minutos |
| Memoria de la JVM | `memoriaUsadaMb` / `memoriaMaximaMb` de `/salud` | Más del 85 % | Cada 5 minutos |
| Tiempo de búsqueda (RNF002) | Advertencia «Búsqueda lenta» en `logs/inmobiliaria.log` | Más de 5 s | Revisión diaria |
| Errores de la aplicación | Líneas `ERROR` en `logs/inmobiliaria.log` | Cualquier error nuevo | Revisión diaria |
| Seguridad | `LOGIN_FALLIDO`, `CUENTA_BLOQUEADA` y `ACCESO_DENEGADO` en `logs/auditoria.log` | Más de 10 por hora desde una IP | Revisión diaria |
| Servidor | Monitor de recursos de Windows o `top` / `df -h` en Linux | CPU > 80 %, disco libre < 15 % | Semanal |

El script de verificación agrega una línea por consulta en `monitoreo.log` con el resultado (`OK` o `ALERTA`), el código HTTP, el tiempo de respuesta y el estado devuelto por `/salud`.
