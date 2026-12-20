# =============================================================================
#  Construye la distribución de Windows de GymFit Manager, paso a paso:
#    1. JAR ejecutable con Maven (clases + FXML + CSS + JavaFX)    -> target\gymfit-manager.jar
#    2. Firma del JAR con jarsigner                                -> dist\gymfit-manager.jar
#    3. Runtime de Java 21 reducido con jlink                      -> dist\windows\runtime
#    4. Lanzador .exe con Launch4j                                 -> dist\windows\GymFitManager.exe
#    5. Asistente de instalación con Inno Setup                    -> dist\GymFitManager-3.0-setup.exe
#
#  Uso (desde la raíz del repositorio):
#    powershell -ExecutionPolicy Bypass -File empaquetado\construir-windows.ps1
#
#  La contraseña del keystore se toma de la variable de entorno GYMFIT_KS_PASS, del
#  fichero gymfit-clave.txt que deja crear-keystore.ps1 o, si no hay ninguno, se pide.
# =============================================================================
param(
    [string]$Jdk       = "$env:USERPROFILE\.jdks\ms-21.0.10",
    [string]$Launch4j  = "$env:USERPROFILE\tools\launch4j",
    [string]$InnoSetup = "$env:LOCALAPPDATA\Programs\Inno Setup 6",
    [string]$Keystore  = "$env:USERPROFILE\.keystores\gymfit.p12",
    [string]$Alias     = "gymfit"
)
$ErrorActionPreference = "Stop"
$raiz = Split-Path $PSScriptRoot -Parent
Set-Location $raiz

function Paso([string]$texto) { Write-Host "`n==== $texto ====" -ForegroundColor Cyan }
function Comprobar([string]$que) { if ($LASTEXITCODE -ne 0) { throw "Ha fallado: $que (código $LASTEXITCODE)" } }

foreach ($ruta in "$Jdk\bin\jlink.exe", "$Launch4j\launch4jc.exe", "$InnoSetup\ISCC.exe", $Keystore) {
    if (-not (Test-Path $ruta)) { throw "No se encuentra $ruta (revisa los parámetros del script)" }
}

if (-not $env:GYMFIT_KS_PASS) {
    $ficheroClave = Join-Path (Split-Path $Keystore) "gymfit-clave.txt"
    if (Test-Path $ficheroClave) {
        $env:GYMFIT_KS_PASS = (Get-Content $ficheroClave -Raw).Trim()
    } else {
        $segura = Read-Host "Contraseña del keystore $Keystore" -AsSecureString
        $env:GYMFIT_KS_PASS = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
            [Runtime.InteropServices.Marshal]::SecureStringToBSTR($segura))
    }
}

# -----------------------------------------------------------------------------
Paso "1/5  JAR ejecutable (Maven, perfil multiplataforma)"
$env:JAVA_HOME = $Jdk
# Usa los certificados de Windows para descargar de Maven Central (evita errores PKIX
# cuando hay un antivirus o un proxy que inspecciona HTTPS)
$env:MAVEN_OPTS = "-Djavax.net.ssl.trustStoreType=Windows-ROOT"
# Sin "clean": si IntelliJ tiene el proyecto abierto, también escribe en target\ y el
# clean falla al borrar carpetas que está usando. El JAR se vuelve a generar igualmente.
if (Test-Path target\gymfit-manager.jar) { Remove-Item target\gymfit-manager.jar }
& .\mvnw.cmd -q -B -Pmultiplataforma package
Comprobar "mvnw package"

# -----------------------------------------------------------------------------
Paso "2/5  Firma digital (jarsigner)"
New-Item -ItemType Directory -Force dist | Out-Null
& "$Jdk\bin\jarsigner.exe" `
    -keystore $Keystore -storetype PKCS12 -storepass:env GYMFIT_KS_PASS `
    -signedjar dist\gymfit-manager.jar `
    target\gymfit-manager.jar $Alias
Comprobar "jarsigner"
& "$Jdk\bin\jarsigner.exe" -verify dist\gymfit-manager.jar
Comprobar "jarsigner -verify"

# -----------------------------------------------------------------------------
Paso "3/5  Runtime de Java 21 con jlink"
if (Test-Path dist\windows) { Remove-Item -Recurse -Force dist\windows }
# Módulos que pide jdeps para el JAR + jdk.localedata (fechas y orden alfabético en español)
& "$Jdk\bin\jlink.exe" `
    --add-modules java.base,java.desktop,java.scripting,jdk.jfr,jdk.unsupported,jdk.localedata `
    --include-locales=es,en `
    --strip-debug --no-header-files --no-man-pages `
    --output dist\windows\runtime
Comprobar "jlink"
Copy-Item dist\gymfit-manager.jar dist\windows\

# -----------------------------------------------------------------------------
Paso "4/5  Ejecutable .exe con Launch4j"
& "$Launch4j\launch4jc.exe" empaquetado\launch4j\gymfit-launch4j.xml
Comprobar "launch4jc"

# -----------------------------------------------------------------------------
Paso "5/5  Asistente de instalación con Inno Setup"
& "$InnoSetup\ISCC.exe" /Qp empaquetado\innosetup\gymfit-setup.iss
Comprobar "ISCC"

Write-Host "`nListo:" -ForegroundColor Green
Get-ChildItem dist\gymfit-manager.jar, dist\windows\GymFitManager.exe, dist\*.exe |
    Format-Table @{n = "Fichero"; e = { Resolve-Path -Relative $_.FullName } }, @{n = "MB"; e = { [math]::Round($_.Length / 1MB, 1) } }
