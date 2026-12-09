# Plan de monitoreo

## Herramientas

| Herramienta | Qué ofrece | Dónde |
|---|---|---|
| JavaMelody 2.9 | Tiempos de respuesta por ruta, consultas SQL, memoria, CPU, sesiones, hilos, conexiones JDBC y errores, con gráficos históricos | `https://servidor:8443/inmobiliaria/monitoring` (solo rol Administrador) |
| Ruta `/salud` | Estado de la aplicación en JSON: base de datos, memoria y pool de conexiones | `http://servidor:8080/inmobiliaria/salud` |
| `scripts/verificar_salud.ps1` / `.sh` | Consulta `/salud` cada 5 minutos, compara con los umbrales y registra `OK` o `ALERTA` en `monitoreo.log` | Programador de tareas o cron |
| Logback | `inmobiliaria.log` (texto), `inmobiliaria.json` (JSON, un evento por línea) y `auditoria.log` | Carpeta `LOG_DIR` |
| `scripts/mantenimiento.ps1` / `.sh` | Reporte semanal de disponibilidad, tiempos, niveles de log y eventos de seguridad | `LOG_DIR/reportes` |

Las acciones de administración de JavaMelody (recolector de basura, volcado de memoria, interrumpir hilos e invalidar sesiones) están desactivadas en `web.xml` con `javamelody.system-actions-enabled=false`, para que el reporte sea solo de consulta.

## Niveles de log

| Nivel | Uso en el portal | Ejemplo |
|---|---|---|
| `ERROR` | Fallos que impiden atender una petición | `La base de datos no responde` |
| `WARN` | Situaciones anómalas que no detienen el sistema | `Búsqueda lenta (RNF002)`, `Cuenta bloqueada`, `Pool de conexiones al 80 %` |
| `INFO` | Eventos del ciclo de vida y de auditoría | `Aplicacion lista`, `accion=LOGIN_EXITOSO` |
| `DEBUG` | Detalle de operaciones para diagnóstico (solo paquete `pe.bienesraices`) | `Búsqueda de inmuebles en 3 ms` |

Cada evento JSON incluye `timestamp`, `level`, `threadName`, `loggerName`, `mdc` (usuario e IP) y `formattedMessage`, lo que permite filtrarlo con herramientas como `jq`, PowerShell o un recolector de logs.

## Métricas clave

| Métrica | Fuente | Objetivo | Umbral de alerta |
|---|---|---|---|
| Disponibilidad | `monitoreo.log` | ≥ 99 % semanal | Código distinto de 200 |
| Tiempo de respuesta de `/salud` | `verificar_salud` | < 500 ms | > 2000 ms |
| Tiempo de búsqueda de inmuebles (RNF002) | JavaMelody y `WARN Búsqueda lenta` | < 5 s | > 5 s |
| Tiempo medio por ruta | JavaMelody, contador HTTP | < 1 s | > 2 s |
| Errores HTTP 5xx | JavaMelody | 0 | Cualquier error |
| Consulta a la base de datos | `msBaseDatos` de `/salud` | < 100 ms | > 1000 ms o `DOWN` |
| Uso del pool de conexiones | `pool` de `/salud` | < 50 % | ≥ 80 % o conexiones en espera |
| Memoria de la JVM | `/salud` y JavaMelody | < 70 % | > 85 % |
| Intentos de acceso fallidos | `auditoria.log` | Bajos | > 10 por hora desde una IP |
| Antigüedad del último respaldo | `mantenimiento` | < 24 h | > 26 h |
| Espacio libre en disco | `mantenimiento` | > 30 % | < 15 % |

## Procedimiento ante una alerta

1. Revisar la última línea `ALERTA` de `monitoreo.log` y su motivo.
2. Si el motivo es `sin respuesta`, comprobar que Tomcat esté en marcha y revisar `logs/catalina.*.log`.
3. Si es `estado DOWN` o `base de datos lenta`, comprobar el servicio MySQL y las conexiones en JavaMelody.
4. Si es `pool saturado` o `memoria alta`, revisar en JavaMelody las rutas y consultas más lentas.
5. Registrar la incidencia y su solución en el historial de mantenimiento.
