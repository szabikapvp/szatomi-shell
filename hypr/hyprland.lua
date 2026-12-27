---@module 'hl'

-- https://wiki.hyprland.org/Configuring/

-- You can split this configuration into multiple files.
-- Create them separately under ~/.config/hypr/ and pull them in with Lua's
-- own require(), e.g.:
--   require("myColors")   -- loads ~/.config/hypr/myColors.lua

--###############

--## MONITORS ###

--###############

-- See https://wiki.hyprland.org/Configuring/Monitors/

-- Every display at its own best size. The shell's settings change them while it runs
hl.monitor({
    output = "",
    mode = "preferred",
    position = "auto",
    scale = "auto",
})

-- Hyprland makes everything half again as large from 140 pixels per inch, which most laptops with a normal display have.
-- The built in display stays at 100% up to 180, and a denser one gets the scale that fits it
pcall(function() dofile(os.getenv("HOME") .. "/.config/quickshell/hypr/builtin.lua")("/sys/class/drm/") end)

--################

--## AUTOSTART ###

--################

-- See https://wiki.hypr.land/Configuring/Basics/Autostart/

hl.on("hyprland.start", function()
    -- The shell's plugin, for title bars and the autoclicker, loads here, since loading one reloads the config and can blink the displays
    hl.exec_cmd("sh ~/.config/quickshell/services/plugin/build.sh login")
    hl.exec_cmd("qs -p ~/.config/quickshell")
end)

--############################

--## ENVIRONMENT VARIABLES ###

--############################

-- See https://wiki.hyprland.org/Configuring/Environment-variables/

-- Qt's programs take their font and light or dark from GTK, so one place is enough
hl.env("QT_QPA_PLATFORMTHEME", "gtk3")

--####################

--## LOOK AND FEEL ###

--####################

-- Gaps, corners, springs and the darker inactive windows are the szatomi values. The shell changes what the user can
-- set, like darker windows, while it runs
dofile(os.getenv("HOME") .. "/.config/quickshell/values/hyprland.lua")

hl.config({
    general = {
        -- Set to true enable resizing windows by clicking and dragging on borders and gaps
        resize_on_border = false,
        -- Please see https://wiki.hyprland.org/Configuring/Tearing/ before you turn this on
        allow_tearing = false,
        layout = "dwindle",
    },
})

-- A floating window gets a solid ring in the color of the ground, so it stands out from the window under it. The shell
-- sets the color, because it follows light and dark
hl.window_rule({
    name = "floating-ring",
    match = { float = true, fullscreen = false },
    border_size = 6,
})

-- Ref https://wiki.hyprland.org/Configuring/Workspace-Rules/

-- See https://wiki.hyprland.org/Configuring/Dwindle-Layout/ for more

hl.config({
    dwindle = {
        preserve_split = true,
    },
})

