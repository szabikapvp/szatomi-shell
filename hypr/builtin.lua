-- The scale of a laptop's own display, from its size in pixels and in centimeters. Returns a function that takes the
-- folder the displays are in, and the one that sets them

-- 1 on normal displays. On dense ones the nearest to 150 pixels per inch that has no half pixels
local function best(width, height, cmWide, cmHigh)
    if width == 0 or cmWide == 0 or cmHigh == 0 then return 1 end
    local inch = math.sqrt(cmWide ^ 2 + cmHigh ^ 2) / 2.54
    local dense = math.sqrt(width ^ 2 + height ^ 2) / inch
    if dense < 180 then return 1 end
    local found = 1
    -- Hyprland counts scales in parts of 120
    for part = 120, 360 do
        local scale = part / 120
        if width * 120 % part == 0 and height * 120 % part == 0 and math.abs(scale - dense / 150) < math.abs(found - dense / 150) then found = scale end
    end
    return found
end

return function(folder, set)
    set = set or hl.monitor
    for _, kind in ipairs({ "eDP", "LVDS", "DSI" }) do
        for card = 0, 3 do
            for number = 1, 2 do
                for _, name in ipairs({ kind .. "-" .. number, kind .. "-A-" .. number }) do
                    local place = folder .. "card" .. card .. "-" .. name
                    local modes, edid = io.open(place .. "/modes"), io.open(place .. "/edid", "rb")
                    local width, height = (modes and modes:read("l") or ""):match("^(%d+)x(%d+)")
                    local about = edid and edid:read(23) or ""
                    if modes then modes:close() end
                    if edid then edid:close() end
                    if width and #about == 23 then
                        set({ output = name, mode = "preferred", position = "auto", scale = best(tonumber(width), tonumber(height), about:byte(22), about:byte(23)) })
                    end
                end
            end
        end
    end
end
