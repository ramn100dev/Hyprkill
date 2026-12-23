-- Hyprland Lua config — converted from hyprland.conf
-- Original kept at ~/.config/hypr/hyprland.conf
-- Refer to the wiki: https://wiki.hypr.land/Configuring/Start/

-- You can (and should!) split this into multiple files:
-- require("myColors")


------------------
---- MONITORS ----
------------------

-- Pantalla del portátil: se llama eDP-1 en modo híbrido (AMD) y eDP-2 con el MUX
-- en discreta (NVIDIA). Misma regla para las dos.
for _, edp in ipairs({ "eDP-1", "eDP-2" }) do
    hl.monitor({
        output   = edp,
        mode     = "2560x1600@240",
        position = "0x0",
        scale    = 1,            -- nativo puro. Si el texto es muy pequeño, sube a 1.6 o 1.25
    })
end
-- El escritorio 1 siempre en el portátil (por modelo del panel, vale para eDP-1 y eDP-2).
-- Sin esto, en modo discreta el HDMI se detecta antes y se queda con el 1.
hl.workspace_rule({ workspace = "1", monitor = "desc:Chimei Innolux Corporation 0x1652", default = true })

-- Pantallas externas: se identifican por MODELO (desc:), no por puerto, porque
-- por el mismo HDMI conecto cosas distintas.
-- Tele LG: 1080p explícito ("highrr" elegía 800x600@60.317, más Hz que 1080p@60.00).
hl.monitor({
    output   = "desc:LG Electronics LG TV 0x01010101",
    mode     = "1920x1080@60",
    position = "auto-center-right",  -- centrado en vertical respecto al portátil (si no, al arrastrar ventanas altas su centro cae fuera del monitor)
    scale    = 1,
})

-- Cualquier otra pantalla (p.ej. el monitor viejo A-17 de 1280x1024): modo nativo.
-- Forzar 1080p aquí da "Input Signal out of Range" en monitores antiguos.
hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto-center-right",  -- centrado en vertical respecto al portátil (si no, al arrastrar ventanas altas su centro cae fuera del monitor)
    scale    = 1,
})


---------------------
---- MY PROGRAMS ----
---------------------

local terminal    = "kitty"
local fileManager = "thunar"
local navigator   = "brave"


-------------------
---- AUTOSTART ----
-------------------

-- https://wiki.hypr.land/Configuring/Basics/Autostart/
hl.on("hyprland.start", function()
    -- Exporta el entorno Wayland a systemd/D-Bus: arregla xdg-desktop-portal
    -- (capturas vía portal, diálogos de archivos, compartir pantalla).
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP HYPRLAND_INSTANCE_SIGNATURE")
    -- Levanta graphical-session.target (vía hyprland-session.target, que lo arrastra
    -- con BindsTo). Sin esto el FRONTEND xdg-desktop-portal no arranca (tiene
    -- Requisite=graphical-session.target) y NO hay ScreenCast -> Vesktop/Discord no
    -- ofrecen compartir pantalla. greetd lanza Hyprland sin gestor de sesión systemd,
    -- así que nadie activaba ese target.
    hl.exec_cmd("systemctl --user start hyprland-session.target")
    hl.exec_cmd("wl-clip-persist --clipboard regular")
    hl.exec_cmd("hyprpaper")
    -- dunst va por su unidad systemd (lanzarlo además a mano dejaba dunst.service en
    -- fallo). Primero se exporta el entorno; los avisos van después de arrancarlo.
    hl.exec_cmd([[bash -c "dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP HYPRLAND_INSTANCE_SIGNATURE; systemctl --user start hyprland-session.target; systemctl --user start dunst.service; notify-send -i ~/.config/dunst/icons/death.png 'Bienvenido a Hyprkill'; exec ~/.local/bin/battery-notify.sh"]])
    hl.exec_cmd("systemctl --user start hyprpolkitagent")
    -- hypridle vía guardián: en "performance" no suspende; sí bloquea y apaga pantalla.
    hl.exec_cmd("~/.local/bin/hypridle-guard.sh")
    hl.exec_cmd("waybar")
    -- MUX GPU: avisa si el modo grabado no coincide con el actual (enchufado/batería)
    hl.exec_cmd("~/.local/bin/gpu-mux-notify.sh --startup")
    -- Carga los plugins de hyprpm (HyprCapture). -n avisa si algo falla.
    -- Si Hyprland se actualizó y el plugin ya no carga, lo recompila solo.
    hl.exec_cmd("~/.local/bin/hyprcapture-autoload.sh")
    -- Fondo inicial aleatorio de ~/Pictures/WallPaper/. Espera a que hyprpaper tenga su
    -- IPC listo (hasta ~6s) antes de pedir el fondo. SUPER+R reejecuta este mismo script.
    hl.exec_cmd("bash -c 'for i in $(seq 1 20); do hyprctl hyprpaper listactive >/dev/null 2>&1 && break; sleep 0.3; done; ~/.local/bin/hyprpaper-random.sh'")
end)


