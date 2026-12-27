#!/bin/bash
# Makes szatomi's login screen the one of this computer, from the next start on. Nothing of the old one is removed:
# sudo login/off.sh goes back to it. Run it with sudo from your own account
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "This needs sudo."; exit 1; }
person=${SUDO_USER:?Run it with sudo from your own account, not as root}
[ "$person" != root ] || { echo "Run it with sudo from your own account, not as root."; exit 1; }
home=$(getent passwd "$person" | cut -d: -f6)
shell=$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)
place=/usr/local/share/szatomi-login
saved=/var/lib/szatomi-login
for program in greetd qs Hyprland; do command -v $program > /dev/null || { echo "$program isn't installed."; exit 1; }; done
id greeter > /dev/null 2>&1 || { echo "The user greeter is missing, it comes with greetd."; exit 1; }

# Its own copy, because the login screen can't look into anyone's home
new=$(mktemp -d /usr/local/share/.szatomi-login.XXXXXX)
for part in greeter.qml assets components config fonts icons login modules services sounds utils values; do [ -e "$shell/$part" ] && cp -r "$shell/$part" "$new/"; done
chown -R root:root "$new"
chmod -R u=rwX,go=rX "$new"
[ -d "$place" ] && mv "$place" "$place.old-$(date +%s)"
mv "$new" "$place"

state=$saved/quickshell/by-shell/szatomi
install -d -o greeter -g greeter -m 700 "$saved" "$saved/quickshell" "$saved/quickshell/by-shell" "$state"
own=$home/.local/state/quickshell/by-shell/szatomi
[ -f "$own/login.json" ] && install -o greeter -g greeter -m 600 "$own/login.json" "$state/config.json"
[ -f "$own/login-screens.json" ] && install -o greeter -g greeter -m 600 "$own/login-screens.json" "$state/screens.json"
[ -f "$own/login-wallpaper" ] && install -o greeter -g greeter -m 600 "$own/login-wallpaper" "$saved/wallpaper"
[ -f "$own/login-keyboard.lua" ] && install -o greeter -g greeter -m 600 "$own/login-keyboard.lua" "$saved/keyboard.lua"

# What was there before, for off.sh. Only the first time, so running this twice doesn't lose it
if [ ! -f "$saved/before" ]; then
    basename "$(readlink -f /etc/systemd/system/display-manager.service 2> /dev/null || echo none)" > "$saved/before"
    [ -f /etc/greetd/config.toml ] && cp -a /etc/greetd/config.toml /etc/greetd/config.toml.before-szatomi
fi
mkdir -p /etc/greetd
cat > /etc/greetd/config.toml <<T
[terminal]
vt = 1

[default_session]
command = "Hyprland --config $place/login/hyprland.lua"
user = "greeter"
T
before=$(cat "$saved/before")
[ "$before" != none ] && [ "$before" != greetd.service ] && systemctl disable "$before"
systemctl enable greetd.service
echo "Done. The new login screen is there from the next start on."
echo "To go back: sudo $shell/login/off.sh"
echo "If it doesn't come up: Ctrl Alt F3, log in, and run the same command there."
