-- davinci/core/figure.lua
-- Figure container managing subplots, savefig(), and show()

local Axes   = require("davinci.core.axes")
local Axes3D = require("davinci.core.axes3d")

local Figure = {}
Figure.__index = Figure

function Figure.new(opts)
    opts = opts or {}
    local self = setmetatable({}, Figure)
    self.width  = opts.width  or (opts.figsize and opts.figsize[1] * (opts.dpi or 100)) or 800
    self.height = opts.height or (opts.figsize and opts.figsize[2] * (opts.dpi or 100)) or 600
    self.facecolor = opts.facecolor or "#ffffff"
    self.axes_list = {}
    self.suptitle_text = nil
    return self
end

function Figure:add_subplot(nrows, ncols, index, opts)
    opts = opts or {}
    nrows = nrows or 1
    ncols = ncols or 1
    index = index or 1
    local row = math.floor((index - 1) / ncols)
    local col = (index - 1) % ncols

    local pad_x = 0.10
    local pad_y = 0.10
    local cell_w = (1.0 - pad_x * 0.5) / ncols
    local cell_h = (1.0 - pad_y * 0.5) / nrows

    local rect = {
        x = col * cell_w + pad_x * 0.9,
        y = (nrows - 1 - row) * cell_h + pad_y * 0.9,
        w = cell_w - pad_x * 1.1,
        h = cell_h - pad_y * 1.2,
    }

    local ax
    if opts.projection == "3d" then
        ax = Axes3D.new(self, rect)
    else
        ax = Axes.new(self, rect)
    end
    table.insert(self.axes_list, ax)
    return ax
end

function Figure:gca()
    if #self.axes_list == 0 then
        return self:add_subplot(1, 1, 1)
    end
    return self.axes_list[#self.axes_list]
end

function Figure:suptitle(str)
    self.suptitle_text = str
    return self
end

function Figure:savefig(path, opts)
    local ext = path:match("%.([^%.]+)$")
    ext = ext and ext:lower() or "svg"
    if ext == "svg" then
        local svg = require("davinci.backends.svg")
        return svg.save(self, path, opts)
    elseif ext == "pdf" then
        local pdf = require("davinci.backends.pdf")
        return pdf.save(self, path, opts)
    elseif ext == "png" or ext == "jpg" or ext == "jpeg" or ext == "ppm" then
        local raster = require("davinci.backends.raster")
        return raster.save(self, path, ext, opts)
    elseif ext == "html" then
        local live = require("davinci.backends.live")
        return live.save_html(self, path, opts)
    else
        error("Unsupported export format: " .. tostring(ext))
    end
end

function Figure:show(opts)
    local live = require("davinci.backends.live")
    return live.show(self, opts)
end

return Figure
