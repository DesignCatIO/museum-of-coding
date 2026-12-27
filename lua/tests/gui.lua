-- Exercise the packaged application's real draw and input callbacks in LÖVE.
return function(panel, view, transform)
    local calc = panel.calc
    local function center(id)
        local key = panel.byId[id]
        return transform():transformPoint(key.x + key.w / 2, key.y + key.h / 2)
    end
    local function click(id)
        local x, y = center(id)
        love.mousemoved(x, y)
        love.mousepressed(x, y, 1)
        love.mousereleased(x, y, 1)
        assert(panel.keys[panel.focus].id == id)
    end
    local function typeKeys(...)
        for _, id in ipairs({...}) do
            love.keypressed(id, id, false)
            love.keyreleased(id, id)
        end
    end
    local function checkLayout(w, h)
        assert(love.window.updateMode(w, h))
        local width, height = love.graphics.getDimensions()
        assert(width == w and height == h)
        love.resize(w, h)
        local x, y = transform():transformPoint(0, 0)
        local right, bottom = transform():transformPoint(480, 720)
        assert(math.abs(w - right - x) < .01 and math.abs(h - bottom - y) < .01)
        if w > h * 2 / 3 then assert(x > 0 and y == 0) end
        if w < h * 2 / 3 then assert(x == 0 and y > 0) end
        for _, key in ipairs(panel.keys) do
            local cx, cy = center(key.id)
            assert(cx > x and cx < right and cy > y and cy < bottom)
            assert(panel:hit(transform():inverseTransformPoint(cx, cy)) == key)
            local _, size = view.keyStyle(panel, key)
            local font, label = view.fonts[size], panel:label(key.id)
            assert(font:hasGlyphs(label), "Missing glyph in " .. label)
            assert(font:getWidth(label) <= key.w - 8 and font:getHeight() < key.h, label)
            for _, other in ipairs(panel.keys) do
                if key ~= other then
                    assert(other.x + other.w <= key.x or key.x + key.w <= other.x or
                        other.y + other.h <= key.y or key.y + key.h <= other.y)
                end
            end
        end
        love.draw()
    end
    local function exercise()
        assert(love.window.isOpen() and love.keyboard.hasKeyRepeat())
        assert(not love.keyboard.hasTextInput())
        love.focus(true)
        checkLayout(480, 720)
        checkLayout(940, 660)
        click("0")
        click(".")
        click("5")
        click("shift")
        assert(panel:label("sin") == "asin")
        checkLayout(408, 900)
        click("sin")
        assert(calc.mode == "DEG" and calc:display() == "30")
        love.draw()
        local x, y = center("4")
        love.mousepressed(x, y, 1)
        love.mousemoved(2, 2)
        love.mousereleased(2, 2, 1)
        assert(calc.value > 29.99 and not panel.down and not panel.hover)
        click("AC")
        assert(panel.flash > 0)
        typeKeys("2", "+", "3", "*", "4", "return")
        assert(calc.value == 20 and panel.flash > 0)
        click("mode")
        click("pi")
        click("cos")
        assert(calc.mode == "RAD" and calc.value == -1)
        click("mode")
        typeKeys("9", "/", "0", "return")
        assert(calc.error and calc.left == 9)
        love.draw()
        typeKeys("delete", "3", "kpenter")
        assert(calc.value == 3 and not calc.error)
        typeKeys("1", "2", "3")
        love.keypressed("3", "3", true)
        assert(calc.value == 123)
        love.keypressed("backspace", "backspace", true)
        assert(calc.value == 12)
        love.mousepressed(x, y, 1)
        love.keypressed("lshift", "lshift", false)
        love.focus(false)
        love.mousereleased(x, y, 1)
        assert(not panel.active and calc.value == 12 and not panel:shifted())
        love.focus(true)
        typeKeys("escape", "1", "7", "0")
        click("fact")
        click("sign")
        click("MS")
        click("+")
        assert(panel:pending():match("e%+306 %+"))
        checkLayout(408, 612)
        print("LÖVE geometry, labels, focus, input, inverse sine, recovery and resize passed")
    end
    local update = love.update
    function love.update(dt)
        love.update = update
        local ok, err = xpcall(exercise, debug.traceback)
        if not ok then io.stderr:write(err, "\n") end
        love.event.quit(ok and 0 or 1)
    end
end
