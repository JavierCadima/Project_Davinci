-- tests/test_davinci.lua
-- Unit tests for Project Davinci

local source = debug.getinfo(1, "S").source:sub(2):gsub("\\", "/")
local script_dir = source:match("^(.*)/") or "."
local sep = package.config:sub(1, 1)
local project_root = script_dir .. sep .. ".."
package.path = project_root .. sep .. "?.lua;" .. project_root .. sep .. "?" .. sep .. "init.lua;" .. package.path

local plt      = require("davinci")
local Color    = require("davinci.core.color")
local RichText = require("davinci.core.richtext")
local Math     = require("davinci.math.init")
local Svg      = require("davinci.backends.svg")

local function assert_eq(a, b, msg)
    if a ~= b then
        error((msg or "Assertion failed") .. ": expected " .. tostring(b) .. ", got " .. tostring(a))
    end
end

-- 1. RichText subscript & superscript parsing
local runs = RichText.parse("H_2O + E=mc^2 + \\alpha_{i,j}")
assert_eq(runs[1].text, "H")
assert_eq(runs[2].text, "2")
assert_eq(runs[2].style, "sub")
assert_eq(runs[4].text, "2")
assert_eq(runs[4].style, "sup")
assert_eq(runs[6].text, "i,j")
assert_eq(runs[6].style, "sub")

-- 2. Color parsing & colormaps
local c = Color.parse("#ff0000")
assert_eq(math.floor(c[1] * 255 + 0.5), 255)
assert_eq(math.floor(c[2] * 255 + 0.5), 0)
local vc = Color.colormap("viridis", 0.5)
assert(#vc == 4)

-- 3. Math helpers
local ls = Math.linspace(0, 10, 5)
assert_eq(#ls, 5)
assert_eq(ls[1], 0)
assert_eq(ls[5], 10)
local single_value = Math.linspace(4, 8, 1)
assert_eq(#single_value, 1)
assert_eq(single_value[1], 4)

-- 4. 2D & 3D Export (SVG, PDF, PNG)
plt.figure({ width = 400, height = 300 })
plt.plot({1, 2, 3, 4}, {1, 4, 2, 5}, { label = "y_1" })
plt.title("Test 2D: x^2")
plt.legend()
plt.savefig("test_out_2d.svg")
plt.savefig("test_out_2d.pdf")
plt.savefig("test_out_2d.png")

os.remove("test_out_2d.svg")
os.remove("test_out_2d.pdf")
os.remove("test_out_2d.png")

-- 5. Interactive 3D SVG includes model coordinates for browser-side rotation
local _, ax3d = plt.subplots(1, 1, { projection = "3d", width = 300, height = 240 })
ax3d:plot3d({0, 1}, {0, 1}, {0, 1})
local svg3d = Svg.render(ax3d.figure)
assert(svg3d:find('data-davinci-3d="true"', 1, true))
assert(svg3d:find('data-kind="line3d"', 1, true))
assert(svg3d:find('data-points="0,0,0;1,1,1"', 1, true))

print("All Davinci tests passed!")
