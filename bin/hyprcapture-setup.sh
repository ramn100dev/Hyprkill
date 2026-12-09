#!/usr/bin/env bash
# hyprcapture-setup — instala/reconstruye HyprCapture (capturas de pantalla) con hyprpm.
# https://github.com/gfhdhytghd/HyprCapture
#
# Ejecútalo DENTRO de una sesión de Hyprland:
#   - la primera vez (tras install.sh y reiniciar), y
#   - después de cada actualización de Hyprland (el plugin debe compilarse contra
#     la versión exacta que está corriendo; si no, no carga).
# Mientras el plugin no esté cargado, Print usa el método antiguo (grim + slurp).
set -euo pipefail

if [ -z "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
  echo "Ejecuta esto desde una sesión de Hyprland." >&2; exit 1
fi

REPO=https://github.com/gfhdhytghd/HyprCapture

hyprpm update
if ! hyprpm list 2>/dev/null | grep -qi hyprcapture; then
  printf "y\n" | hyprpm add "$REPO"
fi
hyprpm enable hyprcapture
hyprpm reload -n
hyprctl reload >/dev/null   # aplica plugin.hyprcapture de hyprland.lua
notify-send -i ~/.config/dunst/icons/death.png "HyprCapture listo" "Print para capturar"
