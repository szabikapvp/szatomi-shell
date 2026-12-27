#!/bin/sh
# Installs Ollama if it isn't there, and downloads one model. Prints how far it is, 0 to 1
model=$1
if ! command -v ollama > /dev/null; then
    if command -v pacman > /dev/null; then
        # The Vulkan one works on every graphics card, also on AMD ones that ROCm doesn't know
        pkexec pacman -S --needed --noconfirm ollama-vulkan > /dev/null || exit 1
    elif command -v dnf > /dev/null; then pkexec dnf install -y ollama > /dev/null || exit 1
    else exit 1; fi
fi
if ! curl -s -m 2 http://127.0.0.1:11434/api/tags > /dev/null; then
    systemctl --user start ollama 2> /dev/null || pkexec systemctl enable --now ollama || exit 1
    for _ in 1 2 3 4 5 6 7 8 9 10; do curl -s -m 1 http://127.0.0.1:11434/api/tags > /dev/null && break; sleep 1; done
fi
curl -sN http://127.0.0.1:11434/api/pull -d "{\"model\":\"$model\"}" | awk -F'[:,}]' '
    { total = done = 0; for (i = 1; i < NF; i++) { if ($i ~ /"total"/) total = $(i + 1); if ($i ~ /"completed"/) done = $(i + 1) } }
    total > 1e8 { print done / total; fflush() }
    /"error"/ { bad = 1 } /"success"/ { good = 1 }
    END { exit good && !bad ? 0 : 1 }'
