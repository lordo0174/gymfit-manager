# GymFit Manager 3.0 · Distribución

<img src="empaquetado/icono/gymfit.png" alt="Icono de GymFit Manager" width="96" align="right">

**Alumno:** Dorin Daniel Radulescu Toea  
**Módulo:** Desarrollo de Interfaces (2.º DAM) · Tarea de distribución de aplicaciones  
**Punto de partida:** la pantalla de alta de socios rediseñada en la Tarea 6-7 (JavaFX + FXML de Scene Builder, [repositorio de la T6-7](https://github.com/lordo0174/DI_T67_Radulescu_Toea_Daniel)).

La cadena GymFit quiere instalar GymFit Manager en los ordenadores de recepción. Este repositorio tiene todo lo necesario
para distribuirlo: el JAR ejecutable firmado, el lanzador `.exe` hecho con Launch4j, el asistente de instalación de
Inno Setup y el paquete `.deb` para Linux, con los scripts para volver a generarlos.

## Descargas

| Qué | Fichero | Enlace |
|---|---|---|
| **Instalador de Windows** (x64, lleva Java incluido) | `GymFitManager-3.0-setup.exe` (27,3 MB) | [Descargar](https://github.com/lordo0174/gymfit-manager/releases/download/v3.0/GymFitManager-3.0-setup.exe) |
| Paquete de Linux (Debian/Ubuntu x64) | `gymfit-manager_3.0-1_amd64.deb` (9,8 MB) | [Descargar](https://github.com/lordo0174/gymfit-manager/releases/download/v3.0/gymfit-manager_3.0-1_amd64.deb) |
| **JAR ejecutable firmado** (Windows y Linux, necesita Java 21) | `gymfit-manager.jar` (10,5 MB) | [dist/gymfit-manager.jar](dist/gymfit-manager.jar) |

Todas las versiones: [GitHub Releases](https://github.com/lordo0174/gymfit-manager/releases).

## Índice

1. [JAR ejecutable](#1-jar-ejecutable)
2. [Firma digital con jarsigner](#2-firma-digital-con-jarsigner)
3. [Ejecutable EXE con Launch4j](#3-ejecutable-exe-con-launch4j)
4. [Asistente de instalación con Inno Setup](#4-asistente-de-instalación-con-inno-setup)
5. [Paquete DEB para Linux](#5-paquete-deb-para-linux)
6. [Distribución y prueba](#6-distribución-y-prueba)
7. [Cómo volver a generarlo todo](#7-cómo-volver-a-generarlo-todo)
8. [Estructura del repositorio](#8-estructura-del-repositorio)
9. [Uso de IA](#9-uso-de-ia)

```
 código + FXML ──► 1. JAR ejecutable ──► 2. JAR firmado ──┬─► 3. GymFitManager.exe ─┐
   (Maven)          (maven-shade)         (jarsigner)     │   (Launch4j)            ├─► 4. GymFitManager-3.0-setup.exe
                                                          │   runtime de Java 21 ───┘      (Inno Setup)
                                                          │   (jlink)
                                                          └─► 5. gymfit-manager_3.0-1_amd64.deb (checkinstall)
```

---

## 1. JAR ejecutable

El proyecto es Maven, así que el JAR se exporta con el plugin **maven-shade**, que mete en un único JAR
(«fat JAR»):

- las clases de la aplicación,
- los ficheros de la interfaz: `alta-socio.fxml` (Scene Builder), `estilos.css` y los iconos,
- las librerías de JavaFX que hacen falta (`javafx-base`, `javafx-graphics`, `javafx-controls` y `javafx-fxml`)
  con sus librerías nativas (`.dll` de Windows y `.so` de Linux),
- y el `MANIFEST.MF` con la **clase que tiene el método `main`**:

```
Manifest-Version: 1.0
Main-Class: es.medac.lordo0174.gymfit.Launcher
Implementation-Title: GymFit Manager
Implementation-Version: 3.0
Implementation-Vendor: Dorin Daniel Radulescu Toea
```

**¿Por qué `Launcher` y no `GymFitApp`?** Si la clase principal de un JAR extiende de
`javafx.application.Application` y JavaFX va dentro del JAR (en el *classpath*, no como módulos), Java no arranca y
dice *«JavaFX runtime components are missing»*. Por eso he añadido
[`Launcher.java`](src/main/java/es/medac/lordo0174/gymfit/Launcher.java), una clase que no extiende de nada y cuyo
`main` solo llama a `GymFitApp.main(args)`.

Configuración en el [`pom.xml`](pom.xml):

```xml
<plugin>
    <groupId>org.apache.maven.plugins</groupId>
    <artifactId>maven-shade-plugin</artifactId>
    <version>3.6.0</version>
    ...
    <transformer implementation="org.apache.maven.plugins.shade.resource.ManifestResourceTransformer">
        <mainClass>es.medac.lordo0174.gymfit.Launcher</mainClass>
    </transformer>
</plugin>
```

El perfil `multiplataforma` añade también las librerías nativas de JavaFX para Linux. Así el **mismo JAR firmado**
sirve para el instalador de Windows y para el paquete DEB. (Va en un perfil porque, si estuviera siempre, IntelliJ vería
dos módulos `javafx.graphics` al ejecutar la app con `javafx:run`.)

**Cómo generarlo**

- En IntelliJ: panel *Maven* › *Profiles* › marcar **multiplataforma** › *Lifecycle* › doble clic en **package**.
- Desde la consola:

  ```powershell
  .\mvnw.cmd -Pmultiplataforma package
  ```

Sale `target/gymfit-manager.jar`. Para probarlo (hace falta Java 21):

```powershell
java -jar target\gymfit-manager.jar
```

> La consola muestra un aviso de JavaFX, *«Unsupported JavaFX configuration: classes were loaded from 'unnamed
> module'»*. Sale siempre que JavaFX va en el classpath en vez de como módulo y no afecta al funcionamiento.

---

## 2. Firma digital con jarsigner

### Conceptos

| Concepto | Qué es |
|---|---|
| **Keystore** (almacén de claves) | Fichero protegido con contraseña que guarda las claves privadas y sus certificados. Aquí es `gymfit.p12`, en formato PKCS12. Quien tiene el keystore y su contraseña puede firmar en nombre del autor: por eso **no se sube al repositorio**. |
| **Alias** | Nombre con el que se identifica cada par de claves (clave privada + certificado) dentro del keystore, porque un keystore puede guardar varios. Aquí el alias es `gymfit`, y es lo que se le pasa a `jarsigner` para elegir con qué clave firmar. |
| **Fichero `.SF`** (*Signature File*) | `META-INF/GYMFIT.SF`. Lista cada fichero del JAR con el resumen (hash SHA-384) de su entrada en el `MANIFEST.MF`, más el resumen del manifiesto entero. Toma el nombre del alias en mayúsculas. |
| **Fichero `.DSA`** (bloque de firma) | `META-INF/GYMFIT.DSA`. Contiene la **firma digital del `.SF`** hecha con la clave privada y el **certificado** con la clave pública para comprobarla. La extensión indica el algoritmo de la clave: `.DSA` porque la clave es DSA (con una clave RSA sería `.RSA` y con una de curva elíptica, `.EC`). |
| `MANIFEST.MF` | Al firmar, jarsigner añade el hash SHA-384 de **cada** fichero del JAR. Si alguien cambia un solo byte de una clase, el hash deja de coincidir y la verificación falla. |

La cadena de comprobación queda así: **fichero → hash en `MANIFEST.MF` → hash en `GYMFIT.SF` → firma en `GYMFIT.DSA`**.

### 2.1 Crear el keystore (una sola vez)

[`empaquetado/crear-keystore.ps1`](empaquetado/crear-keystore.ps1) genera una contraseña aleatoria, la guarda en
`%USERPROFILE%\.keystores\gymfit-clave.txt` (fuera del repositorio) y ejecuta `keytool`:

```powershell
keytool -genkeypair -alias gymfit `
        -keyalg DSA -keysize 2048 -sigalg SHA256withDSA -validity 3650 `
        -storetype PKCS12 -keystore $env:USERPROFILE\.keystores\gymfit.p12 `
        -storepass:env GYMFIT_KS_PASS `
        -dname "CN=Dorin Daniel Radulescu Toea, OU=2 DAM, O=GymFit Manager, C=ES"
```

```
Generando par de claves DSA de 2.048 bits para certificado autofirmado (SHA256withDSA) con una validez de 3.650 días
        para: CN=Dorin Daniel Radulescu Toea, OU=2 DAM, O=GymFit Manager, C=ES
Nombre de Alias: gymfit
Nombre del algoritmo de firma: SHA256withDSA
Algoritmo de clave pública de asunto: Clave DSA de 2048 bits
```

### 2.2 Firmar el JAR

```powershell
jarsigner -keystore $env:USERPROFILE\.keystores\gymfit.p12 -storetype PKCS12 `
          -storepass:env GYMFIT_KS_PASS `
          -signedjar dist\gymfit-manager.jar `
          target\gymfit-manager.jar gymfit
```

La contraseña nunca se escribe en el comando ni en ningún fichero del repositorio: `-storepass:env` la lee de la
variable de entorno `GYMFIT_KS_PASS`.

### 2.3 Comprobar la firma

```powershell
jarsigner -verify -verbose -certs dist\gymfit-manager.jar
```

```
sm    254976 Thu Oct 15 10:20:10 CEST 2026 glass.dll
      X.509, CN=Dorin Daniel Radulescu Toea, OU=2 DAM, O=GymFit Manager, C=ES
      Signature algorithm: SHA256withDSA, 2048-bit key
      [certificate is valid from 20/12/26, 18:44 to 17/12/36, 18:44]
...
  s = signature was verified
  m = entry is listed in manifest

- Signed by "CN=Dorin Daniel Radulescu Toea, OU=2 DAM, O=GymFit Manager, C=ES"
    Digest algorithm: SHA-384
    Signature algorithm: SHA256withDSA, 2048-bit key

jar verified.

Warning:
This jar contains entries whose signer certificate is self-signed.
This jar contains signatures that do not include a timestamp. ...
```

Las **5.823 entradas** del JAR salen con `sm` (firma verificada y entrada en el manifiesto) y dentro de `META-INF`
están los dos ficheros de la firma:

```
META-INF/MANIFEST.MF
META-INF/GYMFIT.SF
META-INF/GYMFIT.DSA
```

Los avisos son normales en un proyecto de clase:

- **Certificado autofirmado:** lo he creado yo con `keytool` y no lo ha firmado una autoridad de certificación (CA),
  así que Java no puede comprobar quién soy, solo que el JAR no se ha modificado desde que lo firmé. Para distribuirlo
  de verdad habría que comprar un certificado de firma de código a una CA.
- **Sin sello de tiempo:** con `-tsa http://timestamp.digicert.com` la firma seguiría siendo válida aunque el
  certificado caduque (en 2036).

### 2.4 Qué NO se sube al repositorio

El keystore y la contraseña están en `%USERPROFILE%\.keystores\`, fuera del repositorio, y además el
[`.gitignore`](.gitignore) bloquea cualquier `*.jks`, `*.p12`, `*.pfx`, `*.keystore`, `firma.properties` y
`*clave*.txt` por si se copiaran dentro por error.

---

## 3. Ejecutable EXE con Launch4j

Launch4j 3.50 crea `GymFitManager.exe`, un lanzador nativo de Windows con el icono de la app que busca Java y ejecuta el
JAR firmado. La configuración está en
[`empaquetado/launch4j/gymfit-launch4j.xml`](empaquetado/launch4j/gymfit-launch4j.xml) y se abre con `launch4j.exe`
(*File › Open*).

| Pestaña | Campo | Valor | Por qué |
|---|---|---|---|
| Basic | **Output file** (carpeta de salida) | `dist\windows\GymFitManager.exe` | Carpeta donde se junta todo lo que copiará el instalador |
| Basic | **Jar** | `gymfit-manager.jar` + *Don't wrap the jar, launch only* | El `.exe` no mete el JAR dentro: lanza el JAR firmado que está a su lado, así la firma se puede comprobar sobre el JAR original |
| Basic | **Icon** | `empaquetado\icono\gymfit.ico` | Icono de 16 a 256 px |
| Basic | Change dir | `.` | Trabaja en la carpeta del `.exe` |
| **Header** | **Header type** | **GUI** | Aplicación con ventana: no abre una consola negra |
| Single instance | Mutex name | `GymFitManager-3` | Si ya está abierta, trae la ventana al frente en vez de abrir otra |
| **JRE** | JRE paths | `runtime;%JAVA_HOME%;%PATH%` | Primero el Java que instala el asistente; si no está, el del sistema |
| **JRE** | **Min JRE version** | **21** | La app está compilada para Java 21 |
| JRE | 64-Bit required | Sí | El runtime y las librerías nativas de JavaFX son de 64 bits |
| Version Info | Versión, descripción, copyright… | `3.0.0.0`, «GymFit Manager - Alta de socios» | Se ve en *Propiedades › Detalles* del `.exe` |
| Messages | Mensajes de error | En español | Lo que ve el recepcionista si falta Java |

Al pulsar **Build wrapper** (el engranaje) el log dice `Successfully created ...\dist\windows\GymFitManager.exe`.

| Basic | Header |
|---|---|
| ![Launch4j, pestaña Basic](docs/capturas/launch4j-0-basic.png) | ![Launch4j, pestaña Header con GUI marcado](docs/capturas/launch4j-2-header.png) |
| **JRE** | **Version Info** |
| ![Launch4j, pestaña JRE con la versión mínima 21](docs/capturas/launch4j-4-jre.png) | ![Launch4j, pestaña Version Info](docs/capturas/launch4j-7-version-info.png) |
| Single instance | Messages |
| ![Launch4j, pestaña Single instance](docs/capturas/launch4j-3-single-instance.png) | ![Launch4j, pestaña Messages](docs/capturas/launch4j-8-messages.png) |

### Java incluido (runtime de jlink)

Un ordenador de recepción recién instalado no tiene Java 21. Para que el `.exe` funcione igualmente, el script de
construcción crea con **jlink** un Java 21 reducido solo con los módulos que necesita la app (los calcula `jdeps`):

```powershell
jlink --add-modules java.base,java.desktop,java.scripting,jdk.jfr,jdk.unsupported,jdk.localedata `
      --include-locales=es,en --strip-debug --no-header-files --no-man-pages `
      --output dist\windows\runtime
```

`jdk.localedata` con el idioma `es` hace falta para las fechas y el orden alfabético en español. La carpeta `runtime`
son las librerías que el asistente copia junto al `.exe` y al JAR.

Si se ejecuta el `.exe` sin la carpeta `runtime` en un equipo que solo tiene Java 8, Launch4j no lo usa porque no
llega a la versión mínima y muestra el mensaje configurado:

![Aviso de Launch4j cuando no hay Java 21](docs/capturas/launch4j-sin-java21.png)

---

## 4. Asistente de instalación con Inno Setup

El script es [`empaquetado/innosetup/gymfit-setup.iss`](empaquetado/innosetup/gymfit-setup.iss) (Inno Setup 6.7).

**Ficheros que copia** (todo junto en la carpeta de instalación):

```
C:\Program Files\GymFit Manager\
├── GymFitManager.exe      ← lanzador de Launch4j
├── gymfit-manager.jar     ← JAR firmado
├── runtime\               ← librerías: Java 21 reducido con jlink
├── gymfit.ico
├── licencia.txt           ← licencia en español (la que enseña el asistente)
├── LICENSE.txt            ← licencia MIT original
└── unins000.exe / .dat    ← desinstalador (lo crea Inno Setup)
```

**Datos de la aplicación y opciones**

| Sección / directiva | Valor | Para qué |
|---|---|---|
| `AppName`, `AppVersion`, `AppPublisher`, `AppPublisherURL` | GymFit Manager, 3.0, Dorin Daniel Radulescu Toea, enlace al repositorio | Se ven en el asistente y en *Aplicaciones instaladas* de Windows |
| `AppId` | `{C44BF499-6BB6-4552-9020-372BD6AAF09D}` | Identifica la app al actualizar o desinstalar |
| `DefaultDirName` | `{autopf}\GymFit Manager` | **Program Files** (64 bits) |
| `DisableDirPage=no` | | Página para **elegir la ruta de instalación** (botón *Examinar…*) |
| `LicenseFile` | `licencia.txt` | Página de **licencia**: hay que aceptarla para seguir |
| `PrivilegesRequired=admin` | | Escribir en Program Files necesita permisos de administrador (aviso de UAC) |
| `ArchitecturesInstallIn64BitMode` | `x64compatible` | Instala en `C:\Program Files` y no en `Program Files (x86)` |
| `WizardStyle=modern`, `WizardImageFile`, `SetupIconFile` | Imágenes e icono propios | Aspecto del asistente |
| `[Languages]` | `Spanish.isl` | Asistente en español |
| `[Tasks]` | Acceso directo en el escritorio | Casilla opcional |
| `[Icons]` | Menú Inicio: GymFit Manager, Licencia y Desinstalar | |
| `[Run]` con `postinstall` | «Ejecutar GymFit Manager» | Casilla en la última página (se abre como usuario normal, no como administrador) |
| `OutputBaseFilename`, `Compression` | `GymFitManager-3.0-setup`, `lzma2/ultra64` | Un solo `.exe` de 27,3 MB |

Se compila abriendo el `.iss` con **Inno Setup Compiler** y pulsando *Build › Compile* (Ctrl+F9), o con
`ISCC.exe empaquetado\innosetup\gymfit-setup.iss`. Sale `dist\GymFitManager-3.0-setup.exe`.

![Inno Setup Compiler con el script compilado](docs/capturas/inno-1-compilador.png)

### Páginas del asistente

Capturas del asistente instalando GymFit Manager (prueba del apartado 6). Antes de la primera página Windows pide
permiso de administrador (UAC), porque se instala en Program Files.

| 1. Bienvenida | 2. Licencia (hay que aceptarla) |
|---|---|
| ![Bienvenida](docs/capturas/asistente-1-bienvenida.png) | ![Licencia](docs/capturas/asistente-2-licencia.png) |
| **3. Elegir la ruta de instalación** (por defecto, Program Files) | **4. Tareas adicionales** |
| ![Carpeta de destino con el botón Examinar](docs/capturas/asistente-3-carpeta.png) | ![Acceso directo en el escritorio](docs/capturas/asistente-4-tareas.png) |
| **5. Resumen antes de instalar** | **6. Progreso de la instalación** |
| ![Listo para instalar](docs/capturas/asistente-5-listo.png) | ![Barra de progreso extrayendo el runtime](docs/capturas/asistente-6-progreso.png) |
| **7. Fin, con la casilla para abrir la app** | |
| ![Completando la instalación](docs/capturas/asistente-7-fin.png) | |

Entre la 3 y la 4 está también la página para elegir la carpeta del menú Inicio (`DisableProgramGroupPage=no`).

---

## 5. Paquete DEB para Linux

No tengo Linux instalado, así que he generado y probado el paquete en un **contenedor de Docker con Ubuntu 24.04**
(un Ubuntu limpio que se crea y se borra en cada prueba). Los ficheros están en
[`empaquetado/linux/`](empaquetado/linux):

| Fichero | Se instala en | Qué es |
|---|---|---|
| `dist/gymfit-manager.jar` | `/opt/gymfit-manager/gymfit-manager.jar` | El mismo JAR firmado (lleva JavaFX para Linux) |
| [`gymfit-manager`](empaquetado/linux/gymfit-manager) | `/usr/bin/gymfit-manager` | Script que lanza `java -jar` |
| [`gymfit.conf`](empaquetado/linux/gymfit.conf) | `/etc/gymfit-manager/gymfit.conf` | Opciones de Java. Al estar en `/etc` es un *conffile*: `remove` lo conserva y `purge` lo borra |
| [`gymfit-manager.desktop`](empaquetado/linux/gymfit-manager.desktop) | `/usr/share/applications/` | Entrada en el menú de aplicaciones |
| `empaquetado/icono/gymfit.png` | `/usr/share/pixmaps/gymfit-manager.png` | Icono |
| `LICENSE` | `/usr/share/doc/gymfit-manager/copyright` | Licencia |

### 5.1 Crear el paquete con checkinstall

`checkinstall` ejecuta `make install` con el [`Makefile`](empaquetado/linux/Makefile), apunta qué ficheros se copian y
con eso crea el `.deb`. El script es [`crear-deb.sh`](empaquetado/linux/crear-deb.sh):

```bash
checkinstall -D -y --install=no --fstrans=no \
    --pkgname=gymfit-manager --pkgversion=3.0 --pkgrelease=1 --pkgarch=amd64 \
    --pkglicense=MIT --pkggroup=misc \
    --pkgsource=https://github.com/lordo0174/gymfit-manager \
    --maintainer="Dorin Daniel Radulescu Toea" \
    --requires="openjdk-21-jre \| java21-runtime, libgtk-3-0t64 \| libgtk-3-0" \
    --backup=no --nodoc --deldoc=yes --deldesc=yes --delspec=yes \
    make install
```

- En Ubuntu/Debian: `sudo sh empaquetado/linux/crear-deb.sh`
- Desde Windows con Docker (lo que he hecho yo), en la raíz del repositorio:

  ```powershell
  docker run --rm -v "${PWD}:/repo" -w /repo ubuntu:24.04 sh empaquetado/linux/crear-deb.sh
  ```

Resultado (`dpkg-deb --info dist/gymfit-manager_3.0-1_amd64.deb`):

```
 Package: gymfit-manager
 Version: 3.0-1
 Architecture: amd64
 Maintainer: Dorin Daniel Radulescu Toea
 Installed-Size: 10792
 Depends: openjdk-21-jre | java21-runtime, libgtk-3-0t64 | libgtk-3-0
 Section: misc
 Description: GymFit Manager: alta de socios para la recepción de los gimnasios GymFit.
  Aplicación de escritorio JavaFX (DI, Temas 6-8). Necesita Java 21.
```

Las dependencias son Java 21 y GTK 3 (JavaFX dibuja las ventanas con GTK en Linux). Ubuntu 24.04 llama al paquete de
GTK `libgtk-3-0t64` y Debian 12 `libgtk-3-0`; con la barra `|` vale cualquiera de los dos.

### 5.2 Comandos para instalar, desinstalar, limpiar y purgar

| Acción | Comando | Qué hace |
|---|---|---|
| **Instalar** | `sudo dpkg -i gymfit-manager_3.0-1_amd64.deb` | Instala el paquete. `dpkg` no descarga dependencias: si falta Java 21 o GTK, lo deja a medio configurar y lo avisa |
| Completar dependencias | `sudo apt-get install -f` | Descarga e instala las dependencias que faltan y termina de configurar GymFit Manager (también se puede instalar todo de una vez con `sudo apt-get install ./gymfit-manager_3.0-1_amd64.deb`) |
| **Desinstalar** | `sudo apt-get remove gymfit-manager` | Borra el programa, pero **conserva la configuración** (`/etc/gymfit-manager/gymfit.conf`). El paquete queda en estado `rc` |
| **Limpiar** | `sudo apt-get clean` | Vacía la caché de paquetes descargados (`/var/cache/apt/archives`). No desinstala nada: libera espacio en disco |
| **Purgar** | `sudo apt-get purge gymfit-manager` | Borra el programa **y también su configuración**. No deja rastro en `dpkg -l` |
| Ver que está instalado | `dpkg -l gymfit-manager` / `dpkg -L gymfit-manager` | Estado del paquete (`ii` instalado, `rc` quitado con configuración) / ficheros que instaló |
| Arrancarlo | `gymfit-manager` (o desde el menú de aplicaciones) | |

### 5.3 Prueba en un Ubuntu 24.04 limpio

[`probar-deb.sh`](empaquetado/linux/probar-deb.sh) hace todos los pasos de la tabla en un contenedor nuevo y guarda la
salida en [`docs/prueba-deb.log`](docs/prueba-deb.log):

```powershell
docker run --rm -v "${PWD}:/repo" -w /repo ubuntu:24.04 sh empaquetado/linux/probar-deb.sh
```

Resumen de lo que salió:

```
$ dpkg -i dist/gymfit-manager_3.0-1_amd64.deb
dpkg: dependency problems prevent configuration of gymfit-manager:
 gymfit-manager depends on openjdk-21-jre | java21-runtime; however:
 gymfit-manager depends on libgtk-3-0t64 | libgtk-3-0; however:

$ apt-get install -f -y
0 upgraded, 77 newly installed, 0 to remove and 4 not upgraded.
Need to get 68.3 MB of archives.
Setting up gymfit-manager (3.0-1) ...

$ dpkg -l gymfit-manager | tail -1
ii  gymfit-manager 3.0-1        amd64        GymFit Manager: alta de socios para la recepción de los gimnasios GymFit.

$ gymfit-manager &
$ ps -o pid,args -C java
 4728 java -Xmx512m -Dfile.encoding=UTF-8 -jar /opt/gymfit-manager/gymfit-manager.jar

$ apt-get remove -y gymfit-manager
Removing gymfit-manager (3.0-1) ...
$ dpkg -l gymfit-manager | tail -1
rc  gymfit-manager 3.0-1        amd64        GymFit Manager: alta de socios para la recepción de los gimnasios GymFit.
$ ls /etc/gymfit-manager /opt/gymfit-manager
ls: cannot access '/opt/gymfit-manager': No such file or directory
/etc/gymfit-manager:
gymfit.conf

$ apt-get purge -y gymfit-manager
Purging configuration files for gymfit-manager (3.0-1) ...
$ dpkg -l gymfit-manager
dpkg-query: no packages found matching gymfit-manager
$ ls /etc/gymfit-manager
ls: cannot access '/etc/gymfit-manager': No such file or directory

$ ls /var/cache/apt/archives/*.deb | wc -l; du -sh /var/cache/apt/archives
231
161M    /var/cache/apt/archives
$ apt-get clean
$ ls /var/cache/apt/archives/*.deb 2>/dev/null | wc -l; du -sh /var/cache/apt/archives
0
32K     /var/cache/apt/archives
```

GymFit Manager funcionando en el Ubuntu del contenedor (pantalla virtual Xvfb con el gestor de ventanas Openbox; la
fuente es DejaVu porque Segoe UI es de Windows, por eso algunos textos se recortan):

![GymFit Manager en Ubuntu 24.04](docs/capturas/linux-app.png)

---

## 6. Distribución y prueba

### 6.1 Publicación en GitHub Releases

El instalador, el paquete DEB y el JAR firmado están publicados en la versión
[**v3.0**](https://github.com/lordo0174/gymfit-manager/releases/tag/v3.0) del repositorio:

- https://github.com/lordo0174/gymfit-manager/releases/download/v3.0/GymFitManager-3.0-setup.exe
- https://github.com/lordo0174/gymfit-manager/releases/download/v3.0/gymfit-manager_3.0-1_amd64.deb
- https://github.com/lordo0174/gymfit-manager/releases/download/v3.0/gymfit-manager.jar

Huellas SHA-256 para comprobar que la descarga no se ha corrompido (`Get-FileHash fichero` en PowerShell,
`sha256sum fichero` en Linux):

```
417540561b517ba6b9a895ed8ff9284dc04f1df608420d8051e03243f9887505  GymFitManager-3.0-setup.exe
65ff2490a398c85b29dba1561abc55b995bd1dd7ef8df522ff95fc66a058de51  gymfit-manager_3.0-1_amd64.deb
725f819b1606c5ae6e999d72335b7c2d8c51db7a67aacd8386081f0556c8aa79  gymfit-manager.jar
```

### 6.2 Instalación en Windows

**Equipo de prueba.** No tenía una máquina virtual de Windows (VirtualBox no está instalado y Windows 11 Home no trae
Windows Sandbox), así que lo he probado en mi PC, que es lo más parecido a un equipo limpio en lo que importa:
**no tiene Java 21 instalado** (solo un JDK 8 antiguo, sin `JAVA_HOME` ni `java` en el `PATH`). Por eso la app solo
puede arrancar con el Java que lleva el propio instalador. El instalador probado es el mismo fichero que está en la
Release (misma huella SHA-256).

1. Ejecutar `GymFitManager-3.0-setup.exe`, aceptar el aviso de UAC y seguir el asistente (capturas del apartado 4)
   con la ruta por defecto `C:\Program Files\GymFit Manager` y el acceso directo en el escritorio.
2. Ficheros instalados en Program Files: el `.exe`, el JAR firmado, el runtime y el desinstalador.

   ![Carpeta C:\Program Files\GymFit Manager](docs/capturas/windows-program-files.png)

3. **La aplicación arranca** al pulsar *Finalizar* con la casilla marcada (también desde el menú Inicio y el escritorio):

   ![GymFit Manager instalado y funcionando](docs/capturas/windows-app-instalada.png)

   El proceso que se ejecuta es el Java incluido, no uno del sistema:

   ```
   C:\Program Files\GymFit Manager\runtime\bin\javaw.exe -Xmx512m -Dfile.encoding=UTF-8 -jar "C:\Program Files\GymFit Manager\gymfit-manager.jar"
   ```

4. Windows la registra en *Configuración › Aplicaciones › Aplicaciones instaladas* con el nombre, la versión, el
   editor y el tamaño que pone el script de Inno Setup:

   ![GymFit Manager 3.0 en Aplicaciones instaladas](docs/capturas/windows-aplicaciones-instaladas.png)

   Entrada en el registro (`HKLM\...\Uninstall\{C44BF499-6BB6-4552-9020-372BD6AAF09D}_is1`):

   ```
   DisplayName     : GymFit Manager 3.0
   DisplayVersion  : 3.0
   Publisher       : Dorin Daniel Radulescu Toea
   InstallLocation : C:\Program Files\GymFit Manager\
   UninstallString : "C:\Program Files\GymFit Manager\unins000.exe"
   ```

   Accesos directos creados: `Menú Inicio › GymFit Manager › {GymFit Manager, Licencia, Desinstalar GymFit Manager}`
   y `GymFit Manager` en el escritorio.

### 6.3 Desinstalación en Windows

Se puede desinstalar desde *Configuración › Aplicaciones › Aplicaciones instaladas* o desde
*Menú Inicio › GymFit Manager › Desinstalar GymFit Manager* (los dos lanzan `unins000.exe`, que crea Inno Setup).

| 1. *Aplicaciones instaladas › GymFit Manager 3.0 › Desinstalar* | 2. El desinstalador pide confirmación (tras el aviso de UAC) |
|---|---|
| ![Desinstalar desde Configuración](docs/capturas/desinstalar-1-configuracion.png) | ![¿Está seguro que desea desinstalar completamente GymFit Manager?](docs/capturas/desinstalar-2-confirmar.png) |
| **3. Progreso** | **4. Fin** |
| ![Estado de la desinstalación](docs/capturas/desinstalar-3-progreso.png) | ![GymFit Manager se desinstaló satisfactoriamente](docs/capturas/desinstalar-4-fin.png) |

Después ya no aparece en *Aplicaciones instaladas*:

![Búsqueda de GymFit sin resultados](docs/capturas/desinstalar-5-ya-no-aparece.png)

Y no queda nada en el sistema:

```powershell
PS> Test-Path "HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\{C44BF499-6BB6-4552-9020-372BD6AAF09D}_is1"
False
PS> Test-Path "C:\Program Files\GymFit Manager"
False
PS> Test-Path "$env:ProgramData\Microsoft\Windows\Start Menu\Programs\GymFit Manager"
False
PS> Test-Path "$env:PUBLIC\Desktop\GymFit Manager.lnk"
False
```

> **Antivirus.** Avast analiza los programas nuevos la primera vez que se abren. Al desinstalar analizó el
> desinstalador temporal (`_unins.tmp`), dijo «¡Buenas noticias! El archivo parece seguro» y la desinstalación siguió
> sin más. Lo hace porque el `.exe` de Launch4j y el instalador no llevan firma Authenticode de una autoridad de
> certificación (lo firmado con jarsigner es el JAR).

---

## 7. Cómo volver a generarlo todo

Herramientas usadas: JDK 21 (Microsoft Build of OpenJDK 21.0.10), Maven Wrapper (incluido), Launch4j 3.50,
Inno Setup 6.7.3 y Docker Desktop (para el DEB).

```powershell
# Una sola vez: crear el keystore (fuera del repositorio)
powershell -ExecutionPolicy Bypass -File empaquetado\crear-keystore.ps1

# JAR + firma + runtime + EXE + instalador
powershell -ExecutionPolicy Bypass -File empaquetado\construir-windows.ps1

# Paquete DEB y su prueba (Docker)
docker run --rm -v "${PWD}:/repo" -w /repo ubuntu:24.04 sh empaquetado/linux/crear-deb.sh
docker run --rm -v "${PWD}:/repo" -w /repo ubuntu:24.04 sh empaquetado/linux/probar-deb.sh
```

[`construir-windows.ps1`](empaquetado/construir-windows.ps1) hace los pasos 1 a 4 seguidos. Las rutas de las
herramientas son parámetros (`-Jdk`, `-Launch4j`, `-InnoSetup`, `-Keystore`) por si en otro equipo están en otro sitio.
La contraseña del keystore la toma de la variable `GYMFIT_KS_PASS`, del fichero que deja `crear-keystore.ps1` o la pide
por teclado.

```
==== 1/5  JAR ejecutable (Maven, perfil multiplataforma) ====
==== 2/5  Firma digital (jarsigner) ====
jar signed.
jar verified.
==== 3/5  Runtime de Java 21 con jlink ====
==== 4/5  Ejecutable .exe con Launch4j ====
launch4j: Successfully created ...\dist\windows\GymFitManager.exe
==== 5/5  Asistente de instalación con Inno Setup ====
Listo:
Fichero                              MB
.\dist\gymfit-manager.jar          10,5
.\dist\windows\GymFitManager.exe    0,1
.\dist\GymFitManager-3.0-setup.exe 27,3
```

---

## 8. Estructura del repositorio

```
gymfit-manager/
├── pom.xml                          Maven: JavaFX 21 + maven-shade (JAR ejecutable)
├── mvnw, mvnw.cmd, .mvn/            Maven Wrapper
├── src/main/java/.../gymfit/
│   ├── Launcher.java                main del JAR ejecutable
│   ├── GymFitApp.java               Application de JavaFX (carga el FXML)
│   ├── AltaSocioController.java     controlador de la pantalla (T6-7)
│   └── Socio.java
├── src/main/resources/.../gymfit/
│   ├── alta-socio.fxml              interfaz hecha con Scene Builder (T6-7)
│   ├── estilos.css
│   └── icono/                       iconos de la ventana
├── dist/
│   └── gymfit-manager.jar           JAR FIRMADO (el resto de dist/ va a GitHub Releases)
├── empaquetado/
│   ├── crear-keystore.ps1           keytool (una vez)
│   ├── construir-windows.ps1        Maven → jarsigner → jlink → Launch4j → Inno Setup
│   ├── icono/                       gymfit.ico, gymfit.png y el script que los genera
│   ├── launch4j/gymfit-launch4j.xml configuración de Launch4j
│   ├── innosetup/                   gymfit-setup.iss, licencia.txt e imágenes del asistente
│   └── linux/                       Makefile, lanzador, .desktop, gymfit.conf, crear-deb.sh, probar-deb.sh
├── docs/
│   ├── capturas/                    capturas de este README
│   └── prueba-deb.log               salida completa de la prueba del DEB
├── LICENSE                          MIT
└── README.md
```

---

## 9. Uso de IA

Sí. He usado **Claude** (Claude Code, de Anthropic) como asistente durante la tarea:

- para configurar el `pom.xml` (plugin maven-shade y perfil `multiplataforma`) y la clase `Launcher`;
- para escribir los scripts de empaquetado (`crear-keystore.ps1`, `construir-windows.ps1`, `crear-deb.sh`,
  `probar-deb.sh`), la configuración de Launch4j y el script de Inno Setup;
- para generar el icono y las imágenes del asistente con un script de Python;
- para generar y probar el paquete DEB en Docker;
- para guardar las capturas (las de Launch4j, la app en Ubuntu y las del asistente mientras yo lo usaba) y para
  redactar este README.

En la prueba de Windows, yo acepté los avisos de administrador y fui pasando por el asistente de instalación y por la
confirmación del desinstalador. He revisado el resultado antes de entregarlo.
