#!/usr/bin/env bash
# Hyprkill — lock con vídeo de fondo (mpvpaper) que SOBREVIVE a dpms/suspend.
#
# El fondo de hyprlock es transparente: el "fondo" es el vídeo de mpvpaper, que
# corre en una capa overlay POR DEBAJO de la superficie de bloqueo. Si el vídeo
# muere (o aún no pintó su primer frame), a través del hyprlock transparente se
# ve el escritorio: ese era el flash feo al bloquear o al reanudar.
#
# Bug original: mpvpaper se lanzaba con '-s' (--auto-stop), que DETIENE mpv cuando
# el wallpaper se oculta (p.ej. al apagar la pantalla con dpms) y no lo reanuda.
# Aquí se quita ese flag y, por seguridad, se reanima el vídeo tras dpms/suspend.
#
# Fix del flash: hyprlock NO se lanza hasta que el vídeo está presentando frames
# (capa mpvpaper visible + margen; primer frame medido en ~0.23s, y el clip
# arranca en oscuro, así que tapa el escritorio). Si el vídeo ya corría, no se
# reinicia: cero espera, cero flash. En 'revive', si hay que reiniciar con la
# pantalla encendida, se apaga un instante (dpms off) durante la recarga para
# que el flash lo tape el negro en vez de mostrar el escritorio.
#
# Uso:
#   lock.sh          -> bloquea: lanza vídeo, espera a que esté listo, hyprlock; al desbloquear quita el vídeo
#   lock.sh revive   -> si ya está bloqueado, asegura el vídeo (reinicia solo si murió)
#
# En perfil de energía "performance" se omite el vídeo por completo: hyprlock usa
# como fondo un frame estático extraído del propio vídeo (lock-frame.png), así no
# gasta GPU/CPU mientras el portátil sigue trabajando bloqueado.

VIDEO="$HOME/.config/hypr/ultrakill.mp4"

video_running() { pgrep -f "mpvpaper.*ultrakill\.mp4" >/dev/null; }
lock_active() { pgrep -x hyprlock >/dev/null; }

# Mata TODAS las instancias del vídeo con escalado TERM -> KILL.
# (mpvpaper -f deja procesos que ignoran SIGTERM; solo con KILL mueren.
# Sin esto se acumulan zombis cuya capa vacía tapa a la instancia nueva
# y el lock transparente deja ver el escritorio.)
kill_video() {
    local pids
    pids=$(pgrep -f "mpvpaper.*ultrakill\.mp4" 2>/dev/null | grep -vx "$$" | grep -vx "$PPID" || true)
    [ -z "$pids" ] && return 0
    # shellcheck disable=SC2086
    kill $pids 2>/dev/null # TERM primero (salida limpia)
    sleep 0.3
    pids=$(pgrep -f "mpvpaper.*ultrakill\.mp4" 2>/dev/null | grep -vx "$$" | grep -vx "$PPID" || true)
    [ -z "$pids" ] && return 0
    # shellcheck disable=SC2086
    kill -9 $pids 2>/dev/null # KILL a las que ignoren TERM
    sleep 0.2
}

start_video() {
    video_running && return 0
    kill_video
    # -f: fork (sobrevive al cierre del script).  SIN -s (no auto-stop).
    # keepaspect=no: estira el vídeo para LLENAR la pantalla entera (fill), sin
    # recortar (panscan recortaba) ni bordes negros. Se deforma algo la proporción.
    mpvpaper -f -l overlay -o 'no-audio loop keepaspect=no' '*' "$VIDEO"
}

# Espera a que la capa mpvpaper exista (= superficie creada) + margen para el
# primer frame decodificado antes de mostrar el hyprlock transparente.
wait_video_ready() {
    for _ in $(seq 1 20); do
        hyprctl layers 2>/dev/null | grep -qi "namespace: mpvpaper" && { sleep 0.35; return 0; }
        sleep 0.1
    done
    sleep 0.5 # fallback: si no vemos la capa, espera fija antes de bloquear
    return 1
}

# En perfil "performance" el bloqueo NO usa vídeo: se usa un frame estático del
# propio vídeo (lock-frame.png) como fondo de hyprlock. El vídeo en bucle
# consumía GPU/CPU sin parar mientras el equipo estaba bloqueado y en rendimiento
# debe seguir trabajando sin ese gasto. En el resto de perfiles se mantiene igual.
video_disabled() {
    [ "$(powerprofilesctl get 2>/dev/null)" = performance ]
}

FRAME="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/lock-frame.png"
LOCKCONF_SRC="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/hyprlock.conf"
LOCKCONF="${XDG_RUNTIME_DIR:-/tmp}/hyprlock-perf.conf"

# Config de hyprlock para performance: copia de hyprlock.conf con el fondo
# transparente sustituido por el frame del vídeo. Así hay una sola fuente de
# verdad para etiquetas, campo de contraseña, etc.
render_lock_conf() {
    [ -r "$FRAME" ] && [ -r "$LOCKCONF_SRC" ] || return 1
    awk -v img="$FRAME" '
        /^[[:space:]]*background[[:space:]]*\{/ { inbg = 1; print; next }
        inbg && /^[[:space:]]*path[[:space:]]*=/ { next }
        inbg && /^[[:space:]]*color[[:space:]]*=/ { print "    path = " img; next }
        { print }
        inbg && /^[[:space:]]*\}/ { inbg = 0 }
    ' "$LOCKCONF_SRC" > "$LOCKCONF.tmp" && mv "$LOCKCONF.tmp" "$LOCKCONF"
}

if video_disabled; then
    kill_video # por si veníamos bloqueados con vídeo desde otro perfil
    if [ "$1" = "revive" ]; then
        exit 0
    fi
    if lock_active; then
        exit 0
    fi
    if render_lock_conf; then
        exec hyprlock -c "$LOCKCONF"
    fi
    exec hyprlock # sin frame disponible: fondo por defecto (transparente)
fi

# Modo reanimar: solo si realmente estamos bloqueados
if [ "$1" = "revive" ]; then
    if lock_active; then
        if video_running; then
            exit 0 # sigue vivo: no tocar nada (ni parpadeo)
        fi
        hyprctl dispatch 'hl.dsp.dpms({ action = "off" })' # pantalla en negro mientras recarga el vídeo
        start_video
        wait_video_ready
        hyprctl dispatch 'hl.dsp.dpms({ action = "on" })'
    fi
    exit 0
fi

# Ya bloqueado (lock_cmd disparado de nuevo): solo aseguramos el vídeo, sin re-lockear
if lock_active; then
    start_video
    wait_video_ready
    exit 0
fi

# Bloqueo normal: vídeo primero, hyprlock cuando el vídeo ya tapa la pantalla
start_video
wait_video_ready
hyprlock                      # bloquea (bloqueante hasta desbloquear)
kill_video # al desbloquear, fuera vídeo (con KILL si hace falta)
