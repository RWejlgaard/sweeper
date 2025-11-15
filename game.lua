local Board = require("board")
local Highscores = require("highscores")

local Game = {}

-- Dark theme colors
local colors = {
    background = {0.1, 0.1, 0.1},
    cellUnrevealed = {0.25, 0.25, 0.25},
    cellRevealed = {0.15, 0.15, 0.15},
    cellHover = {0.3, 0.3, 0.35},
    border = {0.2, 0.2, 0.2},
    text = {0.9, 0.9, 0.9},
    flag = {0.9, 0.3, 0.3},
    mine = {0.9, 0.2, 0.2},
    numbers = {
        {0.3, 0.5, 0.9},  -- 1: Blue
        {0.3, 0.7, 0.3},  -- 2: Green
        {0.9, 0.3, 0.3},  -- 3: Red
        {0.5, 0.3, 0.8},  -- 4: Purple
        {0.9, 0.5, 0.2},  -- 5: Orange
        {0.3, 0.8, 0.8},  -- 6: Cyan
        {0.9, 0.9, 0.2},  -- 7: Yellow
        {0.8, 0.3, 0.8}   -- 8: Magenta
    },
    uiBackground = {0.15, 0.15, 0.15},
    uiText = {0.9, 0.9, 0.9},
    win = {0.3, 0.8, 0.3},
    lose = {0.9, 0.3, 0.3}
}

function Game.load(difficulty)
    Game.board = Board.new(difficulty.width, difficulty.height, difficulty.mines)
    Game.difficulty = difficulty
    Game.state = "playing" -- playing, won, lost
    Game.timer = 0
    Game.hoverX = nil
    Game.hoverY = nil
    Game.gameOverHoverButton = nil -- Track which game over button is hovered
    Game.uiHoverButton = nil -- Track which UI button is hovered (restart/menu)
    Game.isNewHighscore = false -- Track if this game achieved a new highscore

    -- Explosion effects
    Game.explosions = {}
    Game.pendingExplosions = {}
    Game.screenShake = {x = 0, y = 0, intensity = 0}

    -- Calculate cell size and offset to center the board
    local sw, sh = love.graphics.getDimensions()
    local uiHeight = 80
    local availableWidth = sw - 40
    local availableHeight = sh - uiHeight - 40

    Game.cellSize = math.min(
        math.floor(availableWidth / difficulty.width),
        math.floor(availableHeight / difficulty.height)
    )
    Game.cellSize = math.max(20, math.min(Game.cellSize, 60)) -- Clamp between 20 and 60

    Game.boardWidth = difficulty.width * Game.cellSize
    Game.boardHeight = difficulty.height * Game.cellSize
    Game.offsetX = (sw - Game.boardWidth) / 2
    Game.offsetY = ((sh - uiHeight) - Game.boardHeight) / 2 + uiHeight
end

function Game.createExplosion(x, y)
    local px = Game.offsetX + (x - 1) * Game.cellSize + Game.cellSize / 2
    local py = Game.offsetY + (y - 1) * Game.cellSize + Game.cellSize / 2

    local explosion = {
        x = px,
        y = py,
        particles = {},
        lifetime = 0,
        maxLifetime = 1.5
    }

    -- Create particles
    local particleCount = math.random(30, 50)
    for i = 1, particleCount do
        local angle = (math.pi * 2 * i) / particleCount + math.random() * 0.3
        local speed = math.random(50, 200)
        local size = math.random(2, 6)

        table.insert(explosion.particles, {
            x = px,
            y = py,
            vx = math.cos(angle) * speed,
            vy = math.sin(angle) * speed,
            size = size,
            life = 1.0,
            color = {
                math.random(80, 100) / 100,
                math.random(20, 40) / 100,
                math.random(0, 20) / 100
            }
        })
    end

    table.insert(Game.explosions, explosion)

    -- Add screen shake
    Game.screenShake.intensity = math.min(Game.screenShake.intensity + 5, 20)
end

function Game.scheduleExplosion(x, y, delay)
    table.insert(Game.pendingExplosions, {
        x = x,
        y = y,
        delay = delay
    })
end

