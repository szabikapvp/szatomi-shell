-- The desktop under the login screen. Nothing runs in it but the login screen itself
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })
hl.config({
    misc = { disable_hyprland_logo = true, force_default_wallpaper = 0, background_color = "0x000000", disable_watchdog_warning = true },
    animations = { enabled = false },
    ecosystem = { no_update_news = true, no_donation_nag = true },
})
hl.layer_rule({ match = { namespace = "^(quickshell)$" }, no_anim = true })
hl.env("XCURSOR_THEME", "macOS-White")
hl.env("XCURSOR_SIZE", "24")
hl.env("XDG_STATE_HOME", "/var/lib/szatomi-login")
hl.env("XDG_CACHE_HOME", "/var/lib/szatomi-login/cache")
-- The keyboard language of whoever switched it on
pcall(dofile, "/var/lib/szatomi-login/keyboard.lua")
hl.on("hyprland.start", function()
    hl.exec_cmd("sh -c 'qs -p /usr/local/share/szatomi-login/greeter.qml; hyprctl dispatch \"hl.dsp.exit()\"'")
end)
