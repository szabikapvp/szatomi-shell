#!/bin/sh
# The start screen: a quiet field of characters with the computer's name and three facts. Not in a small window
[ "$SZATOMI_WELCOME" = off ] && exit
size=$(stty size 2>/dev/null) || exit
[ "${size% *}" -ge 18 ] && [ "${size#* }" -ge 44 ] || exit

name=$(cat /proc/sys/kernel/hostname)
system=$(. /etc/os-release && echo "$NAME")
free=$(df -hP "$HOME" | awk 'NR == 2 { sub(/[A-Z]$/, " &B", $4); print $4 }')
up=$(awk '{ m = int($1 / 60); h = int(m / 60); if (h >= 24) printf "%d d %d h", h / 24, h % 24; else if (h > 0) printf "%d h %d min", h, m % 60; else printf "%d min", m }' /proc/uptime)

awk -v wide="${size#* }" -v name="$name" -v distro="$system" -v free="$free" -v up="$up" 'BEGIN {
    # The same field as on the wallpaper, so two spaces between the characters, and nothing around the words
    rows = 9; columns = int(wide / 2)
    words[4] = name; words[6] = distro; words[7] = free " free"; words[8] = "On for " up
    for (y = 0; y < rows; y++) {
        line = ""
        for (x = 0; x < columns; x++) {
            dx = (x + .5) / columns * 2 - 1; dy = (y + .5) / rows * 2 - 1
            high = sin(x * .21 + y * .35) + cos(y * .62 - x * .13)
            away = sqrt((dx - .5) ^ 2 + (dy + .25) ^ 2); if (away < .75) high += (1 - away / .75) * 2.2
            if (y > 2 && x < 18) high = -1
            line = line (high > 1.8 ? "#" : high > 1.1 ? "+" : high > .5 ? ":" : high > -.1 ? "." : " ") " "
        }
        if (y in words) line = sprintf("\033[%sm%-34.34s\033[90m", y == 4 ? "39;1" : "39", words[y]) substr(line, 35)
        printf "\033[90m%s\033[0m\n", line
    }
    printf "\n"
}'
