-- A calculator instance owns its entry buffer and both physical registers.
local Calculator = {}
Calculator.__index = Calculator

function Calculator.new()
    return setmetatable({value = 0, mode = "DEG"}, Calculator)
end

-- In these operations a nonzero result rounded all the way to zero is detectable.
local function checkedZero(value, zeroPossible)
    if value == 0 and not zeroPossible then return nil, "Underflow" end
    return value
end

local function multiply(x, y)
    return checkedZero(x * y, x == 0 or y == 0)
end

local function divide(x, y)
    if y == 0 then return nil, "Division by zero" end
    return checkedZero(x / y, x == 0)
end

local function power(x, y)
    if x == 0 and y <= 0 then return nil, "Undefined power" end
    if x < 0 and y ~= math.floor(y) then return nil, "Real powers only" end
    return checkedZero(x ^ y, x == 0)
end

local binary = {
    ["+"] = function(x, y) return x + y end,
    ["-"] = function(x, y) return x - y end,
    ["*"] = multiply,
    ["/"] = divide,
    ["^"] = power,
}

local function factorial(x)
    if x < 0 or x ~= math.floor(x) then return nil, "Use whole n >= 0" end
    if x > 170 then return nil, "Overflow" end
    local product = 1
    for n = 2, x do product = product * n end
    return product
end

local function trig(name, x, mode)
    local quarter = mode == "DEG" and 90 or math.pi / 2
    local turns = x / quarter
    if math.abs(turns) > 4000000 then return nil, "Angle too large" end
    -- Recognize odd quarter-turns even after e.g. pi / 2 + pi.
    local nearest = math.floor(turns + 0.5)
    if nearest ~= 0 and math.abs(turns - nearest) <= 1e-15 * math.abs(nearest) then
        if name == "tan" then
            if nearest % 2 == 1 then return nil, "Undefined tan" end
            return 0
        end
        local index = nearest + (name == "cos" and 1 or 0)
        return ({0, 1, 0, -1})[index % 4 + 1]
    end
    return checkedZero(math[name](mode == "DEG" and math.rad(x) or x), x == 0)
end

local function unary(name, x, mode)
    if name == "square" then return multiply(x, x) end
    if name == "sqrt" then
        if x < 0 then return nil, "Need x >= 0" end
        return math.sqrt(x)
    end
    if name == "recip" then return divide(1, x) end
    if name == "fact" then return factorial(x) end
    if name == "ln" or name == "log" then
        if x <= 0 then return nil, "Need x > 0" end
        if name == "ln" then return math.log(x) end
        return math.log10(x)
    end
    if name == "exp" then return checkedZero(math.exp(x), false) end
    if name == "sin" or name == "cos" or name == "tan" then
        return trig(name, x, mode)
    end
    if name == "asin" or name == "acos" or name == "atan" then
        if name ~= "atan" and math.abs(x) > 1 then return nil, "Need -1 to 1" end
        local radians = math[name](x)
        return mode == "DEG" and math.deg(radians) or radians
    end
    error("Unknown key " .. name)
end

function Calculator.format(x)
    return x == 0 and "0" or string.format("%.12g", x)
end

function Calculator:display()
    return self.entry or Calculator.format(self.value)
end

-- Commit only finite results. A failure leaves both operands intact for editing.
local function accept(self, value, reason)
    if value == nil then
        self.error = reason
    elseif value ~= value or math.abs(value) == math.huge then
        self.error = "Overflow"
    else
        self.value = value == 0 and 0 or value
        self.entry, self.waiting, self.error = nil, false, nil
        return true
    end
    return false
end

local function edit(self, text)
    self.entry, self.value = text, tonumber(text)
    self.waiting, self.error = false, nil
end

function Calculator:press(key)
    if key == "AC" then
        self.op, self.left = nil, nil
        accept(self, 0)
    elseif key == "CE" then
        accept(self, 0)
    elseif key == "mode" then
        self.mode = self.mode == "DEG" and "RAD" or "DEG"
    elseif key == "MC" then
        self.memory = nil
    elseif key == "MR" then
        if self.memory ~= nil then accept(self, self.memory) end
    elseif key == "pi" or key == "e" then
        accept(self, key == "pi" and math.pi or math.exp(1))
    elseif key:match("^%d$") or key == "." then
        local text = not self.error and self.entry or "0"
        if key == "." then
            if not text:find(".", 1, true) then edit(self, text .. ".") end
        elseif #text:gsub("%D", "") < 15 then
            edit(self, text:gsub("^(-?)0$", "%1") .. key)
        end
    elseif key == "back" then
        if self.entry then
            local text = self.entry:sub(1, -2)
            edit(self, text:find("%d") and text or "0")
        elseif self.error then
            self.error = nil
        end
    elseif key == "sign" then
        if self.waiting then
            edit(self, "-0")
        elseif self.entry then
            local text = self.entry
            edit(self, text:sub(1, 1) == "-" and text:sub(2) or "-" .. text)
        else
            accept(self, -self.value)
        end
    elseif self.error then
        return
    elseif key == "MS" then
        self.memory = self.value
    elseif binary[key] or key == "=" then
        if self.waiting then
            if key ~= "=" then self.op = key end
            return
        end
        if self.op then
            if not accept(self, binary[self.op](self.left, self.value)) then return end
        end
        self.entry = nil
        if key == "=" then
            self.op, self.left = nil, nil
        else
            self.op, self.left, self.waiting = key, self.value, true
        end
    else
        accept(self, unary(key, self.value, self.mode))
    end
end

return Calculator
