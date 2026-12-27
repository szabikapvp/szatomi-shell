#!/usr/bin/env bash
# Sets the shell up on this computer. Every step looks first whether it's done, so it can run again at any time.
#   setup.sh             everything, with questions
#   setup.sh --yes       no questions, nothing optional
#   setup.sh --try       only says what it would do
#   setup.sh --links     only what an update of the shell needs: no packages, no questions
# What it replaced is kept beside the original, and install/uninstall.sh puts it back
set -euo pipefail
here=$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)
config=${XDG_CONFIG_HOME:-$HOME/.config}
data=${XDG_DATA_HOME:-$HOME/.local/share}
state=${XDG_STATE_HOME:-$HOME/.local/state}/szatomi
stamp=$(date +%Y%m%d-%H%M%S)
oldest=0.55

yes='' try='' links=''
for one in "$@"; do
    case $one in
        --yes) yes=1 ;; --try) try=1 ;; --links) links=1 yes=1 ;;
        *) echo "Unknown: $one" >&2; exit 2 ;;
    esac
done

say() { printf '\n\033[1m%s\033[0m\n' "$*"; }
note() { printf '  %s\n' "$*"; }
bad() { printf '  \033[31m%s\033[0m\n' "$*"; problems+=("$*"); }
has() { command -v "$1" > /dev/null 2>&1; }
ask() { local answer; [ -z "$yes" ] || return 1; [ -z "$try" ] || { note "Would ask: $1"; return 1; }; read -rp "  $1 [y/N] " answer; [[ $answer == [yY]* ]]; }
run() { if [ -n "$try" ]; then note "Would run: $*"; else "$@"; fi; }
problems=() lacks=()

[ "$(id -u)" != 0 ] || { echo "Run this as yourself, not as root." >&2; exit 1; }
if [ -z "$try" ]; then
    mkdir -p "$state"
    exec > >(tee -a "$state/install.log") 2>&1
    echo "--- $(date), version $(cat "$here/VERSION")"
    trap 'code=$?; [ $code = 0 ] || printf "\n\033[31mIt stopped here.\033[0m Everything until now stays. Run it again to go on.\nThe log is %s\n" "$state/install.log"' EXIT
fi

# From the name the system gives itself, because pacman can be installed on Fedora too
case " $(. /etc/os-release; echo "${ID:-} ${ID_LIKE:-}") " in
    *" arch "*) family=arch ;;
    *" fedora "*) family=fedora ;;
    *) echo "This works on Arch and Fedora, and what is made from them." >&2; exit 1 ;;
esac
. "$here/install/packages.sh"
declare -n wanted=$family phone=${family}_phone boot=${family}_boot

