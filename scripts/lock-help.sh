#!/bin/sh
# If the lock screen ever refuses the right password: Ctrl Alt F3, log in there, and run
#   sh ~/.config/quickshell/scripts/lock-help.sh
# It ends the lock screen and opens the desktop: whoever could log in there has given the password already. Then
# Ctrl Alt F1, or F2, goes back to the desktop
run=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
here=$(dirname "$(dirname "$(readlink -f "$0")")")
export XDG_RUNTIME_DIR="$run"
# The desktop that is locked: the given one, or the first that runs
export HYPRLAND_INSTANCE_SIGNATURE=${1:-$(hyprctl instances | sed -n "s/^instance \(.*\):$/\1/p" | head -n 1)}

# The script first, or it would start the lock screen again. Only those of this desktop
of() { tr '\0' '\n' < "/proc/$1/environ" 2> /dev/null | grep -qx "HYPRLAND_INSTANCE_SIGNATURE=$HYPRLAND_INSTANCE_SIGNATURE"; }
for name in "$here/scripts/lock.sh" "$here/lock.qml"; do
    for one in $(pgrep -f -- "$name"); do [ "$one" = $$ ] || ! of "$one" || kill "$one"; done
done
sleep 1
hyprctl eval 'hl.clear_crashed_lockscreen()'
printf open > "$run/szatomi-${HYPRLAND_INSTANCE_SIGNATURE##*_}/state"
echo "The desktop is open. Ctrl Alt F1 or F2 goes back to it, and exit logs out here."
