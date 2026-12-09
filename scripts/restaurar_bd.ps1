param(
    [Parameter(Mandatory = $true)] [string]$Archivo,
    [string]$Base = "bienes_raices_prueba",
    [string]$Credenciales = $(if ($env:BR_RESTAURAR_CNF) { $env:BR_RESTAURAR_CNF } else { "C:\bienes_raices\restaurar.cnf" }),
    [string]$MySqlBin = $(if ($env:BR_MYSQL_BIN) { $env:BR_MYSQL_BIN } else { "C:\Program Files\MySQL\MySQL Server 8.0\bin" }),
    [switch]$Produccion
)
$ErrorActionPreference = "Stop"
if ($Base -eq "bienes_raices" -and -not $Produccion) {
    throw "Para restaurar sobre la base de produccion agregue -Produccion; por defecto se restaura en bienes_raices_prueba"
}
$esperado = ((Get-Content "$Archivo.sha256" -TotalCount 1) -split "\s+")[0]
$real = (Get-FileHash $Archivo -Algorithm SHA256).Hash.ToLower()
if ($esperado -ne $real) { throw "La suma SHA-256 no coincide: el respaldo fue alterado o esta danado" }
Write-Host "Suma SHA-256 verificada: $real"

$mysql = Join-Path $MySqlBin "mysql.exe"
$temporal = Join-Path ([IO.Path]::GetTempPath()) ("restaurar_" + [guid]::NewGuid().ToString("N"))
Expand-Archive $Archivo $temporal
$reloj = [Diagnostics.Stopwatch]::StartNew()
try {
    $sql = (Get-ChildItem $temporal -Filter "*.sql" | Select-Object -First 1).FullName
    cmd /c "`"$mysql`" --defaults-extra-file=`"$Credenciales`" --default-character-set=utf8mb4 $Base < `"$sql`""
    if ($LASTEXITCODE -ne 0) { throw "mysql termino con codigo $LASTEXITCODE" }
} finally {
    Remove-Item $temporal -Recurse -Force
}
$tablas = & $mysql "--defaults-extra-file=$Credenciales" -N -e "SELECT table_name FROM information_schema.tables WHERE table_schema = '$Base' ORDER BY table_name"
$conteo = ($tablas | ForEach-Object { "SELECT '$_' AS tabla, COUNT(*) AS filas FROM ``$_``" }) -join " UNION ALL "
& $mysql "--defaults-extra-file=$Credenciales" --table -e $conteo $Base
Write-Host ("{0:yyyy-MM-dd HH:mm:ss} base {1} restaurada desde {2} en {3} ms ({4} tablas)" -f `
    (Get-Date), $Base, (Split-Path $Archivo -Leaf), $reloj.ElapsedMilliseconds, @($tablas).Count)
