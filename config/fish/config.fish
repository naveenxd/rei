# Commands to run in interactive sessions can go here
if status is-interactive
    # Greeting: nitch system summary in graphical terminals (not on the TTY, not in nested shells).
    function fish_greeting
        if command -q nitch; and test "$TERM" != linux; and test "$SHLVL" -le 2
            nitch
        end
    end

    # Use starship
    function starship_transient_prompt_func
        starship module character
    end
    if test "$TERM" != "linux"
        starship init fish | source
        enable_transience
    end
    
    # Aliases
    # kitty doesn't clear properly so we need to do this weird printing
    alias clear "printf '\033[2J\033[3J\033[1;1H'"
    alias celar "printf '\033[2J\033[3J\033[1;1H'"
    alias claer "printf '\033[2J\033[3J\033[1;1H'"
    alias pamcan pacman
    alias q 'qs -c rei'
    if test "$TERM" != "linux"
        alias ls 'eza --icons=auto'
    end
    if test "$TERM" = "xterm-kitty"
        alias ssh 'kitten ssh'
    end
end

# opencode
test -d $HOME/.opencode/bin; and fish_add_path $HOME/.opencode/bin
