# Plan de mantenimiento

| Tarea | Herramienta | Frecuencia | Responsable |
|---|---|---|---|
| Respaldo de la base de datos | `scripts/respaldo_bd.sh` o `.ps1` (mysqldump comprimido con SHA-256) | Diario, 02:30 | Administrador del sistema |
| Prueba de restauración | `scripts/restaurar_bd.sh` en un servidor de prueba | Mensual | Administrador del sistema |
| Retención de respaldos | Borrado automático de respaldos de más de 30 días | Diario | Script |
| Rotación de logs | Logback: diaria, 10 MB por archivo, 30 días y 500 MB en total | Automática | Logback |
| Actualización de dependencias | Revisar versiones nuevas y vulnerabilidades (OWASP Dependency-Check) | Mensual | Equipo de desarrollo |
| Revisión de usuarios | Desactivar cuentas que ya no se usan | Trimestral | Administrador del sistema |
| Nueva versión | Rama, pull request, `mvn test`, etiqueta y despliegue del WAR | Según cambios | Equipo de desarrollo |

## Programación de tareas

- **Linux (cron):** instale `scripts/crontab.txt` con `crontab scripts/crontab.txt`.
- **Windows (Programador de tareas):** ejecute `scripts/programar_tareas.ps1` como administrador.

Los scripts leen las credenciales de las variables de entorno `BR_RESPALDO_USER` y `BR_RESPALDO_PASSWORD`; el usuario `br_respaldo` solo tiene permisos de lectura.
