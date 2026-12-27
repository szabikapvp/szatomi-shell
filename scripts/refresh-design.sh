#!/bin/sh
# Copies the values, fonts, icons, sounds and logo from a local copy of the szatomi design system into the shell.
# Usage: scripts/refresh-design.sh [folder], ~/Dev/szatomi-design-system by default
set -eu
from=${1:-$HOME/Dev/szatomi-design-system}
to=$(cd "$(dirname "$0")/.." && pwd)
[ -f "$from/values/Szatomi.qml" ] || { echo "There is no design system in $from" >&2; exit 1; }
command -v woff2_decompress >/dev/null || { echo "woff2_decompress is missing. It is in the package woff2." >&2; exit 1; }

cp -r "$from/values/." "$to/values/"
cp "$from/icons/FluentLine.ttf" "$from/icons/FluentFilled.ttf" "$from/icons/LICENSE-Fluent.txt" "$from/fonts/LICENSE-Geist.txt" "$to/fonts/"
cp "$from/icons/names.json" "$to/fonts/fluent-names.json"
# Only the finished sounds, their original recordings stay where they are
cp "$from"/sounds/*.wav "$from/sounds/README.md" "$to/sounds/"
cp "$from"/assets/Logos/*.svg "$to/assets/"

# Qt can't read woff2
work=$(mktemp -d)
trap 'rm -r "$work"' EXIT
for font in Geist GeistMono; do
    cp "$from/fonts/$font-Variable.woff2" "$work/$font.woff2"
    woff2_decompress "$work/$font.woff2"
    cp "$work/$font.ttf" "$to/fonts/$font.ttf"
done
chmod 644 "$to"/fonts/* "$to"/sounds/* "$to"/assets/*
"$to/scripts/build-app-colors.py"
echo "Copied from $from"
