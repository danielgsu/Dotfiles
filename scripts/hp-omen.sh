#!/usr/bin/env bash
# HP OMEN 16-ap0xxx (placa 8D24), kernel 7.3: controlador hp-wmi con hp-omen.patch, para
# que el perfil de energía llegue al firmware. NO OFICIAL: controla los ventiladores.
# También instala el sensor de la NPU y la página OMEN de Monitor del sistema. Solo eso (por
# ejemplo tras actualizar Plasma): ./scripts/hp-omen.sh --sensor
#   ./install.sh hp-omen               instalar (se deshace solo si no giran)
#   ./scripts/hp-omen.sh --quitar      quitar la página, el sensor y el parche
. "$(dirname "$0")/lib.sh"

PLACA="8D24"
NOMBRE="hp-wmi-8d24"
VERSION="2"
FUENTE="/usr/src/$NOMBRE-$VERSION"
PARCHE="$(dirname "$(readlink -f "$0")")/hp-omen.patch"
URL="https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git/plain/drivers/platform/x86/hp/hp-wmi.c?h=v7.3.9"
SHA256="e7555ab369f8d24dcc203015aee221ce7251f6ea54c718ca284864574f6d1b0b"
VENTILADORES="/sys/devices/platform/hp-wmi/hwmon"
SENSOR_NPU="/usr/lib/qt6/plugins/ksystemstats/libksystemstats_plugin_npu.so"
CODIGO_NPU="$(dirname "$(readlink -f "$0")")/../monitor/npu"
PAGINA="$(dirname "$(readlink -f "$0")")/../monitor/omen.page"
PAGINAS="$HOME/.local/share/plasma-systemmonitor"

reiniciar_sensores() {
    systemctl --user try-restart plasma-ksystemstats.service || true
}

sensor_npu() {
    cmake -S "$CODIGO_NPU" -B "$tmp/npu" -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=Release
    cmake --build "$tmp/npu"
    sudo install -Dm755 "$tmp/npu/libksystemstats_plugin_npu.so" "$SENSOR_NPU"
    reiniciar_sensores
}

quitar_sensor_npu() {
    sudo rm -f "$SENSOR_NPU"
    reiniciar_sensores
}

# Solo si no existe: Monitor del sistema guarda ahí tus cambios
pagina_monitor() {
    mkdir -p "$PAGINAS"
    if [ ! -f "$PAGINAS/omen.page" ]; then
        cp "$PAGINA" "$PAGINAS/"
    fi
    # La primera de la lista y la que se abre al entrar, salvo que ya hayas elegido otro orden
    if [ -z "$(kreadconfig6 --file systemmonitorrc --group General --key pageOrder)" ]; then
        kwriteconfig6 --file systemmonitorrc --group General --key pageOrder \
            "omen.page,overview.page,applications.page,history.page,processes.page"
        kwriteconfig6 --file systemmonitorrc --group General --key startPage omen.page
    fi
}

recargar() {
    sudo modprobe -r hp_wmi
    sudo modprobe hp_wmi
}

quitar() {
    if [ -d "/var/lib/dkms/$NOMBRE" ]; then
        sudo dkms remove "$NOMBRE/$VERSION" --all
    fi
    sudo rm -rf "$FUENTE"
    recargar
}

preparar() {
    curl -fsSL -o "$tmp/hp-wmi.c" "$URL"
    echo "$SHA256  $tmp/hp-wmi.c" | sha256sum -c --quiet
    patch --fuzz=0 "$tmp/hp-wmi.c" < "$PARCHE"
    echo 'obj-m += hp-wmi.o' > "$tmp/Makefile"
    cat > "$tmp/dkms.conf" <<C
PACKAGE_NAME="$NOMBRE"
PACKAGE_VERSION="$VERSION"
BUILT_MODULE_NAME[0]="hp-wmi"
DEST_MODULE_LOCATION[0]="/updates/dkms"
BUILD_EXCLUSIVE_KERNEL="^7\.3\."
AUTOINSTALL="yes"
C
    sudo install -Dm644 -t "$FUENTE" "$tmp/hp-wmi.c" "$tmp/Makefile" "$tmp/dkms.conf"
}

