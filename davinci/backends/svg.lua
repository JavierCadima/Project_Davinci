-- davinci/backends/svg.lua
-- Pure-Lua SVG vector backend for 2D & 3D plots with rich text (subscripts/superscripts)

local Color    = require("davinci.core.color")
local RichText = require("davinci.core.richtext")
local Math     = require("davinci.math.init")

local M = {}

local function esc(s)
    local escaped = tostring(s)
        :gsub("&", "&amp;")
        :gsub("<", "&lt;")
        :gsub(">", "&gt;")
        :gsub('"', "&quot;")
    return escaped
end

local function render_richtext_svg(x, y, str, opts)
    opts = opts or {}
    local runs = RichText.parse(str)
    local fs = opts.fontsize or 12
    local anchor = opts.anchor or "start"
    local fill = opts.fill or "#111111"
    local transform = opts.rotate and string.format(' transform="rotate(%g %g %g)"', opts.rotate, x, y) or ""
    local out = { string.format('<text x="%.2f" y="%.2f" font-family="sans-serif" font-size="%.1f" text-anchor="%s" fill="%s"%s>',
        x, y, fs, anchor, fill, transform) }
    for _, r in ipairs(runs) do
        if r.style == "sub" then
            table.insert(out, string.format('<tspan dy="%.2f" font-size="%.1f">%s</tspan><tspan dy="%.2f" font-size="%.1f"></tspan>',
                fs * 0.25, fs * 0.72, esc(r.text), -fs * 0.25, fs))
        elseif r.style == "sup" then
            table.insert(out, string.format('<tspan dy="%.2f" font-size="%.1f">%s</tspan><tspan dy="%.2f" font-size="%.1f"></tspan>',
                -fs * 0.35, fs * 0.72, esc(r.text), fs * 0.35, fs))
        else
            table.insert(out, esc(r.text))
        end
    end
    table.insert(out, "</text>")
    return table.concat(out)
end

local function fmt_num(v)
    if math.abs(v) < 1e-12 then return "0" end
    if math.abs(v) >= 1000 or (math.abs(v) > 0 and math.abs(v) < 0.01) then
        return string.format("%.2g", v)
    end
    return string.format("%.4g", v)
end

