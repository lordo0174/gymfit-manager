; =============================================================================
;  Asistente de instalación de GymFit Manager 3.0 (Inno Setup 6)
;
;  Antes de compilarlo hay que tener en dist\windows (lo deja construir-windows.ps1):
;    GymFitManager.exe   -> lanzador creado con Launch4j
;    gymfit-manager.jar  -> JAR ejecutable firmado con jarsigner
;    runtime\            -> Java 21 reducido con jlink (librerías que necesita el JAR)
;
;  Compilar: abrir este fichero con Inno Setup Compiler y pulsar Build > Compile,
;  o desde la consola:  ISCC.exe empaquetado\innosetup\gymfit-setup.iss
;  Resultado: dist\GymFitManager-3.0-setup.exe
; =============================================================================

#define MiApp        "GymFit Manager"
#define MiVersion    "3.0"
#define MiEditor     "Dorin Daniel Radulescu Toea"
#define MiWeb        "https://github.com/lordo0174/gymfit-manager"
#define MiExe        "GymFitManager.exe"
#define Origen       "..\..\dist\windows"

[Setup]
; Identificador único: Windows lo usa para saber que es la misma aplicación al
; actualizarla o desinstalarla. No cambiarlo entre versiones.
AppId={{C44BF499-6BB6-4552-9020-372BD6AAF09D}
AppName={#MiApp}
AppVersion={#MiVersion}
AppVerName={#MiApp} {#MiVersion}
AppPublisher={#MiEditor}
AppPublisherURL={#MiWeb}
AppSupportURL={#MiWeb}/issues
AppUpdatesURL={#MiWeb}/releases
AppCopyright=(c) 2026 {#MiEditor}
VersionInfoVersion={#MiVersion}.0.0
VersionInfoDescription=Instalador de {#MiApp}

; Se instala en Program Files (64 bits) y se puede cambiar la ruta en el asistente
DefaultDirName={autopf}\{#MiApp}
DisableDirPage=no
DefaultGroupName={#MiApp}
DisableProgramGroupPage=no
AllowNoIcons=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
PrivilegesRequired=admin

; Páginas del asistente: bienvenida, licencia, carpeta, menú Inicio, tareas,
; resumen, progreso y fin
DisableWelcomePage=no
LicenseFile=licencia.txt
DisableReadyPage=no
DisableFinishedPage=no

; Aspecto
WizardStyle=modern
WizardImageFile=imagenes\asistente-100.bmp,imagenes\asistente-150.bmp,imagenes\asistente-200.bmp
WizardSmallImageFile=imagenes\asistente-pequena-100.bmp,imagenes\asistente-pequena-150.bmp,imagenes\asistente-pequena-200.bmp
SetupIconFile=..\icono\gymfit.ico
UninstallDisplayIcon={app}\{#MiExe}
UninstallDisplayName={#MiApp} {#MiVersion}

; Salida y compresión
OutputDir=..\..\dist
OutputBaseFilename=GymFitManager-{#MiVersion}-setup
Compression=lzma2/ultra64
SolidCompression=yes

; Si GymFit está abierto al instalar o desinstalar, se ofrece cerrarlo
CloseApplications=yes

[Languages]
Name: "spanish"; MessagesFile: "compiler:Languages\Spanish.isl"

[Tasks]
Name: "escritorio"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
; El .exe, el JAR firmado y las librerías (runtime de Java) van juntos en {app}
Source: "{#Origen}\{#MiExe}";            DestDir: "{app}"; Flags: ignoreversion
Source: "{#Origen}\gymfit-manager.jar";   DestDir: "{app}"; Flags: ignoreversion
Source: "{#Origen}\runtime\*";            DestDir: "{app}\runtime"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "..\icono\gymfit.ico";            DestDir: "{app}"; Flags: ignoreversion
Source: "licencia.txt";                   DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\LICENSE";                  DestDir: "{app}"; DestName: "LICENSE.txt"; Flags: ignoreversion

[Icons]
Name: "{group}\{#MiApp}";                       Filename: "{app}\{#MiExe}"; IconFilename: "{app}\gymfit.ico"
Name: "{group}\Licencia";                       Filename: "{app}\licencia.txt"
Name: "{group}\{cm:UninstallProgram,{#MiApp}}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\{#MiApp}";                 Filename: "{app}\{#MiExe}"; IconFilename: "{app}\gymfit.ico"; Tasks: escritorio

[Run]
; Casilla en la última página para abrir GymFit al terminar (con el usuario normal, no como administrador)
Filename: "{app}\{#MiExe}"; Description: "{cm:LaunchProgram,{#MiApp}}"; Flags: nowait postinstall skipifsilent runasoriginaluser
