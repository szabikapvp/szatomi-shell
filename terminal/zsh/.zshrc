ZDOTDIR=$SZATOMI_ZDOTDIR
HISTFILE=${HISTFILE:-$ZDOTDIR/.zsh_history}
[ -f "$ZDOTDIR/.zshrc" ] && . "$ZDOTDIR/.zshrc"

# The folder is gray, and so is the sign, unless the last command failed
if [ "$SZATOMI_PROMPT" != off ]; then
    PROMPT='%F{8}%(4~|…/%3~|%~) %(?.%F{8}.%F{1})›%f '
    RPROMPT=
fi

if [ -n "$KITTY_INSTALLATION_DIR" ] && [ -r "$KITTY_INSTALLATION_DIR/shell-integration/zsh/kitty.zsh" ]; then
    export KITTY_SHELL_INTEGRATION=no-cursor
    . "$KITTY_INSTALLATION_DIR/shell-integration/zsh/kitty.zsh"
fi