-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

-- https://wiki.hypr.land/Configuring/Advanced-and-Cool/Environment-variables/
hl.env("XCURSOR_SIZE",              "24")
hl.env("HYPRCURSOR_SIZE",           "24")
-- GPU: portátil HÍBRIDO (AMD Radeon 860M iGPU + NVIDIA RTX 5070 dGPU).
-- La sesión la renderiza la AMD; forzar GLX/VAAPI a "nvidia" (herencia del PC anterior)
-- rompía apps OpenGL y la aceleración de vídeo. Se deja en AMD por autodetección.
-- Para lanzar una app concreta en la NVIDIA: instala 'nvidia-prime' y usa  prime-run <app>
-- hl.env("LIBVA_DRIVER_NAME", "radeonsi")


-----------------------
----- PERMISSIONS -----
-----------------------

-- https://wiki.hypr.land/Configuring/Advanced-and-Cool/Permissions/
-- Permission changes require a Hyprland restart.

-- hl.config({ ecosystem = { enforce_permissions = true } })
-- hl.permission("/usr/(bin|local/bin)/grim", "screencopy", "allow")
-- hl.permission("/usr/(lib|libexec|lib64)/xdg-desktop-portal-hyprland", "screencopy", "allow")
-- hl.permission("/usr/(bin|local/bin)/hyprpm", "plugin", "allow")


-----------------------
---- LOOK AND FEEL ----
-----------------------

-- https://wiki.hypr.land/Configuring/Basics/Variables/
hl.config({
    general = {
        gaps_in  = 4,
        gaps_out = 8,

        border_size = 2,

        col = {
            active_border   = "rgb(5d5d5d)",
            inactive_border = "rgb(1f1f1f)",
        },

        resize_on_border = true,
        allow_tearing    = true,   -- solo afecta a ventanas con la regla "immediate" (juegos, ver abajo)
        layout           = "dwindle",
    },

    decoration = {
        rounding       = 1,
        rounding_power = 3,

        active_opacity   = 1.0,
        inactive_opacity = 0.96,

        shadow = {
            enabled      = false,
            range        = 4,
            render_power = 3,
            color        = 0xee1a1a1a,
        },

        blur = {
            enabled  = false,
            size     = 5,
            passes   = 1,
            vibrancy = 0.1696,
        },
    },

    animations = {
        enabled = true,
    },
})

-- https://wiki.hypr.land/Configuring/Advanced-and-Cool/Animations/
hl.curve("easeOutQuint",   { type = "bezier", points = { {0.23, 1},    {0.32, 1}   } })
hl.curve("easeInOutCubic", { type = "bezier", points = { {0.65, 0.05}, {0.36, 1}   } })
hl.curve("linear",         { type = "bezier", points = { {0, 0},       {1, 1}      } })
hl.curve("almostLinear",   { type = "bezier", points = { {0.5, 0.5},   {0.75, 1.0} } })
hl.curve("quick",          { type = "bezier", points = { {0.15, 0},    {0.1, 1}    } })