function Game.update(dt)
    if Game.state == "playing" then
        Game.timer = Game.timer + dt
    end

    -- Update pending explosions
    for i = #Game.pendingExplosions, 1, -1 do
        local pending = Game.pendingExplosions[i]
        pending.delay = pending.delay - dt

        if pending.delay <= 0 then
            Game.createExplosion(pending.x, pending.y)
            table.remove(Game.pendingExplosions, i)
        end
    end

    -- Update explosions
    for i = #Game.explosions, 1, -1 do
        local explosion = Game.explosions[i]
        explosion.lifetime = explosion.lifetime + dt

        -- Update particles
        for j = #explosion.particles, 1, -1 do
            local p = explosion.particles[j]
            p.x = p.x + p.vx * dt
            p.y = p.y + p.vy * dt
            p.vy = p.vy + 200 * dt -- Gravity
            p.life = p.life - dt * 0.8

            if p.life <= 0 then
                table.remove(explosion.particles, j)
            end
        end

        -- Remove explosion when done
        if explosion.lifetime > explosion.maxLifetime then
            table.remove(Game.explosions, i)
        end
    end

    -- Update screen shake
    if Game.screenShake.intensity > 0 then
        Game.screenShake.x = (math.random() - 0.5) * Game.screenShake.intensity
        Game.screenShake.y = (math.random() - 0.5) * Game.screenShake.intensity
        Game.screenShake.intensity = Game.screenShake.intensity * 0.9

        if Game.screenShake.intensity < 0.1 then
            Game.screenShake.intensity = 0
            Game.screenShake.x = 0
            Game.screenShake.y = 0
        end
    end

    local mx, my = love.mouse.getPosition()
    local sw, sh = love.graphics.getDimensions()

    -- Update hover position for cells
    if Game.state == "playing" then
        local cellX = math.floor((mx - Game.offsetX) / Game.cellSize) + 1
        local cellY = math.floor((my - Game.offsetY) / Game.cellSize) + 1

        if cellX >= 1 and cellX <= Game.board.width and cellY >= 1 and cellY <= Game.board.height then
            Game.hoverX = cellX
            Game.hoverY = cellY
        else
            Game.hoverX = nil
            Game.hoverY = nil
        end

        -- Update hover for UI buttons
        Game.uiHoverButton = nil
        local buttonWidth = 100
        local buttonHeight = 35
        local spacing = 10
        local buttonY = 23

        -- Restart button (right side)
        local restartX = sw - 20 - buttonWidth * 2 - spacing
        if mx >= restartX and mx <= restartX + buttonWidth and
           my >= buttonY and my <= buttonY + buttonHeight then
            Game.uiHoverButton = "restart"
        -- Menu button (right side, rightmost)
        elseif mx >= sw - 20 - buttonWidth and mx <= sw - 20 and
               my >= buttonY and my <= buttonY + buttonHeight then
            Game.uiHoverButton = "menu"
        end
    end

    -- Update hover for game over buttons
    if Game.state == "won" or Game.state == "lost" then
        local boxWidth = 500
        local boxHeight = 300
        local boxX = sw / 2 - boxWidth / 2
        local boxY = sh / 2 - boxHeight / 2

        local buttonWidth = 200
        local buttonHeight = 50
        local spacing = 20
        local buttonsY = boxY + boxHeight - 80

        -- Restart button
        local restartX = boxX + boxWidth / 2 - buttonWidth - spacing / 2
        if mx >= restartX and mx <= restartX + buttonWidth and
           my >= buttonsY and my <= buttonsY + buttonHeight then
            Game.gameOverHoverButton = "restart"
        -- Menu button
        elseif mx >= boxX + boxWidth / 2 + spacing / 2 and
               mx <= boxX + boxWidth / 2 + spacing / 2 + buttonWidth and
               my >= buttonsY and my <= buttonsY + buttonHeight then
            Game.gameOverHoverButton = "menu"
        else
            Game.gameOverHoverButton = nil
        end
    end
end

