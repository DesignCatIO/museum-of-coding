local Panel = require("panel")
local panel = Panel.new()
local calc = panel.calc
local function typeKeys(...)
    for _, key in ipairs({...}) do panel:keypressed(key) end
end

local function click(id)
    local key = panel.byId[id]
    panel:mousepressed(key.x + 15, key.y + 15, 1)
    panel:mousereleased(key.x + 15, key.y + 15, 1)
end

typeKeys("kp0", "kp.", "kp5")
panel:keypressed("5", true)
assert(calc:display() == "0.5")
click("shift")
assert(panel:label("sin") == "asin")
click("sin")
assert(calc:display() == "30" and panel:label("cos") == "cos")
assert(panel.flash > 0)
click("AC")
typeKeys("2", "lshift", "=")
panel:keyreleased("lshift")
assert(panel:pending() == "2 +")
typeKeys("3", "kp*", "4", "return")
assert(calc.value == 20 and panel.flash > 0)
typeKeys("1", "2", "3", "backspace")
panel:keypressed("backspace", true)
assert(calc:display() == "1")

local nine = panel.byId["9"]
panel:mousepressed(nine.x + 1, nine.y + 1, 1)
panel:mousereleased(0, 0, 1)
assert(calc.value == 1)
panel:mousepressed(nine.x + 1, nine.y + 1, 1)
typeKeys("rshift")
panel:setFocus(false)
panel:mousereleased(nine.x + 1, nine.y + 1, 1)
typeKeys("8")
assert(calc.value == 1 and not panel:shifted())
panel:setFocus(true)

click("MS")
panel:update(.07)
assert(panel.marker > 0 and panel.marker < 1)
typeKeys("tab", "space")
assert(panel.keys[panel.focus].id == "MR")
click("MC")
panel:update(1)
assert(panel.marker == 0 and panel.flash == 0)
print("Panel input, repeat, focus, memory and transition checks passed")
