#!/bin/bash
set -e

DOTS_DIR="$(cd "$(dirname "$0")" && pwd)"

if [ "$EUID" -eq 0 ]; then
  echo "No ejecutes este instalador como root: enlaza configs en \$HOME y pide sudo sólo cuando hace falta."
  exit 1
fi
if ! command -v pacman >/dev/null 2>&1; then
  echo "Este instalador está pensado para Arch Linux (pacman/yay)."
  exit 1
fi

echo "=== Hyprkill Dotfiles Installer ==="
echo "Dots directory: $DOTS_DIR"
echo ""

# --- Install yay if not present ---
if ! command -v yay &>/dev/null; then
  echo "[1/6] Installing yay..."
  sudo pacman -S --needed --noconfirm git base-devel
  git clone https://aur.archlinux.org/yay.git /tmp/yay
  cd /tmp/yay && makepkg -si --noconfirm
  cd "$DOTS_DIR"
  rm -rf /tmp/yay
else
  echo "[1/6] yay already installed"
fi

# --- Install packages ---
echo "[2/6] Installing packages..."
yay -S --needed --noconfirm - < "$DOTS_DIR/packages.txt"

# --- Deploy configs ---
echo "[3/6] Deploying configs to ~/.config ..."

CONFIGS=(
  hypr
  waybar
  dunst
  kitty
  rofi
  wofi
  wlogout
  yazi
  Thunar
  neofetch
  nvim
  fish
  btop
  lazygit
  systemd
)

for cfg in "${CONFIGS[@]}"; do
  src="$DOTS_DIR/config/$cfg"
  dest="$HOME/.config/$cfg"

  if [ ! -d "$src" ]; then
    continue
  fi

  if [ -d "$dest" ] || [ -L "$dest" ]; then
    backup="$dest.bak.$(date +%Y%m%d%H%M%S)"
    echo "  Backing up existing $cfg -> $backup"
    mv "$dest" "$backup"
  fi

  ln -sf "$src" "$dest"
  echo "  Linked $cfg"
done

# systemd de usuario: recoge el hyprland-session.target recién enlazado.
# (Si se instala desde una TTY sin gestor de usuario, se ignora el error.)
systemctl --user daemon-reload 2>/dev/null || true

# --- Deploy scripts ---
echo "[4/6] Deploying scripts to ~/.local/bin ..."
mkdir -p "$HOME/.local/bin"

for script in "$DOTS_DIR"/bin/*; do
  [ -f "$script" ] || continue
  name="$(basename "$script")"
  ln -sf "$script" "$HOME/.local/bin/$name"
  chmod +x "$script"
  echo "  Linked $name"
done

# --- Desktop entries + MIME defaults ---
# Thunar es el gestor de archivos por defecto (GUI, GTK, encaja con el rice).
# Trae el D-Bus org.freedesktop.FileManager1, así que "Mostrar en carpeta" del
# navegador abre Thunar resaltando el archivo sin apaños. (yazi sigue disponible
# como gestor TUI desde la terminal, pero no es el handler de inode/directory.)
if [ -d "$DOTS_DIR/applications" ]; then
  mkdir -p "$HOME/.local/share/applications"
  for app in "$DOTS_DIR"/applications/*.desktop; do
    [ -f "$app" ] || continue
    ln -sf "$app" "$HOME/.local/share/applications/$(basename "$app")"
    echo "  Linked $(basename "$app")"
  done
  update-desktop-database "$HOME/.local/share/applications" 2>/dev/null || true
  xdg-mime default thunar.desktop inode/directory 2>/dev/null || true
fi

# Visor de imágenes y descompresor: imv + xarchiver (nada de GNOME/libadwaita,
# antes eran loupe y file-roller). imv-dir abre la imagen y deja recorrer el
# resto de la carpeta con las flechas. La lista de comprimidos va acotada a mano
# para que xarchiver no se quede con .docx/.odt/.epub/.apk (son zips por dentro).
if command -v xdg-mime >/dev/null; then
  xdg-mime default imv-dir.desktop \
    image/png image/jpeg image/jpg image/gif image/webp image/bmp image/tiff \
    image/avif image/heif image/jxl image/x-tga image/x-portable-pixmap 2>/dev/null || true
  xdg-mime default xarchiver.desktop \
    application/zip application/x-zip-compressed application/x-7z-compressed \
    application/vnd.rar application/x-rar application/x-tar application/gzip \
    application/x-compressed-tar application/x-bzip2 application/x-bzip2-compressed-tar \
    application/x-xz application/x-xz-compressed-tar application/zstd \
    application/x-zstd-compressed-tar application/x-lz4 application/x-lzma \
    application/x-lzma-compressed-tar application/x-cpio application/x-cd-image 2>/dev/null || true
fi

# Iconos: Papirus-Dark (carpetas/archivos con color, más vistoso que Adwaita).
# En un Arch recién instalado no existe ~/.config/gtk-*/settings.ini, así que hay
# que CREARLO: antes sólo se reescribía si ya existía y el rice salía con el tema
# por defecto (Adwaita/Papirus sin aplicar).
mkdir -p "$HOME/.config/gtk-3.0" "$HOME/.config/gtk-4.0"
for ver in 3.0 4.0; do
  ini="$HOME/.config/gtk-$ver/settings.ini"
  [ -f "$ini" ] || printf '[Settings]\n' > "$ini"
  # set_gtk <clave> <valor>: reemplaza la clave o la añade bajo [Settings]
  set_gtk() {
    if grep -q "^$1=" "$ini"; then
      sed -i "s|^$1=.*|$1=$2|" "$ini"
    else
      sed -i "/^\[Settings\]/a $1=$2" "$ini"
    fi
  }
  set_gtk gtk-application-prefer-dark-theme 1
  set_gtk gtk-icon-theme-name Papirus-Dark
  [ "$ver" = "3.0" ] && set_gtk gtk-theme-name Adwaita-dark
  unset -f set_gtk
