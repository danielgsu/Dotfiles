#!/usr/bin/env bash
# Docker (solo el motor, sin Compose)
. "$(dirname "$0")/lib.sh"

USUARIO="$(id -un)"

paquetes "Docker" docker

# Docker no arranca al encender el equipo...
if systemctl is-enabled --quiet docker.service; then
    pedir_sudo
    paso "Quitar el arranque automático" sudo systemctl disable docker.service
fi

# ...sino la primera vez que se usa: el socket solo espera la llamada
if ! systemctl is-enabled --quiet docker.socket; then
    pedir_sudo
    paso "Arranque al usarlo" sudo systemctl enable --now docker.socket
fi

# Permite usar docker sin sudo. Ojo: este grupo equivale a tener permisos de root
if ! id -nG "$USUARIO" | grep -qw docker; then
    pedir_sudo
    paso "Usar docker sin sudo" sudo usermod -aG docker "$USUARIO"
    aviso "Reinicia el equipo para usar docker sin sudo"
fi
