#!/bin/bash
# The logo and a row of squares while the computer starts, instead of text. For systemd-boot with the entries
# EndeavourOS makes with dracut. Anything else it leaves alone. The fallback entry stays as it is, and login/boot-off.sh
# goes back. Run it with sudo from your own account
set -euo pipefail
stop() { echo "$*" >&2; echo "Nothing was changed." >&2; trap - EXIT; exit 1; }
[ "$(id -u)" = 0 ] || stop "This needs sudo."
person=${SUDO_USER:-root}
[ "$person" != root ] || stop "Run it with sudo from your own account, not as root."
home=$(getent passwd "$person" | cut -d: -f6)
here=$(cd "$(dirname "$(readlink -f "$0")")" && pwd)
saved=/var/lib/szatomi-boot
themes=/usr/share/plymouth/themes
hooks=/usr/lib/kernel/install.d

# IS THIS A COMPUTER IT KNOWS

for program in plymouth plymouthd dracut lsinitrd bootctl kernel-install; do command -v $program > /dev/null || stop "$program isn't installed."; done
[ -d /sys/firmware/efi ] || stop "This computer doesn't start with UEFI."
[ -f $hooks/90-loaderentry-kifd.install ] && grep -q /etc/kernel/cmdline_fb $hooks/90-loaderentry-fallback.install 2> /dev/null \
    || stop "The boot entries here aren't made by kernel-install-for-dracut, which is the only way it knows."
[ -s /etc/kernel/cmdline ] || stop "/etc/kernel/cmdline is missing, where the boot options come from."
grep -qE '(^| )root=' /etc/kernel/cmdline || stop "There is no root= in /etc/kernel/cmdline."
[ "$(wc -l < /etc/kernel/cmdline)" -le 1 ] || stop "/etc/kernel/cmdline has more than one line."
esp=$(bootctl --print-boot-path 2> /dev/null) || stop "The boot partition wasn't found."
token=$(cat /etc/kernel/entry-token 2> /dev/null || cat /etc/machine-id)
kernels=()
for one in /usr/lib/modules/*/vmlinuz; do [ -f "$one" ] && kernels+=("$(basename "$(dirname "$one")")"); done
[ ${#kernels[@]} -gt 0 ] || stop "There is no kernel in /usr/lib/modules."
plain=$(tr -s '[:space:]' ' ' < /etc/kernel/cmdline); plain=${plain% }
options() { sed -n 's/^options *//p' "$1" | sed -E 's/ *systemd\.machine_id=[^ ]*//; s/ *$//'; }
for kernel in "${kernels[@]}"; do
    entry=$esp/loader/entries/$token-$kernel
    for file in "$entry.conf" "$entry-fallback.conf" "$esp/$token/$kernel/linux" "$esp/$token/$kernel/initrd" "$esp/$token/$kernel/initrd-fallback"; do
        [ -s "$file" ] || stop "$file is missing, so there might be no way back."
    done
    [ "$(options "$entry.conf")" = "$plain" ] || stop "The options of $entry.conf aren't the ones in /etc/kernel/cmdline."
    grep -q "^initrd .*/$kernel/initrd$" "$entry.conf" && grep -q "^initrd .*/$kernel/initrd-fallback$" "$entry-fallback.conf" || stop "The entries of $kernel aren't what they should be."
done
largest=$(stat -c %s "$esp/$token"/*/initrd | sort -n | tail -n 1)
free() { df -B1 --output=avail "$1" | tail -n 1; }
[ "$(free "$esp")" -gt $((largest + 50000000)) ] || stop "There isn't enough room on $esp."
[ "$(free /var/lib)" -gt $(((largest + 50000000) * 2 * ${#kernels[@]})) ] || stop "There isn't enough room on the disk."

# The login screen that comes after it, in the same colors
if [ "$(basename "$(readlink -f /etc/systemd/system/display-manager.service 2> /dev/null || echo none)")" = greetd.service ] && grep -qs szatomi-login /etc/greetd/config.toml; then
    echo "Bringing szatomi's login screen up to date"
    bash "$here/on.sh" > /dev/null || stop "The login screen couldn't be brought up to date."
fi

# EVERYTHING IT CHANGES IS KEPT FIRST, and put back when a step fails

[ ! -e "$saved/before" ] || again=1
work=$(mktemp -d /var/lib/.szatomi-boot.XXXXXX)
chmod 700 "$work"
mkdir "$work/undo"
# $1 as it is now. A name without a copy means it wasn't there
keep() { echo "$1" >> "$work/undo/list"; if [ -e "$1" ]; then mkdir -p "$work/undo/files$(dirname "$1")"; cp -a "$1" "$work/undo/files$1"; fi; }
back() {
    trap - EXIT
    echo "Something went wrong, so everything is put back." >&2
    local one
    while read -r one; do
        rm -rf "${one:?}"
        [ ! -e "$work/undo/files$one" ] || cp -a "$work/undo/files$one" "$one"
    done < "$work/undo/list"
    sync
    rm -rf "${work:?}"
    echo "It is as it was before." >&2
    exit 1
}
trap back EXIT
for one in /etc/kernel/cmdline /etc/kernel/cmdline_fb /etc/plymouth/plymouthd.conf $themes/szatomi "$saved"; do keep "$one"; done
for kernel in "${kernels[@]}"; do keep "$esp/loader/entries/$token-$kernel.conf"; keep "$esp/$token/$kernel/initrd"; done
fallback() { cat "$esp"/loader/entries/"$token"-*-fallback.conf "$esp/$token"/*/initrd-fallback | sha256sum; }
untouched=$(fallback)

