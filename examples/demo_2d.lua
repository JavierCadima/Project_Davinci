-- examples/demo_2d.lua
-- 2D Matplotlib-style plot with subscripts, superscripts, Greek symbols, legend, and multi-format export

local source = debug.getinfo(1, "S").source:sub(2):gsub("\\", "/")
local script_dir = source:match("^(.*)/") or "."
local sep = package.config:sub(1, 1)
local project_root = script_dir .. sep .. ".."
package.path = project_root .. sep .. "?.lua;" .. project_root .. sep .. "?" .. sep .. "init.lua;" .. package.path

local plt = require("davinci")

local x = plt.linspace(0, 2 * math.pi, 120)
local y1, y2 = {}, {}
for i, v in ipairs(x) do
    y1[i] = math.sin(v)
    y2[i] = 0.5 * math.cos(v)
end

plt.figure({ width = 800, height = 520 })
plt.plot(x, y1, { color = "#1f77b4", linewidth = 2.5, label = "f_1(x) = sin(x)" })
plt.plot(x, y2, { color = "red", linestyle = "--", linewidth = 2.0, label = "f_2(x) = 0.5 cos(x)" })
plt.text(1.6, 0.92, "Max: \\alpha_{max} = 1.0", { fontsize = 12, color = "#1f77b4" })
plt.title("Ondas Harmônicas: E = mc^2 e H_2O")
plt.xlabel("Ângulo \\theta (rad)")
plt.ylabel("Amplitude y_i")
plt.grid(true)
plt.legend({ loc = "upper right" })

plt.savefig("demo_2d.svg")
plt.savefig("demo_2d.pdf")
plt.savefig("demo_2d.png")
print("Exported demo_2d.svg, demo_2d.pdf, demo_2d.png")