hl.animation({ leaf = "global",        enabled = true, speed = 10,   bezier = "default"                               })
hl.animation({ leaf = "border",        enabled = true, speed = 5.39, bezier = "easeOutQuint"                          })
hl.animation({ leaf = "windows",       enabled = true, speed = 4.79, bezier = "easeOutQuint"                          })
hl.animation({ leaf = "windowsIn",     enabled = true, speed = 4.1,  bezier = "easeOutQuint", style = "popin 87%"    })
hl.animation({ leaf = "windowsOut",    enabled = true, speed = 4,    bezier = "easeOutQuint", style = "popin 0%"     })
hl.animation({ leaf = "fadeIn",        enabled = true, speed = 1.73, bezier = "almostLinear"                          })
hl.animation({ leaf = "fadeOut",       enabled = true, speed = 1.46, bezier = "almostLinear"                          })
hl.animation({ leaf = "fade",          enabled = true, speed = 3.03, bezier = "quick"                                 })
hl.animation({ leaf = "layers",        enabled = true, speed = 3.81, bezier = "easeOutQuint"                          })
hl.animation({ leaf = "layersIn",      enabled = true, speed = 4,    bezier = "easeOutQuint", style = "fade"          })
hl.animation({ leaf = "layersOut",     enabled = true, speed = 1.5,  bezier = "linear",       style = "fade"          })
hl.animation({ leaf = "fadeLayersIn",  enabled = true, speed = 1.79, bezier = "almostLinear"                          })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 1.39, bezier = "almostLinear"                          })
hl.animation({ leaf = "workspaces",    enabled = true, speed = 1.94, bezier = "almostLinear", style = "fade"          })
hl.animation({ leaf = "workspacesIn",  enabled = true, speed = 1.21, bezier = "almostLinear", style = "fade"          })
hl.animation({ leaf = "workspacesOut", enabled = true, speed = 1.94, bezier = "almostLinear", style = "fade"          })

-- https://wiki.hypr.land/Configuring/Layouts/Dwindle-Layout/
hl.config({
    dwindle = {
        preserve_split = true,
    },
})

-- https://wiki.hypr.land/Configuring/Layouts/Master-Layout/
hl.config({
    master = {
        new_status = "master",
    },
})

hl.config({
    misc = {
        session_lock_xray       = true,
        force_default_wallpaper = 0,
        disable_hyprland_logo   = true,
        -- VRR solo en ventanas a pantalla completa (2). Panel 240 Hz con VRR.
        vrr                     = 2,
    },
})

hl.config({
    cursor = {
        no_warps = true,
    },
})


---------------
---- INPUT ----
---------------

-- https://wiki.hypr.land/Configuring/Basics/Variables/#input
hl.config({
    input = {
        kb_layout  = "es",
        kb_variant = "",
        kb_model   = "",
        kb_options = "",
        kb_rules   = "",

        follow_mouse  = 1,
        mouse_refocus = false,

        sensitivity = 0,

        touchpad = {
            natural_scroll = false,
        },
    },
})

-- https://wiki.hypr.land/Configuring/Advanced-and-Cool/Devices/
hl.device({
    name        = "epic-mouse-v1",
    sensitivity = -0.5,
})


---------------------
---- KEYBINDINGS ----
---------------------

local mainMod = "SUPER"
local ctrlMod = "CTRL + SUPER"

-- Main bindings
hl.bind(mainMod .. " + T", hl.dsp.exec_cmd(terminal))

