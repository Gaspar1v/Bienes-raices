param(
    [string]$Scripts = "C:\bienes_raices\scripts",
    [string]$Logs = "C:\bienes_raices\logs",
    [string]$Respaldos = "C:\bienes_raices\respaldos",
    [string]$Credenciales = "C:\bienes_raices\respaldo.cnf",
    [string]$UrlSalud = "http://localhost:8080/inmobiliaria/salud",
    [switch]$Quitar
)
$ErrorActionPreference = "Stop"
$nombres = "BienesRaices-Monitoreo", "BienesRaices-Respaldo", "BienesRaices-Mantenimiento"
if ($Quitar) {
    foreach ($n in $nombres) { Unregister-ScheduledTask -TaskName $n -Confirm:$false -ErrorAction SilentlyContinue }
    Write-Host "Tareas eliminadas"
    exit 0
}

function New-Accion([string]$Script, [string]$Argumentos) {
    New-ScheduledTaskAction -Execute "wscript.exe" -WorkingDirectory $Scripts `
        -Argument "//B //Nologo `"$Scripts\ejecutar_oculto.vbs`" `"$Scripts\$Script`" $Argumentos"
}

$opciones = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries `
    -MultipleInstances IgnoreNew -ExecutionTimeLimit (New-TimeSpan -Minutes 30)

$tareas = @(
    @{ Nombre = $nombres[0]; Descripcion = "Verifica /salud cada 5 minutos y registra OK o ALERTA en monitoreo.log"
       Accion = New-Accion "verificar_salud.ps1" "-Url `"$UrlSalud`" -Registro `"$Logs\monitoreo.log`""
       Disparador = New-ScheduledTaskTrigger -Once -At (Get-Date).Date -RepetitionInterval (New-TimeSpan -Minutes 5) },
    @{ Nombre = $nombres[1]; Descripcion = "Respaldo diario de la base bienes_raices con retencion de 30 dias"
       Accion = New-Accion "respaldo_bd.ps1" "-Destino `"$Respaldos`" -Credenciales `"$Credenciales`""
       Disparador = New-ScheduledTaskTrigger -Daily -At "02:30" },
    @{ Nombre = $nombres[2]; Descripcion = "Mantenimiento semanal: limpieza de logs, disco, respaldos y reporte de metricas"
       Accion = New-Accion "mantenimiento.ps1" "-Logs `"$Logs`" -Respaldos `"$Respaldos`""
       Disparador = New-ScheduledTaskTrigger -Weekly -DaysOfWeek Sunday -At "03:00" }
)
foreach ($t in $tareas) {
    Register-ScheduledTask -TaskName $t.Nombre -Description $t.Descripcion -Action $t.Accion -Trigger $t.Disparador `
        -Settings $opciones -Force | Out-Null
    Write-Host "Tarea registrada: $($t.Nombre)"
}
Get-ScheduledTask -TaskName "BienesRaices-*" | Get-ScheduledTaskInfo | Format-Table TaskName, NextRunTime -AutoSize
