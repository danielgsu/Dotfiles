#!/usr/bin/env bash
# asdf con Java, Node.js y Rust
. "$(dirname "$0")/lib.sh"

# Versiones: la más reciente que empiece por lo indicado (vacío = la última)
JAVA="temurin-25"   # LTS
NODEJS="26"         # LTS
RUST=""             # última estable

ASDF_VERSION="0.20.3"
ASDF_SHA256="25b1521a800d1f6b4428666e17bea39e6f6775823b0713695a884b0589ccab13"

BIN="$HOME/.local/bin"
export ASDF_DATA_DIR="$HOME/.asdf"
export PATH="$ASDF_DATA_DIR/shims:$BIN:$PATH"

instalar_asdf() {
    tmp="$(mktemp -d)"
    trap 'rm -rf "$tmp"' EXIT
    curl -fsSL -o "$tmp/asdf.tar.gz" \
        "https://github.com/asdf-vm/asdf/releases/download/v$ASDF_VERSION/asdf-v$ASDF_VERSION-linux-amd64.tar.gz"
    echo "$ASDF_SHA256  $tmp/asdf.tar.gz" | sha256sum -c --quiet
    tar -xzf "$tmp/asdf.tar.gz" -C "$tmp" asdf
    install -Dm755 "$tmp/asdf" "$BIN/asdf"
}

# lenguaje <plugin> <repositorio> <prefijo de versión>
lenguaje() {
    local version
    if [ ! -d "$ASDF_DATA_DIR/plugins/$1" ]; then
        asdf plugin add "$1" "$2"
    fi
    version="$(asdf latest "$1" ${3:+"$3"})"
    [ -n "$version" ] || { echo "No hay ninguna versión de $1 que empiece por '$3'"; exit 1; }
    asdf install "$1" "$version"
    asdf set -u "$1" "$version"    # versión por defecto, en ~/.tool-versions
}

# JAVA_HOME, que usan Maven, Gradle y los IDE
java_home() {
    local linea='. "$HOME/.asdf/plugins/java/set-java-home.zsh"'
    if ! grep -qxF "$linea" "$HOME/.zshrc"; then
        printf '\n# JAVA_HOME según la versión activa en asdf\n%s\n' "$linea" >> "$HOME/.zshrc"
    fi
}

# unzip lo pide el plugin de Java; Rust necesita un compilador de C para enlazar
paquetes "Dependencias" unzip base-devel git

if command -v asdf > /dev/null; then
    ok "asdf" "ya instalado"
else
    paso "asdf $ASDF_VERSION" instalar_asdf
fi

paso "Java"    lenguaje java   https://github.com/halcyon/asdf-java.git    "$JAVA"
paso "Node.js" lenguaje nodejs https://github.com/asdf-vm/asdf-nodejs.git  "$NODEJS"
paso "Rust"    lenguaje rust   https://github.com/code-lever/asdf-rust.git "$RUST"

if [ -f "$HOME/.zshrc" ]; then
    paso "JAVA_HOME en zsh" java_home
fi
if ! grep -qE '^plugins=\(.*\basdf\b.*\)' "$HOME/.zshrc" 2> /dev/null; then
    aviso "Falta el plugin asdf en ~/.zshrc: ejecuta ./install.sh ohmyzsh"
fi