# What boot-off.sh puts back. Only the first time, so running this twice doesn't lose it
if [ -z "${again:-}" ]; then
    mkdir -p "$saved"
    chmod 700 "$saved"
    [ ! -f /etc/plymouth/plymouthd.conf ] || cp -a /etc/plymouth/plymouthd.conf "$saved/plymouthd.conf"
    [ -e /etc/kernel/cmdline_fb ] || touch "$saved/made-cmdline_fb"
    for kernel in "${kernels[@]}"; do mkdir -p "$saved/$kernel"; cp "$esp/$token/$kernel/initrd" "$saved/$kernel/initrd"; done
fi

# THE PICTURE

# Width, height and size of a laptop's own display. Its height in centimeters is the 23rd byte of what it says about itself
panel() {
    local one centimeters high dots
    for one in "${SCREENS:-/sys/class/drm}"/card*-{eDP,LVDS,DSI}-*; do
        [ -s "$one/edid" ] && [ -s "$one/modes" ] || continue
        centimeters=$(od -An -tu1 -j22 -N1 "$one/edid" | tr -d ' ')
        high=$(head -n 1 "$one/modes" | sed -E 's/.*x([0-9]+).*/\1/')
        [ "$centimeters" -gt 0 ] || continue
        dots=$((high * 254 / centimeters / 100))
        echo "$(head -n 1 "$one/modes" | cut -dx -f1) $high $((dots >= 290 ? 30 : dots >= 185 ? 20 : dots >= 135 ? 15 : 10))"
        return
    done
    echo '0 0 10'
}

mode=dark
grep -qE '"dark": *false' "$home/.local/state/quickshell/by-shell/szatomi/login.json" 2> /dev/null && mode=light
ground='0, 0, 0'
[ $mode = dark ] || ground='0.937, 0.933, 0.918'
rm -rf ${themes:?}/szatomi
mkdir -p $themes/szatomi /etc/plymouth
cp "$here/boot/$mode/"*.png $themes/szatomi/
read -r panelwide panelhigh panelsize < <(panel)
sed "s/(GROUND)/($ground)/; s/PANELWIDE/$panelwide/; s/PANELHIGH/$panelhigh/; s/PANELSIZE/$panelsize/" "$here/boot/szatomi.script" > $themes/szatomi/szatomi.script
cat > $themes/szatomi/szatomi.plymouth <<T
[Plymouth Theme]
Name=szatomi
Description=The logo and a row of squares
ModuleName=script

[script]
ImageDir=$themes/szatomi
ScriptFile=$themes/szatomi/szatomi.script
T
chmod -R u=rwX,go=rX $themes/szatomi
# The sizes above are whole pixels, so Plymouth must not make them larger once more
printf '[Daemon]\nTheme=szatomi\nDeviceScale=1\n' > /etc/plymouth/plymouthd.conf

# THE BOOT OPTIONS. The fallback entry gets a file of its own with the old ones, also for later kernels

[ -e /etc/kernel/cmdline_fb ] || cp /etc/kernel/cmdline /etc/kernel/cmdline_fb
line=$plain added=$(cat "$saved/added" 2> /dev/null || true)
for word in quiet splash; do [[ " $line " == *" $word "* ]] || { line="$line $word"; added="$added $word"; }; done
printf '%s\n' "$line" > /etc/kernel/cmdline
printf '%s' "$added" > "$saved/added"

# THE FIRST PART OF THE START, for every kernel. Built beside it with the options of dracut-rebuild, and only used when
# it's complete

for kernel in "${kernels[@]}"; do
    echo "Building the start of $kernel, this takes a moment"
    dracut --force --hostonly --no-hostonly-cmdline "$work/initrd" "$kernel" > "$work/log" 2>&1 || { tail -n 20 "$work/log" >&2; false; }
    [ "$(stat -c %s "$work/initrd")" -gt 5000000 ]
    lsinitrd "$work/initrd" > "$work/list"
    for part in usr/bin/plymouthd plymouth/script.so themes/szatomi/szatomi.script themes/szatomi/logo-10.png etc/plymouth/plymouthd.conf "lib/modules/$kernel/" usr/lib/systemd/systemd; do
        grep -qF "$part" "$work/list" || { echo "$part didn't get into it." >&2; false; }
    done
    place=$esp/$token/$kernel
    cp "$work/initrd" "$place/initrd.new"
    sync
    cmp -s "$work/initrd" "$place/initrd.new"
    mv "$place/initrd.new" "$place/initrd"
    entry=$esp/loader/entries/$token-$kernel.conf
    id=$(sed -n 's/^options.* \(systemd\.machine_id=[^ ]*\).*/\1/p' "$entry")
    { sed '/^options/,$d' "$entry"; echo "options    $line${id:+ $id}"; sed '1,/^options/d' "$entry"; } > "$work/entry"
    [ "$(options "$work/entry")" = "$line" ] && [ "$(wc -l < "$work/entry")" = "$(wc -l < "$entry")" ]
    cat "$work/entry" > "$entry"
done
touch "$saved/before"
sync
[ "$(fallback)" = "$untouched" ] || { echo "The fallback entry isn't the same anymore." >&2; false; }
trap - EXIT
rm -rf "${work:?}"
wait=$(sed -nE 's/^timeout +([^ ]+).*/\1/p' "$esp/loader/loader.conf" 2> /dev/null || true)
echo "Done. The next start shows the logo."
echo "To go back: sudo $here/boot-off.sh"
case $wait in
    '' | 0 | menu-hidden) echo "If it doesn't start: hold Space while the computer starts, and choose the entry that ends with fallback." ;;
    *[!0-9]*) echo "If it doesn't start: choose the entry that ends with fallback in the menu at the start. It waits for you." ;;
    *) echo "If it doesn't start: choose the entry that ends with fallback in the menu at the start. It waits $wait seconds." ;;
esac
