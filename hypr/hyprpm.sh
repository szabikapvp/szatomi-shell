#!/bin/sh
# Loads the hyprpm plugins, for the Hyprland config's start hook. After a Hyprland update they have to be rebuilt
# first, and that needs the password (hyprpm keeps its headers under /var/cache), so instead of the plugins quietly
# going missing a terminal opens to rebuild them
out="$(hyprpm reload -n 2>&1)"
case "$out" in
    *"hyprpm update"*)
        exec kitty --title "Updating Hyprland plugins" sh -c '
            echo "Hyprland was updated, its plugins need a rebuild."
            hyprpm update && hyprpm reload -n
            echo; printf "Press Enter to close"; read _'
        ;;
esac
