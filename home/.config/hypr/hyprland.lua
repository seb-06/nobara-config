-- Hyprland Configuration (Lua)
-- https://wiki.hypr.land/Configuring/
--
-- Migrated from hyprland.conf. The previous hyprlang config is kept as
-- old.hyprland.conf (and old.hyprland.conf.2026-07-06 for the July version).
--
-- NOTE: Hyprland prefers hyprland.lua over hyprland.conf when both exist.
-- To fall back, rename or delete this file.

-- Loads a config fragment without letting a missing/broken file take the
-- whole session down. A hard error here would leave Hyprland in emergency
-- mode with only SUPER+Q bound, so failures are reported and skipped.
--
-- The require() call is passed as a function rather than a module name on
-- purpose: DMS greps this file for a literal require("dms.<name>") to decide
-- whether its fragments are active, and only that exact spelling is detected.
local function use(label, loader)
    local ok, err = pcall(loader)
    if not ok then
        hl.notification.create({
            text = "config: failed to load " .. label .. "\n" .. tostring(err),
            duration = 10000,
            color = "rgb(ffb4ab)",
        })
    end
    return ok
end

-- ==================
-- MONITOR CONFIG
-- ==================
-- Per-display setup is managed by DMS in dms/outputs.lua (required below).
-- This is the fallback for any output DMS doesn't describe.
hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = "auto",
})

-- ==================
-- STARTUP APPS
-- ==================
hl.on("hyprland.start", function()
    hl.exec_cmd("/usr/libexec/pam_kwallet_init")
    hl.exec_cmd("dbus-update-activation-environment --systemd --all")
    hl.exec_cmd("systemctl --user start hyprland-session.target")
    hl.exec_cmd("hyprpm reload -n")
    hl.exec_cmd("for i in $(seq 50); do busctl --user status org.kde.secretservicecompat >/dev/null 2>&1 && break; sleep 0.1; done; SSH_AUTH_SOCK=$XDG_RUNTIME_DIR/ssh-agent.socket SSH_ASKPASS=/usr/bin/ksshaskpass SSH_ASKPASS_REQUIRE=force ssh-add ~/.ssh/github_signing ~/.ssh/github_auth ~/.ssh/gitlab_uni_sign")
end)

-- ==================
-- INPUT CONFIG
-- ==================
hl.config({
    input = {
        kb_layout          = "us",
        kb_variant         = "",
        kb_model           = "",
        kb_options         = "compose:caps",
        numlock_by_default = true,
    },
})

-- ==================
-- GENERAL LAYOUT
-- ==================
hl.config({
    general = {
        gaps_in     = 5,
        gaps_out    = 5,
        border_size = 2,
        layout      = "dwindle",

        allow_tearing = false,
    },
})

-- ==================
-- DECORATION
-- ==================
hl.config({
    decoration = {
        rounding         = 12,
        active_opacity   = 1.0,
        inactive_opacity = 1.0,

        -- Blur only renders behind transparent pixels, so also lower surface
        -- opacity in DMS Settings > Theme & Colors > Widget Styling, or you'll
        -- see no effect.
        blur = {
            enabled          = true,
            size             = 8,
            passes           = 3,
            ignore_opacity   = true,
            new_optimizations = true,
            xray             = false,
            noise            = 0.02,
            contrast         = 1.1,
            vibrancy         = 0.2,
        },

        shadow = {
            enabled      = true,
            range        = 30,
            render_power = 4,
            offset       = { 0, 5 },
            color        = "rgba(00000070)",
        },
    },
})

-- ==================
-- ANIMATIONS
-- ==================
hl.config({
    animations = {
        enabled = true,
    },
})

hl.animation({ leaf = "windowsIn",   enabled = true, speed = 3, bezier = "default" })
hl.animation({ leaf = "windowsOut",  enabled = true, speed = 3, bezier = "default" })
hl.animation({ leaf = "workspaces",  enabled = true, speed = 5, bezier = "default" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 4, bezier = "default" })
hl.animation({ leaf = "fade",        enabled = true, speed = 3, bezier = "default" })
hl.animation({ leaf = "border",      enabled = true, speed = 3, bezier = "default" })

