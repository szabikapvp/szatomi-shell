# The folder is gray, and so is the sign, unless the last command failed
if test "$SZATOMI_PROMPT" != off
    set -g fish_greeting
    function fish_prompt
        set -l failed $status
        set_color brblack
        printf '%s ' (prompt_pwd --full-length-dirs 3)
        test $failed -ne 0; and set_color red
        printf '› '
        set_color normal
    end
    function fish_right_prompt; end
end
