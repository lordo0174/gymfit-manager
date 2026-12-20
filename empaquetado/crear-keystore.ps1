# Crea (una sola vez) el almacén de claves con el que se firma el JAR.
# El keystore y su contraseña se guardan FUERA del repositorio, en %USERPROFILE%\.keystores.
#
#   powershell -ExecutionPolicy Bypass -File empaquetado\crear-keystore.ps1
#
param(
    [string]$Jdk = "$env:USERPROFILE\.jdks\ms-21.0.10",
    [string]$Keystore = "$env:USERPROFILE\.keystores\gymfit.p12",
    [string]$Alias = "gymfit"
)
$ErrorActionPreference = "Stop"

if (Test-Path $Keystore) {
    Write-Host "Ya existe $Keystore; no se crea otro."
    exit 0
}
New-Item -ItemType Directory -Force (Split-Path $Keystore) | Out-Null

# Contraseña aleatoria de 24 caracteres, guardada en un fichero junto al keystore
$caracteres = [char[]]'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789'
$bytes = New-Object byte[] 24
[System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
$clave = -join ($bytes | ForEach-Object { $caracteres[$_ % $caracteres.Length] })
$ficheroClave = Join-Path (Split-Path $Keystore) "gymfit-clave.txt"
Set-Content -Path $ficheroClave -Value $clave -Encoding ascii -NoNewline
$env:GYMFIT_KS_PASS = $clave

# Par de claves DSA de 2048 bits y certificado autofirmado válido 10 años.
# Con DSA, jarsigner genera META-INF\GYMFIT.SF y META-INF\GYMFIT.DSA.
& "$Jdk\bin\keytool.exe" -genkeypair `
    -alias $Alias `
    -keyalg DSA -keysize 2048 -sigalg SHA256withDSA `
    -validity 3650 `
    -storetype PKCS12 -keystore $Keystore `
    -storepass:env GYMFIT_KS_PASS `
    -dname "CN=Dorin Daniel Radulescu Toea, OU=2 DAM, O=GymFit Manager, C=ES"
if ($LASTEXITCODE -ne 0) { throw "keytool ha fallado" }

& "$Jdk\bin\keytool.exe" -list -v -keystore $Keystore -storepass:env GYMFIT_KS_PASS |
    Select-String "Nombre de alias|Alias name|Propietario|Owner|Algoritmo|algorithm|Válido|Valid|SHA256:"
Write-Host "`nKeystore: $Keystore"
Write-Host "Contraseña guardada en: $ficheroClave (no la subas al repositorio)"
