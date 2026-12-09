-- davinci/backends/raster.lua
-- Pure-Lua software rasterizer + PNG/PPM/JPEG exporter

local Color = require("davinci.core.color")
local Math  = require("davinci.math.init")

local M = {}

local function u32be(n)
    local b1 = math.floor(n / 16777216) % 256
    local b2 = math.floor(n / 65536) % 256
    local b3 = math.floor(n / 256) % 256
    local b4 = n % 256
    return string.char(b1, b2, b3, b4)
end

local function u16le(n)
    return string.char(n % 256, math.floor(n / 256) % 256)
end

-- CRC32 for PNG chunks
local crc_table
local function crc32(s)
    if not crc_table then
        crc_table = {}
        for i = 0, 255 do
            local c = i
            for _ = 1, 8 do
                if (c % 2) == 1 then
                    c = 0xedb88320 ~ (c >> 1)
                else
                    c = c >> 1
                end
            end
            crc_table[i] = c
        end
    end
    local c = 0xffffffff
    for i = 1, #s do
        local b = s:byte(i)
        c = crc_table[(c ~ b) & 0xff] ~ (c >> 8)
    end
    return c ~ 0xffffffff
end

local function adler32(s)
    local a, b = 1, 0
    for i = 1, #s do
        a = (a + s:byte(i)) % 65521
        b = (b + a) % 65521
    end
    return (b * 65536) + a
end