# Los dos ventiladores deben girar en las 3 últimas lecturas de unos 15 segundos
giran() {
    local i n rpm seguidas=0
    for i in 1 2 3 4 5 6 7; do
        sleep 2
        n=0
        for rpm in $(cat "$VENTILADORES"/hwmon*/fan[12]_input 2>/dev/null); do
            if [ "$rpm" -gt 500 ]; then n=$((n + 1)); fi
        done
        if [ "$n" -eq 2 ]; then seguidas=$((seguidas + 1)); else seguidas=0; fi
    done
    [ "$seguidas" -ge 3 ]
}

if [ "${1:-}" = --quitar ]; then
    rm -f "$PAGINAS/omen.page"
    if [ "$(kreadconfig6 --file systemmonitorrc --group General --key startPage)" = omen.page ]; then
        kwriteconfig6 --file systemmonitorrc --group General --key startPage --delete
        kwriteconfig6 --file systemmonitorrc --group General --key pageOrder --delete
    fi
    if [ -f "$SENSOR_NPU" ]; then
        pedir_sudo
        paso "Quitar el sensor de la NPU" quitar_sensor_npu
    fi
    if [ -d "/var/lib/dkms/$NOMBRE" ] || [ -d "$FUENTE" ]; then
        pedir_sudo
        paso "Controlador original" quitar
    else
        ok "El parche no está instalado"
    fi
    exit 0
fi

if [ "$(cat /sys/class/dmi/id/board_name)" != "$PLACA" ]; then
    aviso "Este equipo no tiene la placa $PLACA: no hace falta"
    exit 0
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

if [ "${1:-}" = --sensor ]; then
    paquetes "Herramientas para el sensor de la NPU" base-devel cmake extra-cmake-modules libksysguard
    pedir_sudo
    paso "Sensor de la NPU" sensor_npu
    paso "Página OMEN del monitor" pagina_monitor
    exit 0
fi

# En un proceso aparte: el sensor es opcional y su fallo no debe impedir el parche.
# Va antes de mirar el kernel porque no depende de su versión.
bash "$0" --sensor || aviso "No se ha instalado el sensor de la NPU; sigo con el parche"

kernel="$(uname -r)"
if [[ "$kernel" != 7.3.* ]]; then
    mal "El parche es para el kernel 7.3 y tienes el $kernel"
    exit 1
fi

cabeceras="$(cat "/usr/lib/modules/$kernel/pkgbase" 2>/dev/null || true)-headers"
if [ "$cabeceras" = -headers ]; then
    mal "El kernel se ha actualizado: reinicia y vuelve a ejecutarlo"
    exit 1
fi

paquetes "DKMS y cabeceras del kernel" base-devel dkms "$cabeceras"
if [ ! -d "/usr/lib/modules/$kernel/build" ]; then
    mal "El kernel se ha actualizado: reinicia y vuelve a ejecutarlo"
    exit 1
fi
pedir_sudo
paso "Controlador con el parche" preparar
paso "Compilar e instalar" sudo dkms install --force "$NOMBRE/$VERSION" -k "$kernel"
paso "Cargar el controlador" recargar

echo "  Comprobando los ventiladores (15 segundos)..."
if giran; then
    ok "Los ventiladores giran" "$(cat "$VENTILADORES"/hwmon*/fan[12]_input | xargs) rpm"
else
    mal "Los ventiladores no giran: vuelvo al controlador original"
    paso "Controlador original" quitar
    exit 1
fi
# Dynamic Boost: sin este servicio la NVIDIA no pasa de 80 W
if systemctl cat nvidia-powerd.service >/dev/null 2>&1; then
    paso "Activar nvidia-powerd" sudo systemctl enable --now nvidia-powerd
fi
aviso "Reinicia para terminar"
