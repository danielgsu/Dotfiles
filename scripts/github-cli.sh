#!/usr/bin/env bash
# GitHub CLI (gh)
. "$(dirname "$0")/lib.sh"

paquetes "GitHub CLI" github-cli
if ! gh auth status > /dev/null 2>&1; then
    aviso "Sin sesión en GitHub: ejecuta gh auth login"
fi
