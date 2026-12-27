#!/bin/sh
# Starts the chosen session after the login. What it writes goes to the journal, not on the text screen behind it
run=$(sh "$(dirname "$(readlink -f "$0")")/find.sh" | awk -F'\t' -v id="$1" '$1 == "session" && $2 == id { print $4; exit }')
printf '\033[2J\033[H\033[?25l'
if systemd-cat true 2> /dev/null; then exec systemd-cat -t szatomi-session sh -c "exec ${run:-start-hyprland}"; fi
exec sh -c "exec ${run:-start-hyprland}" > /dev/null 2>&1
