#!/bin/bash
# Goes back to the login screen from before login/on.sh, from the next start on
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "This needs sudo."; exit 1; }
saved=/var/lib/szatomi-login
[ -f "$saved/before" ] || { echo "The login screen isn't switched on, there is nothing to go back from."; exit 0; }
before=$(cat "$saved/before")
[ -f /etc/greetd/config.toml.before-szatomi ] && mv /etc/greetd/config.toml.before-szatomi /etc/greetd/config.toml
rm -f /etc/systemd/system/greetd.service.d/szatomi.conf
rmdir /etc/systemd/system/greetd.service.d 2> /dev/null || true
if [ "$before" != greetd.service ]; then systemctl disable greetd.service; fi
if [ "$before" != none ]; then systemctl enable "$before"; fi
mv "$saved/before" "$saved/before.used"
echo "Done. ${before%.service} is there again from the next start on."
