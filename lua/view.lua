local g = love.graphics
local View = {}
local fonts = {}
local ink, shell, light = "20284A", "7892EE", "B3CBFF"
local cream, mint, gold, coral = "FFFAEA", "82EBDB", "FFD467", "FF8D78"
local lcd, pixels = "CCE7B0", "213E39"

local function tint(hex, alpha)
    local n = tonumber(hex, 16)
    g.setColor(math.floor(n / 65536) / 255, math.floor(n / 256) % 256 / 255,
        n % 256 / 255, alpha or 1)
end

local function box(color, x, y, w, h, r)
    tint(color)
    g.rectangle("fill", x, y, w, h, r)
end

local function disc(color, x, y, r)
    tint(color)
    g.circle("fill", x, y, r)
end

local function line(color, width, ...)
    tint(color)
    g.setLineWidth(width)
    g.line(...)
end

local function text(s, size, color, x, y, align)
    local font = fonts[size]
    local w = font:getWidth(s)
    if align == "right" then x = x - w elseif align ~= "left" then x = x - w / 2 end
    tint(color)
    g.print(s, font, math.floor(x), math.floor(y - font:getHeight() / 2))
end

-- Four-point glints cut into the darker enamel.
local function star(x, y, r, color)
    tint(color)
    for i = 0, 3 do
        g.push()
        g.translate(x, y)
        g.rotate(i * math.pi * 0.5)
        g.polygon("fill", -r * .3, 0, 0, -r, r * .3, 0)
        g.pop()
    end
end

local function casing(panel)
    box(ink, 9, 6, 462, 710, 48)
    box("455BA5", 12, 9, 456, 703, 45)
    box(light, 12, 8, 456, 696, 45)
    box(shell, 15, 13, 450, 690, 42)

    -- Smiling crescent, with a cutout the exact color of the case.
    disc(ink, 57, 40, 21)
    disc(gold, 57, 40, 19)
    disc(ink, 67, 33, 15)
    disc(shell, 69, 31, 15)
    disc(ink, 46, 41, 2)
    line(ink, 2, 46, 47, 49, 49, 53, 48)
    star(70, 30, 7, cream)
    star(84, 46, 4, cream)
    g.push()
    g.translate(96, 25)
    g.shear(-.15, 0)
    text("MOONDROP", 26, ink, 1, 16, "left")
    text("MOONDROP", 26, cream, 0, 14, "left")
    g.pop()

    text("M", 17, ink, 372, 40)
    box(ink, 389, 31, 53, 18, 9)
    box("445C9D", 392, 34, 47, 12, 6)
    local x = 399 + panel.marker * 33
    disc(ink, x, 40, 12)
    disc(panel.calc.memory and gold or light, x, 40, 10)
    star(x, 40, 7, ink)
    for i = 0, 5 do
        line(ink, 4, 203 + 14 * i, 681, 208 + 14 * i, 690)
        line(light, 1, 201 + 14 * i, 683, 206 + 14 * i, 692)
    end
    star(55, 685, 7, cream)
    star(425, 685, 7, cream)
end

-- The LCD uses narrow, chamfered bars. Decimal points use half a cell.
local lit = {
    ["0"] = "abcdef", ["1"] = "bc", ["2"] = "abged", ["3"] = "abgcd",
    ["4"] = "fgbc", ["5"] = "afgcd", ["6"] = "afgecd", ["7"] = "abc",
    ["8"] = "abcdefg", ["9"] = "abcdfg", ["-"] = "g", e = "afged", ["+"] = "gh",
}
local bars = {
    a = {0, 0}, b = {24, 0, true}, c = {24, 24, true}, d = {0, 48},
    e = {0, 24, true}, f = {0, 0, true}, g = {0, 24}, h = {12, 12, true},
}
local function number(s)
    local cells = #s - (s:find(".", 1, true) and .5 or 0)
    local scale = math.min(1, 374 / (cells * 34))
    g.push()
    g.translate(431 - cells * 34 * scale, 139 - 24 * scale)
    g.scale(scale)
    tint(pixels)
    for ch in s:gmatch(".") do
        if ch == "." then
            disc(pixels, 3, 47, 3.7)
            g.translate(17, 0)
        else
            for id in lit[ch]:gmatch(".") do
                local bar = bars[id]
                g.push()
                g.translate(bar[1], bar[2])
                if bar[3] then g.rotate(math.pi / 2) end
                g.polygon("fill", 1, 0, 4, -3, 20, -3, 23, 0, 20, 3, 4, 3)
                g.pop()
            end
            g.translate(34, 0)
        end
    end
    g.pop()
