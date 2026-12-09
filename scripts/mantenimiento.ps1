param(
    [string]$Logs = $(if ($env:LOG_DIR) { $env:LOG_DIR } else { "C:\bienes_raices\logs" }),
    [string]$Respaldos = $(if ($env:BR_RESPALDOS) { $env:BR_RESPALDOS } else { "C:\bienes_raices\respaldos" }),
    [int]$Dias = 7,
    [int]$DiasLogs = 90,
    [int]$DiasMonitoreo = 30,
    [int]$MinimoLibre = 15,
    [int]$MaximoHorasRespaldo = 26
)
$ErrorActionPreference = "Stop"
$reportes = Join-Path $Logs "reportes"
New-Item -ItemType Directory -Force $reportes | Out-Null
$desde = (Get-Date).AddDays(-$Dias)
$problemas = @()
$informe = New-Object System.Collections.Generic.List[string]
$informe.Add(("Reporte de mantenimiento - {0:yyyy-MM-dd HH:mm} (ultimos {1} dias)" -f (Get-Date), $Dias))

$viejos = @(Get-ChildItem $Logs -Filter "*.gz" -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -lt (Get-Date).AddDays(-$DiasLogs) })
$viejos | Remove-Item
$informe.Add("")
$informe.Add("1. Limpieza de logs")
$informe.Add("   Archivos comprimidos de mas de $DiasLogs dias eliminados: $($viejos.Count)")
$monitoreo = Join-Path $Logs "monitoreo.log"
if (Test-Path $monitoreo) {
    $limite = (Get-Date).AddDays(-$DiasMonitoreo).ToString("yyyy-MM-dd")
    $lineas = @(Get-Content $monitoreo)
    $vigentes = @($lineas | Where-Object { $_.Substring(0, 10) -ge $limite })
    if ($vigentes.Count -lt $lineas.Count) { Set-Content $monitoreo $vigentes }
    $informe.Add("   Lineas de monitoreo.log con mas de $DiasMonitoreo dias eliminadas: $($lineas.Count - $vigentes.Count)")
}

$unidad = Get-PSDrive -Name (Split-Path $Respaldos -Qualifier).TrimEnd(":")
$libre = [int]($unidad.Free * 100 / ($unidad.Free + $unidad.Used))
$informe.Add("")
$informe.Add("2. Espacio en disco")
$informe.Add("   Unidad $($unidad.Name): $libre % libre ($([math]::Round($unidad.Free / 1GB, 1)) GB)")
if ($libre -lt $MinimoLibre) { $problemas += "disco con menos de $MinimoLibre % libre" }

$informe.Add("")
$informe.Add("3. Respaldos")
$ultimo = Get-ChildItem $Respaldos -Filter "*.zip" -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if (-not $ultimo) {
    $problemas += "no hay respaldos"
    $informe.Add("   No se encontro ningun respaldo")
} else {
    $horas = [math]::Round(((Get-Date) - $ultimo.LastWriteTime).TotalHours, 1)
    $esperado = ((Get-Content "$($ultimo.FullName).sha256" -TotalCount 1) -split "\s+")[0]
    $integro = $esperado -eq (Get-FileHash $ultimo.FullName -Algorithm SHA256).Hash.ToLower()
    $total = @(Get-ChildItem $Respaldos -Filter "*.zip").Count
    $informe.Add("   Ultimo respaldo: $($ultimo.Name) (hace $horas h, $([math]::Ceiling($ultimo.Length / 1KB)) KB)")
    $informe.Add("   Suma SHA-256: $(if ($integro) { 'correcta' } else { 'NO COINCIDE' }); respaldos guardados: $total")
    if ($horas -gt $MaximoHorasRespaldo) { $problemas += "el ultimo respaldo tiene mas de $MaximoHorasRespaldo horas" }
    if (-not $integro) { $problemas += "el ultimo respaldo esta danado" }
    $errores = @(Get-Content (Join-Path $Respaldos "respaldos.log") -ErrorAction SilentlyContinue | Where-Object { $_ -match " ERROR " -and $_.Substring(0, 10) -ge $desde.ToString("yyyy-MM-dd") })
    $informe.Add("   Respaldos fallidos en el periodo: $($errores.Count)")
}