local function render_axes2d(out, ax, W, H, clip_id)
    local px = ax.rect.x * W
    local pw = ax.rect.w * W
    local ph = ax.rect.h * H
    local py = H - (ax.rect.y + ax.rect.h) * H

    local xmin, xmax, ymin, ymax = ax:compute_bounds()
    local function mapx(x) return px + ((x - xmin) / (xmax - xmin)) * pw end
    local function mapy(y) return py + ph - ((y - ymin) / (ymax - ymin)) * ph end

    -- Plot background
    table.insert(out, string.format('<rect x="%.2f" y="%.2f" width="%.2f" height="%.2f" fill="#ffffff" stroke="#333333" stroke-width="1.2"/>',
        px, py, pw, ph))

    -- Grid & Ticks
    local xticks = Math.nice_ticks(xmin, xmax, 6)
    local yticks = Math.nice_ticks(ymin, ymax, 6)

    for _, xt in ipairs(xticks) do
        local sx = mapx(xt)
        if ax.show_grid then
            table.insert(out, string.format('<line x1="%.2f" y1="%.2f" x2="%.2f" y2="%.2f" stroke="#e2e8f0" stroke-width="1"/>',
                sx, py, sx, py + ph))
        end
        table.insert(out, string.format('<line x1="%.2f" y1="%.2f" x2="%.2f" y2="%.2f" stroke="#333333" stroke-width="1"/>',
            sx, py + ph, sx, py + ph + 5))
        table.insert(out, render_richtext_svg(sx, py + ph + 18, fmt_num(xt), { fontsize = 11, anchor = "middle", fill = "#333333" }))
    end

    for _, yt in ipairs(yticks) do
        local sy = mapy(yt)
        if ax.show_grid then
            table.insert(out, string.format('<line x1="%.2f" y1="%.2f" x2="%.2f" y2="%.2f" stroke="#e2e8f0" stroke-width="1"/>',
                px, sy, px + pw, sy))
        end
        table.insert(out, string.format('<line x1="%.2f" y1="%.2f" x2="%.2f" y2="%.2f" stroke="#333333" stroke-width="1"/>',
            px - 5, sy, px, sy))
        table.insert(out, render_richtext_svg(px - 9, sy + 4, fmt_num(yt), { fontsize = 11, anchor = "end", fill = "#333333" }))
    end

    -- Clipped artists
    table.insert(out, string.format('<defs><clipPath id="%s"><rect x="%.2f" y="%.2f" width="%.2f" height="%.2f"/></clipPath></defs>',
        clip_id, px, py, pw, ph))
    table.insert(out, string.format('<g clip-path="url(#%s)">', clip_id))

    for _, a in ipairs(ax.artists) do
        local hex = Color.to_hex(a.color)
        local alpha = a.color[4] or 1.0
        if a.kind == "line" and #a.x > 0 then
            local pts = {}
            for i = 1, #a.x do
                table.insert(pts, string.format("%.2f,%.2f", mapx(a.x[i]), mapy(a.y[i])))
            end
            local dash = ""
            if a.linestyle == "--" then dash = ' stroke-dasharray="6,4"'
            elseif a.linestyle == ":" then dash = ' stroke-dasharray="2,3"'
            elseif a.linestyle == "-." then dash = ' stroke-dasharray="6,3,2,3"' end
            table.insert(out, string.format('<polyline fill="none" stroke="%s" stroke-width="%.2f" stroke-opacity="%.2f"%s points="%s"/>',
                hex, a.linewidth, alpha, dash, table.concat(pts, " ")))
            if a.marker then
                for i = 1, #a.x do
                    table.insert(out, string.format('<circle cx="%.2f" cy="%.2f" r="%.2f" fill="%s" fill-opacity="%.2f"/>',
                        mapx(a.x[i]), mapy(a.y[i]), a.markersize * 0.5, hex, alpha))
                end
            end
        elseif a.kind == "scatter" then
            for i = 1, #a.x do
                table.insert(out, string.format('<circle cx="%.2f" cy="%.2f" r="%.2f" fill="%s" fill-opacity="%.2f"/>',
                    mapx(a.x[i]), mapy(a.y[i]), a.size, hex, alpha))
            end
        elseif a.kind == "bar" then
            local y0 = mapy(0)
            local ehex = Color.to_hex(a.edgecolor)
            for i = 1, #a.x do
                local x1 = mapx(a.x[i] - a.width * 0.5)
                local x2 = mapx(a.x[i] + a.width * 0.5)
                local y1 = mapy(a.height[i])
                local top = math.min(y0, y1)
                local bh = math.abs(y1 - y0)
                table.insert(out, string.format('<rect x="%.2f" y="%.2f" width="%.2f" height="%.2f" fill="%s" fill-opacity="%.2f" stroke="%s" stroke-width="0.8"/>',
                    x1, top, math.max(1, x2 - x1), bh, hex, alpha, ehex))
            end
        end
    end

    -- Annotations / Text
    for _, t in ipairs(ax.texts) do
        local anchor = (t.ha == "center" and "middle") or (t.ha == "right" and "end") or "start"
        table.insert(out, render_richtext_svg(mapx(t.x), mapy(t.y), t.text, {
            fontsize = t.fontsize,
            anchor = anchor,
            fill = Color.to_hex(t.color),
        }))
    end

    table.insert(out, "</g>")

    -- Labels & Title
    if ax.title_text then
        table.insert(out, render_richtext_svg(px + pw * 0.5, py - 12, ax.title_text, { fontsize = 15, anchor = "middle", fill = "#111111" }))
    end
    if ax.xlabel_text then
        table.insert(out, render_richtext_svg(px + pw * 0.5, py + ph + 38, ax.xlabel_text, { fontsize = 13, anchor = "middle", fill = "#222222" }))
    end
    if ax.ylabel_text then
        table.insert(out, render_richtext_svg(px - 44, py + ph * 0.5, ax.ylabel_text, { fontsize = 13, anchor = "middle", fill = "#222222", rotate = -90 }))
    end

    -- Legend
    if ax.show_legend then
        local items = {}
        for _, a in ipairs(ax.artists) do
            if a.label then table.insert(items, a) end
        end
        if #items > 0 then
            local lw = 140
            local lh = #items * 20 + 12
            local lx = px + pw - lw - 10
            local ly = py + 10
            if ax.legend_loc == "upper left" then lx = px + 10 end
            table.insert(out, string.format('<rect x="%.2f" y="%.2f" width="%.2f" height="%.2f" rx="4" fill="#ffffff" fill-opacity="0.88" stroke="#cbd5e1" stroke-width="1"/>',
                lx, ly, lw, lh))
            for idx, item in ipairs(items) do
                local iy = ly + 16 + (idx - 1) * 20
                local hex = Color.to_hex(item.color)
                table.insert(out, string.format('<line x1="%.2f" y1="%.2f" x2="%.2f" y2="%.2f" stroke="%s" stroke-width="2.5"/>',
                    lx + 10, iy - 4, lx + 30, iy - 4, hex))
                table.insert(out, render_richtext_svg(lx + 38, iy, item.label, { fontsize = 11, anchor = "start", fill = "#111111" }))
            end
        end
    end
