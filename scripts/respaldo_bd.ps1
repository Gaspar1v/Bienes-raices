param(
    [string]$Destino = $(if ($env:BR_RESPALDOS) { $env:BR_RESPALDOS } else { "C:\bienes_raices\respaldos" }),
    [string]$Credenciales = $(if ($env:BR_RESPALDO_CNF) { $env:BR_RESPALDO_CNF } else { "C:\bienes_raices\respaldo.cnf" }),
    [string]$MySqlBin = $(if ($env:BR_MYSQL_BIN) { $env:BR_MYSQL_BIN } else { "C:\Program Files\MySQL\MySQL Server 8.0\bin" }),
    [string]$Base = "bienes_raices",
    [int]$Dias = 30
)
$ErrorActionPreference = "Stop"
New-Item -ItemType Directory -Force $Destino | Out-Null
$registro = Join-Path $Destino "respaldos.log"

function Write-Registro([string]$Nivel, [string]$Mensaje) {
    Add-Content $registro ("{0:yyyy-MM-dd HH:mm:ss} {1,-5} {2}" -f (Get-Date), $Nivel, $Mensaje)
}

$sql = Join-Path $Destino ("{0}_{1:yyyyMMdd_HHmmss}.sql" -f $Base, (Get-Date))
$reloj = [Diagnostics.Stopwatch]::StartNew()
try {
    if (-not (Test-Path $Credenciales)) { throw "No existe el archivo de credenciales $Credenciales" }
    & (Join-Path $MySqlBin "mysqldump.exe") "--defaults-extra-file=$Credenciales" --single-transaction --no-tablespaces `
        --skip-triggers --default-character-set=utf8mb4 "--result-file=$sql" $Base
    if ($LASTEXITCODE -ne 0) { throw "mysqldump termino con codigo $LASTEXITCODE" }
    if (-not (Select-String -Path $sql -Pattern "-- Dump completed" -SimpleMatch -Quiet)) { throw "El respaldo quedo incompleto" }
    $tablas = (Select-String -Path $sql -Pattern "CREATE TABLE" -SimpleMatch).Count
    Compress-Archive -Path $sql -DestinationPath "$sql.zip" -Force
    Remove-Item $sql
    $hash = (Get-FileHash "$sql.zip" -Algorithm SHA256).Hash.ToLower()
    Set-Content "$sql.zip.sha256" ("{0}  {1}" -f $hash, (Split-Path "$sql.zip" -Leaf)) -Encoding ascii
    $antiguos = @(Get-ChildItem $Destino -Filter "$($Base)_*" | Where-Object { $_.LastWriteTime -lt (Get-Date).AddDays(-$Dias) })
    $antiguos | Remove-Item
    Write-Registro "INFO" ("respaldo={0}.zip tablas={1} tamanoKb={2} duracionMs={3} sha256={4} eliminados={5}" -f `
        (Split-Path $sql -Leaf), $tablas, [math]::Ceiling((Get-Item "$sql.zip").Length / 1KB), $reloj.ElapsedMilliseconds, `
        $hash.Substring(0, 16), $antiguos.Count)
} catch {
    Remove-Item $sql -ErrorAction SilentlyContinue
    Write-Registro "ERROR" $_.Exception.Message
    exit 1
}