function Game.draw()
    local sw, sh = love.graphics.getDimensions()

    -- Apply screen shake
    love.graphics.push()
    love.graphics.translate(Game.screenShake.x, Game.screenShake.y)

    -- Background
    love.graphics.setColor(colors.background)
    love.graphics.rectangle("fill", 0, 0, sw, sh)

    -- UI Bar
    Game.drawUI()

    -- Draw board
    for y = 1, Game.board.height do
        for x = 1, Game.board.width do
            Game.drawCell(x, y)
        end
    end

    -- Draw explosions
    for _, explosion in ipairs(Game.explosions) do
        for _, p in ipairs(explosion.particles) do
            love.graphics.setColor(p.color[1], p.color[2], p.color[3], p.life)
            love.graphics.circle("fill", p.x, p.y, p.size)
        end

        -- Draw expanding shockwave ring
        if explosion.lifetime < 0.5 then
            local alpha = 1 - (explosion.lifetime / 0.5)
            local radius = explosion.lifetime * 100
            love.graphics.setColor(1, 0.5, 0, alpha * 0.8)
            love.graphics.setLineWidth(3)
            love.graphics.circle("line", explosion.x, explosion.y, radius)
        end
    end

    love.graphics.pop()

    -- Game over overlay (no shake)
    if Game.state == "won" or Game.state == "lost" then
        Game.drawGameOver()
    end
end

function Game.drawUI()
    local sw, sh = love.graphics.getDimensions()
    local uiHeight = 80

    -- UI background
    love.graphics.setColor(colors.uiBackground)
    love.graphics.rectangle("fill", 0, 0, sw, uiHeight)

    -- Set font for UI
    love.graphics.setFont(Fonts.normal)

    -- Timer
    love.graphics.setColor(colors.uiText)
    local timeText = string.format("Time: %d", math.floor(Game.timer))
    love.graphics.print(timeText, 20, 20)

    -- Mines remaining
    local flagCount = Game.board:getFlagCount()
    local minesLeft = Game.difficulty.mines - flagCount
    local minesText = string.format("Mines: %d", minesLeft)
    love.graphics.print(minesText, 20, 50)

    -- Difficulty name (centered at top)
    local diffText = Game.difficulty.name
    love.graphics.printf(diffText, 0, 30, sw, "center")

    -- Buttons on the right side
    local buttonWidth = 100
    local buttonHeight = 35
    local spacing = 10
    local buttonY = 23

    love.graphics.setFont(Fonts.small)

    -- Restart button
    local restartX = sw - 20 - buttonWidth * 2 - spacing
    if Game.uiHoverButton == "restart" then
        love.graphics.setColor(colors.cellHover)
    else
        love.graphics.setColor(colors.cellUnrevealed)
    end
    love.graphics.rectangle("fill", restartX, buttonY, buttonWidth, buttonHeight, 5, 5)
    love.graphics.setColor(colors.text)
    love.graphics.printf("Restart", restartX, buttonY + 8, buttonWidth, "center")

    -- Menu button
    local menuX = sw - 20 - buttonWidth
    if Game.uiHoverButton == "menu" then
        love.graphics.setColor(colors.cellHover)
    else
        love.graphics.setColor(colors.cellUnrevealed)
    end
    love.graphics.rectangle("fill", menuX, buttonY, buttonWidth, buttonHeight, 5, 5)
    love.graphics.setColor(colors.text)
    love.graphics.printf("Menu", menuX, buttonY + 8, buttonWidth, "center")
end