done

# Paleta del rice en apps GTK3: redefine los colores de Adwaita-dark para que
# toda la ventana (fondo, barras, panel, área de archivos) use el dark del rice.
mkdir -p "$HOME/.config/gtk-3.0"
cat > "$HOME/.config/gtk-3.0/gtk.css" <<'EOF'
/* hyprkill rice — paleta completa sobre Adwaita-dark.
   Redefine los colores con nombre de Adwaita para que TODA la ventana
   (fondo, barras, panel lateral, área de archivos, texto, bordes) adopte
   el dark del rice, no sólo el acento. Apps GTK3: Thunar, xarchiver... */

/* --- paleta rice --- */
@define-color rice_bg      #1c262b;
@define-color rice_base    #161e22;
@define-color rice_fg      #c1c8d6;
@define-color rice_accent  #6dc1b8;
@define-color rice_black   #0e1518;
@define-color rice_border  #4a5560;

/* --- colores con nombre de Adwaita (estado normal) --- */
@define-color theme_bg_color        @rice_bg;
@define-color theme_fg_color        @rice_fg;
@define-color theme_base_color      @rice_base;
@define-color theme_text_color      @rice_fg;
@define-color theme_selected_bg_color @rice_accent;
@define-color theme_selected_fg_color @rice_black;
@define-color insensitive_bg_color  @rice_bg;
@define-color insensitive_fg_color  #6b7680;
@define-color borders               @rice_border;
@define-color unfocused_borders     #3a444e;
@define-color content_view_bg       @rice_base;
@define-color text_view_bg          @rice_base;
@define-color wm_bg                 @rice_bg;

/* --- estado sin foco --- */
@define-color theme_unfocused_bg_color        @rice_bg;
@define-color theme_unfocused_fg_color        @rice_fg;
@define-color theme_unfocused_base_color      @rice_base;
@define-color theme_unfocused_text_color      @rice_fg;
@define-color theme_unfocused_selected_bg_color #4f8a84;
@define-color theme_unfocused_selected_fg_color @rice_black;

/* --- libadwaita-style --- */
@define-color accent_bg_color @rice_accent;
@define-color accent_fg_color @rice_black;
@define-color accent_color    @rice_accent;
@define-color window_bg_color @rice_bg;
@define-color window_fg_color @rice_fg;
@define-color view_bg_color   @rice_base;
@define-color view_fg_color   @rice_fg;
@define-color headerbar_bg_color @rice_bg;
@define-color sidebar_bg_color #18222a;

/* --- selección explícita en vistas y panel (refuerzo) --- */
.view:selected,
.view:selected:focus,
treeview.view:selected,
treeview.view:selected:focus,
iconview:selected,
iconview:selected:focus,
row:selected {
    background-color: @rice_accent;
    color: @rice_black;
}

.sidebar,
placessidebar,
placessidebar list {
    background-color: #18222a;
}

.path-bar button:checked {
    color: @rice_accent;
}
EOF

# Carpetas Papirus en teal (a juego con el acento). Requiere papirus-folders (AUR).
if command -v papirus-folders >/dev/null 2>&1; then
  sudo papirus-folders -C teal --theme Papirus-Dark >/dev/null 2>&1 || true
fi

# --- System setup (greeter + network + fonts) ---
# Estos son los pasos de sistema que antes había que hacer a mano. Necesitan sudo.
echo "[5/6] System setup (greeter, network, fonts)..."

# Greeter: greetd + tuigreet (TUI, sin Qt/GPU -> fiable en hybrid GPU), tema
# ULTRAKILL en rojo/negro. Lanza 'start-hyprland' (el launcher del .desktop, que
# activa graphical-session.target -> arranca el portal correctamente).
sudo mkdir -p /etc/greetd
if [ -f /etc/greetd/config.toml ] && [ ! -f /etc/greetd/config.toml.bak.hyprkill ]; then
  sudo cp /etc/greetd/config.toml /etc/greetd/config.toml.bak.hyprkill
fi
sudo tee /etc/greetd/config.toml >/dev/null <<'EOF'
[terminal]
vt = 1

