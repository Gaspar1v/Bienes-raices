param([string]$Carpeta = "C:\bienes_raices\scripts")
$ps = "powershell.exe"
$salud = New-ScheduledTaskAction -Execute $ps -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$Carpeta\verificar_salud.ps1`""
$cadaCinco = New-ScheduledTaskTrigger -Once -At (Get-Date).Date -RepetitionInterval (New-TimeSpan -Minutes 5)
Register-ScheduledTask -TaskName "BienesRaices-Monitoreo" -Action $salud -Trigger $cadaCinco -Description "Verifica /salud cada 5 minutos" -Force
$respaldo = New-ScheduledTaskAction -Execute $ps -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$Carpeta\respaldo_bd.ps1`""
$diario = New-ScheduledTaskTrigger -Daily -At "02:30"
Register-ScheduledTask -TaskName "BienesRaices-Respaldo" -Action $respaldo -Trigger $diario -Description "Respaldo diario de la base de datos" -Force
