-- davinci/backends/pdf.lua
-- Pure-Lua PDF 1.4 vector backend for 2D & 3D plots

local Color    = require("davinci.core.color")
local RichText = require("davinci.core.richtext")
local Math     = require("davinci.math.init")

local M = {}

local function pdf_esc(s)
    return tostring(s):gsub("\\", "\\\\"):gsub("%(", "\\("):gsub("%)", "\\)")
end

local function fmt_num(v)
    if math.abs(v) < 1e-12 then return "0" end
    if math.abs(v) >= 1000 or (math.abs(v) > 0 and math.abs(v) < 0.01) then
        return string.format("%.2g", v)
    end
    return string.format("%.4g", v)
end

-- PDF coordinate system has origin at bottom-left, y going up.
local function emit_richtext(stream, x, y, str, opts)
    opts = opts or {}
    local fs = opts.fontsize or 12
    local col = opts.color or {0.07, 0.07, 0.07}
    local runs = RichText.parse(str)
    local plain = RichText.plain(str)
    local est_w = #plain * fs * 0.52
    local start_x = x
    if opts.anchor == "middle" then start_x = x - est_w * 0.5
    elseif opts.anchor == "end" then start_x = x - est_w end

    table.insert(stream, string.format("%.3f %.3f %.3f rg", col[1], col[2], col[3]))
    local cur_x = start_x
    for _, r in ipairs(runs) do
        local rfs = fs
        local dy = 0
        if r.style == "sub" then
            rfs = fs * 0.72
            dy = -fs * 0.22
        elseif r.style == "sup" then
            rfs = fs * 0.72
            dy = fs * 0.35
        end
        table.insert(stream, string.format("BT /F1 %.2f Tf %.2f %.2f Td (%s) Tj ET",
            rfs, cur_x, y + dy, pdf_esc(r.text)))
        cur_x = cur_x + #r.text * rfs * 0.52
    end
end

