#!/usr/bin/env bash
# Lo necesario para instalar paquetes de AUR
. "$(dirname "$0")/lib.sh"

paquetes "yay y herramientas de compilación" base-devel git yay
