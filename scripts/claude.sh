#!/usr/bin/env bash
# Claude Code (instalador oficial)
. "$(dirname "$0")/lib.sh"

instalar_claude() {
    local instalador
    instalador="$(curl -fsSL https://claude.ai/install.sh)"
    bash -c "$instalador"
}

if command -v claude > /dev/null || [ -x "$HOME/.local/bin/claude" ]; then
    ok "Claude Code" "ya instalado"
else
    paso "Claude Code" instalar_claude
fi
