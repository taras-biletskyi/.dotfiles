-- Hyprland >= 0.57 config (Lua). Hyprland 0.57+ does NOT read hyprland.conf anymore.
-- Ported from fedora/hyprland.conf (kept as a fallback for Hyprland <= 0.56).
-- Docs: https://wiki.hypr.land/configuring/   Migration notes: ~/.dotfiles/fedora/UPGRADE_F43_TO_F45.md

------------------
---- MONITORS ----
------------------

hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })
-- TODO: make it auto center for 2k and 4k monitors
hl.monitor({ output = "desc:GIGA-BYTE TECHNOLOGY CO. LTD. M32UC 22100B006661", mode = "highres@highrr", position = "0x0", scale = 1 })
hl.monitor({ output = "eDP-1", mode = "highres@highrr", position = "960x2160", scale = 1 })
-- hl.monitor({ output = "desc:ASUSTek COMPUTER INC PA278QV R6LMQS006400", mode = "highres@highrr", position = "0x0", scale = 1 })
-- hl.monitor({ output = "eDP-1", mode = "highres@highrr", position = "320x1440", scale = 1 })


---------------------
---- MY PROGRAMS ----
---------------------

local terminal          = "alacritty"
local fileManager       = "nautilus"
local menu              = [[GTK_THEME="Gruvbox-Dark" wofi --show drun -n]]
local clip              = "clipman pick -t wofi"
local screenshotArea    = [[grim -g "$(slurp)" - | wl-copy]]
local screenshotEdit    = [[grim -g "$(slurp)" - | swappy -f -]]
local screenRecord      = "/home/taras/.dotfiles/fedora/screen_record.sh"
local lockScreen        = "hyprctl switchxkblayout all 0 && pidof hyprlock || hyprlock"


-------------------
---- AUTOSTART ----
-------------------

hl.on("hyprland.start", function()
    hl.exec_cmd("awww-daemon && ~/.dotfiles/fedora/random_wallpaper.sh")
    -- hl.exec_cmd("hyprpanel")
    hl.exec_cmd("ashell")
    hl.exec_cmd("hypridle")
    hl.exec_cmd("clipman store --histpath ~/.local/share/clipman")
    hl.exec_cmd("wl-paste --type text --watch clipman store")
end)


-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")


-----------------------
---- LOOK AND FEEL ----
-----------------------

hl.config({
    general = {
        gaps_in                 = 0,
        gaps_out                = 0,
        border_size             = 0,
        extend_border_grab_area = 100, -- 0.57 maximum is 100 (the old conf had 300)
        col = {
            active_border   = { colors = { "rgba(33ccffee)", "rgba(00ff99ee)" }, angle = 45 },
            inactive_border = "rgba(595959aa)",
        },
        no_focus_fallback    = true,
        resize_on_border     = true, -- drag-resize windows by clicking borders and gaps
        hover_icon_on_border = true,
        allow_tearing        = false,
        layout               = "dwindle",
    },

    decoration = {
        rounding         = 10,
        active_opacity   = 0.96,
        inactive_opacity = 0.69,

        shadow = {
            enabled      = true,
            range        = 4,
            render_power = 3,
            color        = 0xee1a1a1a,
        },

        blur = {
            enabled        = true,
            size           = 3,
            passes         = 2,
            special        = true,
            popups         = false,
            ignore_opacity = true,
        },
    },

    animations = {
        enabled = true,
    },

    input = {
        repeat_delay = 250,
        repeat_rate  = 40,
        accel_profile = "flat",
        kb_layout     = "us,ru,ua",
        follow_mouse  = 1,
        sensitivity   = 1, -- -1.0 - 1.0, 0 means no modification.

        touchpad = {
            clickfinger_behavior = true,
            tap_to_click         = false,
            natural_scroll       = true,
            scroll_factor        = 0.3,
        },
    },

    misc = {
        focus_on_activate        = false,
        force_default_wallpaper  = 2,
        disable_splash_rendering = true,
        disable_hyprland_logo    = true,
        font_family              = "DejaVuSansMono",
        animate_manual_resizes   = true,
        -- BUG: makes the 4k screen blip
        -- vrr = 1,
    },

    binds = {
        workspace_center_on = 1,
        -- To allow switching to previous workspace properly
        allow_workspace_cycles = true,
        -- prevents focus going over to another workspace/monitor
        window_direction_monitor_fallback = false,
    },

    dwindle = {
        preserve_split = true,
        -- removed in 0.55: pseudotile
    },

    master = {
        new_status = "master",
    },
})

