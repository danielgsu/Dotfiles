#!/usr/bin/env bash
# Aspecto de KDE Plasma: Catppuccin Mocha, Papirus, Bibata, Inter, JetBrains Mono y Starship
# En el HP OMEN añade la página OMEN de Monitor del sistema (su sensor de NPU: hp-omen.sh)
# Para volver atrás: ./install.sh restaurar-aspecto
. "$(dirname "$0")/lib.sh"

ESQUEMA="CatppuccinMochaMauve"
ICONOS="Papirus-Dark"
CURSOR="Bibata-Modern-Ice"
FUENTE="Inter"
FUENTE_MONO="JetBrainsMono Nerd Font Mono"
OPACIDAD="0.92"    # terminal: 1 = opaca

CONFIG="$HOME/.config"
DATOS="$HOME/.local/share"
COPIA="$DATOS/dotfiles-aspecto-original"

if ! qdbus6 org.kde.plasmashell >/dev/null 2>&1; then
    aviso "No hay una sesión de Plasma abierta: me salto el aspecto"
    exit 0
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

# --- Copia de la configuración original (solo la primera vez) ---
copiar_original() {
    # Si se borró la copia con el aspecto ya aplicado, no se crea otra: no sería la original
    actual="$(kreadconfig6 --file kdeglobals --group General --key ColorScheme)"
    if [ ! -d "$COPIA" ] && [ "$actual" != "$ESQUEMA" ]; then
        mkdir -p "$COPIA.tmp"
        for f in kdeglobals kcminputrc plasmarc konsolerc yakuakerc plasmashellrc plasma-org.kde.plasma.desktop-appletsrc; do
            if [ -f "$CONFIG/$f" ]; then cp -p "$CONFIG/$f" "$COPIA.tmp/"; fi
        done
        mv "$COPIA.tmp" "$COPIA"
    fi
}

# --- Colores ---
colores() {
    curl -fsSL -o "$tmp/kde.tar.gz" \
        https://github.com/catppuccin/kde/releases/download/v0.4.0/Mocha-color-schemes.tar.gz
    echo "b40b21a06c5e5b59c4323582283141e635cfc7e15f01c0c6f9c9c2646d9f7aee  $tmp/kde.tar.gz" | sha256sum -c --quiet
    mkdir "$tmp/kde"
    tar -xzf "$tmp/kde.tar.gz" -C "$tmp/kde"
    mkdir -p "$DATOS/color-schemes" "$DATOS/konsole"
    find "$tmp/kde" -name "$ESQUEMA.colors" -exec cp {} "$DATOS/color-schemes/" \;
    plasma-apply-desktoptheme default    # sigue el esquema de color
    plasma-apply-colorscheme "$ESQUEMA"
}

# --- Iconos, cursor y fuentes ---
iconos_y_fuentes() {
    /usr/lib/plasma-changeicons "$ICONOS"
    plasma-apply-cursortheme "$CURSOR"

    fuente() { kwriteconfig6 --notify --file kdeglobals --group "$1" --key "$2" "$3,$4,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"; }
    fuente General font "$FUENTE" 10
    fuente General menuFont "$FUENTE" 10
    fuente General toolBarFont "$FUENTE" 10
    fuente General smallestReadableFont "$FUENTE" 8
    fuente WM activeFont "$FUENTE" 10
    fuente General fixed "$FUENTE_MONO" 10
}

# --- Konsole ---
konsole_perfil() {
    curl -fsSL -o "$tmp/mocha.colorscheme" \
        https://raw.githubusercontent.com/catppuccin/konsole/a4e18c1c8bba6c283ed3b539100050c3d9a80bee/themes/catppuccin-mocha.colorscheme
    cp "$tmp/mocha.colorscheme" "$DATOS/konsole/catppuccin-mocha.colorscheme"
    kwriteconfig6 --file "$DATOS/konsole/catppuccin-mocha.colorscheme" --group General --key Opacity "$OPACIDAD"
    kwriteconfig6 --file "$DATOS/konsole/catppuccin-mocha.colorscheme" --group General --key Blur true
    cat > "$DATOS/konsole/Catppuccin.profile" <<P
[Appearance]
ColorScheme=catppuccin-mocha
Font=$FUENTE_MONO,11

[General]
Command=/bin/zsh
Name=Catppuccin
P
    kwriteconfig6 --file konsolerc --group "Desktop Entry" --key DefaultProfile Catppuccin.profile
}

