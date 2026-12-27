#!/usr/bin/env bash
# Takes the shell off and puts back what was there before. Programs, your own files and the shell's folder stay:
# they are named at the end. Nothing is deleted
set -euo pipefail
here=$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)
state=${XDG_STATE_HOME:-$HOME/.local/state}/szatomi
[ -f "$state/replaced" ] || { echo "The installer wasn't used on this computer." >&2; exit 1; }
if [ "${1:-}" != --yes ]; then read -rp "Take the szatomi shell off and bring back your old settings? [y/N] " answer; [[ $answer == [yY]* ]] || exit 0; fi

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
done < "$state/replaced"
mv "$state/replaced" "$state/replaced-$(date +%Y%m%d-%H%M%S)"
if [ -s "$state/agents" ]; then
    while read -r one; do systemctl --user enable "$one" || true; done < "$state/agents"
    mv "$state/agents" "$state/agents-$(date +%Y%m%d-%H%M%S)"
fi

echo
echo "The shell itself is still in $here. You can delete that folder. Your Hyprland settings are in hypr/user.lua there."
[ ! -s "$state/kept" ] || { echo "What was in its place before:"; sed 's/^/  /' "$state/kept"; }
[ ! -s "$state/added" ] || { echo "The pointers it added:"; sed 's/^/  /' "$state/added"; }
[ ! -s "$state/packages" ] || { echo "Programs it installed, in case you don't need them anymore:"; sort -u "$state/packages" | tr '\n' ' ' | fold -sw 76 | sed 's/^/  /'; echo; }
echo "Log out to leave the shell."
