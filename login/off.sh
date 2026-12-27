#!/bin/bash
# Goes back to the login screen from before login/on.sh, from the next start on
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "This needs sudo."; exit 1; }
saved=/var/lib/szatomi-login
before=$(cat "$saved/before" 2> /dev/null || echo none)
[ -f /etc/greetd/config.toml.before-szatomi ] && mv /etc/greetd/config.toml.before-szatomi /etc/greetd/config.toml
if [ "$before" != greetd.service ]; then systemctl disable greetd.service; fi
if [ "$before" != none ]; then systemctl enable "$before"; fi
[ -f "$saved/before" ] && mv "$saved/before" "$saved/before.used"
echo "Done. ${before%.service} is there again from the next start on."
