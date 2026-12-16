# Compila el APK release desde la terminal.
# Uso:  powershell -ExecutionPolicy Bypass -File scripts\build_apk.ps1
#
# Gradle/Java 25 en Windows falla con "Unable to establish loopback connection"
# cuando la carpeta TEMP tiene espacios (p. ej. C:\Users\APP MOVILES\...).
# Por eso se usa una carpeta temporal sin espacios.

$ErrorActionPreference = 'Stop'
$raiz = Split-Path -Parent $PSScriptRoot
Set-Location $raiz

$tmp = 'C:\dev\gtmp'
New-Item -ItemType Directory -Force $tmp | Out-Null
$env:TEMP = $tmp
$env:TMP = $tmp
$env:JAVA_TOOL_OPTIONS = "-Djdk.net.unixdomain.tmpdir=$tmp -Djava.io.tmpdir=$tmp"

if (-not (Test-Path 'env.json')) {
    Write-Warning 'No existe env.json: el APK abrirá la pantalla "Falta configurar Supabase".'
    flutter build apk --release
} else {
    flutter build apk --release --dart-define-from-file=env.json
}

Write-Host "`nAPK: $raiz\build\app\outputs\flutter-apk\app-release.apk"
