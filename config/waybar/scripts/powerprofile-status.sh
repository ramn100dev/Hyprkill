#!/usr/bin/env bash
# Imprime (en JSON para Waybar) el icono del perfil de energía activo + estado del MUX.
#   Rendimiento con MUX en discreta (RTX lleva la pantalla) -> icono 󰢮 (clase "mux")
#   Rendimiento en híbrido                                  -> icono 󰓅
#   Cambio de MUX pendiente de reinicio                     -> se añade 󰜉 (clase "mux-pending")

p=$(powerprofilesctl get)
eval "$(/usr/local/bin/gpu-mux-state 2>/dev/null)"

case "$p" in
  power-saver)  icon="󰌪"; label="Ahorro de energía" ;;
  balanced)     icon="󰗑"; label="Equilibrado" ;;
  performance)  icon="󰓅"; label="Rendimiento" ;;
  *)            icon="󰈸"; label="$p" ;;
esac

gname() { case "$1" in discrete) echo "DISCRETA (RTX 5070)";; hybrid) echo "Híbrido (iGPU AMD)";; *) echo "?";; esac; }

classes="\"$p\""
if [ "$active" = discrete ]; then
  classes+=',"mux"'
  [ "$p" = performance ] && { icon="󰢮"; label="Rendimiento · MUX activo"; }
fi

gpu="GPU: $(gname "$active")"
if [ "$pending" != unknown ] && [ "$active" != unknown ] && [ "$pending" != "$active" ]; then
  icon+=" 󰜉"
  classes+=',"mux-pending"'
  gpu+="\\nAl reiniciar: $(gname "$pending")\\nClic derecho: reiniciar ahora"
fi

printf '{"text":"%s","tooltip":"Perfil: %s\\n%s\\nSuspensión: %s\\nClic: cambiar perfil","class":[%s]}\n' \
  "$icon" "$label" "$gpu" "$([ "$p" = performance ] && echo '≥20 min' || echo '10 min')" "$classes"
