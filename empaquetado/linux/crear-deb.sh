#!/bin/sh
# Crea el paquete DEB de GymFit Manager con checkinstall.
#
#   En Ubuntu/Debian (desde la raíz del repo, con dist/gymfit-manager.jar ya firmado):
#       sudo sh empaquetado/linux/crear-deb.sh
#   Desde Windows, en un contenedor de Ubuntu 24.04 (ver README):
#       docker run --rm -v "${PWD}:/repo" -w /repo ubuntu:24.04 sh empaquetado/linux/crear-deb.sh
#
# Resultado: dist/gymfit-manager_3.0-1_amd64.deb
set -e
cd "$(dirname "$0")"

VERSION=3.0
REVISION=1

if [ ! -f ../../dist/gymfit-manager.jar ]; then
    echo "Falta dist/gymfit-manager.jar: genera antes el JAR firmado." >&2
    exit 1
fi

if ! command -v checkinstall >/dev/null 2>&1 || ! command -v make >/dev/null 2>&1; then
    apt-get update -qq
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq checkinstall make >/dev/null
fi

# checkinstall ejecuta "make install", registra los ficheros que se copian y crea el .deb.
#   --install=no : solo crea el paquete, no lo instala con dpkg (se instala después con dpkg -i)
#   --fstrans=no : "make install" copia los ficheros de verdad (con --fstrans=yes falla dentro
#                  de Docker: installwatch no puede crear carpetas sobre overlayfs)
#   --requires   : dependencias (Java 21 y GTK 3, que usa JavaFX en Linux)
checkinstall -D -y \
    --install=no --fstrans=no \
    --pkgname=gymfit-manager \
    --pkgversion="$VERSION" \
    --pkgrelease="$REVISION" \
    --pkgarch=amd64 \
    --pkglicense=MIT \
    --pkggroup=misc \
    --pkgsource=https://github.com/lordo0174/gymfit-manager \
    --maintainer="Dorin Daniel Radulescu Toea" \
    --requires="openjdk-21-jre \| java21-runtime, libgtk-3-0t64 \| libgtk-3-0" \
    --backup=no --nodoc --deldoc=yes --deldesc=yes --delspec=yes \
    make install

mkdir -p ../../dist
mv -f "gymfit-manager_${VERSION}-${REVISION}_amd64.deb" ../../dist/
echo
echo "Paquete creado: dist/gymfit-manager_${VERSION}-${REVISION}_amd64.deb"
dpkg-deb --info "../../dist/gymfit-manager_${VERSION}-${REVISION}_amd64.deb"
dpkg-deb --contents "../../dist/gymfit-manager_${VERSION}-${REVISION}_amd64.deb"
