function love.conf(t)
    t.window.title  = "Crawler"
    t.window.width  = 750   -- 600 map + 150 sidebar
    t.window.height = 600
    t.window.resizable = false

    t.modules.joystick  = false
    t.modules.physics   = false
    t.modules.touch     = false
    t.modules.video     = false
end
