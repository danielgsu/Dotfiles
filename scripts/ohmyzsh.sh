#!/usr/bin/env bash
# Oh My Zsh y sus plugins
. "$(dirname "$0")/lib.sh"

PLUGINS="git asdf colored-man-pages colorize extract zsh-autosuggestions zsh-syntax-highlighting"

# Heredada de una sesión de zsh, haría instalar en otra ruta
unset ZSH ZDOTDIR

instalar_ohmyzsh() {
    # Si ya hay un ~/.zshrc, el instalador lo guarda como ~/.zshrc.pre-oh-my-zsh
    local instalador
    instalador="$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
    sh -c "$instalador" "" --unattended
}

activar_plugins() {
    grep -q '^plugins=(.*)' "$HOME/.zshrc" || { echo "No encuentro la línea plugins=(...) en ~/.zshrc"; exit 1; }
    sed -i "s/^plugins=(.*)/plugins=($PLUGINS)/" "$HOME/.zshrc"
}

# python-pygments: lo necesita el plugin colorize
paquetes "zsh y dependencias" zsh git python-pygments

if [ -d "$HOME/.oh-my-zsh" ]; then
    ok "Oh My Zsh" "ya instalado"
else
    paso "Oh My Zsh" instalar_ohmyzsh
fi

paso "Plugins de zsh" activar_plugins

if [ "$(getent passwd "$(id -un)" | cut -d: -f7)" != "$(command -v zsh)" ]; then
    pedir_sudo
    paso "zsh como terminal por defecto" sudo chsh -s "$(command -v zsh)" "$(id -un)"
fi
