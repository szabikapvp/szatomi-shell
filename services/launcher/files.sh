#!/bin/sh
# Files and folders in the home folder whose name has the words in it, without hidden ones: files.sh <folder> <words>
# One per line, folders end with a slash. Best first: the name itself, then names that start with it, then short paths
folder=$1; words=$2
cd "$folder" || exit
if command -v fd > /dev/null; then
    fd --fixed-strings --ignore-case --max-results 400 --exclude node_modules -- "$words" .
else
    escaped=$(printf '%s' "$words" | sed 's/[][*?\\]/\\&/g')
    find . \( -name '.?*' -o -name node_modules \) -prune -o -iname "*$escaped*" -printf '%P%y\n' 2>/dev/null | head -400 | sed 's/d$/\//; s/[a-z]$//'
fi | sed 's/^\.\///' | WORDS=$words awk '
    BEGIN { words = tolower(ENVIRON["WORDS"]) }
    {
        path = $0; sub(/\/$/, "", path)
        depth = gsub(/\//, "/", path)
        name = tolower(path); sub(/.*\//, "", name)
        score = depth * 10 + length(path) / 10
        if (index(name, words) != 1) score += 40
        if (name != words && index(name, words ".") != 1) score += 20
        printf "%09.2f\t%s\n", score, $0
    }' | sort | cut -f2- | head -12