local function png_chunk(ctype, data)
    local body = ctype .. data
    return u32be(#data) .. body .. u32be(crc32(body))
end

local function encode_png(W, H, pixels)
    -- Build raw scanlines (filter 0 per row)
    local rows = {}
    local stride = W * 3
    for y = 0, H - 1 do
        local row = { "\0" }
        local base = y * stride
        for x = 1, stride do
            row[#row + 1] = string.char(pixels[base + x])
        end
        rows[#rows + 1] = table.concat(row)
    end
    local raw = table.concat(rows)

    -- Uncompressed DEFLATE stream inside zlib wrapper
    local zlib = { "\x78\x01" }
    local pos = 1
    local len = #raw
    while pos <= len do
        local chunk_len = math.min(65535, len - pos + 1)
        local last = (pos + chunk_len > len) and 1 or 0
        zlib[#zlib + 1] = string.char(last)
        zlib[#zlib + 1] = u16le(chunk_len)
        zlib[#zlib + 1] = u16le(65535 - chunk_len)
        zlib[#zlib + 1] = raw:sub(pos, pos + chunk_len - 1)
        pos = pos + chunk_len
    end
    zlib[#zlib + 1] = u32be(adler32(raw))

    local ihdr = u32be(W) .. u32be(H) .. "\8\2\0\0\0"
    return "\137PNG\r\n\26\n"
        .. png_chunk("IHDR", ihdr)
        .. png_chunk("IDAT", table.concat(zlib))
        .. png_chunk("IEND", "")
end

local function new_canvas(W, H, bg)
    local r, g, b = Color.to_rgb255(Color.parse(bg or "#ffffff"))
    local pixels = {}
    for i = 1, W * H * 3, 3 do
        pixels[i]     = r
        pixels[i + 1] = g
        pixels[i + 2] = b
    end
    return pixels
end

local function set_px(pixels, W, H, x, y, r, g, b, a)
    x = math.floor(x + 0.5)
    y = math.floor(y + 0.5)
    if x < 0 or x >= W or y < 0 or y >= H then return end
    local idx = (y * W + x) * 3 + 1
    if a >= 255 then
        pixels[idx] = r; pixels[idx+1] = g; pixels[idx+2] = b
    else
        local fa = a / 255
        local ia = 1 - fa
        pixels[idx]     = math.floor(pixels[idx] * ia + r * fa)
        pixels[idx + 1] = math.floor(pixels[idx + 1] * ia + g * fa)
        pixels[idx + 2] = math.floor(pixels[idx + 2] * ia + b * fa)
    end
end

local function draw_line(pixels, W, H, x0, y0, x1, y1, col, thickness)
    local r, g, b, a = Color.to_rgb255(col)
    local dx, dy = x1 - x0, y1 - y0
    local steps = math.max(math.abs(dx), math.abs(dy), 1)
    local rad = math.max(0, math.floor((thickness or 1) * 0.5))
    for i = 0, steps do
        local t = i / steps
        local x = x0 + dx * t
        local y = y0 + dy * t
        for oy = -rad, rad do
            for ox = -rad, rad do
                set_px(pixels, W, H, x + ox, y + oy, r, g, b, a)
            end
        end
    end
end

local function fill_rect(pixels, W, H, x, y, w, h, col)
    local r, g, b, a = Color.to_rgb255(col)
    local x0 = math.max(0, math.floor(x))
    local y0 = math.max(0, math.floor(y))
    local x1 = math.min(W - 1, math.floor(x + w))
    local y1 = math.min(H - 1, math.floor(y + h))
    for py = y0, y1 do
        for px = x0, x1 do
            set_px(pixels, W, H, px, py, r, g, b, a)
        end
    end
end

local function fill_tri(pixels, W, H, x1, y1, x2, y2, x3, y3, col)
    local r, g, b, a = Color.to_rgb255(col)
    local minx = math.max(0, math.floor(math.min(x1, x2, x3)))
    local maxx = math.min(W - 1, math.ceil(math.max(x1, x2, x3)))
    local miny = math.max(0, math.floor(math.min(y1, y2, y3)))
    local maxy = math.min(H - 1, math.ceil(math.max(y1, y2, y3)))

    local function edge(ax, ay, bx, by, cx, cy)
        return (cx - ax) * (by - ay) - (cy - ay) * (bx - ax)
    end
    local area = edge(x1, y1, x2, y2, x3, y3)
    if math.abs(area) < 1e-6 then return end

    for py = miny, maxy do
        for px = minx, maxx do
            local w1 = edge(x2, y2, x3, y3, px, py)
            local w2 = edge(x3, y3, x1, y1, px, py)
            local w3 = edge(x1, y1, x2, y2, px, py)
            if (area > 0 and w1 >= 0 and w2 >= 0 and w3 >= 0) or
               (area < 0 and w1 <= 0 and w2 <= 0 and w3 <= 0) then
                set_px(pixels, W, H, px, py, r, g, b, a)
            end
        end
    end
end

function M.render(fig)
    local W, H = fig.width, fig.height
    local pixels = new_canvas(W, H, fig.facecolor)

    for _, ax in ipairs(fig.axes_list) do
        local px = ax.rect.x * W
        local pw = ax.rect.w * W
        local ph = ax.rect.h * H
        local py = H - (ax.rect.y + ax.rect.h) * H

        if not ax.is_3d then
            local xmin, xmax, ymin, ymax = ax:compute_bounds()
            local function mapx(x) return px + ((x - xmin) / (xmax - xmin)) * pw end
            local function mapy(y) return py + ph - ((y - ymin) / (ymax - ymin)) * ph end

            -- Box
            draw_line(pixels, W, H, px, py, px + pw, py, {0.2,0.2,0.2,1}, 1)
            draw_line(pixels, W, H, px + pw, py, px + pw, py + ph, {0.2,0.2,0.2,1}, 1)
            draw_line(pixels, W, H, px + pw, py + ph, px, py + ph, {0.2,0.2,0.2,1}, 1)
            draw_line(pixels, W, H, px, py + ph, px, py, {0.2,0.2,0.2,1}, 1)

            for _, a in ipairs(ax.artists) do
                if a.kind == "line" then
                    for i = 1, #a.x - 1 do
                        draw_line(pixels, W, H, mapx(a.x[i]), mapy(a.y[i]), mapx(a.x[i+1]), mapy(a.y[i+1]), a.color, a.linewidth)
                    end
                elseif a.kind == "scatter" then
                    local s = a.size
                    for i = 1, #a.x do
                        fill_rect(pixels, W, H, mapx(a.x[i]) - s, mapy(a.y[i]) - s, s * 2, s * 2, a.color)
                    end
                elseif a.kind == "bar" then
                    local y0 = mapy(0)
                    for i = 1, #a.x do
                        local x1 = mapx(a.x[i] - a.width * 0.5)
                        local x2 = mapx(a.x[i] + a.width * 0.5)
                        local y1 = mapy(a.height[i])
                        fill_rect(pixels, W, H, x1, math.min(y0, y1), math.max(1, x2 - x1), math.abs(y1 - y0), a.color)
                    end
                end
            end
        else
            local cx = px + pw * 0.5
            local cy = py + ph * 0.52
            local scale = math.min(pw, ph) * 0.34
            local xmin, xmax, ymin, ymax, zmin, zmax = ax:compute_bounds()
            local function proj(x, y, z)
                local nx = ((x - xmin) / (xmax - xmin)) * 2 - 1
                local ny = ((y - ymin) / (ymax - ymin)) * 2 - 1
                local nz = ((z - zmin) / (zmax - zmin)) * 2 - 1
                return Math.project3d(nx, ny, nz, ax.elev, ax.azim, cx, cy, scale)
            end

            local quads = {}
            for _, a in ipairs(ax.artists) do
                if a.kind == "surface" then
                    local rows, cols = #a.Z, #a.Z[1]
                    for r = 1, rows - 1 do
                        for c = 1, cols - 1 do
                            local z1, z2 = a.Z[r][c], a.Z[r][c+1]
                            local z3, z4 = a.Z[r+1][c+1], a.Z[r+1][c]
                            local x1, y1, d1 = proj(a.X[r][c],     a.Y[r][c],     z1)
                            local x2, y2, d2 = proj(a.X[r][c+1],   a.Y[r][c+1],   z2)
                            local x3, y3, d3 = proj(a.X[r+1][c+1], a.Y[r+1][c+1], z3)
                            local x4, y4, d4 = proj(a.X[r+1][c],   a.Y[r+1][c],   z4)
                            local zavg = (z1 + z2 + z3 + z4) * 0.25
                            local t = (zavg - zmin) / (zmax - zmin)
                            table.insert(quads, {
                                depth = (d1 + d2 + d3 + d4) * 0.25,
                                p = {x1,y1, x2,y2, x3,y3, x4,y4},
                                col = Color.colormap(a.cmap, t),
                                ec = a.edgecolor,
                            })
                        end
                    end
                elseif a.kind == "line3d" then
                    for i = 1, #a.x - 1 do
                        local x1, y1 = proj(a.x[i], a.y[i], a.z[i])
                        local x2, y2 = proj(a.x[i+1], a.y[i+1], a.z[i+1])
                        draw_line(pixels, W, H, x1, y1, x2, y2, a.color, a.linewidth)
                    end
                end
            end
            table.sort(quads, function(a, b) return a.depth < b.depth end)
            for _, q in ipairs(quads) do
                local p = q.p
                fill_tri(pixels, W, H, p[1], p[2], p[3], p[4], p[5], p[6], q.col)
                fill_tri(pixels, W, H, p[1], p[2], p[5], p[6], p[7], p[8], q.col)
                draw_line(pixels, W, H, p[1], p[2], p[3], p[4], q.ec, 1)
                draw_line(pixels, W, H, p[3], p[4], p[5], p[6], q.ec, 1)
            end
        end
    end
    return pixels
end

function M.save(fig, path, ext)
    local W, H = fig.width, fig.height
    local pixels = M.render(fig)

    if ext == "png" then
        local data = encode_png(W, H, pixels)
        local f = assert(io.open(path, "wb"))
        f:write(data)
        f:close()
        return true
    elseif ext == "ppm" then
        local f = assert(io.open(path, "wb"))
        f:write(string.format("P6\n%d %d\n255\n", W, H))
        local buf = {}
        for i = 1, #pixels do buf[i] = string.char(pixels[i]) end
        f:write(table.concat(buf))
        f:close()
        return true
    elseif ext == "jpg" or ext == "jpeg" then
        -- Write temporary PNG and convert via Python Pillow or ImageMagick if available
        local tmp_png = path .. ".tmp.png"
        local data = encode_png(W, H, pixels)
        local f = assert(io.open(tmp_png, "wb"))
        f:write(data)
        f:close()
        local cmd = string.format('python -c "from PIL import Image; Image.open(%q).convert(\'RGB\').save(%q, \'JPEG\', quality=92)" 2>NUL', tmp_png, path)
        local ok = os.execute(cmd)
        os.remove(tmp_png)
        if not ok then
            error("JPEG export requires Python Pillow (pip install pillow) or ImageMagick")
        end
        return true
    end
    error("Unsupported raster format: " .. tostring(ext))
end

return M