-- ==================
-- LAYOUTS
-- ==================
hl.config({
    dwindle = {
        preserve_split = true,
    },

    master = {
        mfact = 0.5,
    },
})

-- ==================
-- MISC
-- ==================
hl.config({
    misc = {
        disable_hyprland_logo    = true,
        disable_splash_rendering = true,
        vrr = 3,
    },
})

-- ==================
-- CURSOR
-- ==================
-- no_hardware_cursors was a workaround for old NVIDIA drivers that couldn't
-- drive the hardware cursor plane on Wayland. Current driver (595.84, open
-- kernel modules) supports it fine, and software cursors are what caused the
-- stuck/ghost cursor bug (stale cursor baked into a reused framebuffer).
hl.config({
    cursor = {
        no_hardware_cursors = false,
    },
})

hl.device({
    name    = "cx-2.4g-wireless-receiver-mouse",
    enabled = false,
})

-- ==================
-- WINDOW RULES
-- ==================
-- Order is preserved from the hyprlang config: later rules win.
hl.window_rule({ name = "tile-wezterm",         match = { class = [[^(org\.wezfurlong\.wezterm)$]] }, tile = true })
hl.window_rule({ name = "round-gnome",          match = { class = [[^(org\.gnome\.)]] },              rounding = 12 })
hl.window_rule({ name = "tile-gnome-control",   match = { class = [[^(gnome-control-center)$]] },     tile = true })
hl.window_rule({ name = "tile-pavucontrol",     match = { class = [[^(pavucontrol)$]] },              tile = true })
hl.window_rule({ name = "tile-nm-connection",   match = { class = [[^(nm-connection-editor)$]] },     tile = true })
hl.window_rule({ name = "float-gnome-calc",     match = { class = [[^(org\.gnome\.Calculator)$]] },   float = true })
hl.window_rule({ name = "float-gnome-calc-alt", match = { class = [[^(gnome-calculator)$]] },         float = true })
hl.window_rule({ name = "float-kcalc",          match = { class = [[^(KCalc)$]] },                    float = true })
hl.window_rule({ name = "float-galculator",     match = { class = [[^(galculator)$]] },               float = true })
hl.window_rule({ name = "float-blueman",        match = { class = [[^(blueman-manager)$]] },          float = true })
hl.window_rule({ name = "float-nautilus",       match = { class = [[^(org\.gnome\.Nautilus)$]] },     float = true })
hl.window_rule({ name = "float-portal",         match = { class = [[^(xdg-desktop-portal)$]] },       float = true })

hl.window_rule({
    name  = "steam-toast-no-focus",
    match = { class = [[^(steam)$]], title = [[^(notificationtoasts)]] },
    no_initial_focus = true,
})
hl.window_rule({
    name  = "steam-toast-pin",
    match = { class = [[^(steam)$]], title = [[^(notificationtoasts)]] },
    pin = true,
})

hl.window_rule({
    name  = "float-firefox-pip",
    match = { class = [[^(firefox)$]], title = [[^(Picture-in-Picture)$]] },
    float = true,
})

hl.window_rule({ name = "float-zoom",    match = { class = [[^(zoom)$]] },    float = true })
hl.window_rule({ name = "float-steam",   match = { class = [[^(steam)$]] },   float = true })
hl.window_rule({ name = "float-spotify", match = { class = [[^(spotify)$]] }, float = true })
hl.window_rule({ name = "content-game",  match = { class = [[^(?i:steam_app_.*|gamescope|.*\.exe|oxenfree.*|people playground.*)$]] }, content = "game" })

hl.window_rule({
    name       = "fullscreen-masseffect",
    match      = { class = [[^(steam_app_1328670)$]], title = [[^(Mass Effect( 2| 3)?)$]] },
    fullscreen = true,
})

