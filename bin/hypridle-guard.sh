#!/usr/bin/env bash
# hypridle-guard — arranca hypridle y ajusta el apagado al perfil de energía.
#
#   perfil performance  -> NO apaga la pantalla y NO suspende por inactividad.
#                          Sí sigue atenuando (3 min) y bloqueando (6 min).
#   cualquier otro      -> lo que diga ~/.config/hypr/hypridle.conf
#
# Es decir: en rendimiento el equipo se queda encendido y desbloqueable, pero
# se bloquea igual. Para volver a dormir/apagar pantalla basta cambiar de perfil
# (o editar los timeouts en hypridle.conf para el modo normal).
#
# ¿Por qué un guardián? hypridle 0.1.8 no recarga su config en caliente ni
# acepta overrides: lee un fichero al arrancar. Así que aquí se genera una copia
# en $XDG_RUNTIME_DIR y se relanza `hypridle -c` cuando el perfil cambia. En esa
# copia se ELIMINAN los listeners que apagan la pantalla (dpms off) y que
# suspenden (systemctl suspend) cuando el perfil es performance; el resto se
# copia tal cual. ~/.config/hypr/hypridle.conf sigue siendo la única fuente de
# verdad.
#
# Lo lanza Hyprland (hyprland.lua) en lugar de `hypridle` a secas.

set -u

SRC="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/hypridle.conf"
RUN="${XDG_RUNTIME_DIR:-/tmp}/hypridle-guard.conf"
POLL=5              # segundos entre comprobaciones (perfil / hypridle / config)

log() { command -v logger >/dev/null 2>&1 && logger -t hypridle-guard -- "$*"; }

# En rendimiento el bloqueo no lleva vídeo (ver lock.sh): si ya estábamos
# bloqueados con el vídeo de otro perfil, lo quitamos para no gastar GPU/CPU.
quita_video() { pkill -f 'mpvpaper.*ultrakill\.mp4' 2>/dev/null || true; }

# Copia SRC a RUN. En modo performance (perf=1) descarta los bloques `listener`
# que apagan la pantalla o suspenden; en modo normal copia el fichero entero.
# Un "bloque" va desde `listener {` hasta la línea que es sólo `}`.
render() {
    local perf=$1
    awk -v perf="$perf" '
        function flush() {
            if (perf && (buf ~ /systemctl[[:space:]]+suspend/ ||
                         buf ~ /dpms[[:space:]]*\([^)]*"off"/)) {
                buf = ""; inblk = 0; return
            }
            printf "%s", buf
            buf = ""; inblk = 0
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

last_prof=""
last_mtime=""
while :; do
    # Si Hyprland ya no está (logout o reinicio del compositor), nos vamos y
    # dejamos de mantener un hypridle con la conexión Wayland muerta.
    if ! hyprctl version >/dev/null 2>&1; then
        log "Hyprland no responde; salgo"
        pkill -x hypridle 2>/dev/null
        exit 0
    fi

    prof=$(powerprofilesctl get 2>/dev/null) || prof=balanced
    mtime=$(stat -c %Y "$SRC" 2>/dev/null || echo 0)

    if [ "$prof" != "$last_prof" ] || [ "$mtime" != "$last_mtime" ]; then
        # Al arrancar (last_prof="") también entra aquí: deja la config buena.
        perf=0
        [ "$prof" = performance ] && perf=1
        if render "$perf"; then
            restart_idle
            last_prof=$prof
            last_mtime=$mtime
            if [ "$perf" = 1 ]; then
                quita_video
                log "perfil=$prof -> sin apagado de pantalla ni suspensión; sólo atenuar y bloquear (sin vídeo)"
            else
                log "perfil=$prof -> apagado/suspensión según hypridle.conf"
            fi
        fi
    elif ! running; then
        start_idle
        log "hypridle no estaba vivo; relanzado"
    fi

    sleep "$POLL"
done
