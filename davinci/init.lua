-- davinci/init.lua
-- Project Davinci: Matplotlib-like plotting library for Lua (2D, 3D, real-time, SVG/PDF/PNG/JPEG)

local Figure = require("davinci.core.figure")
local Math   = require("davinci.math.init")
local Live   = require("davinci.backends.live")

local plt = {
    _VERSION = "0.1.0",
    _current_fig = nil,
    _interactive = false,
    -- Math helpers
    linspace = Math.linspace,
    arange   = Math.arange,
    meshgrid = Math.meshgrid,
}

local function gcf()
    if not plt._current_fig then
        plt._current_fig = Figure.new()
    end
    return plt._current_fig
end

local function gca()
    return gcf():gca()
end

function plt.figure(opts)
    plt._current_fig = Figure.new(opts)
    return plt._current_fig
end

function plt.subplots(nrows, ncols, opts)
    opts = opts or {}
    local fig = plt.figure(opts)
    nrows = nrows or 1
    ncols = ncols or 1
    if nrows == 1 and ncols == 1 then
        return fig, fig:add_subplot(1, 1, 1, opts)
    end
    local axes = {}
    for i = 1, nrows * ncols do
        axes[i] = fig:add_subplot(nrows, ncols, i, opts)
    end
    return fig, axes
end

function plt.subplot(nrows, ncols, index, opts)
    return gcf():add_subplot(nrows, ncols, index, opts)
end

-- 2D plotting
function plt.plot(x, y, opts)    return gca():plot(x, y, opts) end
function plt.scatter(x, y, opts) return gca():scatter(x, y, opts) end
function plt.bar(x, h, opts)     return gca():bar(x, h, opts) end
function plt.hist(data, opts)    return gca():hist(data, opts) end
function plt.text(x, y, s, opts) return gca():text(x, y, s, opts) end

-- 3D plotting
function plt.plot3d(x, y, z, opts)       return gca():plot3d(x, y, z, opts) end
function plt.scatter3d(x, y, z, opts)    return gca():scatter3d(x, y, z, opts) end
function plt.plot_surface(X, Y, Z, opts) return gca():plot_surface(X, Y, Z, opts) end

-- Labels, titles, styling
function plt.title(s)    return gca():title(s) end
function plt.suptitle(s) return gcf():suptitle(s) end
function plt.xlabel(s)   return gca():xlabel(s) end
function plt.ylabel(s)   return gca():ylabel(s) end
function plt.zlabel(s)   return gca():zlabel(s) end
function plt.grid(flag)  return gca():grid(flag) end
function plt.xlim(a, b)  return gca():xlim(a, b) end
function plt.ylim(a, b)  return gca():ylim(a, b) end
function plt.zlim(a, b)  return gca():zlim(a, b) end
function plt.legend(o)   return gca():legend(o) end
function plt.clf()       plt._current_fig = Figure.new() end
function plt.cla()       gca():clear() end

-- Real-time / on-time mode
function plt.ion()
    plt._interactive = true
    Live.start_live()
end

function plt.ioff()
    plt._interactive = false
    Live.stop_live(plt._current_fig)
end

function plt.draw()
    if plt._interactive then
        Live.update(gcf())
    end
end

function plt.pause(dt)
    plt.draw()
    Live.sleep(dt or 0.05)
end

function plt.show(opts)
    return gcf():show(opts)
end

function plt.savefig(path, opts)
    return gcf():savefig(path, opts)
end

return plt
