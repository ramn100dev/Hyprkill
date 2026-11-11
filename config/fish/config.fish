if status is-interactive
    # Commands to run in interactive sessions can go here
    command -q fastfetch; and fastfetch
end

# CUDA (si está instalado en esta máquina)
if test -d /opt/cuda/lib64
    if set -q LD_LIBRARY_PATH
        set -gx LD_LIBRARY_PATH /opt/cuda/lib64 $LD_LIBRARY_PATH
    else
        set -gx LD_LIBRARY_PATH /opt/cuda/lib64
    end
end

set -gx PATH "$HOME/.npm-global/bin" $PATH

# OpenClaw Completion (sólo si esa herramienta está instalada)
test -f "$HOME/.openclaw/completions/openclaw.fish"; and source "$HOME/.openclaw/completions/openclaw.fish"