function Game.drawCell(x, y)
    local cell = Game.board.cells[y][x]
    local px = Game.offsetX + (x - 1) * Game.cellSize
    local py = Game.offsetY + (y - 1) * Game.cellSize

    -- Cell background
    if cell.isRevealed then
        if cell.isMine then
            love.graphics.setColor(colors.mine)
        else
            love.graphics.setColor(colors.cellRevealed)
        end
    else
        if Game.hoverX == x and Game.hoverY == y and Game.state == "playing" then
            love.graphics.setColor(colors.cellHover)
        else
            love.graphics.setColor(colors.cellUnrevealed)
        end
    end

    love.graphics.rectangle("fill", px + 1, py + 1, Game.cellSize - 2, Game.cellSize - 2, 3, 3)

    -- Cell border
    love.graphics.setColor(colors.border)
    love.graphics.setLineWidth(1)
    love.graphics.rectangle("line", px + 1, py + 1, Game.cellSize - 2, Game.cellSize - 2, 3, 3)

    -- Cell content
    if cell.isRevealed then
        if cell.isMine then
            -- Draw mine
            love.graphics.setColor(colors.background)
            local centerX = px + Game.cellSize / 2
            local centerY = py + Game.cellSize / 2
            local radius = Game.cellSize / 4
            love.graphics.circle("fill", centerX, centerY, radius)
        elseif cell.adjacentMines > 0 then
            -- Draw number
            love.graphics.setColor(colors.numbers[cell.adjacentMines])

            -- Choose appropriate font size based on cell size
            local font
            if Game.cellSize >= 50 then
                font = Fonts.medium
            elseif Game.cellSize >= 35 then
                font = Fonts.normal
            elseif Game.cellSize >= 25 then
                font = Fonts.small
            else
                font = Fonts.tiny
            end
            love.graphics.setFont(font)

            local text = tostring(cell.adjacentMines)
            local textWidth = font:getWidth(text)
            local textHeight = font:getHeight()

            love.graphics.print(
                text,
                px + (Game.cellSize - textWidth) / 2,
                py + (Game.cellSize - textHeight) / 2
            )
        end
    elseif cell.isFlagged then
        -- Draw flag
        love.graphics.setColor(colors.flag)
        local centerX = px + Game.cellSize / 2
        local centerY = py + Game.cellSize / 2
        local size = Game.cellSize / 3

        -- Flag triangle
        love.graphics.polygon("fill",
            centerX - size / 2, centerY - size / 2,
            centerX + size / 2, centerY,
            centerX - size / 2, centerY + size / 2
        )

        -- Flag pole
        love.graphics.setLineWidth(2)
        love.graphics.line(centerX - size / 2, centerY - size / 2, centerX - size / 2, centerY + size / 2 + 3)
    end
end

function Game.drawGameOver()
    local sw, sh = love.graphics.getDimensions()

    -- Semi-transparent overlay
    love.graphics.setColor(0, 0, 0, 0.7)
    love.graphics.rectangle("fill", 0, 0, sw, sh)

    -- Message box
    local boxWidth = 500
    local boxHeight = 300
    local boxX = sw / 2 - boxWidth / 2
    local boxY = sh / 2 - boxHeight / 2

    love.graphics.setColor(colors.uiBackground)
    love.graphics.rectangle("fill", boxX, boxY, boxWidth, boxHeight, 10, 10)

    -- Message
    love.graphics.setFont(Fonts.large)
    if Game.state == "won" then
        love.graphics.setColor(colors.win)
    else
        love.graphics.setColor(colors.lose)
    end
    local title = Game.state == "won" and "YOU WIN!" or "GAME OVER"
    love.graphics.printf(title, boxX, boxY + 50, boxWidth, "center")

    -- Time
    love.graphics.setFont(Fonts.normal)
    love.graphics.setColor(colors.text)
    local timeText = string.format("Time: %d seconds", math.floor(Game.timer))
    love.graphics.printf(timeText, boxX, boxY + 120, boxWidth, "center")

    -- New highscore message
    if Game.state == "won" and Game.isNewHighscore then
        love.graphics.setFont(Fonts.small)
        love.graphics.setColor(colors.win)
        love.graphics.printf("NEW PERSONAL BEST!", boxX, boxY + 160, boxWidth, "center")
    end

    -- Buttons
    local buttonWidth = 200
    local buttonHeight = 50
    local spacing = 20
    local buttonsY = boxY + boxHeight - 80

    -- Restart button
    local restartX = boxX + boxWidth / 2 - buttonWidth - spacing / 2
    if Game.gameOverHoverButton == "restart" then
        love.graphics.setColor(colors.cellHover)
    else
        love.graphics.setColor(colors.cellUnrevealed)
    end
    love.graphics.rectangle("fill", restartX, buttonsY, buttonWidth, buttonHeight, 8, 8)

    love.graphics.setFont(Fonts.normal)
    love.graphics.setColor(colors.text)
    love.graphics.printf("Restart", restartX, buttonsY + 12, buttonWidth, "center")

    -- Menu button
    local menuX = boxX + boxWidth / 2 + spacing / 2
    if Game.gameOverHoverButton == "menu" then
        love.graphics.setColor(colors.cellHover)
    else
        love.graphics.setColor(colors.cellUnrevealed)
    end
    love.graphics.rectangle("fill", menuX, buttonsY, buttonWidth, buttonHeight, 8, 8)

    love.graphics.setFont(Fonts.normal)
    love.graphics.setColor(colors.text)
    love.graphics.printf("Menu", menuX, buttonsY + 12, buttonWidth, "center")
