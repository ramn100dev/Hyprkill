#!/bin/bash
# Avisa por dunst al enchufar/desenchufar el cargador y al bajar al 50, 25 y 5%.

BAT="${BATTERY_PATH:-/sys/class/power_supply/BAT0}"
INTERVAL="${BATTERY_INTERVAL:-3}"
ICON="$HOME/.config/dunst/icons/death.png"

[ -r "$BAT/capacity" ] || exit 0

# Una sola instancia
exec 9>"${XDG_RUNTIME_DIR:-/tmp}/battery-notify.lock"
flock -n 9 || exit 0

# El stack-tag hace que cada aviso sustituya al anterior (al enchufar se
# quita el aviso crítico, que si no se queda fijo en pantalla).
notify() { # urgencia título texto
  notify-send -a Batería -u "$1" -i "$ICON" \
    -h string:x-dunst-stack-tag:battery -h "int:value:$cap" "$2" "$3" 9>&-
}

prev=""     # estado anterior: charging | discharging
warned=101  # umbral más bajo ya avisado

while true; do
  cap=$(<"$BAT/capacity")
  # "Charging", "Full" y "Not charging" significan que está enchufado
  if [ "$(<"$BAT/status")" = "Discharging" ]; then state=discharging; else state=charging; fi

  level=101
  for t in 50 25 5; do
    (( cap <= t )) && level=$t
  done

  changed=0
  [ -n "$prev" ] && [ "$state" != "$prev" ] && changed=1

  if [ "$state" = charging ]; then
    warned=101
    (( changed )) && notify normal "Cargando" "Batería al $cap%"
  elif (( level < warned )); then
    warned=$level
    urgency=normal
    (( level <= 5 )) && urgency=critical
    notify "$urgency" "Batería baja: $cap%" "Queda un $level% o menos"
  elif (( changed )); then
    notify normal "Descargando" "Batería al $cap%"
  fi

  prev=$state
  sleep "$INTERVAL" 9>&-
done