-- Kill active: parpadeo y, cuando se va, se cierra la ventana que estaba activa
-- AL PULSAR. El parpadeo es un shader de pantalla (instantáneo); abrir una
-- ventana de kitty tardaba ~0,5 s, y mpv otro tanto en sonar.
hl.bind(mainMod .. " + W", function()
    local target = hl.get_active_window()
    hl.exec_cmd("pw-play --volume=0.25 ~/.config/hypr/parry-ultrakill.wav")
    hl.config({ decoration = { screen_shader = os.getenv("HOME") .. "/.config/hypr/flash.frag" } })
    hl.timer(function()
        hl.config({ decoration = { screen_shader = "" } })
        if target then
            hl.dispatch(hl.dsp.window.close({ window = target }))
        end
    end, { timeout = 500, type = "oneshot" })
end)

hl.bind(mainMod .. " + L", hl.dsp.exec_cmd("~/.local/bin/lock.sh"))
hl.bind(mainMod .. " + M", hl.dsp.exit())
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen())
hl.bind(mainMod .. " + R", hl.dsp.exec_cmd("~/.local/bin/hyprpaper-random.sh"))
hl.bind(mainMod .. " + P", hl.dsp.window.pseudo())
hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit"))
hl.bind(mainMod .. " + B", hl.dsp.exec_cmd("brave --ozone-platform-hint=auto"))

-- Capturas: HyprCapture (plugin de Hyprland, instalado con hyprpm).
--   Print         -> seleccionar región / clic en ventana / clic en fondo = monitor
--   SHIFT + Print -> pantalla completa
--   CTRL  + Print -> seleccionar y abrir el editor (anotar, Live Text con O, fijar)
--   ALT   + Print -> grabar vídeo (pulsar otra vez para parar)
-- Si el plugin no está cargado (p. ej. mientras se recompila tras actualizar
-- Hyprland), Print vuelve al método antiguo con grim + slurp.
local legacyScreenshot = [[bash -c '
cleanup() { kill "$hp" 2>/dev/null; hyprctl eval "hl.config({cursor = {invisible = false}})" >/dev/null; }
trap cleanup EXIT
hyprctl eval "hl.config({cursor = {invisible = true}})" >/dev/null
sleep 0.1
hyprpicker -r -z & hp=$!
sleep 0.15
hyprctl eval "hl.config({cursor = {invisible = false}})" >/dev/null
geo="$(slurp)" || exit 0
grim -g "$geo" /tmp/screenshot.png && wl-copy < /tmp/screenshot.png && cp /tmp/screenshot.png ~/Pictures/Screenshots/Screenshot$(date +%Y-%m-%d_%H-%M-%S).png && notify-send -i ~/.config/dunst/icons/death.png "Captura guardada"
']]

local function hyprcapture(fn, ...)
    local hc = hl.plugin and hl.plugin.hyprcapture
    if hc and hc[fn] then
        hc[fn](...)
    else
        hl.exec_cmd(legacyScreenshot)
    end
end

hl.bind("Print",         function() hyprcapture("open") end)
hl.bind("SHIFT + Print", function() hyprcapture("open", "fullscreen") end)
hl.bind("CTRL + Print",  function() hyprcapture("open_editor") end)
hl.bind("ALT + Print",   function() hyprcapture("record_toggle") end)
hl.bind("SUPER + Space", hl.dsp.exec_cmd("rofi -show drun -theme ~/.config/rofi/config.rasi"))
hl.bind("XF86Launch1",   hl.dsp.exec_cmd("wlogout -b 2"))

-- Move focus
hl.bind(mainMod .. " + left",  hl.dsp.focus({ direction = "left"  }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up",    hl.dsp.focus({ direction = "up"    }))
hl.bind(mainMod .. " + down",  hl.dsp.focus({ direction = "down"  }))

-- Move window
hl.bind(ctrlMod .. " + left",  hl.dsp.window.move({ direction = "left"  }))
hl.bind(ctrlMod .. " + right", hl.dsp.window.move({ direction = "right" }))
hl.bind(ctrlMod .. " + up",    hl.dsp.window.move({ direction = "up"    }))
hl.bind(ctrlMod .. " + down",  hl.dsp.window.move({ direction = "down"  }))

-- Mandar la ventana al otro monitor (funciona sea cual sea su tamaño)
hl.bind(mainMod .. " + SHIFT + right", hl.dsp.window.move({ monitor = "+1" }))
hl.bind(mainMod .. " + SHIFT + left",  hl.dsp.window.move({ monitor = "-1" }))

-- Switch workspaces / move windows to workspace (1–10, key 0 = workspace 10)
for i = 1, 10 do
    local key = i % 10
    hl.bind(mainMod .. " + " .. key,         hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- Special workspace (scratchpad)
hl.bind(mainMod .. " + S",         hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))

-- Scroll through workspaces
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- Move/resize windows with mouse drag
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Volume and brightness (locked + repeating = bindel equivalent)
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true, repeating = true })
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"),                  { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"),                  { locked = true, repeating = true })

