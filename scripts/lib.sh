# Funciones comunes. Se carga desde los demás scripts, no se ejecuta.
set -euo pipefail

REGISTRO="${REGISTRO:-$HOME/.cache/dotfiles/instalacion.log}"
DETALLE="${DETALLE:-no}"
mkdir -p "$(dirname "$REGISTRO")"

if [ -t 1 ]; then
    VERDE=$'\e[32m' ROJO=$'\e[31m' AMARILLO=$'\e[33m' GRIS=$'\e[90m' FIN=$'\e[0m' LIMPIA=$'\r\e[K'
else
    VERDE='' ROJO='' AMARILLO='' GRIS='' FIN='' LIMPIA=''
fi

ok()    { echo "${LIMPIA}  ${VERDE}✔${FIN} $1${2:+ ${GRIS}($2)${FIN}}"; }
mal()   { echo "${LIMPIA}  ${ROJO}✘${FIN} $1" >&2; }
aviso() { echo "${LIMPIA}  ${AMARILLO}!${FIN} $1"; }

# paso <descripción> <orden...>: la ejecuta en silencio y muestra ✔ o ✘.
# No usarla dentro de un if ni con ||: se perdería la detección de errores.
paso() {
    local texto="$1" giro='' rc desde
    shift
    echo "=== $texto" >> "$REGISTRO"
    desde="$(wc -l < "$REGISTRO")"
    if [ -t 1 ] && [ "$DETALLE" = no ]; then
        ( while :; do for c in ⠋ ⠙ ⠸ ⠴ ⠦ ⠇; do printf '\r  %s %s' "$c" "$texto"; sleep 0.1; done; done ) &
        giro=$!
    fi
    set +e
    if [ "$DETALLE" = si ]; then
        ( set -e; "$@" ) < /dev/null 2>&1 | tee -a "$REGISTRO"
        rc="${PIPESTATUS[0]}"
    else
        ( set -e; "$@" ) < /dev/null >> "$REGISTRO" 2>&1
        rc=$?
    fi
    if [ -n "$giro" ]; then kill "$giro"; wait "$giro" 2>/dev/null; fi
    set -e
    if [ "$rc" -ne 0 ]; then
        mal "$texto"
        tail -n "+$((desde + 1))" "$REGISTRO" | tail -n 5 | sed 's/^/      /' >&2
        exit 1
    fi
    ok "$texto"
}

# Pide la contraseña una vez y la mantiene activa mientras dure el script
pedir_sudo() {
    if [ -n "${SUDO_LISTO:-}" ]; then return; fi
    if ! sudo -n true 2>/dev/null; then sudo -v; fi
    ( while kill -0 $$ 2>/dev/null; do sudo -n -v; sleep 50; done ) > /dev/null 2>&1 &
    SUDO_LISTO=si
}

instalado() { pacman -Q "$@" > /dev/null 2>&1; }

# paquetes <descripción> <paquete...>: repositorios oficiales
paquetes() {
    local texto="$1"
    shift
    if instalado "$@"; then
        ok "$texto" "ya instalado"
    else
        pedir_sudo
        paso "$texto" sudo pacman -Syu --needed --noconfirm "$@"
    fi
}

# paquetes_aur <descripción> <paquete...>: AUR, sin revisar los PKGBUILD
paquetes_aur() {
    local texto="$1"
    shift
    if instalado "$@"; then
        ok "$texto" "ya instalado"
    else
        if ! instalado base-devel git yay; then
            paquetes "yay y herramientas de compilación" base-devel git yay
        fi
        pedir_sudo
        paso "$texto" yay -S --needed --noconfirm \
            --answerclean None --answerdiff None --answeredit None "$@"
    fi
}
