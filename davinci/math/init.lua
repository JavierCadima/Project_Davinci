-- davinci/math/init.lua
-- Numerical & 3D projection helpers for Project Davinci

local source = debug.getinfo(1, "S").source:sub(2):gsub("\\", "/")
local project_root = source:match("^(.*)/davinci/math/init%.lua$") or "."
local sep = package.config:sub(1, 1)
local astros_root = project_root .. sep .. "deps" .. sep .. "Project-Astros"
-- Resolve the bundled dependency relative to this module, not the current directory.
package.path = astros_root .. sep .. "?.lua;" .. astros_root .. sep .. "?" .. sep .. "init.lua;" .. package.path

local Astros = require("Astros")
local M = {}

function M.linspace(a, b, n)
    n = n or 50
    if n <= 1 then
        return { a }
    end
    return Astros.np.linspace(a, b, n).data
end

function M.arange(start, stop, step)
    step = step or 1
    local out = {}
    local v = start
    if step > 0 then
        while v < stop - 1e-12 do
            table.insert(out, v)
            v = v + step
        end
    elseif step < 0 then
        while v > stop + 1e-12 do
            table.insert(out, v)
            v = v + step
        end
    end
    return out
end

function M.meshgrid(x, y)
    local X, Y = {}, {}
    for j = 1, #y do
        X[j] = {}
        Y[j] = {}
        for i = 1, #x do
            X[j][i] = x[i]
            Y[j][i] = y[j]
        end
    end
    return X, Y
end

function M.minmax(arr)
    local mn, mx = math.huge, -math.huge
    for i = 1, #arr do
        local v = arr[i]
        if type(v) == "table" then
            for j = 1, #v do
                if v[j] < mn then mn = v[j] end
                if v[j] > mx then mx = v[j] end
            end
        else
            if v < mn then mn = v end
            if v > mx then mx = v end
        end
    end
    if mn == math.huge then return 0, 1 end
    if mn == mx then return mn - 0.5, mx + 0.5 end
    return mn, mx
end

-- Nice tick calculation (Wilkinson-like)
function M.nice_ticks(min_val, max_val, max_ticks)
    max_ticks = max_ticks or 6
    local range = max_val - min_val
    if range <= 0 then range = 1 end
    local rough_step = range / (max_ticks - 1)
    local exp = math.floor(math.log(rough_step, 10))
    local pow10 = 10 ^ exp
    local frac = rough_step / pow10
    local nice_frac
    if frac <= 1.5 then nice_frac = 1
    elseif frac <= 3 then nice_frac = 2
    elseif frac <= 7 then nice_frac = 5
    else nice_frac = 10 end
    local step = nice_frac * pow10
    local start = math.floor(min_val / step) * step
    local ticks = {}
    local v = start
    while v <= max_val + step * 0.001 do
        if v >= min_val - step * 0.001 then
            -- Avoid -0.0
            if math.abs(v) < step * 1e-9 then v = 0 end
            table.insert(ticks, v)
        end
        v = v + step
    end
    return ticks
end

function M.project3d(x, y, z, elev, azim, cx, cy, scale)
    local er = math.rad(elev or 30)
    local ar = math.rad(azim or -60)
    local ca, sa = math.cos(ar), math.sin(ar)
    local ce, se = math.cos(er), math.sin(er)

    -- Rotate around Z (azimuth)
    local x1 = x * ca - y * sa
    local y1 = x * sa + y * ca
    local z1 = z

    -- Rotate around X (elevation)
    local x2 = x1
    local y2 = y1 * se + z1 * ce
    local depth = y1 * ce - z1 * se

    local sx = cx + x2 * scale
    local sy = cy - y2 * scale
    return sx, sy, depth
end

return M
