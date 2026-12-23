#!/bin/bash
# gpu-mux-notify.sh — avisa si el MUX grabado no coincide con el que está en uso.
# Lo lanzan power-autoswitch (al enchufar/desenchufar) y el autostart de Hyprland.
#   Botón "Reiniciar ahora" (clic central en dunst) -> reinicia para aplicarlo.
#   Clic izquierdo o 30 s sin tocarla -> se cierra ("luego"). Se aplicará en el siguiente reinicio.
#   --startup : espera a que dunst esté arriba (autostart).

ICON="$HOME/.config/dunst/icons/death.png"
TAG=gpu-mux
PIDF="${XDG_RUNTIME_DIR:-/tmp}/gpu-mux-notify.pid"

[ "${1:-}" = --startup ] && sleep 6

# Solo un aviso vivo: mata el anterior (si seguía esperando respuesta).
if [ -f "$PIDF" ]; then
  old=$(cat "$PIDF")
  if kill -0 "$old" 2>/dev/null; then
    pkill -P "$old" notify-send 2>/dev/null; kill "$old" 2>/dev/null
    had_old=1
  fi
fi
echo $$ > "$PIDF"
trap 'rm -f "$PIDF"' EXIT

eval "$(/usr/local/bin/gpu-mux-state)"
name() { [ "$1" = discrete ] && echo "DISCRETA (RTX 5070)" || echo "HÍBRIDO (iGPU AMD)"; }

if [ "$active" = unknown ] || [ "$pending" = unknown ] || [ "$active" = "$pending" ]; then
  # Todo en orden: si había un aviso pendiente, lo sustituimos por uno breve.
  [ -n "${had_old:-}" ] && notify-send -a GPU -t 2500 -i "$ICON" \
    -h string:x-dunst-stack-tag:$TAG "󰢮  GPU" "Sin cambios pendientes: sigues en $(name "$active")."
  exit 0
fi

if [ "$ac" = 1 ]; then
  title="󰢮  Enchufado: MUX listo"
  body="Al reiniciar pasará a $(name "$pending") para máximo rendimiento."
else
  title="󰂃  En batería: MUX listo"
  body="Al reiniciar pasará a $(name "$pending") para ahorrar batería."
fi
body+=$'\n'"Clic central: reiniciar ahora · clic: luego"

act=$(notify-send -a GPU -u normal -t 30000 -i "$ICON" \
  -h string:x-dunst-stack-tag:$TAG \
  -A "default=Reiniciar ahora" \
  "$title" "$body")

if [ "$act" = default ]; then
  # Revalida justo antes por si se ha vuelto a enchufar/desenchufar.
  eval "$(/usr/local/bin/gpu-mux-state)"
  [ "$active" != "$pending" ] && systemctl reboot
fi