$informe.Add("")
$informe.Add("4. Disponibilidad (monitoreo.log)")
$periodo = @(Get-Content $monitoreo -ErrorAction SilentlyContinue | Where-Object { $_.Substring(0, 10) -ge $desde.ToString("yyyy-MM-dd") })
if ($periodo.Count -gt 0) {
    $ok = @($periodo | Where-Object { $_ -match "^\S+ \S+ OK " }).Count
    $tiempos = @($periodo | ForEach-Object { if ($_ -match "tiempoMs=(\d+)") { [int]$Matches[1] } })
    $medida = $tiempos | Measure-Object -Average -Maximum
    $informe.Add(("   Verificaciones: {0}; OK: {1}; alertas: {2}; disponibilidad: {3:F2} %" -f $periodo.Count, $ok, ($periodo.Count - $ok), ($ok * 100.0 / $periodo.Count)))
    $informe.Add(("   Tiempo de respuesta de /salud: promedio {0:F0} ms, maximo {1} ms" -f $medida.Average, $medida.Maximum))
    if ($ok * 100.0 / $periodo.Count -lt 99) { $problemas += "disponibilidad menor a 99 %" }
} else {
    $informe.Add("   Sin verificaciones en el periodo")
}

$informe.Add("")
$informe.Add("5. Registro de la aplicacion (archivo actual inmobiliaria.json)")
$json = Join-Path $Logs "inmobiliaria.json"
if (Test-Path $json) {
    $inicio = [DateTimeOffset]::new($desde).ToUnixTimeMilliseconds()
    $eventos = @(Get-Content $json -Encoding UTF8 | ForEach-Object { $_ | ConvertFrom-Json } | Where-Object { $_.timestamp -ge $inicio })
    foreach ($g in ($eventos | Group-Object level | Sort-Object Name)) { $informe.Add("   $($g.Name): $($g.Count)") }
    $graves = @($eventos | Where-Object { $_.level -in "WARN", "ERROR" } | Group-Object { ($_.formattedMessage -split "`r?`n")[0] } | Sort-Object Count -Descending | Select-Object -First 5)
    foreach ($g in $graves) { $informe.Add("   [$($g.Group[0].level)] x$($g.Count) $($g.Name)") }
    $lentas = @($eventos | Where-Object { $_.formattedMessage -like "*RNF002*" }).Count
    $informe.Add("   Busquedas lentas (RNF002): $lentas")
    $auditoria = @($eventos | Where-Object { $_.loggerName -eq "AUDITORIA" })
    foreach ($accion in "LOGIN_FALLIDO", "CUENTA_BLOQUEADA", "ACCESO_DENEGADO") {
        $informe.Add("   $($accion): $(@($auditoria | Where-Object { $_.formattedMessage -like "accion=$accion *" }).Count)")
    }
    if (@($eventos | Where-Object { $_.level -eq "ERROR" }).Count -gt 0) { $problemas += "hay errores en el registro de la aplicacion" }
} else {
    $informe.Add("   No se encontro $json")
}

$informe.Add("")
$informe.Add($(if ($problemas.Count -eq 0) { "Resultado: SIN PROBLEMAS" } else { "Resultado: REVISAR - " + ($problemas -join "; ") }))
$archivo = Join-Path $reportes ("mantenimiento_{0:yyyyMMdd_HHmm}.txt" -f (Get-Date))
Set-Content $archivo $informe -Encoding UTF8
$nivel = if ($problemas.Count -eq 0) { "INFO " } else { "WARN " }
Add-Content (Join-Path $Logs "mantenimiento.log") ("{0:yyyy-MM-dd HH:mm:ss} {1} reporte={2} problemas={3}" -f (Get-Date), $nivel, (Split-Path $archivo -Leaf), $problemas.Count)
$informe | Write-Host
if ($problemas.Count -gt 0) { exit 1 }
