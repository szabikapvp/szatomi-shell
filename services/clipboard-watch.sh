#!/bin/sh
# Runs each time something is copied: keeps it in the folder $1 under the sum of its content, and says what it was as
# kind, when, sum and the beginning of it on one line. What can't be kept is "other". Files are only remembered by their
# address. wl-paste waits for this to end before it notices the next copy, so nothing here may wait for another program

# wl-paste also sends the content itself. Nobody reads that, and wl-copy gives nobody anything until it's read or closed
exec < /dev/null
umask 077
# Since the computer started, because the clock can jump back
read -r at _ < /proc/uptime

# A program that hangs keeps its content to itself, but no longer than this
ask() { limit=$1; shift; timeout -k 1 "$limit" wl-paste "$@" 2> /dev/null; }
has() { printf '%s\n' "$types" | grep -qxiE "$1"; }
keep() {
    # Some programs mark things as not secret
    if [ "$CLIPBOARD_STATE" = sensitive ] && [ "$(ask 5 -n -t x-kde-passwordManagerHint)" != public ]; then echo "secret $at"; return; fi
    types=$(ask 5 -l)
    if has 'text/uri-list'; then kind=files type=text/uri-list
    elif has 'text/plain(;charset=utf-8)?|UTF8_STRING|STRING|TEXT'; then kind=text type=text
    elif has 'image/png'; then kind=picture type=image/png
    elif has 'image/.*'; then kind=picture type=$(printf '%s\n' "$types" | grep -i '^image/' | head -1)
    else echo "other $at"; return; fi
    part=$1/.new.$at.$$
    mkdir -p "$1" && ask 30 -n -t "$type" > "$part" && size=$(stat -c %s "$part") && [ "$size" -gt 0 ] && [ "$size" -le 50000000 ] \
        && sum=$(md5sum < "$part" | cut -d' ' -f1) && mv -f "$part" "$1/$sum" || { rm -f "$part"; echo "other $at"; return; }
    if [ $kind = picture ]; then start=$type; else start=$(head -c 2000 "$1/$sum" | tr '\n\0' '\037 '); fi
    # In one piece, because several can be at it
    printf '%s\n' "$kind $at $sum $start"
}

case $CLIPBOARD_STATE in
    nil) echo "gone $at" ;;
    clear) echo "cleared $at" ;;
    *) keep "$1" & ;;
esac
