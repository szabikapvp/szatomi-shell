#!/bin/bash
# Says "sleep" before the computer sleeps and "wake" after it, and "lock" when the system asks for it, like
# loginctl lock-session does. It holds the sleep back until it's answered, which means that the lock screen can be seen.
# The system waits 5 seconds at most, so after 4 it says "late" and lets go
exec 7<&0
signals() { exec setpriv --pdeathsig TERM gdbus monitor --system --dest org.freedesktop.login1; }
[ -n "$SZATOMI_SIGNALS" ] && signals() { exec cat "$SZATOMI_SIGNALS"; }

hold() { exec 8> >(exec systemd-inhibit --what=sleep --who=szatomi --why="Locks the screen first" --mode=delay cat > /dev/null); }
hold
while read -r line; do
    case $line in
        *PrepareForSleep*true*)
            # An answer that came too late last time
            while read -r -t 0.01 -u 7; do :; done
            echo sleep
            read -r -t 4 -u 7 || echo late
            # Until the last picture is on the glass
            sleep 0.2
            exec 8>&- ;;
        *PrepareForSleep*false*) echo wake; hold ;;
        *Session.Lock*) echo lock ;;
    esac
# The one holding must not live on in here
done < <(signals 8>&-)
