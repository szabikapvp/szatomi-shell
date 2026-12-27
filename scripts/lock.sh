#!/bin/sh
# Locks the screen with its own process, so nothing that happens to the shell can open or break it. If it ends without
# the password it starts again: Hyprland keeps the screen locked and lets the new one take over
folder=${1:?needs the folder for its state}
shell=$(dirname "$(dirname "$(readlink -f "$0")")")
mkdir -p "$folder" && chmod 700 "$folder"
exec 9> "$folder/only-one"
flock -n 9 || exit 0
printf starting > "$folder/state"
tries=0
while :; do
    qs -p "$shell/lock.qml" 9>&- > "$folder/log" 2>&1 && break
    # One that never came up isn't tried forever, one that was locked is
    [ "$(cat "$folder/state")" = locked ] || tries=$((tries + 1))
    [ $tries -ge 3 ] && break
    export SZATOMI_LOCK=again
    sleep 0.3
done
printf open > "$folder/state"
# The pictures of the desktop it covered
rm -f -- "${folder:?}"/*.ppm
