-- davinci/core/axes3d.lua
-- 3D Axes implementation (plot3d, scatter3d, plot_surface, view_init, zlabel, zlim)

local Color = require("davinci.core.color")
local Math  = require("davinci.math.init")

local Axes3D = {}
Axes3D.__index = Axes3D

function Axes3D.new(fig, rect)
    local self = setmetatable({}, Axes3D)
    self.figure = fig
    self.rect = rect or { x = 0.08, y = 0.08, w = 0.84, h = 0.82 }
    self.is_3d = true
    self.artists = {}
    self.texts = {}
    self.title_text = nil
    self.xlabel_text = "X"
    self.ylabel_text = "Y"
    self.zlabel_text = "Z"
    self.xlim_val = nil
    self.ylim_val = nil
    self.zlim_val = nil
    self.elev = 28
    self.azim = -55
    self.show_grid = true
    self.show_legend = false
    self.legend_loc = "upper right"
    self.color_idx = 1
    return self
end

function Axes3D:_next_color()
    local c = Color.DEFAULT_CYCLE[((self.color_idx - 1) % #Color.DEFAULT_CYCLE) + 1]
    self.color_idx = self.color_idx + 1
    return {c[1], c[2], c[3], c[4]}
end

function Axes3D:view_init(elev, azim)
    if elev then self.elev = elev end
    if azim then self.azim = azim end
    return self
end

function Axes3D:plot3d(x, y, z, opts)
    opts = opts or {}
    local col = opts.color and Color.parse(opts.color, opts.alpha) or self:_next_color()
    table.insert(self.artists, {
        kind = "line3d",
        x = x, y = y, z = z,
        color = col,
        linewidth = opts.linewidth or opts.lw or 2.0,
        label = opts.label,
    })
    return self
end

function Axes3D:scatter3d(x, y, z, opts)
    opts = opts or {}
    local col = opts.color and Color.parse(opts.color, opts.alpha) or self:_next_color()
    table.insert(self.artists, {
        kind = "scatter3d",
        x = x, y = y, z = z,
        color = col,
        size = opts.s or opts.size or 4,
        label = opts.label,
    })
    return self
end

function Axes3D:plot_surface(X, Y, Z, opts)
    opts = opts or {}
    table.insert(self.artists, {
        kind = "surface",
        X = X, Y = Y, Z = Z,
        cmap = opts.cmap or opts.colormap or "viridis",
        edgecolor = opts.edgecolor and Color.parse(opts.edgecolor) or {0.15, 0.15, 0.15, 0.35},
        wireframe = opts.wireframe or false,
        alpha = opts.alpha or 0.92,
        label = opts.label,
    })
    return self
end

function Axes3D:title(str)  self.title_text = str;  return self end
function Axes3D:xlabel(str) self.xlabel_text = str; return self end
function Axes3D:ylabel(str) self.ylabel_text = str; return self end
function Axes3D:zlabel(str) self.zlabel_text = str; return self end
function Axes3D:grid(flag)  self.show_grid = (flag ~= false); return self end
function Axes3D:xlim(a, b)  self.xlim_val = {a, b}; return self end
function Axes3D:ylim(a, b)  self.ylim_val = {a, b}; return self end
function Axes3D:zlim(a, b)  self.zlim_val = {a, b}; return self end

function Axes3D:legend(opts)
    opts = opts or {}
    self.show_legend = true
    if opts.loc then self.legend_loc = opts.loc end
    return self
end

function Axes3D:clear()
    self.artists = {}
    self.texts = {}
    self.color_idx = 1
    return self
end

function Axes3D:compute_bounds()
    local xmin, xmax = math.huge, -math.huge
    local ymin, ymax = math.huge, -math.huge
    local zmin, zmax = math.huge, -math.huge

    local function upd(x, y, z)
        if x < xmin then xmin = x end; if x > xmax then xmax = x end
        if y < ymin then ymin = y end; if y > ymax then ymax = y end
        if z < zmin then zmin = z end; if z > zmax then zmax = z end
    end

    for _, a in ipairs(self.artists) do
        if a.kind == "line3d" or a.kind == "scatter3d" then
            for i = 1, #a.x do upd(a.x[i], a.y[i], a.z[i]) end
        elseif a.kind == "surface" then
            for r = 1, #a.Z do
                for c = 1, #a.Z[r] do
                    upd(a.X[r][c], a.Y[r][c], a.Z[r][c])
                end
            end
        end
    end

    if xmin == math.huge then
        xmin, xmax, ymin, ymax, zmin, zmax = -1, 1, -1, 1, -1, 1
    end
    if xmin == xmax then xmin, xmax = xmin - 0.5, xmax + 0.5 end
    if ymin == ymax then ymin, ymax = ymin - 0.5, ymax + 0.5 end
    if zmin == zmax then zmin, zmax = zmin - 0.5, zmax + 0.5 end

    if self.xlim_val then xmin, xmax = self.xlim_val[1], self.xlim_val[2] end
    if self.ylim_val then ymin, ymax = self.ylim_val[1], self.ylim_val[2] end
    if self.zlim_val then zmin, zmax = self.zlim_val[1], self.zlim_val[2] end
    return xmin, xmax, ymin, ymax, zmin, zmax
end

return Axes3D
