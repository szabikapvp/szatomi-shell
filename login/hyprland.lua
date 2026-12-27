-- The desktop under the login screen. Nothing runs in it but the login screen itself
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })
-- The built in display as large as on the desktop
pcall(function() dofile("/usr/local/share/szatomi-login/hypr/builtin.lua")("/sys/class/drm/") end)
hl.config({
    misc = { disable_hyprland_logo = true, disable_splash_rendering = true, force_default_wallpaper = 0, background_color = "0x000000", disable_watchdog_warning = true },
    animations = { enabled = false },
    -- Nothing here needs X, and starting it takes time
    xwayland = { enabled = false },
    ecosystem = { no_update_news = true, no_donation_nag = true },
})
hl.layer_rule({ match = { namespace = "^(quickshell)$" }, no_anim = true })
-- Its own copy of the pointer, the one in someone's home can't be read from here
hl.env("XCURSOR_PATH", "/usr/local/share/szatomi-login/icons:/usr/local/share/icons:/usr/share/icons")
hl.env("XCURSOR_THEME", "macOS-White")
hl.env("XCURSOR_SIZE", "24")
hl.env("XDG_STATE_HOME", "/var/lib/szatomi-login")
hl.env("XDG_CACHE_HOME", "/var/lib/szatomi-login/cache")
-- Qt would start the portals and wait for them
hl.env("QT_NO_XDG_DESKTOP_PORTAL", "1")
-- The keyboard language of whoever switched it on, and the pointer and the ground for light mode
pcall(dofile, "/var/lib/szatomi-login/keyboard.lua")
pcall(dofile, "/var/lib/szatomi-login/pointer.lua")
hl.on("hyprland.start", function()
    hl.exec_cmd("sh -c 'qs -p /usr/local/share/szatomi-login/greeter.qml && touch \"$XDG_RUNTIME_DIR/szatomi-login-done\"; hyprctl dispatch \"hl.dsp.exit()\"'")
end)
