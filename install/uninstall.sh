#!/usr/bin/env bash
# Takes the shell off and puts back what was there before. Programs, your own files and the shell's folder stay:
# they are named at the end. Nothing is deleted
set -euo pipefail
# Read to the end before it starts, because its folder can move
{
here=$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)
state=${XDG_STATE_HOME:-$HOME/.local/state}/szatomi

# The first version of the shell, put aside by install.sh or by hand
older=''
while read -r one; do
    if [ -f "$one/shell.qml" ] && [ ! -f "$one/install/setup.sh" ] && git -C "$one" remote get-url origin 2> /dev/null | grep -q szatomi-shell; then older=$one; fi
done < <(echo "$here.old"; cat "$state/older" 2> /dev/null || true)
[ -f "$state/replaced" ] || [ -n "$older" ] || { echo "The installer wasn't used on this computer." >&2; exit 1; }
if [ "${1:-}" != --yes ]; then read -rp "Take the szatomi shell off and bring back your old settings? [y/N] " answer; [[ $answer == [yY]* ]] || exit 0; fi

if [ -d /var/lib/szatomi-boot ]; then
    echo "The logo while the computer starts is still switched on. This first: sudo $here/login/boot-off.sh" >&2
    exit 1
fi
if systemctl is-enabled --quiet greetd.service 2> /dev/null && [ -d /var/lib/szatomi-login ]; then
    echo "The login screen is still szatomi's. This first: sudo $here/login/off.sh" >&2
    exit 1
fi
sh "$here/scripts/apps.sh" off || true
while IFS=$'\t' read -r place before; do
    [ -L "$place" ] || continue
    case $(readlink -f "$place") in "$here"/*) ;; *) continue ;; esac
    unlink "$place"
    if [ -n "$before" ] && [ -e "$before" ]; then mv "$before" "$place"; echo "Back: $place"; else echo "Gone: $place"; fi
done < <(cat "$state/replaced" 2> /dev/null || true)
stamp=$(date +%Y%m%d-%H%M%S)
[ ! -f "$state/replaced" ] || mv "$state/replaced" "$state/replaced-$stamp"
if [ -s "$state/agents" ]; then
    while read -r one; do systemctl --user enable "$one" || true; done < "$state/agents"
    mv "$state/agents" "$state/agents-$(date +%Y%m%d-%H%M%S)"
fi

# Everything points into this folder, so the two change places
if [ -n "$older" ]; then
    aside=$here.szatomi-$stamp
    if [ -f "$here/hypr/user.lua" ] && ! cmp -s "$here/hypr/user.lua" "$older/hypr/user.lua"; then
        [ ! -f "$older/hypr/user.lua" ] || cp -p "$older/hypr/user.lua" "$older/hypr/user.lua.before-$stamp"
        cp -p "$here/hypr/user.lua" "$older/hypr/user.lua"
        echo "Your hypr/user.lua goes back with what you changed since. How it was before is beside it."
    fi
    mv "$here" "$aside"
    mv "$older" "$here" || { mv "$aside" "$here"; echo "The old version couldn't be put back. It is still $older" >&2; exit 1; }
    [ ! -f "$state/older" ] || mv "$state/older" "$state/older-$stamp"
    echo "Back: $here, the old version of the shell"
    here=$aside
fi

echo
echo "The shell itself is still in $here. You can delete that folder. Your Hyprland settings are in hypr/user.lua there."
[ ! -s "$state/kept" ] || { echo "What was in its place before:"; sed 's/^/  /' "$state/kept"; }
[ ! -s "$state/added" ] || { echo "The pointers it added:"; sed 's/^/  /' "$state/added"; }
[ ! -s "$state/packages" ] || { echo "Programs it installed, in case you don't need them anymore:"; sort -u "$state/packages" | tr '\n' ' ' | fold -sw 76 | sed 's/^/  /'; echo; }
echo "Log out to leave the shell."
exit
}
