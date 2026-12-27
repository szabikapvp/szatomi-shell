#!/bin/sh
# Takes over what the shell from before the guidebook had saved. It kept it in a folder named after the path of its
# shell.qml, this one has a name of its own. Only copies, and only what isn't there yet
set -eu
all=${XDG_STATE_HOME:-$HOME/.local/state}/quickshell/by-shell
old=$all/$(printf %s "${1:-$HOME/.config/quickshell/shell.qml}" | md5sum | cut -d' ' -f1)
new=$all/szatomi
[ -d "$old" ] || exit 0
mkdir -p "$new"
for file in settings displays audio apps music autoclicker; do
    [ ! -f "$old/$file.json" ] || [ -e "$new/$file.json" ] || cp -p "$old/$file.json" "$new/"
done
