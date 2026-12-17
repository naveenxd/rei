# Commands to run in interactive sessions can go here
if status is-interactive
    # No greeting
    set fish_greeting

    # Use starship
    function starship_transient_prompt_func
        starship module character
    end
    if test -r "$HOME/.cache/rei/starship.toml"
        set -gx STARSHIP_CONFIG "$HOME/.cache/rei/starship.toml"
    end
    if test -r "$HOME/.cache/rei/fzf.fish"
        source "$HOME/.cache/rei/fzf.fish"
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
    alias .. 'cd ..'
    if test "$TERM" != "linux"
        alias ls 'eza --icons=auto'
        alias ll 'eza -la --icons=auto --group-directories-first'
        alias la 'eza -a --icons=auto --group-directories-first'
        alias lt 'eza --tree --level=2 --icons=auto'
    end
    if test "$TERM" = "xterm-kitty"
        alias ssh 'kitten ssh'
    end
    # yazi wrapper: cd into the last visited directory on exit
    function y
        set tmp (mktemp -t "yazi-cwd.XXXXXX")
        yazi $argv --cwd-file="$tmp"
        if set cwd (command cat -- "$tmp"); and [ -n "$cwd" ]; and [ "$cwd" != "$PWD" ]
            builtin cd -- "$cwd"
        end
        rm -f -- "$tmp"
    end
end

# Your own fish setup (PATH, aliases): ~/.config/rei/fish/*.fish. rei updates never touch it.
for f in $HOME/.config/rei/fish/*.fish
    source $f
end
