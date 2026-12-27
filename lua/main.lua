local Panel = require("panel")
local View = require("view")
local panel = Panel.new()
local canvas

function love.resize(w, h)
    local scale = math.min(w / Panel.width, h / Panel.height)
    canvas = love.math.newTransform((w - Panel.width * scale) / 2,
        (h - Panel.height * scale) / 2, 0, scale, scale)
    panel.down, panel.hover = nil, nil
end

function love.load(args)
    love.resize(love.graphics.getDimensions())
    love.keyboard.setKeyRepeat(true)
    love.keyboard.setTextInput(false)
    View.load()
    if args[1] == "--verify" then
        require("tests.gui")(panel, View, function() return canvas end)
    end
end

function love.mousepressed(x, y, button)
    x, y = canvas:inverseTransformPoint(x, y)
    panel:mousepressed(x, y, button)
end

function love.mousemoved(x, y)
    panel.hover = panel:hit(canvas:inverseTransformPoint(x, y))
end

function love.mousereleased(x, y, button)
    x, y = canvas:inverseTransformPoint(x, y)
    panel:mousereleased(x, y, button)
end

function love.mousefocus(active)
    if not active then panel.hover = nil end
end

function love.focus(active)
    panel:setFocus(active)
end

function love.keypressed(key, _, repeating)
    if love.keyboard.isDown("lctrl", "rctrl", "lgui", "rgui", "lalt", "ralt") then return end
    panel:keypressed(key, repeating)
end

function love.keyreleased(key)
    panel:keyreleased(key)
end

function love.update(dt)
    panel:update(dt)
end

function love.draw()
    love.graphics.clear(0.13, 0.17, 0.29)
    love.graphics.push()
    love.graphics.applyTransform(canvas)
    View.draw(panel)
    love.graphics.pop()
end