[default_session]
command = "tuigreet --remember --remember-session --time --asterisks --greeting 'MANKIND IS DEAD. BLOOD IS FUEL. HELL IS FULL.' --theme 'border=red;text=white;prompt=red;time=red;greet=red;action=white;button=red;container=black;input=white;title=red' --cmd start-hyprland"
user = "greeter"
EOF
sudo systemd-sysusers >/dev/null 2>&1 || true   # crea el usuario 'greeter' si falta
sudo systemctl enable greetd.service
# Desactiva otros display managers para que arranque greetd
for dm in sddm gdm lightdm ly; do
  sudo systemctl disable "$dm.service" 2>/dev/null || true
done

# Red: NetworkManager es el gestor (backend wpa_supplicant). iwd (lo usaba impala)
# se pelea con NM por la tarjeta y tira la wifi -> se enmascara. La wifi se maneja
# con nmtui / nmcli (el módulo de red del waybar abre 'kitty nmtui').
sudo systemctl enable NetworkManager.service
sudo systemctl mask iwd.service 2>/dev/null || true

# Bluetooth (módulo del waybar + bluetui): en Arch viene deshabilitado.
sudo systemctl enable --now bluetooth.service 2>/dev/null || true

# Fuentes: refresca la caché (VCR OSD Mono + Nerd Fonts ya instaladas por packages)
fc-cache -f >/dev/null 2>&1 || true

# Perfil de energía automático según la corriente (AC -> performance, batería ->
# power-saver + brillo al 75%). power-profiles-daemon no lo hace solo, así que se
# añade una regla udev + servicio systemd + regla polkit (para que root pueda
# cambiar el perfil sin sesión). Archivos versionados en system/.
if [ -d "$DOTS_DIR/system" ]; then
  sudo install -m755 "$DOTS_DIR/system/power-autoswitch"            /usr/local/bin/power-autoswitch
  sudo install -m644 "$DOTS_DIR/system/99-power-autoswitch.rules"   /etc/udev/rules.d/99-power-autoswitch.rules
  sudo install -m644 "$DOTS_DIR/system/power-autoswitch@.service"   /etc/systemd/system/power-autoswitch@.service
  sudo install -m644 "$DOTS_DIR/system/power-autoswitch-boot.service" /etc/systemd/system/power-autoswitch-boot.service
  sudo install -m644 "$DOTS_DIR/system/49-power-autoswitch.rules"   /etc/polkit-1/rules.d/49-power-autoswitch.rules
  # MUX de la GPU (HP OMEN): estado + lanzador de Hyprland que elige GPU según el MUX
  sudo install -m755 "$DOTS_DIR/system/gpu-mux-state"     /usr/local/bin/gpu-mux-state
  sudo install -m755 "$DOTS_DIR/system/hyprland-session"  /usr/local/bin/hyprland-session
  sudo install -m644 "$DOTS_DIR/system/hyprland-gpu.desktop" /usr/share/wayland-sessions/hyprland-gpu.desktop
  sudo sed -i 's|--cmd start-hyprland|--cmd /usr/local/bin/hyprland-session|' /etc/greetd/config.toml 2>/dev/null || true
  sudo systemctl daemon-reload
  sudo systemctl enable power-autoswitch-boot.service
  sudo udevadm control --reload-rules
  sudo udevadm trigger --subsystem-match=power_supply   # aplica el estado actual ya
fi

# --- Directories, dirs & default shell ---
echo "[6/6] Directories & shell..."

# --- Create expected directories ---
mkdir -p "$HOME/Pictures/Screenshots"
mkdir -p "$HOME/Pictures/WallPaper"

# Fondos que vienen con el repo: sin ellos, el arranque se queda sin wallpaper y
# SUPER+R no tiene de dónde elegir. Nunca sobrescribe los que ya tengas.
if [ -d "$DOTS_DIR/Pictures/WallPaper" ]; then
  find "$DOTS_DIR/Pictures/WallPaper" -maxdepth 1 -type f -print0 \
    | xargs -0 -r cp -n --target-directory="$HOME/Pictures/WallPaper" 2>/dev/null || true
  echo "  Wallpapers -> ~/Pictures/WallPaper"
fi

# --- Set fish as default shell ---
if command -v fish &>/dev/null; then
  FISH_PATH="$(which fish)"
  if [ "$SHELL" != "$FISH_PATH" ]; then
    echo ""
    read -p "Set fish as default shell? [y/N] " -n 1 -r || true
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
      chsh -s "$FISH_PATH"
      echo "Default shell set to fish"
    fi
  fi
fi

echo ""
echo "=== Done! ==="
echo "Notes:"
echo "  - Wallpapers go in ~/Pictures/WallPaper/ (set one + SUPER+R to randomize)"
echo "  - Screenshots save to ~/Pictures/Screenshots/"
echo "  - Screenshots (HyprCapture): after rebooting, run hyprcapture-setup.sh inside Hyprland"
echo "  - Greeter: greetd + tuigreet (reboot to see the red/black login)"
echo "  - Wi-Fi: managed by NetworkManager (waybar network module -> nmtui)"
echo "  - Reboot to start the greeter and Hyprland"
echo "  - If configs look wrong, backups are at ~/.config/<name>.bak.*"
