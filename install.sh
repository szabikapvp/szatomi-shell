#!/usr/bin/env bash
# Installs the szatomi shell, on Arch or Fedora and what is made from them:
#   curl -fsSL https://raw.githubusercontent.com/szabikapvp/szatomi-shell/main/install.sh | bash
# Running it again repairs or finishes an install. Updates come in the shell's settings
set -euo pipefail
repo=${SZATOMI_REPO:-https://github.com/szabikapvp/szatomi-shell.git}
shell=${XDG_CONFIG_HOME:-$HOME/.config}/quickshell

stamp=$(date +%Y%m%d-%H%M%S)

ours() { [ -e "$1/.git" ] && git -C "$1" remote get-url origin 2> /dev/null | grep -q szatomi-shell; }

# Your own Hyprland settings come along. The first version had the keyboard in a file that isn't yours, so it's added
carry() {
    local own=$new/hypr/user.lua keyboard
    [ ! -f "$shell/hypr/user.lua" ] || cp -p "$shell/hypr/user.lua" "$own"
    if [ -f "$own" ] && grep -vE '^ *--' "$own" | grep -q kb_layout; then return 0; fi
    keyboard=$(sed -nE 's/^ *kb_(layout|variant) *= *"([a-z0-9_,-]*)".*/        kb_\1 = "\2",/p' "$shell/hypr/hyprland.lua" 2> /dev/null || true)
    [ -z "$keyboard" ] || printf '%s\n' "$([ -f "$own" ] || echo '-- Your own Hyprland settings. Updates never touch this file')" '' 'hl.config({' '    input = {' "$keyboard" '    },' '})' >> "$own"
}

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
    if ours "$shell" && [ -f "$shell/install/setup.sh" ]; then
        echo "The shell is already in $shell"
    else
        # Beside it first, so nothing changes when the download fails
        mkdir -p "$(dirname "$shell")"
        new=$(mktemp -d "$shell.new-XXXXXX")
        trap 'rm -rf "${new:?}"; echo "The shell could not be downloaded. Nothing was changed, so try again later." >&2' EXIT
        git clone --quiet "$repo" "$new"
        local version=${SZATOMI_VERSION:-$(git -C "$new" tag --list 'v[0-9]*' --sort=-version:refname | head -n 1)}
        [ -z "$version" ] || git -C "$new" -c advice.detachedHead=false checkout --quiet "$version"
        [ -f "$new/install/setup.sh" ]
        chmod 755 "$new"
        local old=''
        if ours "$shell"; then old=1; carry; fi
        local kept="$shell.before-szatomi-$stamp" memory=${XDG_STATE_HOME:-$HOME/.local/state}/szatomi
        if [ -e "$shell" ] || [ -L "$shell" ]; then
            mkdir -p "$memory"
            mv "$shell" "$kept"
            mv "$new" "$shell" || { mv "$kept" "$shell"; false; }
            # The old version is what uninstall.sh brings back, because Hyprland's settings were already in it
            echo "$kept" >> "$memory/$([ -n "$old" ] && echo older || echo kept)"
            if [ -n "$old" ]; then echo "The old version of the shell is now $kept, with everything you changed in it"
            else echo "Your old $shell is now $kept"; fi
        else mv "$new" "$shell"; fi
        trap - EXIT
    fi
    exec bash "$shell/install/setup.sh" "$@"
}

# Read to the end before it starts. Questions come from the terminal, even when this comes from curl
if [ -t 0 ] || ! { : < /dev/tty; } 2> /dev/null; then main "$@"; else main "$@" < /dev/tty; fi
exit