there() { if [ $family = arch ]; then pacman -Qq "$1" > /dev/null 2>&1; else rpm -q "$1" > /dev/null 2>&1; fi; }
missing() { local one; for one in "$@"; do there "$one" || echo "$one"; done; }
install() {
    local need
    mapfile -t need < <(missing "$@")
    [ ${#need[@]} -gt 0 ] || { note "All there."; return 0; }
    note "Missing: ${need[*]}"
    # With the whole system, because Arch doesn't support only a part of it being new
    if [ $family = arch ]; then run sudo pacman -Syu --needed ${yes:+--noconfirm} "${need[@]}"
    else run sudo dnf install ${yes:+-y} --skip-unavailable "${need[@]}"; fi
    [ -z "$try" ] || return 0
    local one
    for one in "${need[@]}"; do ! there "$one" || echo "$one" >> "$state/packages"; done
}

if [ -z "$links" ]; then
    say "Programs"
    if [ $family = fedora ] && ! dnf copr list 2> /dev/null | grep -q nett00n/hyprland; then
        run sudo dnf install ${yes:+-y} dnf-plugins-core
        run sudo dnf copr enable -y nett00n/hyprland
    fi
    install "${wanted[@]}"
    # Some may only be there because of another program. When that one goes, they have to stay
    if [ $family = arch ]; then
        mapfile -t kept < <(comm -12 <(printf '%s\n' "${wanted[@]}" | sort -u) <(pacman -Qqd | sort))
        [ ${#kept[@]} = 0 ] || run sudo pacman -D --asexplicit "${kept[@]}" > /dev/null
    fi
    if [ -z "$try" ]; then
        for program in Hyprland qs kitty python3 wl-copy grim; do has $program || bad "$program is missing. The shell doesn't work without it."; done
    fi

    say "Extras"
    if [ $family = fedora ] && ! has gpu-screen-recorder && ask "Recording the screen? Fedora doesn't have its program, so it comes from someone's own collection, copr $recorder_from."; then
        run sudo dnf copr enable -y "$recorder_from"
        install gpu-screen-recorder
    fi
    if [ -n "$(missing "${phone[@]}")" ] && ask "KDE Connect, to share files and the clipboard with a phone?"; then install "${phone[@]}"; fi
    # Alone, Plymouth prints warnings of the kernel in yellow, so it's only offered where login/boot-on.sh can finish it
    if ! grep -qs /etc/kernel/cmdline_fb /usr/lib/kernel/install.d/90-loaderentry-fallback.install; then note "The logo while the computer starts needs systemd-boot with dracut as EndeavourOS sets it up. That isn't here, so it stays as it is."
    elif [ -n "$(missing "${boot[@]}")" ] && ask "The logo instead of text while the computer starts? It installs Plymouth, and you switch it on yourself afterwards."; then install "${boot[@]}"; fi

    if [ -z "$try" ]; then
        still=$(missing "${wanted[@]}" | paste -sd' ')
        [ -z "$still" ] || lacks+=("These packages couldn't be installed: $still")
        for program in "${!without[@]}"; do has "$program" || lacks+=("Without $program there is no ${without[$program]}."); done
    fi
fi

# SETTINGS

# $1 becomes a link to $2. What was there is moved beside it and remembered
link() {
    [ -e "$2" ] || { bad "$2 is missing."; return; }
    [ "$1" -ef "$2" ] && { note "$1 is already there."; return; }
    if [ -n "$try" ]; then note "Would link $1 to $2"; return; fi
    mkdir -p "$(dirname "$1")"
    if [ -e "$1" ] || [ -L "$1" ]; then
        mv "$1" "$1.before-szatomi-$stamp"
        printf '%s\t%s\n' "$1" "$1.before-szatomi-$stamp" >> "$state/replaced"
        note "Your old $1 is now $1.before-szatomi-$stamp"
    else printf '%s\t\n' "$1" >> "$state/replaced"; fi
    ln -s "$2" "$1"
    note "$1"
}
say "Settings of Hyprland and the terminal"
link "$config/hypr" "$here/hypr"
link "$config/kitty" "$here/kitty"

# Your own Hyprland settings. Never touched once it's there
own=$here/hypr/user.lua
if [ ! -e "$own" ]; then
    keyboard=$(localectl status 2> /dev/null || true)
    layout=$(sed -n 's/.*X11 Layout: *//p' <<< "$keyboard" | tr -cd 'a-z,')
    variant=$(sed -n 's/.*X11 Variant: *//p' <<< "$keyboard" | tr -cd 'a-z0-9_,-')
    if [ -n "$try" ]; then note "Would write $own with the keyboard layout ${layout:-us}"
    else
        cat > "$own" <<T
-- Your own Hyprland settings. Updates never touch this file

hl.config({
    input = {
        kb_layout = "${layout:-us}",
        kb_variant = "$variant",
    },
})
T
        note "Your own settings go into $own. The keyboard is ${layout:-us}."
    fi
fi

# Things of the first version that this one has itself. Its own file started them, so only yours can still do it
if [ -f "$own" ]; then
    while IFS=: read -r number text; do note "Line $number of $own still uses something of the old version: $(sed 's/^ *//' <<< "$text")"; done \
        < <(grep -nE 'copyq|hyprlock|hyprshot|hyprpm|hyprcapture|Bibata|autoclicker/|\bwal -' "$own" | grep -vE '^[0-9]+: *--' || true)
fi
# From the shell before the guidebook
run sh "$here/scripts/migrate-state.sh" "$here/shell.qml"

if [ -z "$links" ]; then
    say "Pointer"
    # Made by ful1e5, GPL 3.0. It comes straight from them, with its license
    release=https://github.com/ful1e5/apple_cursor/releases/download/v2.0.1
    if { [ -d "$data/icons/macOS" ] || [ -d /usr/share/icons/macOS ]; } && { [ -d "$data/icons/macOS-White" ] || [ -d /usr/share/icons/macOS-White ]; }; then note "Already there."
    elif [ -n "$try" ]; then note "Would download macOS.tar.xz and macOS-White.tar.xz from $release (8 MB)"
    else
        work=$(mktemp -d)
        if curl -fsSL -o "$work/macOS.tar.xz" "$release/macOS.tar.xz" && curl -fsSL -o "$work/macOS-White.tar.xz" "$release/macOS-White.tar.xz" \
            && curl -fsSL -o "$work/LICENSE" https://raw.githubusercontent.com/ful1e5/apple_cursor/v2.0.1/LICENSE; then
            mkdir -p "$data/icons" "$work/out"
            for name in macOS macOS-White; do
                tar -xJf "$work/$name.tar.xz" -C "$work/out"
                [ -d "$work/out/$name/cursors" ] || { bad "The pointer $name isn't what it should be."; continue; }
                [ -e "$data/icons/$name" ] || { cp "$work/LICENSE" "$work/out/$name/"; mv "$work/out/$name" "$data/icons/"; echo "$data/icons/$name" >> "$state/added"; }
            done
            note "macOS and macOS White."
        else bad "The pointer couldn't be downloaded. Run this again when there's internet."; fi
        rm -r "$work"
    fi

    # The shell asks for passwords itself, and only one program can do that
    for one in hyprpolkitagent.service plasma-polkit-agent.service; do
        if systemctl --user is-enabled --quiet $one 2> /dev/null && [ "$(systemctl --user is-enabled $one)" = enabled ] && ask "$one asks for passwords already. Switch it off, so the shell can do it?"; then
            run systemctl --user disable $one
            [ -n "$try" ] || echo "$one" >> "$state/agents"
        fi
    done

    say "Folders"
    run mkdir -p "$HOME/Pictures/wallpapers" "$HOME/Pictures/screenshots" "$HOME/Videos" "$HOME/Music"

    say "Wi-Fi and Bluetooth"
    # For the next start and not now, so a connection isn't cut in the middle
    if ! systemctl is-enabled --quiet bluetooth.service 2> /dev/null; then run sudo systemctl enable bluetooth.service || bad "Bluetooth couldn't be switched on."; fi
    if ! systemctl is-enabled --quiet NetworkManager.service 2> /dev/null; then
        other=
        for one in connman systemd-networkd iwd netctl; do systemctl is-enabled --quiet $one.service 2> /dev/null && other=$one; done
        if [ -n "$other" ]; then note "$other looks after your network, so it stays. The shell's Wi-Fi page needs NetworkManager."
        else run sudo systemctl enable NetworkManager.service || bad "NetworkManager couldn't be switched on."; fi
    fi

    version=$(Hyprland --version 2> /dev/null | sed -n 's/^Hyprland v\{0,1\}\([0-9.]*\).*/\1/p' | head -n 1)
    [ -n "$try" ] || [ "$(printf '%s\n' $oldest "${version:-0}" | sort -V | head -n 1)" = $oldest ] || bad "Hyprland ${version:-} is too old. It has to be $oldest or newer."
fi

if [ ${#problems[@]} -gt 0 ]; then
    say "Not everything worked"
    for one in "${problems[@]}"; do note "$one"; done
    note "Run it again after that: bash $here/install.sh"
    exit 1
fi
[ -z "$links" ] || exit 0
if [ ${#lacks[@]} -gt 0 ]; then
    say "What isn't there on this computer"
    for one in "${lacks[@]}"; do note "$one"; done
fi
say "Done"
if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then note "Log out and in again to start the shell."
else note "Choose Hyprland on the login screen to start it."; fi
if has plymouth && [ ! -d /var/lib/szatomi-boot ] && grep -qs /etc/kernel/cmdline_fb /usr/lib/kernel/install.d/90-loaderentry-fallback.install; then
    note "The logo while the computer starts: sudo $here/login/boot-on.sh"
fi
note "To take it off again: bash $here/install/uninstall.sh"
