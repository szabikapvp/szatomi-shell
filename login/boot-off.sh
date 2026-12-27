#!/bin/bash
# Takes the logo at the start away again, and brings back the text. Works from the fallback entry too
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "This needs sudo."; exit 1; }
saved=/var/lib/szatomi-boot
[ -e "$saved/before" ] || { echo "The logo at the start isn't switched on, there is nothing to go back from."; exit 0; }
esp=$(bootctl --print-boot-path)
token=$(cat /etc/kernel/entry-token 2> /dev/null || cat /etc/machine-id)
trap '[ $? = 0 ] || echo "It stopped before the end. Run it again. The fallback entry still starts the computer." >&2' EXIT

# Only the words it added, because the rest may have changed since
without() { local text=" $1 " word; for word in $(cat "$saved/added"); do text=${text/ $word / }; done; text=${text# }; echo "${text% }"; }
plain=$(tr -s '[:space:]' ' ' < /etc/kernel/cmdline)
without "${plain% }" > "$saved/cmdline"
grep -qE '(^| )root=' "$saved/cmdline"
cp "$saved/cmdline" /etc/kernel/cmdline
[ ! -e "$saved/made-cmdline_fb" ] || rm -f /etc/kernel/cmdline_fb
rm -f /etc/plymouth/plymouthd.conf
[ ! -f "$saved/plymouthd.conf" ] || cp -a "$saved/plymouthd.conf" /etc/plymouth/plymouthd.conf
rm -rf /usr/share/plymouth/themes/szatomi

for one in /usr/lib/modules/*/vmlinuz; do
    kernel=$(basename "$(dirname "$one")") place=$esp/$token/$(basename "$(dirname "$one")")
    entry=$esp/loader/entries/$token-$kernel.conf
    [ -f "$entry" ] || continue
    if [ -s "$saved/$kernel/initrd" ]; then new=$saved/$kernel/initrd
    else
        echo "Building the start of $kernel, this takes a moment"
        new=$saved/initrd
        dracut --force --hostonly --no-hostonly-cmdline "$new" "$kernel" > /dev/null 2>&1
    fi
    cp "$new" "$place/initrd.new"
    sync
    cmp -s "$new" "$place/initrd.new"
    mv "$place/initrd.new" "$place/initrd"
    while IFS= read -r text; do
        case $text in options*) text="options    $(without "$(sed 's/^options *//' <<< "$text")")" ;; esac
        printf '%s\n' "$text"
    done < "$entry" > "$saved/entry"
    cat "$saved/entry" > "$entry"
done
sync
rm -rf "${saved:?}"
echo "Done. The computer starts with text again."