local function render_axes2d(stream, ax, W, H)
    local px = ax.rect.x * W
    local py = ax.rect.y * H
    local pw = ax.rect.w * W
    local ph = ax.rect.h * H

    local xmin, xmax, ymin, ymax = ax:compute_bounds()
    local function mapx(x) return px + ((x - xmin) / (xmax - xmin)) * pw end
    local function mapy(y) return py + ((y - ymin) / (ymax - ymin)) * ph end

    -- Axes box
    table.insert(stream, "1 1 1 rg 0.2 0.2 0.2 RG 1.2 w")
    table.insert(stream, string.format("%.2f %.2f %.2f %.2f re B", px, py, pw, ph))

    -- Grid & Ticks
    local xticks = Math.nice_ticks(xmin, xmax, 6)
    local yticks = Math.nice_ticks(ymin, ymax, 6)

    for _, xt in ipairs(xticks) do
        local sx = mapx(xt)
        if ax.show_grid then
            table.insert(stream, string.format("0.88 0.91 0.94 RG 0.8 w %.2f %.2f m %.2f %.2f l S", sx, py, sx, py + ph))
        end
        table.insert(stream, string.format("0.2 0.2 0.2 RG 1 w %.2f %.2f m %.2f %.2f l S", sx, py, sx, py - 5))
        emit_richtext(stream, sx, py - 17, fmt_num(xt), { fontsize = 10, anchor = "middle" })
    end

    for _, yt in ipairs(yticks) do
        local sy = mapy(yt)
        if ax.show_grid then
            table.insert(stream, string.format("0.88 0.91 0.94 RG 0.8 w %.2f %.2f m %.2f %.2f l S", px, sy, px + pw, sy))
        end
        table.insert(stream, string.format("0.2 0.2 0.2 RG 1 w %.2f %.2f m %.2f %.2f l S", px, sy, px - 5, sy))
        emit_richtext(stream, px - 8, sy - 3, fmt_num(yt), { fontsize = 10, anchor = "end" })
    end

    -- Clipping
    table.insert(stream, string.format("q %.2f %.2f %.2f %.2f re W n", px, py, pw, ph))

    for _, a in ipairs(ax.artists) do
        local c = a.color
        if a.kind == "line" and #a.x > 0 then
            table.insert(stream, string.format("%.3f %.3f %.3f RG %.2f w", c[1], c[2], c[3], a.linewidth))
            if a.linestyle == "--" then table.insert(stream, "[6 4] 0 d")
            elseif a.linestyle == ":" then table.insert(stream, "[2 3] 0 d")
            else table.insert(stream, "[] 0 d") end
            table.insert(stream, string.format("%.2f %.2f m", mapx(a.x[1]), mapy(a.y[1])))
            for i = 2, #a.x do
                table.insert(stream, string.format("%.2f %.2f l", mapx(a.x[i]), mapy(a.y[i])))
            end
            table.insert(stream, "S [] 0 d")
        elseif a.kind == "scatter" then
            table.insert(stream, string.format("%.3f %.3f %.3f rg", c[1], c[2], c[3]))
            for i = 1, #a.x do
                local sx, sy = mapx(a.x[i]), mapy(a.y[i])
                local r = a.size
                table.insert(stream, string.format("%.2f %.2f %.2f %.2f re f", sx - r, sy - r, r * 2, r * 2))
            end
        elseif a.kind == "bar" then
            local y0 = mapy(0)
            table.insert(stream, string.format("%.3f %.3f %.3f rg 0.1 0.1 0.1 RG 0.8 w", c[1], c[2], c[3]))
            for i = 1, #a.x do
                local x1 = mapx(a.x[i] - a.width * 0.5)
                local x2 = mapx(a.x[i] + a.width * 0.5)
                local y1 = mapy(a.height[i])
                local bot = math.min(y0, y1)
                local bh = math.abs(y1 - y0)
                table.insert(stream, string.format("%.2f %.2f %.2f %.2f re B", x1, bot, math.max(1, x2 - x1), bh))
            end
        end
    end

    for _, t in ipairs(ax.texts) do
        local anchor = (t.ha == "center" and "middle") or (t.ha == "right" and "end") or "start"
        emit_richtext(stream, mapx(t.x), mapy(t.y), t.text, {
            fontsize = t.fontsize, anchor = anchor, color = t.color
        })
    end

    table.insert(stream, "Q")

    if ax.title_text then
        emit_richtext(stream, px + pw * 0.5, py + ph + 12, ax.title_text, { fontsize = 14, anchor = "middle" })
    end
    if ax.xlabel_text then
        emit_richtext(stream, px + pw * 0.5, py - 34, ax.xlabel_text, { fontsize = 12, anchor = "middle" })
    end
    if ax.ylabel_text then
        emit_richtext(stream, px - 42, py + ph * 0.5, ax.ylabel_text, { fontsize = 12, anchor = "middle" })
    end

    -- Legend
    if ax.show_legend then
        local items = {}
        for _, a in ipairs(ax.artists) do
            if a.label then table.insert(items, a) end
        end
        if #items > 0 then
            local lw = 135
            local lh = #items * 18 + 10
            local lx = px + pw - lw - 10
            local ly = py + ph - lh - 10
            table.insert(stream, string.format("0.97 0.97 0.97 rg 0.75 0.78 0.82 RG 0.8 w %.2f %.2f %.2f %.2f re B", lx, ly, lw, lh))
            for idx, item in ipairs(items) do
                local iy = ly + lh - 16 - (idx - 1) * 18
                local c = item.color
                table.insert(stream, string.format("%.3f %.3f %.3f RG 2.2 w %.2f %.2f m %.2f %.2f l S",
                    c[1], c[2], c[3], lx + 8, iy + 3, lx + 28, iy + 3))
                emit_richtext(stream, lx + 34, iy, item.label, { fontsize = 10, anchor = "start" })
            end
        end
    end
end

