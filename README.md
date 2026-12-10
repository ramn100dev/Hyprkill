# Hyprkill

Hyprkill is my personal Hyprland rice. I had never used Linux before and wanted to
go all in, so in my first weeks I started building it
([Early Rice](https://www.reddit.com/r/unixporn/comments/1kte6ka/hyprland_hyprkill/)).
I have been adding a lot across this year learning about Linux, and I thought it
would be cool if more people used my rice.

## Requirements

- **Arch Linux** (the installer uses `pacman` + `yay`; AUR packages are built).
- A regular user with `sudo` — do **not** run the installer as root.
- **Hyprland 0.57+**: the rice is configured in Lua (`config/hypr/hyprland.lua`).
  `hyprland.conf` is kept only as a legacy reference and is not loaded anymore.
- A working internet connection the first time (packages + AUR).

## Installation

1. Install Arch and create your user (in the `wheel` group).
2. Clone the repo and run the installer:

```bash
git clone https://github.com/ramn100dev/hyprkill
cd hyprkill
chmod +x install.sh
./install.sh
```

3. Reboot: `greetd` + `tuigreet` (red/black ULTRAKILL theme) will let you in and
   start Hyprland.

### What `install.sh` does

- Installs `yay` (if missing) and everything in `packages.txt` (AUR included).
- Backs up and symlinks `config/*` into `~/.config`, `bin/*` into `~/.local/bin`
  and `applications/*.desktop` into `~/.local/share/applications`.
  Because they are symlinks, editing the repo edits the live rice.
- Creates the GTK config (Adwaita-dark + Papirus-Dark icons) and the rice colour
  palette for GTK3 apps (`~/.config/gtk-3.0/gtk.css`).
- Sets the default apps: Thunar for folders, `imv` for images and `xarchiver` for
  archives (no GNOME/libadwaita apps).
- Copies the wallpapers from `Pictures/WallPaper/` to `~/Pictures/WallPaper/`
  (never overwrites existing files).
- Sets up the system side: `greetd` + `tuigreet` themed greeter, NetworkManager,
  Bluetooth, and the AC/battery power-profile auto-switch
  (udev rule + polkit rule + systemd units from `system/`).

## Layout

```
config/    # dotfiles (~/.config/*): hypr, waybar, kitty, dunst, rofi, wofi,
           # wlogout, yazi, Thunar, fish, btop, lazygit, neofetch, nvim, systemd
bin/       # scripts linked to ~/.local/bin
system/    # system-wide files (install.sh copies them with sudo)
applications/  # extra .desktop entries
Pictures/WallPaper/  # default wallpapers
Ex_Pics/   # screenshots used in this README
```

## Notes

- **Lock / suspend**: `hyprlock` (VCR OSD Mono clock over a video wallpaper) is
  launched by `hypridle`. `bin/hypridle-guard.sh` starts hypridle and, while the
  power profile is `performance`, removes the idle **suspend**. Dimming (3 min),
  locking (6 min) and screen off (6.5 min) don't change.
- **Power profiles**: `SUPER` + waybar icon cycles
  power-saver → balanced → performance. On AC the system switches to performance
  automatically, on battery to power-saver.
- **Handy keybinds**: `SUPER+T` terminal, `SUPER+Space` rofi, `SUPER+R`
  random wallpaper, `SUPER+L` lock, `SUPER+W` kill window (ULTRAKILL animation),
  `SUPER+M` exit.
- **Screenshots**: [HyprCapture](https://github.com/gfhdhytghd/HyprCapture) (Hyprland
  plugin via `hyprpm`). `Print` region/window/monitor, `SHIFT+Print` fullscreen,
  `CTRL+Print` editor (annotate; press `O` for **Live Text**, Lens-style selectable
  OCR via Tesseract, Spanish + English), `ALT+Print` record. Saves to
  `~/Pictures/Screenshots` and copies to clipboard. Run `hyprcapture-setup.sh` inside
  Hyprland once to install it. After a Hyprland update, `bin/hyprcapture-autoload.sh`
  (autostart) notices the plugin no longer loads and rebuilds it in the background;
  meanwhile `Print` falls back to grim + slurp. Rebuilding needs passwordless sudo
  (hyprpm installs Hyprland headers with sudo).
- The keyboard layout is Spanish (`kb_layout = "es"`) and the monitor rules in
  `hyprland.lua` are tuned for a 2560x1600 laptop panel + external screens; there
  is a wildcard rule at the end, so other monitors still work out of the box.
- Wallpapers live in `~/Pictures/WallPaper/`; add your own there.
- **Battery alerts**: `bin/battery-notify.sh` notifies on plug/unplug and at 50, 25
  and 5%.

## Images

![Hyprkill](https://github.com/ramn100dev/Hyprkill/blob/master/Ex_Pics/Hyprkill.png "Hyprkill")

![Neofetch](https://github.com/ramn100dev/Hyprkill/blob/master/Ex_Pics/Neofetch.png "Neofetch")

![Kitty](https://github.com/ramn100dev/Hyprkill/blob/master/Ex_Pics/Kitty.png "Kitty")

![Wofi](https://github.com/ramn100dev/Hyprkill/blob/master/Ex_Pics/Wofi.png "Wofi")

![Hyprlock](https://github.com/ramn100dev/Hyprkill/blob/master/Ex_Pics/Hyprlock.png "Hyprlock")