end

local function render_axes3d(out, ax, W, H)
    local px = ax.rect.x * W
    local pw = ax.rect.w * W
    local ph = ax.rect.h * H
    local py = H - (ax.rect.y + ax.rect.h) * H
    local cx = px + pw * 0.5
    local cy = py + ph * 0.52
    local scale = math.min(pw, ph) * 0.34

    local xmin, xmax, ymin, ymax, zmin, zmax = ax:compute_bounds()
    local function norm(x, y, z)
        return ((x - xmin) / (xmax - xmin)) * 2 - 1,
               ((y - ymin) / (ymax - ymin)) * 2 - 1,
               ((z - zmin) / (zmax - zmin)) * 2 - 1
    end
    local function proj(x, y, z)
        local nx, ny, nz = norm(x, y, z)
        return Math.project3d(nx, ny, nz, ax.elev, ax.azim, cx, cy, scale)
    end

    table.insert(out, string.format(
        '<g data-davinci-3d="true" data-elev="%.4f" data-azim="%.4f" data-scale="%.4f" data-initial-elev="%.4f" data-initial-azim="%.4f" data-initial-scale="%.4f" data-cx="%.2f" data-cy="%.2f" data-xmin="%.17g" data-xmax="%.17g" data-ymin="%.17g" data-ymax="%.17g" data-zmin="%.17g" data-zmax="%.17g">',
        ax.elev, ax.azim, scale, ax.elev, ax.azim, scale, cx, cy, xmin, xmax, ymin, ymax, zmin, zmax))

    -- Draw 3D bounding box
    local corners = {
        {xmin, ymin, zmin}, {xmax, ymin, zmin}, {xmax, ymax, zmin}, {xmin, ymax, zmin},
        {xmin, ymin, zmax}, {xmax, ymin, zmax}, {xmax, ymax, zmax}, {xmin, ymax, zmax},
    }
    local edges = {
        {1,2},{2,3},{3,4},{4,1},
        {5,6},{6,7},{7,8},{8,5},
        {1,5},{2,6},{3,7},{4,8},
    }
    local pc = {}
    for i, c in ipairs(corners) do
        local sx, sy, d = proj(c[1], c[2], c[3])
        pc[i] = {sx, sy, d}
    end
    for _, e in ipairs(edges) do
        local a, b = pc[e[1]], pc[e[2]]
        local ca, cb = corners[e[1]], corners[e[2]]
        table.insert(out, string.format(
            '<line data-kind="bbox" data-a="%.17g,%.17g,%.17g" data-b="%.17g,%.17g,%.17g" x1="%.2f" y1="%.2f" x2="%.2f" y2="%.2f" stroke="#cbd5e1" stroke-width="1"/>',
            ca[1], ca[2], ca[3], cb[1], cb[2], cb[3], a[1], a[2], b[1], b[2]))
    end

    -- Collect 3D primitives for painter's algorithm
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
                    local col = Color.colormap(a.cmap, t)
                    table.insert(quads, {
                        depth = (d1 + d2 + d3 + d4) * 0.25,
                        pts = string.format("%.2f,%.2f %.2f,%.2f %.2f,%.2f %.2f,%.2f", x1,y1, x2,y2, x3,y3, x4,y4),
                        model = string.format("%.17g,%.17g,%.17g;%.17g,%.17g,%.17g;%.17g,%.17g,%.17g;%.17g,%.17g,%.17g",
                            a.X[r][c], a.Y[r][c], z1, a.X[r][c+1], a.Y[r][c+1], z2,
                            a.X[r+1][c+1], a.Y[r+1][c+1], z3, a.X[r+1][c], a.Y[r+1][c], z4),
                        fill = a.wireframe and "none" or Color.to_hex(col),
                        stroke = Color.to_hex(a.edgecolor),
                        alpha = a.alpha,
                    })
                end
            end
        elseif a.kind == "line3d" then
            local pts, model = {}, {}
            for i = 1, #a.x do
                local sx, sy = proj(a.x[i], a.y[i], a.z[i])
                table.insert(pts, string.format("%.2f,%.2f", sx, sy))
                table.insert(model, string.format("%.17g,%.17g,%.17g", a.x[i], a.y[i], a.z[i]))
            end
            table.insert(out, string.format(
                '<polyline data-kind="line3d" data-points="%s" fill="none" stroke="%s" stroke-width="%.2f" points="%s"/>',
                table.concat(model, ";"), Color.to_hex(a.color), a.linewidth, table.concat(pts, " ")))
        elseif a.kind == "scatter3d" then
            for i = 1, #a.x do
                local sx, sy = proj(a.x[i], a.y[i], a.z[i])
                table.insert(out, string.format(
                    '<circle data-kind="scatter3d" data-point="%.17g,%.17g,%.17g" cx="%.2f" cy="%.2f" r="%.2f" fill="%s"/>',
                    a.x[i], a.y[i], a.z[i], sx, sy, a.size, Color.to_hex(a.color)))
            end
        end
    end

    table.sort(quads, function(a, b) return a.depth < b.depth end)
    table.insert(out, '<g data-davinci-surfaces="true">')
    for _, q in ipairs(quads) do
        table.insert(out, string.format(
            '<polygon data-kind="surface" data-points="%s" data-depth="%.6f" points="%s" fill="%s" fill-opacity="%.2f" stroke="%s" stroke-width="0.5"/>',
            q.model, q.depth, q.pts, q.fill, q.alpha, q.stroke))
    end
    table.insert(out, "</g>")

    -- Axis labels & Title
    if ax.title_text then
        table.insert(out, render_richtext_svg(cx, py + 14, ax.title_text, { fontsize = 15, anchor = "middle", fill = "#111111" }))
    end
    local lx, ly = proj((xmin + xmax) * 0.5, ymin, zmin)
    table.insert(out, render_richtext_svg(lx, ly + 18, ax.xlabel_text, { fontsize = 12, anchor = "middle", fill = "#222222" }))
    local yx, yy = proj(xmax, (ymin + ymax) * 0.5, zmin)
    table.insert(out, render_richtext_svg(yx + 16, yy + 14, ax.ylabel_text, { fontsize = 12, anchor = "middle", fill = "#222222" }))
    local zx, zy = proj(xmin, ymin, (zmin + zmax) * 0.5)
    table.insert(out, render_richtext_svg(zx - 18, zy, ax.zlabel_text, { fontsize = 12, anchor = "end", fill = "#222222" }))
    table.insert(out, "</g>")
end

function M.render(fig)
    local W, H = fig.width, fig.height
    local out = {
        string.format('<?xml version="1.0" encoding="UTF-8"?>'),
        string.format('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">', W, H, W, H),
        string.format('<rect width="%d" height="%d" fill="%s"/>', W, H, fig.facecolor or "#ffffff"),
    }

    if fig.suptitle_text then
        table.insert(out, render_richtext_svg(W * 0.5, 24, fig.suptitle_text, { fontsize = 17, anchor = "middle", fill = "#000000" }))
    end

    for i, ax in ipairs(fig.axes_list) do
        if ax.is_3d then
            render_axes3d(out, ax, W, H)
        else
            render_axes2d(out, ax, W, H, "clip_" .. i)
        end
    end

    table.insert(out, "</svg>")
    return table.concat(out, "\n")
end

function M.save(fig, path)
    local svg_str = M.render(fig)
    local f, err = io.open(path, "wb")
    if not f then error("Cannot open file for writing: " .. tostring(err)) end
    f:write(svg_str)
    f:close()
    return true
end

return M
