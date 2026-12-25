#!/usr/bin/env bash
# HP OMEN 16-ap0xxx (placa 8D24), kernel 7.3: controlador hp-wmi con hp-omen.patch, para
# que el perfil de energía llegue al firmware. NO OFICIAL: controla los ventiladores.
#   ./install.sh hp-omen               instalar (se deshace solo si no giran)
#   ./scripts/hp-omen.sh --quitar      volver al controlador original
. "$(dirname "$0")/lib.sh"

PLACA="8D24"
NOMBRE="hp-wmi-8d24"
VERSION="2"
FUENTE="/usr/src/$NOMBRE-$VERSION"
PARCHE="$(dirname "$(readlink -f "$0")")/hp-omen.patch"
URL="https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git/plain/drivers/platform/x86/hp/hp-wmi.c?h=v7.3.9"
SHA256="e7555ab369f8d24dcc203015aee221ce7251f6ea54c718ca284864574f6d1b0b"
VENTILADORES="/sys/devices/platform/hp-wmi/hwmon"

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

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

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
