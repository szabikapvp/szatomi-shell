#!/bin/sh
# Builds the shell's plugin for the running Hyprland. A build is kept per Hyprland commit, so this only compiles
# again after an update. The last line printed is ok, or why it couldn't.
#   build.sh          only builds
#   build.sh load     builds and loads
#   build.sh login    loads a build that's already there, for the Hyprland config's start hook
# Loading a plugin makes Hyprland reload its config, which can blink the displays. At login that's hidden in the
# reload hyprpm does anyway, a compile there would load it seconds later, after the session is up
set -u

mode="${1:-build}"
out="${XDG_STATE_HOME:-$HOME/.local/state}/szatomi/plugin"
dir="$(dirname "$0")"
running="$(hyprctl version -j | sed -n 's/.*"commit": *"\([0-9a-f]*\)".*/\1/p')"
headers="$(sed -n 's/.*GIT_COMMIT_HASH *"\([0-9a-f]*\)".*/\1/p' /usr/include/hyprland/src/version.h 2>/dev/null)"

[ -n "$headers" ] || { echo "Hyprland's headers are missing, reinstall Hyprland"; exit 1; }
[ "$running" = "$headers" ] || { echo "Hyprland was updated, log out and back in to use the new version"; exit 1; }
command -v g++ >/dev/null || { echo "Building the plugin needs g++, install gcc"; exit 1; }

# Keyed by the whole version.h, not just the commit: distro rebuilds against newer hyprutils/hyprgraphics/... keep the
# commit but change the plugin API hash, and Hyprland refuses a build made for the old one
key="$running-$(cksum < /usr/include/hyprland/src/version.h | cut -d' ' -f1)"
so="$out/szatomi-$key.so"
loaded() { hyprctl plugin list | grep -q "^Plugin szatomi "; }

if [ ! -f "$so" ] || [ -n "$(find "$dir" -name '*.?pp' -newer "$so")" ]; then
    mkdir -p "$out"
    # The title bars read a few things of Hyprland that it keeps to itself, hence no access control
    flags="$(pkg-config --cflags pixman-1 libdrm libinput libudev wayland-server xkbcommon aquamarine hyprutils hyprlang hyprgraphics cairo 2>/dev/null)"
    if ! log="$(g++ -shared -fPIC --no-gnu-unique -fno-access-control -std=c++26 -O2 -I/usr/include/hyprland -I/usr/include/hyprland/protocols \
        -I/usr/include/hyprland/src $flags "$dir"/*.cpp -o "$so.tmp" 2>&1)"; then
        rm -f "$so.tmp"
        echo "$log" | grep -m1 "error" | sed 's/^.*error: //' | sed 's/^/The plugin failed to build: /' | grep . || echo "The plugin failed to build"
        exit 1
    fi
    # A loaded plugin can't be replaced in place, the new build loads after the next login
    loaded || rm -f "$out"/szatomi-*.so
    mv "$so.tmp" "$so"
    rm -f "$out/trying"
    [ "$mode" = login ] && mode=build
fi

# When Hyprland went down twice right after loading it at login, it stays off until there is a new build
if [ "$mode" = login ] && ! loaded; then
    tries="$(cat "$out/trying" 2>/dev/null || echo 0)"
    [ "$tries" -lt 2 ] || { echo "The plugin stopped Hyprland, so it isn't loaded"; exit 1; }
    echo $((tries + 1)) > "$out/trying"
    (sleep 20; rm -f "$out/trying") &
fi

# Loading again would only fail, so check first
if [ "$mode" != build ] && ! loaded; then
    result="$(hyprctl plugin load "$so")"
    [ "$result" = "ok" ] || { echo "Hyprland couldn't load the plugin: $result"; exit 1; }
fi
echo ok
