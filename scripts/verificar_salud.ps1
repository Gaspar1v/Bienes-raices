param(
    [string]$Url = $(if ($env:BR_URL_SALUD) { $env:BR_URL_SALUD } else { "http://localhost:8080/inmobiliaria/salud" }),
    [string]$Registro = $(if ($env:BR_LOG_MONITOREO) { $env:BR_LOG_MONITOREO } else { "C:\bienes_raices\logs\monitoreo.log" })
)
New-Item -ItemType Directory -Force (Split-Path $Registro) | Out-Null
$reloj = [Diagnostics.Stopwatch]::StartNew()
try {
    $r = Invoke-WebRequest -Uri $Url -UseBasicParsing -TimeoutSec 10
    $codigo = [int]$r.StatusCode
    $cuerpo = $r.Content
} catch {
    $codigo = if ($_.Exception.Response) { [int]$_.Exception.Response.StatusCode } else { 0 }
    $cuerpo = $_.Exception.Message
}
$nivel = if ($codigo -eq 200) { "OK" } else { "ALERTA" }
Add-Content $Registro ("{0:yyyy-MM-dd HH:mm:ss} {1} codigo={2} tiempo={3}ms {4}" -f (Get-Date), $nivel, $codigo, $reloj.ElapsedMilliseconds, $cuerpo)
if ($nivel -ne "OK") { exit 1 }
