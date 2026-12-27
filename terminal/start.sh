#!/bin/sh
# Starts the user's own shell with the szatomi prompt. Nothing in their files changes: they are read first, then the
# prompt. SZATOMI_PROMPT=off in them keeps their own
here=$(cd "$(dirname "$0")" && pwd)
export SZATOMI_TERMINAL="$here"
own=${SHELL:-$(getent passwd "$(id -u)" | cut -d: -f7)}
sh "$here/welcome.sh"
case ${own##*/} in
    bash) exec "$own" --rcfile "$here/bashrc" ;;
    zsh) export SZATOMI_ZDOTDIR="${ZDOTDIR:-$HOME}" ZDOTDIR="$here/zsh"; exec "$own" ;;
    fish) exec "$own" -C "source '$here/prompt.fish'" ;;
    *) exec "${own:-sh}" ;;
esac
