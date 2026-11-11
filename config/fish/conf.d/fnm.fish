if test -d "$HOME/.local/share/fnm"
    set -gx PATH "$HOME/.local/share/fnm" $PATH
    fnm env --use-on-cd --shell fish | source
end