# --- Yakuake ---
yakuake_aspecto() {
    curl -fsSL -o "$tmp/yakuake.tar.gz" \
        https://github.com/catppuccin/yakuake/archive/3b4fa644a83022b8e920f60f4eaf4aa59f420640.tar.gz
    mkdir -p "$tmp/yakuake" "$DATOS/yakuake/skins/catppuccin-mocha"
    tar -xzf "$tmp/yakuake.tar.gz" -C "$tmp/yakuake" --strip-components=1
    cp -r "$tmp/yakuake/mocha/." "$DATOS/yakuake/skins/catppuccin-mocha/"
    opcion() { kwriteconfig6 --file yakuakerc --group "$1" --key "$2" "$3"; }
    opcion "Desktop Entry" DefaultProfile Catppuccin.profile
    opcion Appearance Skin catppuccin-mocha
    opcion Appearance Translucency true
    opcion Appearance BackgroundColor "30,30,46"
    opcion Appearance BackgroundColorOpacity 92
    opcion Window Width 80     # % de la pantalla
    opcion Window Height 55
}

# --- Starship ---
prompt() {
    if [ ! -f "$CONFIG/starship.toml" ]; then
        starship preset catppuccin-powerline -o "$CONFIG/starship.toml"
    fi
    if [ -f "$HOME/.zshrc" ]; then
        sed -i 's/^ZSH_THEME=.*/ZSH_THEME=""/' "$HOME/.zshrc"
        linea='eval "$(starship init zsh)"'
        grep -qxF "$linea" "$HOME/.zshrc" || printf '%s\n' "$linea" >> "$HOME/.zshrc"
    fi
}

# --- Panel: iconos centrados, sin paginador ni botón de escritorio ---
panel() {
    qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript '
panels().forEach(function (p) {
    var tareas = p.widgets("org.kde.plasma.icontasks")[0];
    if (!tareas || p.widgets("org.kde.plasma.panelspacer").length > 0) return;
    ["org.kde.plasma.pager", "org.kde.plasma.showdesktop"].forEach(function (t) {
        p.widgets(t).forEach(function (w) { w.remove(); });
    });
    var antes = p.addWidget("org.kde.plasma.panelspacer");
    antes.index = tareas.index;
    var despues = p.addWidget("org.kde.plasma.panelspacer");
    despues.index = tareas.index + 1;
});'
}

# --- Monitor del sistema ---
pagina_monitor() {
    mkdir -p "$DATOS/plasma-systemmonitor"
    # Solo si no existe: Monitor del sistema guarda ahí tus cambios
    if [ -f "$DATOS/plasma-systemmonitor/omen.page" ]; then
        echo "omen.page ya existe: se conserva (bórrala para recuperar la del repositorio)"
    else
        cp "$(dirname "$(readlink -f "$0")")/../monitor/omen.page" "$DATOS/plasma-systemmonitor/"
    fi
}

paquetes "Iconos, fuentes y Starship" papirus-icon-theme inter-font ttf-jetbrains-mono-nerd starship
paquetes_aur "Cursor Bibata" bibata-cursor-theme-bin
paso "Copia del aspecto original" copiar_original
paso "Colores Catppuccin Mocha" colores
paso "Iconos, cursor y fuentes" iconos_y_fuentes
paso "Konsole" konsole_perfil
paso "Yakuake" yakuake_aspecto
paso "Prompt Starship" prompt
paso "Panel" panel
if [ "$(cat /sys/class/dmi/id/board_name)" = 8D24 ]; then
    paso "Página OMEN del monitor" pagina_monitor
fi
aviso "Cierra la sesión y vuelve a entrar para verlo completo"
