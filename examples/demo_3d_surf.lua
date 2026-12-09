-- examples/demo_3d_surf.lua
-- 3D Surface plot with viridis colormap and export to SVG, PDF, PNG

local source = debug.getinfo(1, "S").source:sub(2):gsub("\\", "/")
local script_dir = source:match("^(.*)/") or "."
local sep = package.config:sub(1, 1)
local project_root = script_dir .. sep .. ".."
package.path = project_root .. sep .. "?.lua;" .. project_root .. sep .. "?" .. sep .. "init.lua;" .. package.path

local plt = require("davinci")

local xs = plt.linspace(-3, 3, 28)
local ys = plt.linspace(-3, 3, 28)
local X, Y = plt.meshgrid(xs, ys)
local Z = {}

for r = 1, #ys do
    Z[r] = {}
    for c = 1, #xs do
        local x, y = X[r][c], Y[r][c]
        local r2 = math.sqrt(x * x + y * y) + 1e-6
        Z[r][c] = math.sin(r2 * 2.0) / r2
    end
end

local fig, ax = plt.subplots(1, 1, { projection = "3d", width = 800, height = 600 })
ax:plot_surface(X, Y, Z, { cmap = "viridis", alpha = 0.94 })
ax:view_init(30, -50)
ax:title("Superfície 3D: z = sin(2r) / r")
ax:xlabel("x_1")
ax:ylabel("x_2")
ax:zlabel("z(x_1, x_2)")

fig:savefig("demo_3d.svg")
fig:savefig("demo_3d.pdf")
fig:savefig("demo_3d.png")
fig:show()
print("Exported demo_3d.svg, demo_3d.pdf, demo_3d.png")
