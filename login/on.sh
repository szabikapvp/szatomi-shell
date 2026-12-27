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
for part in greeter.qml assets components config fonts login modules services sounds utils values; do [ -e "$shell/$part" ] && cp -r "$shell/$part" "$new/"; done
mkdir -p "$new/hypr" && cp "$shell/hypr/builtin.lua" "$new/hypr/"
pointer=macOS-White
grep -qE '"dark": *false' "$home/.local/state/quickshell/by-shell/szatomi/login.json" 2> /dev/null && pointer=macOS
for icons in "$home/.local/share/icons" /usr/local/share/icons /usr/share/icons; do
    [ -d "$icons/$pointer" ] && { mkdir -p "$new/icons"; cp -r "$icons/$pointer" "$new/icons/"; break; }
done
chown -R root:root "$new"
chmod -R u=rwX,go=rX "$new"
[ -d "$place" ] && mv "$place" "$new.old"
mv "$new" "$place"
# Only copies of the shell, made by this script
rm -rf /usr/local/share/.szatomi-login.*.old /usr/local/share/szatomi-login.old-*

state=$saved/quickshell/by-shell/szatomi
install -d -o greeter -g greeter -m 700 "$saved" "$saved/quickshell" "$saved/quickshell/by-shell" "$state"
own=$home/.local/state/quickshell/by-shell/szatomi
[ -f "$own/login.json" ] && install -o greeter -g greeter -m 600 "$own/login.json" "$state/config.json"
[ -f "$own/login-screens.json" ] && install -o greeter -g greeter -m 600 "$own/login-screens.json" "$state/screens.json"
# A smaller copy of the wallpaper, because it's blurred anyway and a photo from a camera takes long to open
if [ -f "$own/login-wallpaper" ]; then
    small=$(mktemp)
    runuser -u "$person" -- magick "$own/login-wallpaper[0]" -auto-orient -resize '1920x1920^>' -quality 92 jpg:- > "$small" 2> /dev/null && [ -s "$small" ] || cp "$own/login-wallpaper" "$small"
    install -o greeter -g greeter -m 600 "$small" "$saved/wallpaper"
    rm -f "$small"
fi
[ -f "$own/login-keyboard.lua" ] && install -o greeter -g greeter -m 600 "$own/login-keyboard.lua" "$saved/keyboard.lua"
printf 'hl.env("XCURSOR_THEME", "%s")\n' "$pointer" > "$saved/pointer.lua"
[ $pointer != macOS ] || echo 'hl.config({ misc = { background_color = "0xffefeeea" } })' >> "$saved/pointer.lua"
chown greeter:greeter "$saved/pointer.lua"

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
command = "$place/login/start.sh"
user = "greeter"
T
# If it fails three times in a row, a plain text login comes on the same screen instead of a black one
mkdir -p /etc/systemd/system/greetd.service.d
cat > /etc/systemd/system/greetd.service.d/szatomi.conf <<T
[Unit]
StartLimitIntervalSec=120
StartLimitBurst=3
OnFailure=getty@tty1.service
T
before=$(cat "$saved/before")
[ "$before" != none ] && [ "$before" != greetd.service ] && systemctl disable "$before"
# Never without any login screen
systemctl enable greetd.service || { [ "$before" = none ] || systemctl enable "$before"; echo "greetd couldn't be switched on, so everything stays as it was."; exit 1; }
echo "Done. The new login screen is there from the next start on."
echo "To go back: sudo $shell/login/off.sh"
echo "If it doesn't come up: Ctrl Alt F3, log in, and run the same command there."
