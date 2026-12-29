#!/bin/sh
# Gives other programs the shell's colors and font, or everything back as it was.
# Usage: apps.sh light|dark [text size, 1 is normal], or apps.sh off
# What was there before is kept in the state folder, once
set -eu
here=$(cd "$(dirname "$0")/.." && pwd)
config=${XDG_CONFIG_HOME:-$HOME/.config}
data=${XDG_DATA_HOME:-$HOME/.local/share}
kept=${XDG_STATE_HOME:-$HOME/.local/state}/szatomi/apps-before
look=org.gnome.desktop.interface
keys="font-name document-font-name monospace-font-name text-scaling-factor color-scheme cursor-theme cursor-size"
kde() { command -v kwriteconfig6 >/dev/null && { file=$1; shift; kwriteconfig6 --file "$config/$file" "$@"; } || true; }
# The colors that were chosen in the menu of one of KDE's programs. They would win over everyone's
own() { sed -n '/^\[UiSettings\]$/,/^\[/s/^ColorScheme=//p' "$1"; }

if [ "$1" = off ]; then
    [ -d "$kept" ] || exit 0
    while read -r key value; do gsettings set $look "$key" "$value"; done < "$kept/gsettings"
    rm -f "$config/gtk-4.0/gtk.css"
    [ ! -e "$kept/gtk.css" ] || cp -P "$kept/gtk.css" "$config/gtk-4.0/gtk.css"
    scheme=$(cat "$kept/scheme")
    if [ -n "$scheme" ]; then kde kdeglobals --group UiSettings --key ColorScheme "$scheme"; else kde kdeglobals --group UiSettings --key ColorScheme --delete; fi
    for file in "$kept"/own/*; do
        [ ! -e "$file" ] || kde "${file##*/}" --group UiSettings --key ColorScheme "$(cat "$file")"
    done
    mv "$kept" "$kept-$(date +%Y%m%d-%H%M%S)"
    exit 0
fi

if [ ! -d "$kept" ]; then
    mkdir -p "$kept.new"
    for key in $keys; do echo "$key $(gsettings get $look $key)"; done > "$kept.new/gsettings"
    [ ! -e "$config/gtk-4.0/gtk.css" ] || cp -P "$config/gtk-4.0/gtk.css" "$kept.new/gtk.css"
    (kreadconfig6 --file "$config/kdeglobals" --group UiSettings --key ColorScheme 2>/dev/null || true) > "$kept.new/scheme"
    mv "$kept.new" "$kept"
fi

# The fonts, for every program
new=
mkdir -p "$data/fonts/szatomi"
for font in Geist GeistMono; do
    cmp -s "$here/fonts/$font.ttf" "$data/fonts/szatomi/$font.ttf" || { cp "$here/fonts/$font.ttf" "$here/fonts/LICENSE-Geist.txt" "$data/fonts/szatomi/"; new=1; }
done
[ -z "$new" ] || fc-cache "$data/fonts" || true

# GTK. 10 points are 13 px
gsettings set $look font-name "Geist 10"
gsettings set $look document-font-name "Geist 10"
gsettings set $look monospace-font-name "Geist Mono 10"
gsettings set $look text-scaling-factor "${2:-1}"
gsettings set $look color-scheme "prefer-$1"
mkdir -p "$config/gtk-4.0"
cmp -s "$here/values/gtk.css" "$config/gtk-4.0/gtk.css" || { rm -f "$config/gtk-4.0/gtk.css"; cp "$here/values/gtk.css" "$config/gtk-4.0/gtk.css"; }

# KDE's programs, like Dolphin
mkdir -p "$data/color-schemes"
cp "$here/apps/SzatomiLight.colors" "$here/apps/SzatomiDark.colors" "$data/color-schemes/"
kde kdeglobals --group UiSettings --key ColorScheme "$([ "$1" = dark ] && echo SzatomiDark || echo SzatomiLight)"
for file in "$config"/*rc; do
    [ -f "$file" ] && [ -n "$(own "$file")" ] || continue
    mkdir -p "$kept/own"
    own "$file" > "$kept/own/${file##*/}"
    sed -i --follow-symlinks '/^\[UiSettings\]$/,/^\[/{/^ColorScheme=/d}' "$file"
done
