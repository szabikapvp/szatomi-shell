#!/bin/sh
# Builds the autoclicker plugin for the running Hyprland and loads it. A build is kept per Hyprland commit, so this
# only compiles again after an update. The last line printed is ok, or why it couldn't
set -u

out="$1"
dir="$(dirname "$0")"
running="$(hyprctl version -j | sed -n 's/.*"commit": *"\([0-9a-f]*\)".*/\1/p')"
headers="$(sed -n 's/.*GIT_COMMIT_HASH *"\([0-9a-f]*\)".*/\1/p' /usr/include/hyprland/src/version.h 2>/dev/null)"

[ -n "$headers" ] || { echo "Hyprland's headers are missing, reinstall Hyprland"; exit 1; }
[ "$running" = "$headers" ] || { echo "Hyprland was updated, log out and back in to use the new version"; exit 1; }
command -v g++ >/dev/null || { echo "Building the click plugin needs g++, install gcc"; exit 1; }

so="$out/autoclicker-$running.so"

if [ ! -f "$so" ] || [ "$dir/plugin.cpp" -nt "$so" ]; then
    mkdir -p "$out"
    flags="$(pkg-config --cflags pixman-1 libdrm libinput libudev wayland-server xkbcommon aquamarine hyprutils hyprlang hyprgraphics 2>/dev/null)"
    if ! log="$(g++ -shared -fPIC --no-gnu-unique -std=c++26 -O2 -I/usr/include/hyprland -I/usr/include/hyprland/protocols \
        -I/usr/include/hyprland/src $flags "$dir/plugin.cpp" -o "$so.tmp" 2>&1)"; then
        rm -f "$so.tmp"
        echo "$log" | grep -m1 "error" | sed 's/^.*error: //' | sed 's/^/The click plugin failed to build: /' | grep . || echo "The click plugin failed to build"
        exit 1
    fi
    # A loaded plugin can't be replaced in place, the new build loads after the next login
    hyprctl plugin list | grep -q "^Plugin autoclicker " || rm -f "$out"/autoclicker-*.so
    mv "$so.tmp" "$so"
fi

# Loading again would only fail, so check first
if ! hyprctl plugin list | grep -q "^Plugin autoclicker "; then
    result="$(hyprctl plugin load "$so")"
    [ "$result" = "ok" ] || { echo "Hyprland couldn't load the click plugin: $result"; exit 1; }
fi
echo ok
