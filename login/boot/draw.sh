#!/bin/bash
# Draws the pictures of the boot theme from the logo, the fonts and the colors of the shell. Only after one of them changed
set -euo pipefail
here=$(cd "$(dirname "$(readlink -f "$0")")" && pwd); shell=$here/../..
color() { grep -oP "color $1: .*" "$shell/values/Szatomi.qml" | grep -oP '#[0-9a-f]{6}' | sed -n "$([ "$2" = dark ] && echo 1 || echo 2)p"; }
for mode in light dark; do
    text=$(color text $mode) muted=$(color muted $mode) red=$(color accentText $mode)
    rm -rf "${here:?}/$mode"; mkdir -p "$here/$mode"; cd "$here/$mode"
    for size in 10 15 20 30 40; do
        px() { echo $(($1 * size / 10)); }
        sed "s/currentColor/$text/g" "$shell/assets/szatomi-logo.svg" | rsvg-convert -h "$(px 55)" -o logo-$size.png
        say() { magick -background none -fill "$2" -font "$shell/fonts/Geist.ttf" -pointsize "$(px "$3")" "label:$4" -strip "$1-$size.png"; }
        say check "$muted" 13 "Checking the disk"
        say network "$muted" 13 "Waiting for the network"
        say device "$muted" 13 "Waiting for a disk"
        say start "$muted" 13 "Still starting"
        say password "$muted" 13 "Password for the disk"
        say caps "$muted" 13 "Caps lock is on."
        say wrong "$red" 13 "That's not it. Try again."
        n=0; for letter in '#' '%' '&' '+' '=' '?' '*' 'x' 'o' '/'; do
            magick -background none -fill "$text" -font "$shell/fonts/GeistMono.ttf" -pointsize "$(px 27)" "label:${letter/\%/%%}" -strip "letter$n-$size.png"; n=$((n + 1))
        done
    done
    magick -size 1x1 "xc:$text" on.png
    magick -size 1x1 "xc:$text" -alpha set -channel A -evaluate set 14% off.png
done