hl.config({
    misc = {
        background_color = "0x000000",
        force_default_wallpaper = 0,
        -- Set to 0 or 1 to disable the anime mascot wallpapers
        disable_hyprland_logo = true,
        -- If the lock screen ever crashes, a new one may take its place. Without this only another terminal opens it
        allow_session_lock_restore = true,
        -- A display that is off comes back with any movement or key
        mouse_move_enables_dpms = true,
        key_press_enables_dpms = true,
        -- If true disables the random hyprland logo / anime girl background. :(
    },
})

--############

--## INPUT ###

--############

-- https://wiki.hyprland.org/Configuring/Variables/#input

hl.config({
    input = {
        follow_mouse = 1,
        touchpad = {
            natural_scroll = true,
        },
        accel_profile = "adaptive",
    },
})

-- https://wiki.hyprland.org/Configuring/Variables/#gestures

hl.config({
    gestures = {
        workspace_swipe_distance = 100,
    },
})

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace", scale = 0.5 })
hl.gesture({ fingers = 3, direction = "vertical", scale = 1.5, action = "fullscreen" })

--##################

--## KEYBINDINGS ###

--##################

-- See https://wiki.hyprland.org/Configuring/Keywords/

local mainMod = "SUPER"

-- Sets "Windows" key as main modifier

hl.bind(mainMod .. " + " .. "RETURN", hl.dsp.exec_cmd("kitty"))
hl.bind(mainMod .. " + " .. "Q", hl.dsp.window.close())
hl.bind(mainMod .. " + " .. "E", hl.dsp.exec_cmd("dolphin"))
hl.bind(mainMod .. " + " .. "C", hl.dsp.window.float())
hl.bind(mainMod .. " + " .. "P", hl.dsp.window.pseudo())

-- dwindle

hl.bind(mainMod .. " + " .. "J", hl.dsp.layout("togglesplit"))

-- Move focus with mainMod + arrow keys

hl.bind(mainMod .. " + " .. "left", hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + " .. "right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + " .. "up", hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + " .. "down", hl.dsp.focus({ direction = "down" }))
-- While the control center is open they move it to its next place, the shell says when that is
szatomi_control = false
for _, direction in ipairs({ "left", "right", "up", "down" }) do
    hl.bind(mainMod .. " + SHIFT + " .. direction, function()
        if szatomi_control then hl.dispatch(hl.dsp.global("quickshell:control" .. direction))
        else hl.dispatch(hl.dsp.window.move({ direction = direction })) end
    end)
end

-- Switch workspaces with mainMod + [0-9]

hl.bind(mainMod .. " + " .. 1, hl.dsp.focus({ workspace = 1 }))
hl.bind(mainMod .. " + " .. 2, hl.dsp.focus({ workspace = 2 }))
hl.bind(mainMod .. " + " .. 3, hl.dsp.focus({ workspace = 3 }))
hl.bind(mainMod .. " + " .. 4, hl.dsp.focus({ workspace = 4 }))
hl.bind(mainMod .. " + " .. 5, hl.dsp.focus({ workspace = 5 }))
hl.bind(mainMod .. " + " .. 6, hl.dsp.focus({ workspace = 6 }))
hl.bind(mainMod .. " + " .. 7, hl.dsp.focus({ workspace = 7 }))
hl.bind(mainMod .. " + " .. 8, hl.dsp.focus({ workspace = 8 }))
hl.bind(mainMod .. " + " .. 9, hl.dsp.focus({ workspace = 9 }))
hl.bind(mainMod .. " + " .. 0, hl.dsp.focus({ workspace = 10 }))

-- Move active window to a workspace with mainMod + SHIFT + [0-9]

hl.bind(mainMod .. " + " .. "SHIFT" .. " + " .. 1, hl.dsp.window.move({ workspace = 1 }))
hl.bind(mainMod .. " + " .. "SHIFT" .. " + " .. 2, hl.dsp.window.move({ workspace = 2 }))
hl.bind(mainMod .. " + " .. "SHIFT" .. " + " .. 3, hl.dsp.window.move({ workspace = 3 }))
hl.bind(mainMod .. " + " .. "SHIFT" .. " + " .. 4, hl.dsp.window.move({ workspace = 4 }))
hl.bind(mainMod .. " + " .. "SHIFT" .. " + " .. 5, hl.dsp.window.move({ workspace = 5 }))
hl.bind(mainMod .. " + " .. "SHIFT" .. " + " .. 6, hl.dsp.window.move({ workspace = 6 }))
hl.bind(mainMod .. " + " .. "SHIFT" .. " + " .. 7, hl.dsp.window.move({ workspace = 7 }))
hl.bind(mainMod .. " + " .. "SHIFT" .. " + " .. 8, hl.dsp.window.move({ workspace = 8 }))
hl.bind(mainMod .. " + " .. "SHIFT" .. " + " .. 9, hl.dsp.window.move({ workspace = 9 }))
hl.bind(mainMod .. " + " .. "SHIFT" .. " + " .. 0, hl.dsp.window.move({ workspace = 10 }))

-- Scroll through existing workspaces with mainMod + scroll

hl.bind(mainMod .. " + " .. "mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + " .. "mouse_up", hl.dsp.focus({ workspace = "e-1" }))

-- Move/resize windows with mainMod + LMB/RMB and dragging

hl.bind(mainMod .. " + " .. "mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mainMod .. " + " .. "mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Laptop multimedia keys for volume and LCD brightness

hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), { locked = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true })
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl s 10%+"), { locked = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl s 10%-"), { locked = true })

-- Requires playerctl

hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })

-- CUSTOM

hl.bind(mainMod .. " + " .. "F", hl.dsp.window.fullscreen())

--#############################

--## WINDOWS AND WORKSPACES ###

--#############################

-- See https://wiki.hyprland.org/Configuring/Window-Rules/ for more
-- See https://wiki.hyprland.org/Configuring/Workspace-Rules/ for workspace rules
-- Ignore maximize requests from apps. You'll probably like this.

-- The shell's small apps. Everything else of it tiles
hl.window_rule({
    name  = "small-apps",
    match = { class = "^(org.quickshell)$", title = "^(Music|Timer|Autoclicker)$" },
    float = true,
    center = true,
})

hl.window_rule({
    name  = "maximize-ignore",
    match = {
        class = ".*",
    },
    suppress_event = "maximize",
})

-- Fix some dragging issues with XWayland

hl.window_rule({
    name  = "drag-fix",
    match = {
        class = "^$",
        title = "^$",
        xwayland = true,
        float = true,
        fullscreen = false,
        pin = false,
    },
    no_focus = true,
})

-- CUSTOM

-- Quickshell animates its own windows, a compositor fade on top cuts them short
hl.layer_rule({
    match = {
        namespace = "^(quickshell)$",
    },
    no_anim = true,
})

-- Personal overrides (keyboard layout, monitors...) in ~/.config/hypr/user.lua, git-ignored so updates never conflict
local user = io.open(os.getenv("HOME") .. "/.config/hypr/user.lua")
if user then
    user:close()
    require("user")
end
