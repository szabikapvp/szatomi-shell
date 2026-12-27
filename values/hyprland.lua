-- szatomi values, generated from tokens.json by build-tokens.mjs. Do not edit by hand.
-- Load it from hyprland.lua, after your own settings: dofile(os.getenv("HOME") .. "/.config/hypr/szatomi.lua")

hl.config({
    general = {
        gaps_in = 1,
        gaps_out = 2,
        border_size = 0,
    },
    decoration = {
        rounding = 4,
        rounding_power = 2,
        active_opacity = 1.0,
        inactive_opacity = 1.0,
        dim_inactive = true,
        dim_strength = 0.22, -- 0.4 in dark mode
        shadow = { enabled = false },
        blur = { enabled = false },
    },
    animations = { enabled = true },
})

-- Windows move with a spring that never goes too far. A spring has its own time, so Hyprland ignores the speed.
-- Hyprland 0.57 calls the last number damping, but it still understands dampening, and older versions only know that.
hl.curve("szatomi", { type = "spring", mass = 1, stiffness = 1974.6, dampening = 88.87 })
hl.curve("szatomi_close", { type = "spring", mass = 1, stiffness = 4094.5, dampening = 127.98 })
hl.curve("szatomi_color", { type = "bezier", points = { { 0, 0 }, { 0.58, 1 } } })
hl.animation({ leaf = "windows", enabled = true, speed = 1, spring = "szatomi" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 1, spring = "szatomi", style = "popin 86%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1, spring = "szatomi_close", style = "popin 86%" })
-- Speeds of a curve are in units of 100 ms.
hl.animation({ leaf = "fade", enabled = true, speed = 1.2, bezier = "szatomi_color" })
-- The shell moves its own panels, and workspaces change at once.
hl.animation({ leaf = "layers", enabled = false, speed = 1, bezier = "szatomi_color" })
hl.animation({ leaf = "workspaces", enabled = false, speed = 1, bezier = "szatomi_color" })

-- The pointer: "macOS" in light mode, "macOS-White" in dark mode
hl.env("XCURSOR_THEME", "macOS")
hl.env("XCURSOR_SIZE", "24")
