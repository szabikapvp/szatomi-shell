#!/bin/sh
# Lists, finds, installs and removes fonts. Lists are lines of family, style and file with tabs between
names='%{family[0]}\t%{style[0]}\t%{file}\n'
action=$1; shift
case $action in
    list) fc-list --format "$names" ;;
    find)
        # Without files, those in Downloads. Zips are opened into the cache, only the fonts in them and without their folders
        cache=$1; shift
        if [ $# -eq 0 ]; then
            downloads=$(xdg-user-dir DOWNLOAD 2>/dev/null); [ -d "$downloads" ] || downloads=$HOME/Downloads
            find "$downloads" -maxdepth 2 -type f \( -iname '*.ttf' -o -iname '*.otf' -o -iname '*.zip' \) -size -60M 2>/dev/null
        else printf '%s\n' "$@"; fi | head -200 | while IFS= read -r file; do
            case $file in
                *.[zZ][iI][pP])
                    unzip -Z1 "$file" 2>/dev/null | grep -qiE '\.(ttf|otf)$' || continue
                    place=$cache/$(printf %s "$file" | md5sum | cut -c1-12)
                    [ -d "$place" ] || { mkdir -p "$place"; unzip -jqo "$file" '*.[tToO][tT][fF]' -x '__MACOSX/*' '*/__MACOSX/*' -d "$place" > /dev/null 2>&1; }
                    for one in "$place"/*; do [ -f "$one" ] && fc-scan --format "$names" "$one"; done ;;
                *) fc-scan --format "$names" "$file" ;;
            esac
        done ;;
    install) place=$1; shift; mkdir -p "$place" && cp -n -- "$@" "$place/" && fc-cache "$place" ;;
    move)
        # Every file remembers where it was
        place=$1; shift; mkdir -p "$place" || exit
        for file; do name=$(basename "$file"); mv -n -- "$file" "$place/$name" && printf '%s\n' "$file" > "$place/$name.from"; done
        fc-cache ;;
    back) for note in "$1"/*.from; do [ -f "$note" ] && mv -n -- "${note%.from}" "$(cat "$note")" && rm -- "$note"; done; rmdir "$1" 2>/dev/null; fc-cache ;;
esac
