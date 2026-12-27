#!/bin/sh
# The people who can log in and the sessions they can start, one on each line with tabs in between
getent passwd | awk -F: '$3 >= 1000 && $3 < 60000 && $7 !~ /(nologin|false)$/ { split($5, name, ","); print "person\t" $1 "\t" name[1] }'
for file in ${SZATOMI_SESSIONS:-/usr/share/wayland-sessions}/*.desktop; do
    [ -f "$file" ] || continue
    awk -v id="$(basename "$file" .desktop)" -F= '
        /^\[/ { main = $0 == "[Desktop Entry]" }
        main && $1 == "Name" { name = substr($0, 6) }
        main && $1 == "Exec" { run = substr($0, 6); gsub(/ *%[a-zA-Z]/, "", run) }
        main && $1 == "DesktopNames" { names = substr($0, 14); gsub(/;$/, "", names); gsub(/;/, ":", names) }
        main && ($1 == "Hidden" || $1 == "NoDisplay") && $2 == "true" { hidden = 1 }
        END { if (run != "" && !hidden) print "session\t" id "\t" name "\t" run "\t" names }' "$file"
done
