# Hyprkill

![Hyprkill desktop](Ex_Pics/Hyprkill.png)

**An ULTRAKILL-inspired Hyprland rice for Arch Linux — dotfiles plus an installer for a clean install.**

Hyprkill is my personal Hyprland rice. I had never used Linux before and wanted to
go all in, so in my first weeks I started building it
([Early Rice](https://www.reddit.com/r/unixporn/comments/1kte6ka/hyprland_hyprkill/)).
I have been adding a lot across this year learning about Linux, and I thought it
would be cool if more people used my rice.

> [!WARNING]
> **Read before installing.** `install.sh` is meant for a **clean Arch install**:
> it installs packages from the official repos **and the AUR** (via `yay`),
> symlinks the dotfiles into your home, and touches the system side with `sudo`
> (greetd greeter, NetworkManager, Bluetooth, udev/polkit rules and systemd
> units). Run it as your regular user, never as root. The keyboard layout is
> Spanish and the monitor rules are tuned for my setup (see
> [Notes](#notes)) — other monitors still work thanks to a wildcard rule.

## Screenshots

| Desktop | Neofetch |
| --- | --- |
| ![Hyprkill desktop](Ex_Pics/Hyprkill.png) | ![Neofetch](Ex_Pics/Neofetch.png) |

| Kitty | Wofi |
| --- | --- |
| ![Kitty terminal](Ex_Pics/Kitty.png) | ![Wofi launcher](Ex_Pics/Wofi.png) |

![Hyprlock lock screen](Ex_Pics/Hyprlock.png)

*Hyprlock: VCR OSD Mono clock over a video wallpaper.*

## What's in it

- **Hyprland configured in Lua** (`config/hypr/hyprland.lua`, Hyprland 0.57+),
  with waybar, kitty, rofi/wofi, dunst, wlogout, yazi, Thunar, fish, btop,
  lazygit, neofetch and nvim configs.
- **Themed greeter and lock screen**: `greetd` + `tuigreet` in red/black
  ULTRAKILL style, and `hyprlock` with a video wallpaper.
- **Power profiles that switch themselves**: performance on AC, power-saver on
  battery (udev + polkit + systemd), and `SUPER` + waybar icon to cycle
  power-saver → balanced → performance manually.
- **Screenshots with [HyprCapture](https://github.com/gfhdhytghd/HyprCapture)**:
  region/window/monitor capture, fullscreen, an annotation editor with
  Lens-style OCR (Live Text, Spanish + English) and recording. If a Hyprland
  update breaks the plugin, it rebuilds itself in the background while `Print`
  falls back to grim + slurp.
- **Battery alerts** on plug/unplug and at 50, 25 and 5%.
- **No GNOME/libadwaita apps**: Thunar for folders, `imv` for images,
  `xarchiver` for archives, GTK themed Adwaita-dark + Papirus-Dark.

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
git clone https://github.com/ramn100dev/Hyprkill
cd Hyprkill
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

## Keybinds

| Keys | Action |
| --- | --- |
| `SUPER+T` | Terminal |
| `SUPER+Space` | Rofi launcher |
| `SUPER+R` | Random wallpaper |
| `SUPER+L` | Lock |
| `SUPER+W` | Kill window (ULTRAKILL animation) |
| `SUPER+M` | Exit |
| `Print` | Screenshot: region/window/monitor |
| `SHIFT+Print` | Screenshot: fullscreen |
| `CTRL+Print` | Screenshot editor (annotate; `O` for Live Text OCR) |
| `ALT+Print` | Record |

Screenshots save to `~/Pictures/Screenshots` and are copied to the clipboard.
Run `hyprcapture-setup.sh` inside Hyprland once to install HyprCapture;
rebuilding it after a Hyprland update needs passwordless sudo (hyprpm installs
Hyprland headers with sudo).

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
- The keyboard layout is Spanish (`kb_layout = "es"`) and the monitor rules in
  `hyprland.lua` are tuned for a 2560x1600 laptop panel + external screens; there
  is a wildcard rule at the end, so other monitors still work out of the box.
- Wallpapers live in `~/Pictures/WallPaper/`; add your own there.
- **Battery alerts**: `bin/battery-notify.sh` notifies on plug/unplug and at 50, 25
  and 5%.

## Credits

- [HyprCapture](https://github.com/gfhdhytghd/HyprCapture) for screenshots and
  recording.
- Inspired by [ULTRAKILL](https://store.steampowered.com/app/1229490/ULTRAKILL/).
  This is a fan-made rice, not affiliated with the game.
