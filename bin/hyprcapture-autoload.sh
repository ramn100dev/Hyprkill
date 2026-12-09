#!/usr/bin/env bash
# hyprcapture-autoload — se lanza al iniciar Hyprland (hyprland.lua, autostart).
#
# Carga HyprCapture. Si no carga (lo normal tras actualizar Hyprland: el plugin
# tiene que compilarse contra la versión exacta que está corriendo), lo recompila
# solo con `hyprpm update` en segundo plano, lo carga y avisa por dunst.
# Mientras tanto Print sigue funcionando con grim + slurp (fallback del lua).
#
# Requiere sudo sin contraseña: hyprpm instala las cabeceras de Hyprland con sudo.
# Log de la última recompilación: $XDG_RUNTIME_DIR/hyprcapture-autoload.log

ICON="$HOME/.config/dunst/icons/death.png"
LOG="${XDG_RUNTIME_DIR:-/tmp}/hyprcapture-autoload.log"

loaded() { hyprctl plugin list 2>/dev/null | grep -qi hyprcapture; }
finish() { hyprctl reload >/dev/null; }   # aplica plugin.hyprcapture de hyprland.lua

hyprpm reload </dev/null >/dev/null 2>&1
if loaded; then finish; exit 0; fi

# No está instalado en absoluto -> eso es trabajo de hyprcapture-setup.sh
hyprpm list 2>/dev/null | grep -qi hyprcapture || exit 0

notify-send -i "$ICON" "HyprCapture" "Hyprland se ha actualizado: recompilando el plugin (unos minutos). Print usa grim mientras tanto."
if hyprpm update </dev/null >"$LOG" 2>&1 && hyprpm reload </dev/null >>"$LOG" 2>&1 && loaded; then
  finish
  notify-send -i "$ICON" "HyprCapture listo" "Plugin recompilado y cargado."
else
  notify-send -u critical -i "$ICON" "HyprCapture no se pudo recompilar" "Mira $LOG o ejecuta hyprcapture-setup.sh"
fi
