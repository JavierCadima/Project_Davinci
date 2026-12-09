-- davinci/core/color.lua
-- Color parsing, named colors, and colormaps (viridis, plasma, coolwarm, jet, gray)

local M = {}

local NAMED_COLORS = {
    black   = {0.0, 0.0, 0.0, 1.0},
    white   = {1.0, 1.0, 1.0, 1.0},
    red     = {0.84, 0.15, 0.16, 1.0},
    green   = {0.17, 0.63, 0.17, 1.0},
    blue    = {0.12, 0.47, 0.71, 1.0},
    orange  = {1.0, 0.50, 0.05, 1.0},
    purple  = {0.58, 0.40, 0.74, 1.0},
    cyan    = {0.09, 0.75, 0.81, 1.0},
    magenta = {0.89, 0.47, 0.76, 1.0},
    yellow  = {0.74, 0.74, 0.13, 1.0},
    gray    = {0.50, 0.50, 0.50, 1.0},
    grey    = {0.50, 0.50, 0.50, 1.0},
    brown   = {0.55, 0.34, 0.29, 1.0},
    pink    = {0.89, 0.47, 0.76, 1.0},
    -- Matplotlib single-letter shortcuts
    b = {0.12, 0.47, 0.71, 1.0},
    g = {0.17, 0.63, 0.17, 1.0},
    r = {0.84, 0.15, 0.16, 1.0},
    c = {0.09, 0.75, 0.81, 1.0},
    m = {0.89, 0.47, 0.76, 1.0},
    y = {0.74, 0.74, 0.13, 1.0},
    k = {0.0, 0.0, 0.0, 1.0},
    w = {1.0, 1.0, 1.0, 1.0},
}

-- Matplotlib default tab10 cycle
M.DEFAULT_CYCLE = {
    {0.12, 0.47, 0.71, 1.0}, -- C0 blue
    {1.00, 0.50, 0.05, 1.0}, -- C1 orange
    {0.17, 0.63, 0.17, 1.0}, -- C2 green
    {0.84, 0.15, 0.16, 1.0}, -- C3 red
    {0.58, 0.40, 0.74, 1.0}, -- C4 purple
    {0.55, 0.34, 0.29, 1.0}, -- C5 brown
    {0.89, 0.47, 0.76, 1.0}, -- C6 pink
    {0.50, 0.50, 0.50, 1.0}, -- C7 gray
    {0.74, 0.74, 0.13, 1.0}, -- C8 olive
    {0.09, 0.75, 0.81, 1.0}, -- C9 cyan
}

function M.parse(c, alpha)
    local rgba
    if type(c) == "table" then
        rgba = {c[1] or 0, c[2] or 0, c[3] or 0, c[4] or 1}
        -- Support 0..255 tables if any component > 1
        if rgba[1] > 1 or rgba[2] > 1 or rgba[3] > 1 then
            rgba[1] = rgba[1] / 255
            rgba[2] = rgba[2] / 255
            rgba[3] = rgba[3] / 255
            if c[4] and c[4] > 1 then rgba[4] = c[4] / 255 end
        end
    elseif type(c) == "string" then
        local low = c:lower()
        if NAMED_COLORS[low] then
            local nc = NAMED_COLORS[low]
            rgba = {nc[1], nc[2], nc[3], nc[4]}
        elseif low:sub(1, 1) == "#" then
            local hex = low:sub(2)
            if #hex == 3 then
                local r = tonumber(hex:sub(1, 1), 16) / 15
                local g = tonumber(hex:sub(2, 2), 16) / 15
                local b = tonumber(hex:sub(3, 3), 16) / 15
                rgba = {r, g, b, 1.0}
            elseif #hex == 6 then
                local r = tonumber(hex:sub(1, 2), 16) / 255
                local g = tonumber(hex:sub(3, 4), 16) / 255
                local b = tonumber(hex:sub(5, 6), 16) / 255
                rgba = {r, g, b, 1.0}
            elseif #hex == 8 then
                local r = tonumber(hex:sub(1, 2), 16) / 255
                local g = tonumber(hex:sub(3, 4), 16) / 255
                local b = tonumber(hex:sub(5, 6), 16) / 255
                local a = tonumber(hex:sub(7, 8), 16) / 255
                rgba = {r, g, b, a}
            end
        end
    end
    if not rgba then
        rgba = {0.12, 0.47, 0.71, 1.0}
    end
    if alpha then rgba[4] = alpha end
    return rgba
end

function M.to_hex(rgba)
    local r = math.max(0, math.min(255, math.floor(rgba[1] * 255 + 0.5)))
    local g = math.max(0, math.min(255, math.floor(rgba[2] * 255 + 0.5)))
    local b = math.max(0, math.min(255, math.floor(rgba[3] * 255 + 0.5)))
    return string.format("#%02x%02x%02x", r, g, b)
end

function M.to_rgb255(rgba)
    local r = math.max(0, math.min(255, math.floor(rgba[1] * 255 + 0.5)))
    local g = math.max(0, math.min(255, math.floor(rgba[2] * 255 + 0.5)))
    local b = math.max(0, math.min(255, math.floor(rgba[3] * 255 + 0.5)))
    local a = math.max(0, math.min(255, math.floor((rgba[4] or 1) * 255 + 0.5)))
    return r, g, b, a
end

-- Colormap LUTs (keyframe stops)
local COLORMAPS = {
    viridis = {
        {0.267, 0.005, 0.329},
        {0.283, 0.141, 0.458},
        {0.254, 0.265, 0.530},
        {0.207, 0.372, 0.553},
        {0.164, 0.471, 0.558},
        {0.128, 0.567, 0.551},
        {0.135, 0.659, 0.518},
        {0.267, 0.749, 0.441},
        {0.478, 0.821, 0.318},
        {0.741, 0.873, 0.150},
        {0.993, 0.906, 0.144},
    },
    plasma = {
        {0.050, 0.030, 0.528},
        {0.295, 0.012, 0.631},
        {0.491, 0.012, 0.659},
        {0.659, 0.132, 0.588},
        {0.798, 0.280, 0.470},
        {0.898, 0.422, 0.360},
        {0.973, 0.580, 0.254},
        {0.993, 0.761, 0.161},
        {0.940, 0.975, 0.131},
    },
    coolwarm = {
        {0.230, 0.299, 0.754},
        {0.553, 0.690, 0.996},
        {0.865, 0.865, 0.865},
        {0.957, 0.604, 0.486},
        {0.706, 0.016, 0.150},
    },
    jet = {
        {0.0, 0.0, 0.5},
        {0.0, 0.0, 1.0},
        {0.0, 1.0, 1.0},
        {1.0, 1.0, 0.0},
        {1.0, 0.0, 0.0},
        {0.5, 0.0, 0.0},
    },
    gray = {
        {0.0, 0.0, 0.0},
        {1.0, 1.0, 1.0},
    },
}

function M.colormap(name, t)
    local stops = COLORMAPS[name or "viridis"] or COLORMAPS.viridis
    t = math.max(0, math.min(1, t or 0))
    local n = #stops
    local pos = t * (n - 1) + 1
    local idx = math.floor(pos)
    if idx >= n then
        local s = stops[n]
        return {s[1], s[2], s[3], 1.0}
    end
    local frac = pos - idx
    local s1, s2 = stops[idx], stops[idx + 1]
    return {
        s1[1] + (s2[1] - s1[1]) * frac,
        s1[2] + (s2[2] - s1[2]) * frac,
        s1[3] + (s2[3] - s1[3]) * frac,
        1.0
    }
end

return M
