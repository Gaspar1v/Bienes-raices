param(
    [string]$Destino = $(if ($env:BR_RESPALDOS) { $env:BR_RESPALDOS } else { "C:\respaldos\bienes_raices" }),
    [int]$Dias = 30,
    [string]$Base = "bienes_raices"
)
$ErrorActionPreference = "Stop"
if (-not $env:BR_RESPALDO_USER -or -not $env:BR_RESPALDO_PASSWORD) { throw "Defina BR_RESPALDO_USER y BR_RESPALDO_PASSWORD" }

New-Item -ItemType Directory -Force $Destino | Out-Null
$sql = Join-Path $Destino ("{0}_{1:yyyyMMdd_HHmmss}.sql" -f $Base, (Get-Date))
$env:MYSQL_PWD = $env:BR_RESPALDO_PASSWORD
try {
    & mysqldump --user=$env:BR_RESPALDO_USER --single-transaction --no-tablespaces --default-character-set=utf8mb4 --result-file=$sql $Base
    if ($LASTEXITCODE -ne 0) { throw "mysqldump terminó con código $LASTEXITCODE" }
} finally {
    Remove-Item Env:MYSQL_PWD -ErrorAction SilentlyContinue
}
Compress-Archive -Path $sql -DestinationPath "$sql.zip" -Force
Remove-Item $sql
(Get-FileHash "$sql.zip" -Algorithm SHA256).Hash | Set-Content "$sql.zip.sha256"
Get-ChildItem $Destino -Filter "$($Base)_*" | Where-Object { $_.LastWriteTime -lt (Get-Date).AddDays(-$Dias) } | Remove-Item
Add-Content (Join-Path $Destino "respaldos.log") ("{0:yyyy-MM-dd HH:mm:ss} respaldo correcto: {1}.zip" -f (Get-Date), $sql)
