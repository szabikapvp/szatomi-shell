#!/bin/bash
# Says "sleep" before the computer sleeps and "wake" after it, and "lock" when the system asks for it, like
# loginctl lock-session does. Until the screen is locked it holds the sleep back, for 3 seconds at most
folder=${1:?needs the folder for its state}
signals() { exec setpriv --pdeathsig TERM gdbus monitor --system --dest org.freedesktop.login1; }
[ -n "$SZATOMI_SIGNALS" ] && signals() { exec cat "$SZATOMI_SIGNALS"; }

hold() { exec 8> >(exec systemd-inhibit --what=sleep --who=szatomi --why="Locks the screen first" --mode=delay cat > /dev/null); }
hold
while read -r line; do
    case $line in
        *PrepareForSleep*true*)
            echo sleep
            for _ in $(seq 30); do [ "$(cat "$folder/state" 2> /dev/null)" = locked ] && break; sleep 0.1; done
            # Long enough for it to be drawn
            sleep 0.3
            exec 8>&- ;;
        *PrepareForSleep*false*) echo wake; hold ;;
        *Session.Lock*) echo lock ;;
    esac
# The one holding must not live on in here
done < <(signals 8>&-)
