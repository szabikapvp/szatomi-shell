#!/usr/bin/env bash
# Updates of the shell and the system, for services/Updates.qml. Works in a terminal too.
#   updates.sh check                  one line each: from, name, old version, new version, bytes
#   updates.sh install <from>…        installs all of shell, system, aur
# The shell comes last. If the new one doesn't come up, the old one is put back
set -uo pipefail
here=$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)
state=${XDG_STATE_HOME:-$HOME/.local/state}/szatomi
run=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/szatomi-$(sed 's/.*_//' <<< "${HYPRLAND_INSTANCE_SIGNATURE:-none}")
export GIT_TERMINAL_PROMPT=0 LC_ALL=C.UTF-8
mkdir -p "$state" "$run"
line() { local IFS=$'\t'; printf '%s\n' "$*"; }
has() { command -v "$1" > /dev/null 2>&1; }
# arch, fedora or nothing, from the name the system gives itself. pacman can be installed on Fedora too
family() { case " $(. /etc/os-release; echo "${ID:-} ${ID_LIKE:-}") " in *" arch "*) echo arch ;; *" fedora "*) echo fedora ;; esac; }
repo() { git -C "$here" "$@"; }
# The release that is here. Its tag decides, as it does for what is published, so the two can't disagree. Without git it's in the file
version() {
    local tag
    if [ -e "$here/.git" ] && tag=$(repo describe --tags --abbrev=0 --match 'v[0-9]*' 2> /dev/null); then echo "${tag#v}"; else tr -cd '0-9.' < "$here/VERSION"; fi
}
newer() { [ "$1" != "$2" ] && [ "$(printf '%s\n' "$1" "$2" | sort -V | tail -n 1)" = "$1" ]; }
# Only whole, published versions, never something like v2.0.0-beta
published() { timeout 30 git -C "$here" ls-remote --tags --refs origin 'v*' | sed -n 's/.*refs\/tags\/v\([0-9][0-9.]*\)$/\1/p' | sort -V | tail -n 1; }

check() {
    local new now failed='' out code
    now=$(version)
    if [ -e "$here/.git" ]; then
        if new=$(published); then
            if [ -n "$new" ] && newer "$new" "$now"; then
                line shell "szatomi shell" "$now" "$new" 0
                # What changed since the version that's here
                timeout 60 git -C "$here" fetch --quiet origin "refs/tags/v$new:refs/tags/v$new" 2> /dev/null
                repo show "v$new:CHANGELOG.md" 2> /dev/null | awk -v now="$now" '/^## /{on=1; if ($2 == now) exit} on && /^- /{sub(/^- /, ""); print "change\t" $0}'
            fi
        else failed=1; fi
    fi
    if [ "$(family)" = arch ] && has checkupdates; then
        out=$(timeout 120 checkupdates 2> /dev/null); code=$?
        # 2 means there's nothing new
        [ $code = 0 ] || [ $code = 2 ] || failed=1
        if [ -n "$out" ]; then
            local db=${CHECKUPDATES_DB:-${TMPDIR:-/tmp}/checkup-db-$(id -u)}
            awk 'NR == FNR { size[$1] = $2; next } NF >= 4 { print "system\t" $1 "\t" $2 "\t" $4 "\t" size[$1] + 0 }' \
                <(pacman -Sup --print-format '%n %s' --dbpath "$db" 2> /dev/null | grep -E '^[^ ]+ [0-9]+$') <(printf '%s\n' "$out")
        fi
        if has yay; then timeout 60 yay -Qua 2> /dev/null | awk '$3 == "->" { print "aur\t" $1 "\t" $2 "\t" $4 "\t0" }'; fi
    elif [ "$(family)" = fedora ]; then
        if out=$(timeout 180 dnf -q repoquery --upgrades --latest-limit=1 --qf '%{name}\t%{version}-%{release}\t%{downloadsize}\n' 2> /dev/null); then
            printf '%b\n' "$out" | sort -u | while IFS=$'\t' read -r name new size; do
                [ -z "$name" ] || line system "$name" "$(rpm -q --qf '%{version}-%{release}' "$name" 2> /dev/null | head -c 60)" "$new" "${size:-0}"
            done
        else failed=1; fi
    fi
    [ -z "$failed" ] || { line failed; return 1; }
}