-- Media keys (locked = bindl equivalent)
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),        { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"),  { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"),  { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),    { locked = true })


--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

-- https://wiki.hypr.land/Configuring/Basics/Window-Rules/
hl.window_rule({
    name  = "suppress-maximize",
    match = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },
    no_focus = true,
})

-- Diálogo de subir/descargar archivos. En Chromium/Brave sale como ventana
-- aparte con clase "Brave" (¡distinta de "Brave-browser"!); otras apps usan el
-- portal GTK. Aparecía flotante pegado a 0,0, tapado por waybar. Lo centramos:
-- el centrado de Hyprland respeta el área reservada por la barra. El ^...$ ancla
-- la clase para NO afectar a las ventanas normales del navegador (Brave-browser).
hl.window_rule({
    name   = "file-chooser-dialog",
    match  = { class = "^(Brave|xdg-desktop-portal-gtk)$" },
    float  = true,
    center = true,
})

-- Mezclador de audio (wiremix en kitty), abierto desde el icono de volumen de waybar.
hl.window_rule({
    name   = "wiremix-float",
    match  = { class = "^wiremix$" },
    float  = true,
    center = true,
    size   = "1000 600",
})

-- Juegos de Steam (Proton/XWayland usan clase steam_app_<id>) y gamescope.
--  - content "game": Hyprland sabe que es un juego (lo usa VRR y la regla de tearing).
--  - idle_inhibit "fullscreen": no bloquea/apaga la pantalla mientras juegas en pantalla completa.
--  - immediate: presenta sin esperar al vsync (menos latencia). SOLO tiene efecto si
--    general.allow_tearing = true (activado). Con VRR, solo se nota por encima de 240 FPS.
hl.window_rule({
    name         = "games",
    match        = { class = "^(steam_app_.*|gamescope)$" },
    content      = "game",
    idle_inhibit = "fullscreen",
    immediate    = true,
})

-- HyprCapture: mismas costumbres que el script antiguo (guarda en
-- ~/Pictures/Screenshots y copia al portapapeles), en español y avisando por dunst.
-- Solo si el plugin ya está cargado (si no, Hyprland marca las claves como
-- desconocidas). Al arrancar, "hyprpm reload" carga el plugin y luego recarga la config.
if hl.plugin and hl.plugin.hyprcapture then hl.config({
    plugin = {
        hyprcapture = {
            default_mode            = "region",
            save                    = true,
            clipboard               = true,
            save_dir                = "~/Pictures/Screenshots",
            filename_template       = "Screenshot%Y-%m-%d_%H-%M-%S.png",
            record_save_dir         = "~/Videos/Screenrecords",
            record_fps              = 60,
            notification_backend    = "system",
            notification_title_template = "Captura guardada",
            notification_body_template  = "{filename}",
            language                = "es",
            -- Live Text (OCR tipo Google Lens): en el editor (CTRL+Print) pulsa O
            -- y el texto de la captura queda remarcado y seleccionable.
            ocr_mode                = "text_layer",
            ocr_engine              = "tesseract",
            ocr_languages           = "spa+eng",
        },
    },
}) end
