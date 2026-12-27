#!/usr/bin/env bash
# How busy an Intel graphics chip is, one line of percent every two seconds. Every program that uses it says for how
# long in /proc/<id>/fdinfo. Only drawing and computing count, not a video that is played or recorded. Says nothing when the driver doesn't tell.
#   gpu-load.sh [drivers], normally "i915 xe"
export LC_ALL=C
drivers=${1:-i915 xe}
round=0
# Ends with the shell that started it
while kill -0 $$ 2> /dev/null; do
    # Finding out who uses it takes longer than asking them, so that isn't done every time
    if (( round++ % 5 == 0 )); then mapfile -t files < <(find /proc/[0-9]*/fd -lname '/dev/dri/*' 2> /dev/null | sed 's|/fd/|/fdinfo/|'); fi
    printf 'now %s\n' "${EPOCHREALTIME/./}"
    # A program can end at any moment, so its file is gone
    (( ${#files[@]} == 0 )) || awk 1 "${files[@]}" 2> /dev/null
    echo end
    sleep 2
done | awk -v drivers=" $drivers " '
    { sub(/:$/, "", $1) }
    $1 == "now" { now = $2 }
    # A program has the same client open several times
    $1 == "drm-driver" { ours = index(drivers, " " $2 " ") }
    $1 == "drm-client-id" { client = $2; fresh = ours && !((client, now) in seen); seen[client, now] }
    fresh && $1 ~ /^drm-engine-capacity-/ { many[substr($1, 21)] = $2 }
    fresh && $1 ~ /^drm-engine-/ && $3 == "ns" { part = substr($1, 12); add(part, $2, 0) }
    fresh && $1 ~ /^drm-cycles-/ { cycles[substr($1, 12)] = $2 }
    fresh && $1 ~ /^drm-total-cycles-/ { part = substr($1, 18); if (part in cycles) add(part, cycles[part], $2) }
    function add(part, value, total,    key) {
        if (part !~ /^(render|rcs|compute|ccs|gfx)$/) return
        key = client " " part
        told = 1
        if (key in last && value >= last[key]) {
            if (total) { if (total > all[key]) busy[part] += (value - last[key]) / (total - all[key]) * 100 }
            else busy[part] += (value - last[key]) / 10 / (now - before)
        }
        last[key] = value; all[key] = total
    }
    $1 == "end" {
        most = 0
        for (part in busy) { share = busy[part] / (many[part] ? many[part] : 1); if (share > most) most = share }
        if (told && before) { printf("%.0f\n", (most > 100 ? 100 : most)); fflush() }
        before = now; told = 0; delete busy; delete seen; delete cycles
    }'
