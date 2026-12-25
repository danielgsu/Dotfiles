#!/usr/bin/env bash
# Yakuake: terminal desplegable con F12 (su aspecto está en aspecto.sh)
. "$(dirname "$0")/lib.sh"

paquetes "Yakuake" yakuake

# Abrirlo en segundo plano al entrar en la sesión, para que F12 responda
paso "Inicio con la sesión" install -Dm644 /usr/share/applications/org.kde.yakuake.desktop \
    "$HOME/.config/autostart/org.kde.yakuake.desktop"
