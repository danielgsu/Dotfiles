#!/usr/bin/env bash
# HP OMEN 16-ap0xxx (placa 8D24): añade la placa al controlador hp-wmi del kernel 7.3,
# para que el perfil de energía llegue al firmware de HP. Es el cambio que ya está en
# Linux (commit d9fce5c6e06b); cuando tu kernel lo traiga, este script quita el parche.
#   ./install.sh hp-omen               aplicar
#   ./scripts/hp-omen.sh --quitar      deshacer
. "$(dirname "$0")/lib.sh"

PLACA="8D24"
NOMBRE="hp-wmi-8d24"
VERSION="1"
FUENTE="/usr/src/$NOMBRE-$VERSION"
URL="https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git/plain/drivers/platform/x86/hp/hp-wmi.c?h=v7.3.9"
SHA256="e7555ab369f8d24dcc203015aee221ce7251f6ea54c718ca284864574f6d1b0b"

con_parche() { [ -d "/var/lib/dkms/$NOMBRE" ] || [ -d "$FUENTE" ]; }

# Vuelve a cargar el controlador; si el kernel se ha actualizado, hará falta reiniciar
recargar() {
    if [ -d "/usr/lib/modules/$(uname -r)/kernel" ]; then
        sudo modprobe -r hp_wmi
        sudo modprobe hp_wmi
    fi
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
    # Misma entrada que en Linux, justo antes de la placa 8D26
    awk -v placa="$PLACA" '
        /DMI_BOARD_NAME, "8D26"/ {
            print "\t\t.matches = { DMI_MATCH(DMI_BOARD_NAME, \"" placa "\") },"
            print "\t\t.driver_data = (void *)&omen_v1_legacy_board_params,"
            print "\t},\n\t{"
        }
        { print }' "$tmp/hp-wmi.c" > "$tmp/parcheado.c"
    [ "$(grep -c "\"$PLACA\"" "$tmp/parcheado.c")" = 1 ]
    echo 'obj-m += hp-wmi.o' > "$tmp/Makefile"
    cat > "$tmp/dkms.conf" <<C
PACKAGE_NAME="$NOMBRE"
PACKAGE_VERSION="$VERSION"
BUILT_MODULE_NAME[0]="hp-wmi"
DEST_MODULE_LOCATION[0]="/updates/dkms"
BUILD_EXCLUSIVE_KERNEL="^7\.3\."
AUTOINSTALL="yes"
C
    sudo install -Dm644 "$tmp/parcheado.c" "$FUENTE/hp-wmi.c"
    sudo install -Dm644 -t "$FUENTE" "$tmp/Makefile" "$tmp/dkms.conf"
}

compilar() {
    local dir kernel
    for dir in /usr/lib/modules/7.3.*/; do
        kernel="$(basename "$dir")"
        [ -d "$dir/build" ] || continue
        sudo dkms install --force "$NOMBRE/$VERSION" -k "$kernel"
    done
}

if [ "${1:-}" = --quitar ]; then
    if con_parche; then
        pedir_sudo
        paso "Quitar el parche" quitar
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
original="/usr/lib/modules/$kernel/kernel/drivers/platform/x86/hp/hp-wmi.ko.zst"
if [ ! -f "$original" ]; then
    mal "El kernel se ha actualizado: reinicia y vuelve a ejecutarlo"
    exit 1
fi
if [ "$(zstdcat "$original" | grep -ac "$PLACA")" -gt 0 ]; then
    ok "Tu kernel ya incluye la placa $PLACA"
    if con_parche; then
        pedir_sudo
        paso "Quitar el parche, ya innecesario" quitar
    fi
    exit 0
fi
if [[ "$kernel" != 7.3.* ]]; then
    mal "El parche es para el kernel 7.3 y tienes el $kernel"
    exit 1
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

paquetes "DKMS y cabeceras del kernel" base-devel dkms "$(cat "/usr/lib/modules/$kernel/pkgbase")-headers"
pedir_sudo
paso "Controlador con la placa $PLACA" preparar
paso "Compilar e instalar" compilar
paso "Cargar el controlador" recargar

if grep -qs hp /sys/class/platform-profile/*/name; then
    ok "El perfil de energía ya llega al firmware de HP"
else
    aviso "Reinicia para terminar de aplicarlo"
fi
