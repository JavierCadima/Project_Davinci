-- davinci/core/richtext.lua
-- Rich text parser supporting subscripts (_), superscripts (^), braces ({...}),
-- and common Greek/math symbols (\alpha, \beta, \pi, \theta, \Sigma, etc.)

local M = {}

local SYMBOLS = {
    alpha = "α", beta = "β", gamma = "γ", delta = "δ", epsilon = "ε",
    zeta = "ζ", eta = "η", theta = "θ", iota = "ι", kappa = "κ",
    lambda = "λ", mu = "μ", nu = "ν", xi = "ξ", pi = "π",
    rho = "ρ", sigma = "σ", tau = "τ", upsilon = "υ", phi = "φ",
    chi = "χ", psi = "ψ", omega = "ω",
    Alpha = "Α", Beta = "Β", Gamma = "Γ", Delta = "Δ", Theta = "Θ",
    Lambda = "Λ", Sigma = "Σ", Phi = "Φ", Psi = "Ψ", Omega = "Ω",
    infty = "∞", pm = "±", times = "×", div = "÷", leq = "≤", geq = "≥",
    neq = "≠", approx = "≈", partial = "∂", nabla = "∇", deg = "°",
}

-- Parse a string into a list of runs: { {text = "...", style = "normal"|"sub"|"sup"}, ... }
function M.parse(str)
    str = tostring(str or "")
    local runs = {}
    local i = 1
    local len = #str
    local buf = {}

    local function flush(style)
        if #buf > 0 then
            table.insert(runs, { text = table.concat(buf), style = style or "normal" })
            buf = {}
        end
    end

    while i <= len do
        local ch = str:sub(i, i)
        if ch == "\\" then
            -- LaTeX-like symbol command
            local j = i + 1
            while j <= len and str:sub(j, j):match("[A-Za-z]") do
                j = j + 1
            end
            local cmd = str:sub(i + 1, j - 1)
            if SYMBOLS[cmd] then
                table.insert(buf, SYMBOLS[cmd])
                i = j
            else
                table.insert(buf, ch)
                i = i + 1
            end
        elseif ch == "_" or ch == "^" then
            flush("normal")
            local style = (ch == "_") and "sub" or "sup"
            i = i + 1
            if i <= len then
                if str:sub(i, i) == "{" then
                    local close = str:find("}", i + 1, true)
                    if close then
                        local inner = str:sub(i + 1, close - 1)
                        -- Replace symbols inside braces
                        inner = inner:gsub("\\([A-Za-z]+)", function(c) return SYMBOLS[c] or ("\\" .. c) end)
                        table.insert(runs, { text = inner, style = style })
                        i = close + 1
                    else
                        table.insert(buf, ch)
                    end
                else
                    local inner = str:sub(i, i)
                    table.insert(runs, { text = inner, style = style })
                    i = i + 1
                end
            end
        else
            table.insert(buf, ch)
            i = i + 1
        end
    end
    flush("normal")
    return runs
end

-- Plain text fallback (for terminal or simple width estimation)
function M.plain(str)
    local runs = M.parse(str)
    local out = {}
    for _, r in ipairs(runs) do
        table.insert(out, r.text)
    end
    return table.concat(out)
end

return M