end

function Game.mousepressed(x, y, button)
    -- Handle game over screen button clicks
    if (Game.state == "won" or Game.state == "lost") and button == 1 then
        if Game.gameOverHoverButton == "restart" then
            Game.load(Game.difficulty)
            return
        elseif Game.gameOverHoverButton == "menu" then
            return "menu"
        end
        return
    end

    if Game.state ~= "playing" then return end

    -- Handle UI button clicks
    if button == 1 and Game.uiHoverButton then
        if Game.uiHoverButton == "restart" then
            Game.load(Game.difficulty)
            return
        elseif Game.uiHoverButton == "menu" then
            return "menu"
        end
    end

    local cellX = math.floor((x - Game.offsetX) / Game.cellSize) + 1
    local cellY = math.floor((y - Game.offsetY) / Game.cellSize) + 1

    if not Game.board:isValid(cellX, cellY) then return end

    if button == 1 then
        -- Left click - reveal or chord
        local cell = Game.board.cells[cellY][cellX]
        if cell.isRevealed and cell.adjacentMines > 0 then
            -- Chord reveal
            if Game.board:chordReveal(cellX, cellY) then
                Game.state = "lost"
                -- Create sequential explosions based on distance from center
                local mines = {}
                for y = 1, Game.board.height do
                    for x = 1, Game.board.width do
                        if Game.board.cells[y][x].isMine then
                            local dist = math.sqrt((x - cellX)^2 + (y - cellY)^2)
                            table.insert(mines, {x = x, y = y, dist = dist})
                        end
                    end
                end

                -- Sort by distance
                table.sort(mines, function(a, b) return a.dist < b.dist end)

                -- Schedule explosions with delays
                for i, mine in ipairs(mines) do
                    local delay = (i - 1) * 0.08
                    if delay == 0 then
                        Game.createExplosion(mine.x, mine.y)
                    else
                        Game.scheduleExplosion(mine.x, mine.y, delay)
                    end
                end

                Game.board:revealAllMines()
            elseif Game.board:checkWin() then
                Game.state = "won"
                Game.isNewHighscore = Highscores.checkAndUpdate(Game.difficulty.name, Game.timer)
            end
        else
            -- Normal reveal
            if Game.board:revealCell(cellX, cellY) then
                Game.state = "lost"
                -- Create explosion at the clicked mine immediately
                Game.createExplosion(cellX, cellY)

                -- Create sequential explosions for other mines based on distance
                local mines = {}
                for y = 1, Game.board.height do
                    for x = 1, Game.board.width do
                        if Game.board.cells[y][x].isMine and (x ~= cellX or y ~= cellY) then
                            local dist = math.sqrt((x - cellX)^2 + (y - cellY)^2)
                            table.insert(mines, {x = x, y = y, dist = dist})
                        end
                    end
                end

                -- Sort by distance
                table.sort(mines, function(a, b) return a.dist < b.dist end)

                -- Schedule explosions with delays
                for i, mine in ipairs(mines) do
                    local delay = i * 0.08
                    Game.scheduleExplosion(mine.x, mine.y, delay)
                end

                Game.board:revealAllMines()
            elseif Game.board:checkWin() then
                Game.state = "won"
                Game.isNewHighscore = Highscores.checkAndUpdate(Game.difficulty.name, Game.timer)
            end
        end
    elseif button == 2 then
        -- Right click - flag
        Game.board:toggleFlag(cellX, cellY)
    end
end

function Game.keypressed(key)
    if key == "r" then
        Game.load(Game.difficulty)
    elseif key == "escape" then
        return "menu"
    end
    return nil
end

return Game
