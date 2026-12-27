#!/usr/bin/env bash
# Installs the szatomi shell, on Arch or Fedora and what is made from them:
#   curl -fsSL https://raw.githubusercontent.com/szabikapvp/szatomi-shell/main/install.sh | bash
# Running it again repairs or finishes an install. Updates come in the shell's settings
set -euo pipefail
repo=${SZATOMI_REPO:-https://github.com/szabikapvp/szatomi-shell.git}
shell=${XDG_CONFIG_HOME:-$HOME/.config}/quickshell

main() {
    [ "$(id -u)" != 0 ] || { echo "Run this as yourself, not as root. It asks for your password when it needs it." >&2; exit 1; }
    # Out of its own folder when it's in one, otherwise it gets the last published version first
    local here
    here=$(cd "$(dirname "${BASH_SOURCE[0]:-/}")" 2> /dev/null && pwd || true)
    if [ -f "$here/install/setup.sh" ] && [ "$here" -ef "$shell" ]; then exec bash "$here/install/setup.sh" "$@"; fi

    if ! command -v git > /dev/null; then
        echo "Installing git"
        if grep -qwE '^ID(_LIKE)?=.*arch' /etc/os-release; then sudo pacman -S --needed git; else sudo dnf install git; fi
    fi
    if [ -d "$shell/.git" ] && git -C "$shell" remote get-url origin 2> /dev/null | grep -q szatomi-shell; then
        echo "The shell is already in $shell"
    else
        if [ -e "$shell" ] || [ -L "$shell" ]; then
            local kept
            kept="$shell.before-szatomi-$(date +%Y%m%d-%H%M%S)"
            mv "$shell" "$kept"
            mkdir -p "${XDG_STATE_HOME:-$HOME/.local/state}/szatomi"
            echo "$kept" >> "${XDG_STATE_HOME:-$HOME/.local/state}/szatomi/kept"
            echo "Your old $shell is now $kept"
        fi
        git clone --quiet "$repo" "$shell"
        local version=${SZATOMI_VERSION:-$(git -C "$shell" tag --list 'v[0-9]*' --sort=-version:refname | head -n 1)}
        [ -z "$version" ] || git -C "$shell" -c advice.detachedHead=false checkout --quiet "$version"
    fi
    exec bash "$shell/install/setup.sh" "$@"
}

# Read to the end before it starts. Questions come from the terminal, even when this comes from curl
if [ -t 0 ] || ! { : < /dev/tty; } 2> /dev/null; then main "$@"; else main "$@" < /dev/tty; fi
exit
