param(
    [string]$Url = $(if ($env:BR_URL_SALUD) { $env:BR_URL_SALUD } else { "http://localhost:8080/inmobiliaria/salud" }),
    [string]$Registro = $(if ($env:BR_LOG_MONITOREO) { $env:BR_LOG_MONITOREO } else { "C:\bienes_raices\logs\monitoreo.log" }),
    [int]$LimiteRespuestaMs = 2000,
    [int]$LimiteBaseDatosMs = 1000,
    [int]$LimiteMemoria = 85,
    [int]$LimitePool = 80
)
New-Item -ItemType Directory -Force (Split-Path $Registro) | Out-Null
$motivos = @()
$reloj = [Diagnostics.Stopwatch]::StartNew()
try {
    $r = Invoke-WebRequest -Uri $Url -UseBasicParsing -TimeoutSec 15
    $codigo = [int]$r.StatusCode
    $cuerpo = $r.Content
} catch {
    $respuesta = $_.Exception.Response
    $codigo = if ($respuesta) { [int]$respuesta.StatusCode } else { 0 }
    $cuerpo = if ($codigo -eq 503) { (New-Object IO.StreamReader($respuesta.GetResponseStream())).ReadToEnd() } else { $null }
    $motivos += if ($codigo -eq 0) { "sin respuesta" } else { "codigo $codigo" }
}
$ms = $reloj.ElapsedMilliseconds
$datos = "codigo=$codigo tiempoMs=$ms"
if ($cuerpo) {
    $s = $cuerpo | ConvertFrom-Json
    $memoria = [int]($s.memoriaUsadaMb * 100 / $s.memoriaMaximaMb)
    $pool = if ($s.pool) { [int]($s.pool.activas * 100 / $s.pool.maximo) } else { 0 }
    $esperando = if ($s.pool) { $s.pool.esperando } else { 0 }
    $datos += " estado=$($s.estado) baseDatosMs=$($s.msBaseDatos) memoria=$memoria% pool=$pool% esperando=$esperando"
    if ($s.estado -ne "UP") { $motivos += "estado $($s.estado)" }
    if ($s.msBaseDatos -gt $LimiteBaseDatosMs) { $motivos += "base de datos lenta" }
    if ($memoria -gt $LimiteMemoria) { $motivos += "memoria alta" }
    if ($pool -ge $LimitePool -or $esperando -gt 0) { $motivos += "pool saturado" }
}
if ($ms -gt $LimiteRespuestaMs) { $motivos += "respuesta lenta" }
$nivel = if ($motivos.Count -eq 0) { "OK" } else { "ALERTA" }
$linea = "{0:yyyy-MM-dd HH:mm:ss} {1,-6} {2}" -f (Get-Date), $nivel, $datos
if ($motivos.Count -gt 0) { $linea += " motivo=""$($motivos -join ', ')""" }
Add-Content $Registro $linea
if ($nivel -ne "OK") { exit 1 }
