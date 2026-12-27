local Calculator = require("calculator")
local count = 0

local function run(sequence, c)
    c = c or Calculator.new()
    for key in sequence:gmatch("%S+") do c:press(key) end
    return c
end

local function check(sequence, expected)
    local c = run(sequence)
    assert(not c.error, sequence .. " failed with " .. tostring(c.error))
    assert(math.abs(c.value - expected) <= 1e-13 * math.max(1, math.abs(expected)),
        sequence .. " returned " .. c:display())
    count = count + 1
    return c
end

check("2 + 3 * 4 =", 20)
check("2 ^ 3 =", 8)
check("2 + * 3 = =", 6)
check("1 + 2 = * 3 =", 9)
check("1 + 2 = 4", 4)
check("0 . . 5 . sign", -0.5)
check("2 + 9 CE 3 =", 5)
check("2 + 3 square =", 11)
check("2 + 3 AC 4 =", 4)
check("1 2 3 back 4", 124)
check("8 / = 2 =", 4)
check("2 * sign . 5 =", -1)
check("8 sign sqrt sign sqrt", math.sqrt(8))
check("3 0 sin", 0.5)
check("mode pi cos", -1)
check(". 5 asin", 30)
check("mode . 5 asin", math.pi / 6)
check("0 acos", 90)
check("mode 1 atan", math.pi / 4)
check("4 5 tan", 1)
check("1 0 0 0 log", 3)
check("e ln", 1)
check("1 exp", math.exp(1))
check("0 fact", 1)
check("5 fact", 120)
check("1 7 0 fact", 7.257415615307999e306)
check("7 MS AC 1 + MR =", 8)
assert(run("7 MS MC").memory == nil)
assert(run("1 / 3 = * 3 =").value == 1)
assert(run("1 8 0 sin sign").value == 0)
assert(run("0 = sign"):display() == "0")
assert(run("1 . 0"):display() == "1.0")
assert(run("1 7 0 fact"):display():find("e%+306"))

local function reject(sequence, retained)
    local c = run(sequence)
    assert(c.error and c.value == retained, "expected recoverable error for " .. sequence)
    count = count + 1
    return c
end

local c = reject("8 / 0 =", 0)
assert(c.left == 8 and c.op == "/")
assert(run("2 =", c).value == 4 and not c.error)
c = reject("1 0 ^ 4 0 0 =", 400)
assert(run("back =", c).value == 1e40 and not c.error)
reject("0 recip", 0)
reject("1 sign sqrt", -1)
reject("0 ln", 0)
reject("1 sign log", -1)
reject("2 asin", 2)
reject("2 sign acos", -2)
reject("3 sign fact", -3)
reject("1 . 5 fact", 1.5)
reject("1 7 1 fact", 171)
reject("9 9 9 exp", 999)
reject("9 0 tan", 90)
reject("2 7 0 sign tan", -270)
reject("mode pi / 2 = tan", math.pi / 2)
reject("2 sign ^ . 5 =", 0.5)
reject("0 ^ 0 =", 0)
reject("9 9 9 9 9 9 9 9 9 tan", 999999999)
print(count .. " calculator sequences passed, including recovery and precision checks")
