#!/bin/sh
# Runs each time something is copied: keeps it in the folder $1 under the sum of its content, and says what it was as
# kind, sum and the beginning of it on one line. What can't be kept is "other". Files are only remembered by their address
umask 077
case $CLIPBOARD_STATE in
    nil) echo "gone"; exit ;;
    clear) echo "cleared"; exit ;;
    sensitive) echo "secret"; exit ;;
esac
types=$(wl-paste -l 2>/dev/null)
has() { printf '%s\n' "$types" | grep -qxiE "$1"; }
if has 'x-kde-passwordManagerHint'; then echo "secret"; exit; fi
if has 'text/uri-list'; then kind=files type=text/uri-list
elif has 'text/plain(;charset=utf-8)?|UTF8_STRING|STRING|TEXT'; then kind=text type=text
elif has 'image/png'; then kind=picture type=image/png
elif has 'image/.*'; then kind=picture type=$(printf '%s\n' "$types" | grep -i '^image/' | head -1)
else echo "other"; exit; fi
mkdir -p "$1"; part=$1/.new.$$
wl-paste -n -t "$type" > "$part" 2>/dev/null
size=$(stat -c %s "$part")
if [ "$size" -eq 0 ] || [ "$size" -gt 50000000 ]; then rm -f "$part"; echo "other"; exit; fi
sum=$(md5sum < "$part" | cut -d' ' -f1)
mv -f "$part" "$1/$sum"
printf '%s %s ' "$kind" "$sum"
if [ $kind = picture ]; then printf %s "$type"; else head -c 2000 "$1/$sum" | tr '\n' '\037'; fi
echo