hl.curve("easeOutQuint",   { type = "bezier", points = { {0.23, 1},    {0.32, 1}    } })
hl.curve("easeInOutCubic", { type = "bezier", points = { {0.65, 0.05}, {0.36, 1}    } })
hl.curve("linear",         { type = "bezier", points = { {0, 0},       {1, 1}       } })
hl.curve("almostLinear",   { type = "bezier", points = { {0.5, 0.5},   {0.75, 1}    } })
hl.curve("quick",          { type = "bezier", points = { {0.15, 0},    {0.1, 1}     } })

hl.animation({ leaf = "global",        enabled = true, speed = 10,   bezier = "default" })
hl.animation({ leaf = "border",        enabled = true, speed = 5.39, bezier = "easeOutQuint" })
hl.animation({ leaf = "windows",       enabled = true, speed = 4.79, bezier = "easeOutQuint" })
hl.animation({ leaf = "windowsIn",     enabled = true, speed = 4.1,  bezier = "easeOutQuint", style = "popin 87%" })
hl.animation({ leaf = "windowsOut",    enabled = true, speed = 1.49, bezier = "linear",       style = "popin 87%" })
hl.animation({ leaf = "fadeIn",        enabled = true, speed = 1.73, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",       enabled = true, speed = 1.46, bezier = "almostLinear" })
hl.animation({ leaf = "fade",          enabled = true, speed = 3.03, bezier = "quick" })
hl.animation({ leaf = "layers",        enabled = true, speed = 3.81, bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn",      enabled = true, speed = 4,    bezier = "easeOutQuint", style = "fade" })
hl.animation({ leaf = "layersOut",     enabled = true, speed = 1.5,  bezier = "linear",       style = "fade" })
hl.animation({ leaf = "fadeLayersIn",  enabled = true, speed = 1.79, bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 1.39, bezier = "almostLinear" })
hl.animation({ leaf = "workspaces",    enabled = true, speed = 1.94, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "workspacesIn",  enabled = true, speed = 1.21, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "workspacesOut", enabled = true, speed = 1.94, bezier = "almostLinear", style = "fade" })

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })


---------------------
---- KEYBINDINGS ----
---------------------

local mainMod = "SUPER"

hl.bind(mainMod .. " + T", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + B", hl.dsp.exec_cmd("firefox"))
hl.bind(mainMod .. " + Q", hl.dsp.window.close())
-- hl.bind(mainMod .. " + M", hl.dsp.exec_cmd("loginctl terminate-user $USER"))
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + F", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + R", hl.dsp.exec_cmd(menu))
hl.bind(mainMod .. " + V", hl.dsp.exec_cmd(clip))
hl.bind(mainMod .. " + TAB", hl.dsp.exec_cmd("~/.dotfiles/fedora/switch_keyboard_layout.sh"))
hl.bind(mainMod .. " + O", hl.dsp.exec_cmd("~/.dotfiles/fedora/toggle_opacity.sh"))
-- hl.bind(mainMod .. " + P", hl.dsp.window.pseudo())
hl.bind(mainMod .. " + SPACE", hl.dsp.layout("togglesplit")) -- dwindle
hl.bind("CTRL + SHIFT + 4", hl.dsp.exec_cmd(screenshotArea))
hl.bind("CTRL + SHIFT + 5", hl.dsp.exec_cmd(screenshotEdit))
hl.bind("CTRL + SHIFT + 7", hl.dsp.exec_cmd(screenRecord))

-- Move focus with mainMod + hjkl
hl.bind(mainMod .. " + H", hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + L", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + K", hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + J", hl.dsp.focus({ direction = "down" }))

-- Switch to the Nth workspace of the current monitor (m~N); 0 = previous workspace on this monitor
-- Move the active window there with mainMod + CTRL + [0-9]
for i = 1, 9 do
    hl.bind(mainMod .. " + " .. i,            hl.dsp.focus({ workspace = "m~" .. i }))
    hl.bind(mainMod .. " + CTRL + " .. i,     hl.dsp.window.move({ workspace = "m~" .. i, follow = true }))
end
hl.bind(mainMod .. " + 0",          hl.dsp.focus({ workspace = "previous_per_monitor" }))
hl.bind(mainMod .. " + CTRL + 0",   hl.dsp.window.move({ workspace = "previous_per_monitor", follow = true }))

-- BUG: this does not work as expected: move new window to a newly created workspace that is the the next from the current one
hl.bind(mainMod .. " + C", hl.dsp.window.move({ workspace = "empty", follow = true }))

-- BUG: these scroll past available workspaces, into empty void
hl.bind(mainMod .. " + N", hl.dsp.focus({ workspace = "r+1" }))
hl.bind(mainMod .. " + P", hl.dsp.focus({ workspace = "r-1" }))

-- Swap window position within workspace
hl.bind(mainMod .. " + SHIFT + H", hl.dsp.window.swap({ direction = "left" }))
hl.bind(mainMod .. " + SHIFT + J", hl.dsp.window.swap({ direction = "down" }))
hl.bind(mainMod .. " + SHIFT + K", hl.dsp.window.swap({ direction = "up" }))
hl.bind(mainMod .. " + SHIFT + L", hl.dsp.window.swap({ direction = "right" }))

-- Move active window to next/prev workspace per monitor including empty
hl.bind(mainMod .. " + CTRL + N", hl.dsp.window.move({ workspace = "r+1", follow = true }))
hl.bind(mainMod .. " + CTRL + P", hl.dsp.window.move({ workspace = "r-1", follow = true }))

-- Resizing. 0.57 rejects percentages here (old conf: `resizeactive -5% 0`), so use pixels (verified by --verify-config)
local resizeStep = 60
hl.bind(mainMod .. " + ALT + H", hl.dsp.window.resize({ x = -resizeStep, y = 0,           relative = true }), { repeating = true })
hl.bind(mainMod .. " + ALT + L", hl.dsp.window.resize({ x = resizeStep,  y = 0,           relative = true }), { repeating = true })
hl.bind(mainMod .. " + ALT + J", hl.dsp.window.resize({ x = 0,           y = resizeStep,  relative = true }), { repeating = true })
hl.bind(mainMod .. " + ALT + K", hl.dsp.window.resize({ x = 0,           y = -resizeStep, relative = true }), { repeating = true })

-- Switch displays / move active window to another monitor. VERIFY: relative monitor "-1"
hl.bind(mainMod .. " + D",          hl.dsp.focus({ monitor = "-1" }))
hl.bind(mainMod .. " + CTRL + D",   hl.dsp.window.move({ monitor = "-1" }))

-- Special workspace (scratchpad)
hl.bind(mainMod .. " + S",          hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + CTRL + S",   hl.dsp.window.move({ workspace = "special:magic" }))

-- Dictation (voxtype): press once to start recording, press again to transcribe and type
-- (release binds did not fire reliably, so this is a toggle rather than hold-to-talk)
hl.bind(mainMod .. " + W", hl.dsp.exec_cmd("voxtype record toggle"))

-- Scroll through existing workspaces with mainMod + scroll
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- Move/resize windows with mainMod + LMB/RMB and dragging
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Laptop multimedia keys for volume and LCD brightness
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("ashell msg volume-up"),   { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("ashell msg volume-down"),   { locked = true, repeating = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("ashell msg volume-toggle-mute"),   { locked = true, repeating = true })
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd("ashell msg microphone-toggle-mute"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("ashell msg brightness-up"),                         { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("ashell msg brightness-down"),                         { locked = true, repeating = true })

-- Requires playerctl
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })

-- Screenshot a region with default Fn-button
hl.bind("XF86SelectiveScreenshot", hl.dsp.exec_cmd(screenshotEdit))

-- Suspend when the lid closes
hl.bind("switch:on:Lid Switch", hl.dsp.exec_cmd("systemctl suspend"), { locked = true })
-- Power button locks the screen
hl.bind("XF86PowerOff", hl.dsp.exec_cmd(lockScreen), { locked = true })


--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

-- Ignore maximize requests from apps
hl.window_rule({
    name  = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})

-- Fix some dragging issues with XWayland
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

-- JetBrains tooltips and completion popups: float, and don't let them steal focus (menus disrupt window focus)
-- NOTE: the old conf also had `class:^jetbrains-(?!toolbox)` - RE2 has no lookahead and this rule was a subset of this one.
hl.window_rule({
    name  = "jetbrains-popups",
    match = { class = "^(jetbrains-.*)$", title = "^(win[0-9]+)$" },
    float    = true,
    no_focus = true,
})
