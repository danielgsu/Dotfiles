#!/usr/bin/env bash
# Devuelve KDE y el prompt a como estaban antes de aspecto.sh
. "$(dirname "$0")/lib.sh"

CONFIG="$HOME/.config"
COPIA="$HOME/.local/share/dotfiles-aspecto-original"

if [ ! -d "$COPIA" ]; then
    mal "No hay ninguna copia en $COPIA"
    exit 1
fi

restaurar() {
    # Plasma guarda su configuración al cerrarse: hay que pararlo antes de copiar
    systemctl --user stop plasma-plasmashell.service
    trap 'systemctl --user start plasma-plasmashell.service' EXIT

    for f in kdeglobals kcminputrc plasmarc konsolerc yakuakerc plasmashellrc plasma-org.kde.plasma.desktop-appletsrc; do
        if [ -f "$COPIA/$f" ]; then
            cp -p "$COPIA/$f" "$CONFIG/$f"
        else
            rm -f "$CONFIG/$f"    # no existía antes
        fi
    done

    if [ -f "$HOME/.zshrc" ]; then
        sed -i -e 's/^ZSH_THEME=""$/ZSH_THEME="robbyrussell"/' \
               -e '/^eval "\$(starship init zsh)"$/d' "$HOME/.zshrc"
    fi
}

paso "Aspecto original" restaurar
SIN_TECLADO="/etc/sddm.conf.d/zz-sin-teclado-virtual.conf"
if [ -f "$SIN_TECLADO" ]; then
    pedir_sudo
    paso "Teclado virtual del inicio de sesión" sudo rm "$SIN_TECLADO"
fi
aviso "Cierra la sesión y vuelve a entrar"
