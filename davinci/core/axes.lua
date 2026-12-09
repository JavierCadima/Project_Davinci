-- davinci/core/axes.lua
-- 2D Axes implementation (plot, scatter, bar, hist, text, legend, grid, ticks)

local Color = require("davinci.core.color")
local Math  = require("davinci.math.init")

local Axes = {}
Axes.__index = Axes

function Axes.new(fig, rect)
    local self = setmetatable({}, Axes)
    self.figure = fig
    self.rect = rect or { x = 0.12, y = 0.12, w = 0.80, h = 0.78 } -- normalized [0..1]
    self.is_3d = false
    self.artists = {}
    self.texts = {}
    self.title_text = nil
    self.xlabel_text = nil
    self.ylabel_text = nil
    self.xlim_val = nil
    self.ylim_val = nil
    self.show_grid = true
    self.show_legend = false
    self.legend_loc = "upper right"
    self.color_idx = 1
    return self
end

function Axes:_next_color()
    local c = Color.DEFAULT_CYCLE[((self.color_idx - 1) % #Color.DEFAULT_CYCLE) + 1]
    self.color_idx = self.color_idx + 1
    return {c[1], c[2], c[3], c[4]}
end

function Axes:plot(x, y, opts)
    opts = opts or {}
    if not y then
        y = x
        x = {}
        for i = 1, #y do x[i] = i end
    end
    local col = opts.color and Color.parse(opts.color, opts.alpha) or self:_next_color()
    table.insert(self.artists, {
        kind = "line",
        x = x,
        y = y,
        color = col,
        linewidth = opts.linewidth or opts.lw or 2.0,
        linestyle = opts.linestyle or opts.ls or "-",
        marker = opts.marker,
        markersize = opts.markersize or opts.ms or 5,
        label = opts.label,
    })
    return self
end

function Axes:scatter(x, y, opts)
    opts = opts or {}
    local col = opts.color and Color.parse(opts.color, opts.alpha) or self:_next_color()
    table.insert(self.artists, {
        kind = "scatter",
        x = x,
        y = y,
        color = col,
        size = opts.s or opts.size or 5,
        marker = opts.marker or "o",
        label = opts.label,
    })
    return self
end

function Axes:bar(x, height, opts)
    opts = opts or {}
    local col = opts.color and Color.parse(opts.color, opts.alpha) or self:_next_color()
    table.insert(self.artists, {
        kind = "bar",
        x = x,
        height = height,
        width = opts.width or 0.7,
        color = col,
        edgecolor = opts.edgecolor and Color.parse(opts.edgecolor) or {0.1, 0.1, 0.1, 1.0},
        label = opts.label,
    })
    return self
end

function Axes:hist(data, opts)
    opts = opts or {}
    local bins = opts.bins or 10
    local mn, mx = Math.minmax(data)
    local step = (mx - mn) / bins
    if step <= 0 then step = 1 end
    local counts = {}
    local centers = {}
    for i = 1, bins do
        counts[i] = 0
        centers[i] = mn + (i - 0.5) * step
    end
    for _, v in ipairs(data) do
        local idx = math.floor((v - mn) / step) + 1
        if idx < 1 then idx = 1 end
        if idx > bins then idx = bins end
        counts[idx] = counts[idx] + 1
    end
    return self:bar(centers, counts, {
        width = step * 0.92,
        color = opts.color,
        edgecolor = opts.edgecolor,
        alpha = opts.alpha,
        label = opts.label,
    })
end

function Axes:text(x, y, str, opts)
    opts = opts or {}
    table.insert(self.texts, {
        x = x,
        y = y,
        text = str,
        color = opts.color and Color.parse(opts.color) or {0.1, 0.1, 0.1, 1.0},
        fontsize = opts.fontsize or 12,
        ha = opts.ha or "left",
        va = opts.va or "baseline",
    })
    return self
end

function Axes:title(str)   self.title_text = str;  return self end
function Axes:xlabel(str)  self.xlabel_text = str; return self end
function Axes:ylabel(str)  self.ylabel_text = str; return self end
function Axes:grid(flag)   self.show_grid = (flag ~= false); return self end
function Axes:xlim(a, b)   self.xlim_val = {a, b}; return self end
function Axes:ylim(a, b)   self.ylim_val = {a, b}; return self end

function Axes:legend(opts)
    opts = opts or {}
    self.show_legend = true
    if opts.loc then self.legend_loc = opts.loc end
    return self
end

function Axes:clear()
    self.artists = {}
    self.texts = {}
    self.color_idx = 1
    return self
end

function Axes:compute_bounds()
    local xmin, xmax = math.huge, -math.huge
    local ymin, ymax = math.huge, -math.huge
    for _, a in ipairs(self.artists) do
        if a.kind == "line" or a.kind == "scatter" then
            for i = 1, #a.x do
                if a.x[i] < xmin then xmin = a.x[i] end
                if a.x[i] > xmax then xmax = a.x[i] end
                if a.y[i] < ymin then ymin = a.y[i] end
                if a.y[i] > ymax then ymax = a.y[i] end
            end
        elseif a.kind == "bar" then
            local hw = a.width * 0.5
            for i = 1, #a.x do
                if a.x[i] - hw < xmin then xmin = a.x[i] - hw end
                if a.x[i] + hw > xmax then xmax = a.x[i] + hw end
                if 0 < ymin then ymin = 0 end
                if a.height[i] < ymin then ymin = a.height[i] end
                if a.height[i] > ymax then ymax = a.height[i] end
            end
        end
    end
    if xmin == math.huge then xmin, xmax, ymin, ymax = 0, 1, 0, 1 end
    if xmin == xmax then xmin, xmax = xmin - 0.5, xmax + 0.5 end
    if ymin == ymax then ymin, ymax = ymin - 0.5, ymax + 0.5 end

    local dx = (xmax - xmin) * 0.05
    local dy = (ymax - ymin) * 0.05
    xmin, xmax = xmin - dx, xmax + dx
    ymin, ymax = ymin - dy, ymax + dy

    if self.xlim_val then xmin, xmax = self.xlim_val[1], self.xlim_val[2] end
    if self.ylim_val then ymin, ymax = self.ylim_val[1], self.ylim_val[2] end
    return xmin, xmax, ymin, ymax
end

return Axes