end

local function display(panel)
    local c = panel.calc
    box(light, 31, 69, 418, 117, 21)
    box(ink, 31, 66, 418, 117, 21)
    box("87AA93", 36, 71, 408, 107, 17)
    box(lcd, 39, 76, 403, 101, 14)
    box(pixels, 50, 83, 50, 22, 5)
    text(c.mode, 15, lcd, 75, 94)
    if panel:shifted() then text("INV", 15, pixels, 125, 94) end
    if c.memory then text("M", 15, pixels, 156, 94) end
    if c.error then
        local op = c.op and ("  [" .. c.op .. "]") or ""
        text("ERR  " .. c.error .. op, 15, "853321", 427, 94, "right")
    else
        text(panel:pending(), 17, pixels, 427, 94, "right")
    end
    number(c:display())
end

local function hinge()
    box(ink, 22, 196, 436, 173, 24)
    box("445792", 25, 199, 430, 167, 22)
    for _, x in ipairs({83, 337}) do
        box(ink, x, 190, 60, 16, 6)
        box(light, x + 2, 192, 56, 12, 4)
        box(shell, x + 2, 196, 56, 7, 3)
        for _, dx in ipairs({11, 49}) do line(ink, 2, x + dx, 191, x + dx, 204) end
    end
end

function View.keyStyle(panel, key)
    local id = key.id
    if id == "shift" or id == "=" then return gold, id == "=" and 34 or 17 end
    if id == "AC" or id == "CE" then return coral, 21 end
    if id == "mode" then return mint, 17 end
    if key.row <= 3 then
        if key.row == 1 and panel:shifted() then return gold, 20 end
        return "DCE7FF", 20
    end
    if key.row == 4 or id == "back" then return light, 17 end
    if id:match("%d") or id == "." then return cream, 28 end
    return mint, 28
end

local function button(panel, key)
    local x, y, w, h = key.x, key.y, key.w, key.h
    local held = key == panel.down and key == panel.hover
    local travel = held and 3 or key == panel.last and 3 * panel.flash / .105 or 0
    local color, size = View.keyStyle(panel, key)
    local radius = key.row <= 3 and 13 or 17
    if panel.active and key.index == panel.focus then
        box(ink, x - 5, y - 5, w + 10, h + 13, radius + 5)
        box("FFFFFF", x - 4, y - 4, w + 8, h + 11, radius + 4)
    end
    box(ink, x - 2, y - 2, w + 4, h + 7, radius + 2)
    box("52659C", x, y + 3, w, h, radius)
    y = y + travel
    box(color, x, y, w, h, radius)
    tint("FFFFFF", key == panel.hover and .32 or .13)
    g.rectangle("fill", x + 1, y + 1, w - 2, h - 5, radius)
    line("FFFFFF", 2, x + 11, y + 5, x + 16, y + 4, x + 28, y + 4)
    local label = panel:label(key.id)
    text(label, size, ink, x + w / 2, y + h / 2)
end

function View.load()
    for _, size in ipairs({15, 17, 20, 21, 26, 28, 34}) do
        fonts[size] = g.newFont(size)
    end
    View.fonts = fonts
end

function View.draw(panel)
    casing(panel)
    display(panel)
    hinge()
    for _, key in ipairs(panel.keys) do button(panel, key) end
end

return View