-- Optional, gaming: enable tearing per-game for lowest input latency. Find the
-- game's class with `hyprctl clients` while it's running, then uncomment:
-- hl.window_rule({ name = "tear-cs2", match = { class = [[^(cs2)$]] }, immediate = true })

-- DMS windows floating by default
-- ! Hyprland doesn't size these windows correctly so disabling by default here
-- hl.window_rule({ name = "float-quickshell", match = { class = [[^(org.quickshell)$]] }, float = true })

hl.layer_rule({ name = "no-anim-quickshell", match = { namespace = [[^(quickshell)$]] }, no_anim = true })
hl.layer_rule({ name = "no-anim-dms",        match = { namespace = [[^dms:.*]] },        no_anim = true })

-- Blur behind every DMS shell surface (bar, popouts, control center, launcher, etc.).
-- ignore_alpha 0.2 keeps blur clipped to the visible surface instead of the transparent
-- padding around it. Raise it toward your surface opacity if you see a blur halo.
hl.layer_rule({
    name  = "blur-dms",
    match = { namespace = [[^dms:.*]] },
    blur = true,
    ignore_alpha = 0.2,
})

-- ==================
-- WORKSPACES PER MONITOR
-- ==================
-- Odd workspaces on the left monitor (DP-3), even on the right (DP-4).
for i = 1, 20 do
    hl.workspace_rule({
        workspace = tostring(i),
        monitor = i % 2 == 1 and "DP-3" or "DP-4",
        default = i <= 2,
    })
end

-- ==================
-- GENERATED FRAGMENTS
-- ==================
-- Written by matugen and DMS. Regenerated on wallpaper change or from DMS
-- Settings, so hand edits are lost.
-- matugen palette (wallpaper-derived colors)
use("matugen.colors", function() require("matugen.colors") end)
-- DMS Settings > Displays
use("dms.outputs", function() require("dms.outputs") end)
-- DMS Settings > Compositor / Layout
use("dms.layout", function() require("dms.layout") end)
-- DMS Settings > Theme & Colors (cursor)
use("dms.cursor", function() require("dms.cursor") end)
-- DMS Settings > Keybinds
use("dms.binds", function() require("dms.binds") end)
-- your own DMS-managed keybinds
use("dms.binds-user", function() require("dms.binds-user") end)
-- DMS Settings > Window Rules
use("dms.windowrules", function() require("dms.windowrules") end)
-- DMS's own matugen hook. Loaded last so it wins over matugen.colors above;
-- both emit the same palette, this is just the one DMS keeps current.
use("dms.colors", function() require("dms.colors") end)

require("dms-theme-sync")

-- ==================
-- HYPRGLASS
-- ==================
-- Kept last so DMS fragments can't override it.
if hl.plugin.hyprglass then
    local hg = hl.plugin.hyprglass

    hg.config({
        default_theme = "dark",
        default_preset = "pomme_win",
        layers = { enabled = true, mask_threshold = 0.15, mask_mode = "contour", preset = "pomme" },
    })

    hg.preset("pomme_win", {
        inherits            = "pomme",
        blur_strength       = 0.6,
        blur_iterations     = 2,
        refraction_strength = 3.5,
        edge_thickness      = 0.05,
        specular_strength   = 0.9,
        fresnel_strength    = 0.4,
        bevel_strength      = 0.8,
        dark = {
            brightness = 1.25,
            saturation = 1.15,
            vibrancy   = 0.2,
            tint_color = 0xffffff0a,
        },
    })

    hg.preset("pomme_bar", { inherits = "pomme", refraction_strength = 0.0 })

    hg.layer("*")
    hg.layer("dms:dankisland", { preset = "pomme_bar", mask_mode = "alpha" })
    hg.layer("dms:plugins:wallpaperCarousel:precache", { exclude = true })
    hg.layer("music-room", { exclude = true })
    hg.layer("quickshell", { exclude = true })
end
require("dms.animations")