local function render_axes3d(stream, ax, W, H)
    local px = ax.rect.x * W
    local py = ax.rect.y * H
    local pw = ax.rect.w * W
    local ph = ax.rect.h * H
    local cx = px + pw * 0.5
    local cy = py + ph * 0.48
    local scale = math.min(pw, ph) * 0.34

    local xmin, xmax, ymin, ymax, zmin, zmax = ax:compute_bounds()
    local function proj(x, y, z)
        local nx = ((x - xmin) / (xmax - xmin)) * 2 - 1
        local ny = ((y - ymin) / (ymax - ymin)) * 2 - 1
        local nz = ((z - zmin) / (zmax - zmin)) * 2 - 1
        local sx, sy_svg, depth = Math.project3d(nx, ny, nz, ax.elev, ax.azim, cx, H - cy, scale)
        return sx, H - sy_svg, depth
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
                    local col = Color.colormap(a.cmap, t)
                    table.insert(quads, {
                        depth = (d1 + d2 + d3 + d4) * 0.25,
                        pts = { {x1,y1}, {x2,y2}, {x3,y3}, {x4,y4} },
                        col = col,
                        ec = a.edgecolor,
                    })
                end
            end
        elseif a.kind == "line3d" and #a.x > 0 then
            local c = a.color
            table.insert(stream, string.format("%.3f %.3f %.3f RG %.2f w", c[1], c[2], c[3], a.linewidth))
            local sx, sy = proj(a.x[1], a.y[1], a.z[1])
            table.insert(stream, string.format("%.2f %.2f m", sx, sy))
            for i = 2, #a.x do
                sx, sy = proj(a.x[i], a.y[i], a.z[i])
                table.insert(stream, string.format("%.2f %.2f l", sx, sy))
            end
            table.insert(stream, "S")
        end
    end

    table.sort(quads, function(a, b) return a.depth < b.depth end)
    for _, q in ipairs(quads) do
        local c, ec = q.col, q.ec
        table.insert(stream, string.format("%.3f %.3f %.3f rg %.3f %.3f %.3f RG 0.5 w %.2f %.2f m %.2f %.2f l %.2f %.2f l %.2f %.2f l h B",
            c[1], c[2], c[3], ec[1], ec[2], ec[3],
            q.pts[1][1], q.pts[1][2], q.pts[2][1], q.pts[2][2],
            q.pts[3][1], q.pts[3][2], q.pts[4][1], q.pts[4][2]))
    end

    if ax.title_text then
        emit_richtext(stream, cx, py + ph - 12, ax.title_text, { fontsize = 14, anchor = "middle" })
    end
end

function M.save(fig, path)
    local W, H = fig.width, fig.height
    local stream = {}
    for _, ax in ipairs(fig.axes_list) do
        if ax.is_3d then
            render_axes3d(stream, ax, W, H)
        else
            render_axes2d(stream, ax, W, H)
        end
    end
    local content = table.concat(stream, "\n")

    local objs = {
        "1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n",
        "2 0 obj\n<< /Type /Pages /Kids [3 0 R] /Count 1 >>\nendobj\n",
        string.format("3 0 obj\n<< /Type /Page /Parent 2 0 R /MediaBox [0 0 %d %d] /Contents 4 0 R /Resources << /Font << /F1 5 0 R >> >> >>\nendobj\n", W, H),
        string.format("4 0 obj\n<< /Length %d >>\nstream\n%s\nendstream\nendobj\n", #content, content),
        "5 0 obj\n<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>\nendobj\n",
    }

    local pdf = { "%PDF-1.4\n" }
    local offsets = {}
    local pos = #pdf[1]
    for _, o in ipairs(objs) do
        table.insert(offsets, pos)
        table.insert(pdf, o)
        pos = pos + #o
    end

    local xref_pos = pos
    table.insert(pdf, string.format("xref\n0 %d\n0000000000 65535 f \n", #objs + 1))
    for _, off in ipairs(offsets) do
        table.insert(pdf, string.format("%010d 00000 n \n", off))
    end
    table.insert(pdf, string.format("trailer\n<< /Size %d /Root 1 0 R >>\nstartxref\n%d\n%%%%EOF\n", #objs + 1, xref_pos))

    local f, err = io.open(path, "wb")
    if not f then error("Cannot open PDF for writing: " .. tostring(err)) end
    f:write(table.concat(pdf))
    f:close()
    return true
end

return M
