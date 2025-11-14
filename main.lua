local Menu = require("menu")
local Game = require("game")

local currentState = "menu"

-- Create fonts at higher resolution for better quality
Fonts = {
    title = love.graphics.newFont(72),
    large = love.graphics.newFont(48),
    medium = love.graphics.newFont(32),
    normal = love.graphics.newFont(24),
    small = love.graphics.newFont(18),
    tiny = love.graphics.newFont(14)
}

function love.load()
    -- Use linear filtering for smoother text scaling
    love.graphics.setDefaultFilter("linear", "linear")
    love.graphics.setLineStyle("smooth")

    love.mouse.setVisible(true)
    Menu.load()
end

function love.update(dt)
    if currentState == "menu" then
        Menu.update(dt)
    elseif currentState == "game" then
        Game.update(dt)
    end
end

function love.draw()
    if currentState == "menu" then
        Menu.draw()
    elseif currentState == "game" then
        Game.draw()
    end
end

function love.mousepressed(x, y, button)
    if currentState == "menu" then
        local difficulty = Menu.mousepressed(x, y, button)
        if difficulty then
            currentState = "game"
            Game.load(difficulty)
        end
    elseif currentState == "game" then
        local action = Game.mousepressed(x, y, button)
        if action == "menu" then
            currentState = "menu"
            Menu.load()
        end
    end
end

function love.keypressed(key)
    if currentState == "menu" then
        Menu.keypressed(key)
    elseif currentState == "game" then
        local action = Game.keypressed(key)
        if action == "menu" then
            currentState = "menu"
            Menu.load()
        end
    end
end

function love.textinput(text)
    if currentState == "menu" then
        Menu.textinput(text)
    end
end
