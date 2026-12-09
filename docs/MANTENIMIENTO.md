# Plan de mantenimiento

## Tareas programadas

| Tarea | Script | Frecuencia | Windows (Programador de tareas) | Linux (cron) |
|---|---|---|---|---|
| Monitoreo de salud | `verificar_salud` | Cada 5 minutos | `BienesRaices-Monitoreo` | `*/5 * * * *` |
| Respaldo de la base de datos | `respaldo_bd` | Diario, 02:30 | `BienesRaices-Respaldo` | `30 2 * * *` |
| Mantenimiento y reporte | `mantenimiento` | Semanal, domingo 03:00 | `BienesRaices-Mantenimiento` | `0 3 * * 0` |

- **Windows:** `scripts\programar_tareas.ps1 -Scripts C:\bienes_raices\scripts -Logs C:\bienes_raices\logs -Respaldos C:\bienes_raices\respaldos -Credenciales C:\bienes_raices\respaldo.cnf`. Las tareas se ejecutan ocultas con `ejecutar_oculto.vbs`, que devuelve el código de salida del script al Programador de tareas. Para quitarlas: `programar_tareas.ps1 -Quitar`.
- **Linux:** `crontab scripts/crontab.txt`.
- Comprobar el resultado: `Get-ScheduledTask BienesRaices-* | Get-ScheduledTaskInfo` (0 = correcto) o `grep CRON /var/log/syslog`.

## Credenciales de los scripts

Los scripts no reciben claves por la línea de comandos. Leen un archivo de opciones de MySQL, accesible solo por la cuenta que ejecuta las tareas:

```ini
[client]
user=br_respaldo
password="(clave)"
host=127.0.0.1
port=3306
```

| Archivo | Usuario | Privilegios |
|---|---|---|
| `respaldo.cnf` | `br_respaldo` | `SELECT, LOCK TABLES, SHOW VIEW` sobre `bienes_raices` |
| `restaurar.cnf` | `br_restaurar` | Todos, solo sobre `bienes_raices_prueba` |

En Windows: `icacls respaldo.cnf /inheritance:r /grant:r %USERNAME%:F`. En Linux: `chmod 600 respaldo.cnf`.

## Procedimientos

### Respaldo

1. `respaldo_bd` ejecuta `mysqldump --single-transaction`, que no bloquea a los usuarios.
2. Comprueba que el archivo termine en `-- Dump completed`, lo comprime y calcula su SHA-256.
3. Borra los respaldos de más de 30 días y registra el resultado en `respaldos.log` (`INFO` o `ERROR`).

### Prueba de restauración (mensual)

1. `restaurar_bd.ps1 -Archivo <respaldo>.zip` (o `restaurar_bd.sh <respaldo>.sql.gz`).
2. El script verifica la suma SHA-256 y restaura en `bienes_raices_prueba`; para la base de producción exige `-Produccion` (`BR_PRODUCCION=si` en Linux).
3. Comparar el número de filas por tabla con la base de producción.

### Restauración ante una falla

1. Detener Tomcat.
2. Restaurar el último respaldo íntegro con `-Base bienes_raices -Produccion` usando una cuenta de administrador.
3. Iniciar Tomcat y comprobar `/salud`.

### Mantenimiento semanal

`mantenimiento` borra los logs comprimidos de más de 90 días y las líneas de `monitoreo.log` de más de 30 días, comprueba el espacio libre, la antigüedad y la integridad del último respaldo, y genera `reportes/mantenimiento_AAAAMMDD_HHMM.txt` con la disponibilidad, los tiempos de respuesta, los eventos por nivel y los eventos de seguridad. Termina con código 1 si encuentra un problema.

### Nueva versión (mantenimiento correctivo o evolutivo)

1. Crear una rama, aplicar el cambio con su prueba y abrir un pull request.
2. `mvn clean package` (todas las pruebas deben pasar).
3. Respaldar la base, copiar el WAR anterior a `respaldos/` y desplegar el nuevo WAR.
4. Comprobar `/salud` y las pruebas de sistema. Si falla, volver al WAR anterior.
5. Etiquetar la versión (`git tag v1.1.0`).

## Arranque automático después de un reinicio

Si el servidor se reinicia y Tomcat o MySQL no arrancan solos, las tareas siguen ejecutándose pero fallan: el respaldo termina con `ERROR mysqldump termino con codigo 2` y el monitoreo registra `ALERTA sin respuesta`. Para evitarlo:

1. Instalar MySQL como servicio de Windows con inicio automático (el instalador lo hace por defecto) o `systemctl enable mysql` en Linux.
2. Instalar Tomcat como servicio: `bin\service.bat install Tomcat10` y `sc config Tomcat10 start= auto` (como administrador) o `systemctl enable tomcat` en Linux.
3. Después de cualquier reinicio, revisar `monitoreo.log`: la primera verificación debe ser `OK`.

## Otras tareas

| Tarea | Frecuencia | Responsable |
|---|---|---|
| Rotación de logs (Logback: diaria, 10 MB por archivo, 30 días, 500 MB en total) | Automática | Logback |
| Actualizar dependencias y revisar vulnerabilidades (OWASP Dependency-Check) | Mensual | Equipo de desarrollo |
| Revisar y desactivar cuentas que ya no se usan | Trimestral | Administrador del sistema |
| Renovar el certificado HTTPS | Antes de su vencimiento (anual) | Administrador del sistema |
