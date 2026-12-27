local Calculator = require("calculator")
local Panel = {width = 480, height = 720}
Panel.__index = Panel

-- Rows share a pitch across the hinged strip and the deeper keypad.
local rows = {
    {"shift", "sin", "cos", "tan", "mode"},
    {"square", "sqrt", "recip", "fact", "^"},
    {"pi", "e", "ln", "log", "exp"},
    {"MS", "MR", "MC", "CE", "AC"},
    {"7", "8", "9", "/", "back"},
    {"4", "5", "6", "*", "sign"},
    {"1", "2", "3", "-", "="},
    {"0", false, ".", "+"},
}
local labels = {
    shift = "SHIFT", square = "x²", sqrt = "√x", recip = "1/x", fact = "x!",
    ["^"] = "x^y", pi = "π", ["/"] = "÷", ["*"] = "×", ["-"] = "−",
    sign = "±", back = "Back",
}
local inverse = {sin = "asin", cos = "acos", tan = "atan"}
local bindings = {
    ["return"] = "=", kpenter = "=", kpperiod = ".", kpdecimal = ".", [","] = ".",
    ["kp+"] = "+", ["kp-"] = "-", ["kp*"] = "*", ["kp/"] = "/", ["kp."] = ".",
    backspace = "back", escape = "AC", delete = "CE", f9 = "sign",
    i = "shift", d = "mode", p = "pi", s = "sin", c = "cos", t = "tan",
}
local shifted = {["="] = "+", ["8"] = "*", ["6"] = "^", ["1"] = "fact"}

function Panel.new()
    local self = setmetatable({
        calc = Calculator.new(), keys = {}, byId = {}, focus = 1, active = true,
        shifts = {}, marker = 0, flash = 0,
    }, Panel)
    for row, ids in ipairs(rows) do
        for col, id in ipairs(ids) do
            if id then
                local key = {
                    id = id, row = row, index = #self.keys + 1,
                    x = 36 + (col - 1) * 84, w = id == "0" and 156 or 72,
                    y = row <= 3 and 212 + (row - 1) * 51 or 383 + (row - 4) * 60,
                    h = row <= 3 and 40 or id == "=" and 108 or 48,
                }
                self.keys[key.index], self.byId[id] = key, key
            end
        end
    end
    return self
end

function Panel:shifted()
    return self.latch or next(self.shifts) ~= nil
end

function Panel:label(id)
    if id == "mode" then return self.calc.mode end
    if self:shifted() then
        if id == "shift" then return "INV" end
        if inverse[id] then return inverse[id] end
    end
    return labels[id] or id
end

function Panel:pending()
    local c = self.calc
    if not c.op then return "" end
    return Calculator.format(c.left) .. " " .. (c.op == "^" and "^" or self:label(c.op))
end

function Panel:hit(x, y)
    for _, key in ipairs(self.keys) do
        if x >= key.x and x < key.x + key.w and y >= key.y and y < key.y + key.h then
            return key
        end
    end
end

function Panel:press(key)
    self.focus, self.flash, self.last = key.index, 0.105, key
    local id = key.id
    if id == "shift" then
        self.latch = not self.latch
        return
    end
    if id == "AC" then self.latch = false end
    if self:shifted() and inverse[id] then
        id, self.latch = inverse[id], false
    end
    self.calc:press(id)
end

function Panel:keypressed(key, repeating)
    if not self.active or (repeating and key ~= "backspace") then return end
    if key == "lshift" or key == "rshift" then
        self.shifts[key] = true
    elseif key == "tab" then
        local step = next(self.shifts) and -1 or 1
        self.focus = (self.focus - 1 + step) % #self.keys + 1
    elseif key == "space" then
        self:press(self.keys[self.focus])
    else
        local id = next(self.shifts) and shifted[key] or bindings[key] or key:match("^kp(%d)$") or key
        if self.byId[id] then self:press(self.byId[id]) end
    end
end

function Panel:keyreleased(key)
    self.shifts[key] = nil
end

function Panel:mousepressed(x, y, button)
    if button == 1 and self.active then
        self.down = self:hit(x, y)
        self.hover = self.down
    end
end

function Panel:mousereleased(x, y, button)
    if button ~= 1 then return end
    local down = self.down
    self.down = nil
    if down and down == self:hit(x, y) then self:press(down) end
end

function Panel:setFocus(active)
    self.active = active
    if not active then
        self.down, self.hover, self.flash, self.shifts = nil, nil, 0, {}
    end
end

function Panel:update(dt)
    self.flash = math.max(0, self.flash - dt)
    local target = self.calc.memory and 1 or 0
    self.marker = self.marker + math.max(-dt * 7, math.min(target - self.marker, dt * 7))
end

return Panel
