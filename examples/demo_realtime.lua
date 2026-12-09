-- examples/demo_realtime.lua
-- Real-time / on-time plotting demo using plt.ion() and plt.pause()

local source = debug.getinfo(1, "S").source:sub(2):gsub("\\", "/")
local script_dir = source:match("^(.*)/") or "."
local sep = package.config:sub(1, 1)
local project_root = script_dir .. sep .. ".."
package.path = project_root .. sep .. "?.lua;" .. project_root .. sep .. "?" .. sep .. "init.lua;" .. package.path

local plt = require("davinci")

plt.ion()
plt.figure({ width = 800, height = 480 })

local x = plt.linspace(0, 4 * math.pi, 100)
for frame = 1, 30 do
    local phase = frame * 0.2
    local y = {}
    for i, v in ipairs(x) do
        y[i] = math.sin(v + phase) * math.exp(-0.08 * v)
    end
    plt.cla()
    plt.plot(x, y, { color = "#da1943", linewidth = 2.5, label = "y(t) = e^{-0.08x} sin(x + \\phi)" })
    plt.title(string.format("Gráfico em Tempo Real (Frame %d)", frame))
    plt.xlabel("Tempo t (s)")
    plt.ylabel("Sinal A_0")
    plt.ylim(-1.1, 1.1)
    plt.legend()
    plt.pause(0.08)
end

plt.ioff()
print("Real-time animation finished.")