# INSTALLING

say() { line "$@" > "$state/update.new" && mv "$state/update.new" "$state/update"; }

system() {
    say running system
    echo "== The system"
    if [ "$(family)" = arch ]; then pkexec pacman -Syu --noconfirm; else pkexec dnf upgrade -y; fi
}
aur() {
    say running aur
    echo "== Packages from the AUR"
    yay -Sua --noconfirm --answerdiff None --answerclean None --answeredit None --sudo pkexec
}

start() { hyprctl dispatch "hl.dsp.exec_cmd(\"qs -p $here\")" > /dev/null; }
# Only the shell of this folder and this desktop
own() {
    local one
    for one in $(pgrep -x qs); do
        case "$(tr '\0' ' ' < "/proc/$one/cmdline" 2> /dev/null)" in "qs -p $here "* | "qs -p $here/shell.qml "*) ;; *) continue ;; esac
        tr '\0' '\n' < "/proc/$one/environ" 2> /dev/null | grep -qxF "HYPRLAND_INSTANCE_SIGNATURE=$HYPRLAND_INSTANCE_SIGNATURE" && echo "$one"
    done
}
# Starts the shell again. It writes what is in VERSION into the file alive once it has been up for a moment
again() {
    local one i
    # git doesn't wait for the disk, and a power cut right after would leave the new files empty
    sync -f "$here"
    [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] || return 0
    rm -f "${run:?}/alive"
    hyprctl reload > /dev/null
    for one in $(own); do kill "$one"; done
    for i in 1 2 3 4 5 6 7 8 9 10; do [ -n "$(own)" ] || break; sleep 0.3; done
    start
    for i in $(seq 50); do [ "$(cat "$run/alive" 2> /dev/null)" = "$(tr -cd '0-9.' < "$here/VERSION")" ] && return 0; sleep 0.5; done
    return 1
}
shell() {
    local new old now
    say running shell
    echo "== The shell"
    now=$(version)
    new=$(published) || { echo "There's no way to the versions."; return 3; }
    { [ -n "$new" ] && newer "$new" "$now"; } || { echo "Already the newest."; return 0; }
    old=$(repo symbolic-ref --quiet --short HEAD || repo rev-parse HEAD)
    repo fetch origin "refs/tags/v$new:refs/tags/v$new" || return 3
    # Refuses by itself when it would overwrite something that was changed by hand
    repo -c advice.detachedHead=false checkout "v$new" || return 4
    if bash "$here/install/setup.sh" --links && again; then return 0; fi
    echo "Version $new doesn't start. Going back to $now."
    repo -c advice.detachedHead=false checkout "$old" && bash "$here/install/setup.sh" --links
    again || echo "The old version doesn't start either."
    return 1
}

install() {
    exec 9> "$state/update.lock"
    flock -n 9 || { echo "An update is running already."; exit 1; }
    exec > "$state/update.log" 2>&1
    echo $$ > "$state/update.pid"
    local before after one code broken=() seen=''
    before=$(version)
    for one in system aur shell; do
        case " $* " in *" $one "*) ;; *) continue ;; esac
        # Packages of the AUR may need the new ones of the system
        [ $one = aur ] && [ "$seen" = system ] && continue
        $one; code=$?
        # The password prompt was closed, so nothing more is wanted
        [ $code = 126 ] && { say cancelled "$one" "$before" "$(version)"; return; }
        case $one$code in *0) ;; shell3) broken+=(unreached) ;; shell4) broken+=(changed) ;; *) broken+=("$one"); seen=$one ;; esac
    done 9>&-
    after=$(version)
    if [ ${#broken[@]} -gt 0 ]; then say failed "${broken[*]}" "$before" "$after"; else say done "$*" "$before" "$after"; fi
}

case ${1:-} in
    check) check ;;
    install) shift; install "$@" ;;
    *) echo "updates.sh check, or updates.sh install shell system aur" >&2; exit 2 ;;
esac
