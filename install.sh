#!/usr/bin/env bash
# Instala todo, o solo lo que indiques:
#   ./install.sh
#   ./install.sh ohmyzsh asdf
#   ./install.sh --detalle ...    muestra todo el proceso
set -euo pipefail

cd "$(dirname "$(readlink -f "$0")")/scripts"

if [ "$EUID" -eq 0 ]; then
    echo "No lo ejecutes con sudo: los scripts lo piden cuando hace falta." >&2
    exit 1
fi

if [ "${1:-}" = --detalle ]; then
    export DETALLE=si
    shift
fi

if [ $# -eq 0 ]; then
    set -- aur github-cli ohmyzsh asdf docker claude claude-desktop yakuake aspecto
fi

for nombre in "$@"; do
    if [ ! -f "$nombre.sh" ] || [ "$nombre" = lib ]; then
        echo "No existe el script '$nombre'. Disponibles:" >&2
        for f in *.sh; do [ "$f" = lib.sh ] || echo "  ${f%.sh}" >&2; done
        exit 1
    fi
done

export REGISTRO="$HOME/.cache/dotfiles/instalacion.log"
mkdir -p "$(dirname "$REGISTRO")"
: > "$REGISTRO"

# Si uno falla, sigue con los demás
fallos=()
for nombre in "$@"; do
    echo "$nombre"
    bash "$nombre.sh" || fallos+=("$nombre")
done

echo
if [ ${#fallos[@]} -gt 0 ]; then
    echo "Con errores: ${fallos[*]}"
    echo "Registro completo: $REGISTRO"
    exit 1
fi
echo "Todo correcto"
