#!/bin/bash
# gpu-mux-reboot.sh — clic derecho en el icono de energía de Waybar:
# si hay un cambio de MUX pendiente, pregunta con rofi y reinicia para aplicarlo.
eval "$(/usr/local/bin/gpu-mux-state)"
name() { [ "$1" = discrete ] && echo "DISCRETA (RTX 5070)" || echo "HÍBRIDO (iGPU AMD)"; }

if [ "$active" = "$pending" ] || [ "$pending" = unknown ]; then
  notify-send -a GPU -t 2500 -h string:x-dunst-stack-tag:gpu-mux \
    "󰢮  GPU" "Sin cambios pendientes: estás en $(name "$active")."
  exit 0
fi

choice=$(printf '󰜉  Reiniciar ahora → %s\n󰜺  Luego\n' "$(name "$pending")" |
  rofi -dmenu -i -p "MUX" -theme ~/.config/rofi/config.rasi)
case "$choice" in *Reiniciar*) systemctl reboot ;; esac
