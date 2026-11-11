#!/usr/bin/env bash
# hypridle-guard — arranca hypridle y ajusta la suspensión al perfil de energía.
#
#   perfil performance  -> suspender por inactividad como MÍNIMO a los 20 min
#   cualquier otro      -> lo que diga ~/.config/hypr/hypridle.conf (10 min)
#
# Solo cambia el apagado: atenuar (3 min), bloquear (6 min) y apagar la pantalla
# (6.5 min) siguen igual. El equipo se sigue bloqueando; lo que se retrasa es la
# suspensión a RAM, para que no se duerma mientras juegas/compilas.
#
# ¿Por qué un guardián? hypridle 0.1.8 no recarga su config en caliente ni acepta
# overrides: lee un fichero al arrancar. Así que aquí se genera una copia en
# $XDG_RUNTIME_DIR (con el timeout del listener que ejecuta `systemctl suspend`
# subido a PERF_SUSPEND si toca) y se relanza `hypridle -c` cuando el perfil
# cambia. ~/.config/hypr/hypridle.conf sigue siendo la única fuente de verdad.
#
# Lo lanza Hyprland (hyprland.lua) en lugar de `hypridle` a secas.

set -u

SRC="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/hypridle.conf"
RUN="${XDG_RUNTIME_DIR:-/tmp}/hypridle-guard.conf"
PERF_SUSPEND=1200   # 20 min de suspensión mínima en modo rendimiento
POLL=5              # segundos entre comprobaciones (perfil / hypridle vivo)

log() { command -v logger >/dev/null 2>&1 && logger -t hypridle-guard -- "$*"; }

# Copia SRC a RUN reescribiendo el `timeout` del listener que suspende, solo si
# min > 0 y es mayor que el configurado. El resto del fichero, tal cual.
render() {
    local min=$1
    awk -v min="$min" '
        function flush(   t) {
            if (buf ~ /systemctl suspend/) {
                if (match(buf, /timeout[[:space:]]*=[[:space:]]*[0-9]+/) > 0) {
                    t = substr(buf, RSTART, RLENGTH)
                    gsub(/[^0-9]/, "", t)
                    if (min + 0 > 0 && t + 0 < min + 0)
                        sub(/timeout[[:space:]]*=[[:space:]]*[0-9]+/, "timeout = " min, buf)
                }
            }
            printf "%s", buf
            buf = ""
            inblk = 0
        }
        /^[[:space:]]*listener[[:space:]]*\{/ { inblk = 1; buf = $0 ORS; next }
        inblk {
            buf = buf $0 ORS
            if ($0 ~ /^[[:space:]]*\}[[:space:]]*$/) flush()
            next
        }
        { print }
        END { if (inblk) printf "%s", buf }
    ' "$SRC" > "$RUN.tmp" && mv "$RUN.tmp" "$RUN"
}

running()   { pgrep -x hypridle >/dev/null 2>&1; }
# 9>&- : no heredar el fd del flock; si no, hypridle se queda con el lock
# y un guardián nuevo (tras reiniciar Hyprland) saldría sin hacer nada.
start_idle()  { setsid -f hypridle -c "$RUN" 9>&- >/dev/null 2>&1; }

restart_idle() {
    pkill -x hypridle 2>/dev/null
    for _ in $(seq 1 20); do running || break; sleep 0.1; done
    running && pkill -9 -x hypridle 2>/dev/null
    start_idle
}

if [ ! -r "$SRC" ]; then
    log "no encuentro $SRC"
    exit 1
fi

# Una sola instancia (si se relanza Hyprland, la vieja se queda con el lock).
exec 9>"$RUN.lock"
flock -n 9 || exit 0

last=""
while :; do
    # Si Hyprland ya no está (logout o reinicio del compositor), nos vamos y
    # dejamos de mantener un hypridle con la conexión Wayland muerta.
    if ! hyprctl version >/dev/null 2>&1; then
        log "Hyprland no responde; salgo"
        pkill -x hypridle 2>/dev/null
        exit 0
    fi

    prof=$(powerprofilesctl get 2>/dev/null) || prof=balanced

    min=0
    [ "$prof" = performance ] && min=$PERF_SUSPEND

    if [ "$prof" != "$last" ]; then
        # Al arrancar (last="") también entra aquí: deja hypridle con la config buena.
        if render "$min"; then
            restart_idle
            last=$prof
            log "perfil=$prof -> suspensión mínima: ${min:-config}s"
        fi
    elif ! running; then
        start_idle
        log "hypridle no estaba vivo; relanzado"
    fi

    sleep "$POLL"
done
