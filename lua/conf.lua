function love.conf(t)
    t.identity = "moondrop-calculator"
    t.version = "11.5"
    t.window.title = "Moondrop   ·   Scientific Calculator"
    t.window.width, t.window.height = 480, 720
    t.window.minwidth, t.window.minheight = 408, 612
    t.window.resizable = true
    t.modules.audio, t.modules.sound = false, false
    t.modules.joystick, t.modules.physics = false, false
end
