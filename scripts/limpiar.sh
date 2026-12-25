#!/usr/bin/env bash
# Borra lo que dejan las instalaciones. No forma parte de la instalación completa.
#   ./scripts/limpiar.sh             cachés; conserva las copias de seguridad
#   ./scripts/limpiar.sh --forzar    también las copias y toda la caché de pacman, sin preguntar
. "$(dirname "$0")/lib.sh"

FORZAR=no
case "${1:-}" in
    "") ;;
    --forzar) FORZAR=si ;;
    *) echo "Uso: $0 [--forzar]" >&2; exit 1 ;;
esac

borrar() {
    local ruta tam
    for ruta in "$@"; do
        if [ -e "$ruta" ]; then
            tam="$(du -sh "$ruta" 2>/dev/null | cut -f1)"
            rm -rf -- "$ruta"
            ok "Borrado $ruta" "$tam"
        fi
    done
}

borrar "$HOME/.cache/yay" "/tmp/asdf-java-$(id -un).cache"

if [ "$FORZAR" = si ]; then
    # Sin estas copias, restaurar-aspecto deja de funcionar
    borrar "$HOME/.local/share/dotfiles-aspecto-original" "$HOME"/.zshrc.pre-oh-my-zsh*
    # Toda la caché: ya no se podrá volver a una versión anterior sin descargarla
    vaciar_cache() { sudo LC_ALL=C pacman -Scc < <(yes); }
    pedir_sudo
    paso "Caché de pacman completa" vaciar_cache
else
    # Conserva los paquetes de las versiones instaladas
    pedir_sudo
    paso "Caché de pacman sin usar" sudo pacman -Sc --noconfirm
fi

# El registro, al final: lo usan los pasos anteriores
rm -rf "$HOME/.cache/dotfiles"
