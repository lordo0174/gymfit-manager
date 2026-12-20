#!/bin/sh
# Prueba el paquete DEB en un Ubuntu 24.04 limpio (contenedor de Docker):
# instala, arranca la app en una pantalla virtual (Xvfb) y la captura, desinstala, purga y limpia.
#
#   docker run --rm -v "${PWD}:/repo" -w /repo ubuntu:24.04 sh empaquetado/linux/probar-deb.sh
#
# Deja la salida en docs/prueba-deb.log y la captura en docs/capturas/linux-app.png
DEB=dist/gymfit-manager_3.0-1_amd64.deb
LOG=docs/prueba-deb.log
export DEBIAN_FRONTEND=noninteractive
: > "$LOG"

# Quita el ruido de apt (listas de paquetes, certificados, systemd...) y deja lo importante
filtrar() {
    awk '
        /gymfit/ { print; next }
        /^(Get|Hit|Selecting|Preparing|Unpacking|Processing|Setting up|Reading|Building|\(Reading|Adding debian|Created symlink|\/usr\/lib\/tmpfiles|Creating (group|user)|mv: |ln: |Cannot |Converting|Updating certificates|Running hooks|done\.|No JRE|Initializing|[0-9]+ added|debconf|update-alternatives|Fetched|Use .apt autoremove|  )/ { next }
        /^ *$/ { next }
        { print }'
}

ejecutar() {
    echo "\$ $1" | tee -a "$LOG"
    sh -c "$1" 2>&1 | filtrar | tee -a "$LOG"
    echo | tee -a "$LOG"
}

nota() { echo "# $1" | tee -a "$LOG"; }

# La imagen de Docker de Ubuntu borra sola la caché de apt; se desactiva para ver qué hace apt-get clean
rm -f /etc/apt/apt.conf.d/docker-clean
apt-get update -qq

# Entorno gráfico mínimo solo para poder hacer la captura (en un PC con escritorio no hace falta)
apt-get install -y -qq --no-install-recommends xvfb openbox fonts-dejavu-core python3-pil >/dev/null 2>&1

nota "1. Instalar con dpkg -i (avisa de que faltan las dependencias: Java 21 y GTK 3)"
ejecutar "dpkg -i $DEB"
nota "2. apt-get -f install descarga las dependencias que faltan y termina la instalación"
ejecutar "apt-get install -f -y"
ejecutar "dpkg -l gymfit-manager | tail -1"
ejecutar "dpkg -L gymfit-manager | grep -v '/$'"

nota "3. Arrancar GymFit Manager (pantalla virtual Xvfb) y capturarlo"
Xvfb :99 -screen 0 1440x940x24 >/dev/null 2>&1 &
sleep 2
DISPLAY=:99 openbox >/dev/null 2>&1 &
sleep 1
echo "\$ gymfit-manager &" | tee -a "$LOG"
DISPLAY=:99 gymfit-manager > /tmp/app.log 2>&1 &
sleep 15
python3 - <<'EOF' | tee -a "$LOG"
from PIL import ImageGrab, ImageOps
img = ImageGrab.grab(xdisplay=":99").convert("RGB")
caja = ImageOps.invert(img).point(lambda v: 255 if v < 250 else 0).getbbox()  # zona que no es negra
if caja:
    img = img.crop(caja)
img.save("docs/capturas/linux-app.png")
print("Captura de la ventana guardada:", img.size)
EOF
ejecutar "ps -o pid,args -C java"
pkill -f gymfit-manager.jar
sleep 1

nota "4. Desinstalar con apt-get remove: borra el programa pero conserva /etc/gymfit-manager (estado rc)"
ejecutar "apt-get remove -y gymfit-manager"
ejecutar "dpkg -l gymfit-manager | tail -1"
ejecutar "ls /etc/gymfit-manager /opt/gymfit-manager"

nota "5. Purgar con apt-get purge: borra también la configuración"
ejecutar "apt-get purge -y gymfit-manager"
ejecutar "dpkg -l gymfit-manager"
ejecutar "ls /etc/gymfit-manager"

nota "6. Limpiar con apt-get clean: vacía la caché de paquetes descargados"
ejecutar "ls /var/cache/apt/archives/*.deb | wc -l; du -sh /var/cache/apt/archives"
ejecutar "apt-get clean"
ejecutar "ls /var/cache/apt/archives/*.deb 2>/dev/null | wc -l; du -sh /var/cache/apt/archives"
