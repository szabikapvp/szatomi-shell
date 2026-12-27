#!/usr/bin/env bash
# The shell's screen recording. It isn't a child of the shell, so a shell that starts again finds it and can stop it,
# but it never goes on without one.
#   record.sh run <folder> <file> <what gpu-screen-recorder should do>…
#   record.sh watch <folder>     says "on <since when>\t<file>", and "off <good or bad>\t<file>\t<problem>" at its end
#   record.sh stop <folder>
set -u
folder=$2; note=$folder/recording; ended=$folder/recording-ended; seen=$folder/recording-seen
born() { sed 's/.*) //' "/proc/$1/stat" 2> /dev/null | cut -d ' ' -f 20; }
# Only what this script started itself: the same process, born at the same moment, writing the same file
ours() {
    { IFS=$'\t' read -r pid birth since file < "$note"; } 2> /dev/null || return 1
    [ -n "$pid" ] && [ "$(born "$pid")" = "$birth" ] && tr '\0' '\n' < "/proc/$pid/cmdline" 2> /dev/null | grep -qxF -- "$file"
}
case $1 in
run)
    file=$3; shift 3
    mkdir -p "$folder" "$(dirname "$file")"
    ! ours || exit 1
    rm -f "$note" "$ended"; touch "$seen"
    problems=$(mktemp "$folder/recording-problems-XXXX")
    gpu-screen-recorder "$@" -o "$file" > /dev/null 2> "$problems" < /dev/null &
    recorder=$!
    asked=''; trap 'asked=1; kill -INT $recorder 2> /dev/null' INT TERM HUP
    printf '%s\t%s\t%s\t%s\n' "$recorder" "$(born $recorder)" "$(date +%s)" "$file" > "$note.new" && mv "$note.new" "$note"
    # Without a shell for 20 seconds it ends as if someone had stopped it. Counted in rounds, because the computer may sleep
    last=''; alone=0
    while kill -0 $recorder 2> /dev/null; do
        sleep 1 & wait $! 2> /dev/null
        now=$(stat -c %y "$seen" 2> /dev/null)
        if [ "$now" = "$last" ]; then (( ++alone )); else alone=0; last=$now; fi
        if (( alone == 20 )); then asked=1; kill -INT $recorder 2> /dev/null; fi
    done
    wait $recorder; code=$?
    how=bad; { [ $code = 0 ] || [ -n "$asked" ] || [ -e "$note-stop" ]; } && how=good
    printf '%s\t%s\t%s\n' "$how" "$file" "$(sed -n 's/^gsr error: //p' "$problems" | tail -n 1)" > "$ended.new" && mv "$ended.new" "$ended"
    rm -f "$note" "$note-stop" "$problems"
    ;;
stop) if ours; then touch "$note-stop"; kill -INT "$pid"; fi ;;
watch)
    shell=$PPID
    # The one just started may need a moment to write its note
    for _ in $(seq "${3:-1}"); do [ -e "$note" ] || [ -e "$ended" ] || sleep 0.1; done
    if ours; then printf 'on %s\t%s\n' "$since" "$file"; fi
    while ours; do
        kill -0 "$shell" 2> /dev/null || exit
        touch "$seen"; sleep 0.3
    done
    for _ in 1 2 3 4 5 6 7 8 9 10; do [ -e "$note" ] && [ ! -e "$ended" ] && sleep 0.1; done
    kill -0 "$shell" 2> /dev/null && mv "$ended" "$ended-told" 2> /dev/null && printf 'off %s\n' "$(cat "$ended-told")"
    rm -f "$ended-told"
    ;;
esac
