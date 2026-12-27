#!/bin/sh
# What greetd starts: the login screen. Nothing is written on the text screen, everything goes to the journal
here=$(dirname "$(readlink -f "$0")")
done=${XDG_RUNTIME_DIR:-/tmp}/szatomi-login-done
rm -f "$done"
# An empty text screen without a cursor, it shows for a moment before the first picture
printf '\033[2J\033[H\033[?25l'
{
    if systemd-cat true; then systemd-cat -t szatomi-login Hyprland --config "$here/hyprland.lua"
    else Hyprland --config "$here/hyprland.lua" > /dev/null; fi
} 2> /dev/null
[ -e "$done" ] && exit 0
# It ended and nobody logged in. After a few times a text login comes here
printf '\033[?25hThe login screen stopped. journalctl -b -t szatomi-login says why.\n'
exit 1
