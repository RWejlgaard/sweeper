local Highscores = require("highscores")

local Menu = {}

local difficulties = {
    {name = "Easy", width = 9, height = 9, mines = 10},
    {name = "Medium", width = 16, height = 16, mines = 40},
    {name = "Hard", width = 30, height = 16, mines = 99},
    {name = "Custom", width = 16, height = 16, mines = 40, isCustom = true}
}

local selectedIndex = 1
local buttonHoverIndex = 0
local showCustomDialog = false
local customHoverButton = nil
local customInputs = {
    width = "16",
    height = "16",
    mines = "40",
    activeInput = nil  -- "width", "height", "mines", or nil
}
local validationError = nil
local cachedHighscores = nil  -- Cache highscores to avoid reading file on every frame

-- Dark theme colors
local colors = {
    background = {0.1, 0.1, 0.1},
    text = {0.9, 0.9, 0.9},
    buttonNormal = {0.2, 0.2, 0.2},
    buttonHover = {0.3, 0.3, 0.35},
    buttonSelected = {0.25, 0.35, 0.45},
    accent = {0.4, 0.6, 0.8}
}

function Menu.load()
    selectedIndex = 1
    buttonHoverIndex = 0
    showCustomDialog = false
    customHoverButton = nil
    customInputs.activeInput = nil
    validationError = nil
    -- Reload highscores from file when returning to menu
    cachedHighscores = Highscores.load()
end

function Menu.update(dt)
    local mx, my = love.mouse.getPosition()
    local sw, sh = love.graphics.getDimensions()

    if showCustomDialog then
        -- Update custom dialog hover
        local boxWidth = 500
        local boxHeight = 400
        local boxX = sw / 2 - boxWidth / 2
        local boxY = sh / 2 - boxHeight / 2

        customHoverButton = nil

        -- Check input field hovers
        local inputWidth = 300
        local inputHeight = 40
        local inputX = boxX + (boxWidth - inputWidth) / 2

        local inputs = {
            {name = "width", y = boxY + 120},
            {name = "height", y = boxY + 200},
            {name = "mines", y = boxY + 280}
        }

        for _, input in ipairs(inputs) do
            if mx >= inputX and mx <= inputX + inputWidth and
               my >= input.y and my <= input.y + inputHeight then
                customHoverButton = input.name .. "_input"
                break
            end
        end

        -- Check action buttons
        local buttonWidth = 180
        local buttonHeight = 50
        local spacing = 20
        local buttonsY = boxY + boxHeight - 70

        local startX = boxX + (boxWidth - buttonWidth * 2 - spacing) / 2
        if mx >= startX and mx <= startX + buttonWidth and
           my >= buttonsY and my <= buttonsY + buttonHeight then
            customHoverButton = "start"
        elseif mx >= startX + buttonWidth + spacing and mx <= startX + buttonWidth * 2 + spacing and
               my >= buttonsY and my <= buttonsY + buttonHeight then
            customHoverButton = "cancel"
        end
    else
        -- Main menu hover detection
        buttonHoverIndex = 0
        local buttonWidth = 300
        local buttonHeight = 60
        local spacing = 20
        local startY = sh / 2 - (#difficulties * (buttonHeight + spacing)) / 2

        for i = 1, #difficulties do
            local buttonX = sw / 2 - buttonWidth / 2
            local buttonY = startY + (i - 1) * (buttonHeight + spacing)

            if mx >= buttonX and mx <= buttonX + buttonWidth and
               my >= buttonY and my <= buttonY + buttonHeight then
                buttonHoverIndex = i
                break
            end
        end
    end
end

function Menu.draw()
    local sw, sh = love.graphics.getDimensions()

    -- Background
    love.graphics.setColor(colors.background)
    love.graphics.rectangle("fill", 0, 0, sw, sh)

    if showCustomDialog then
        Menu.drawCustomDialog(sw, sh)
    else
        -- Difficulty buttons
        local buttonWidth = 300
        local buttonHeight = 60
        local spacing = 20
        local startY = sh / 2 - (#difficulties * (buttonHeight + spacing)) / 2

        for i, diff in ipairs(difficulties) do
            local buttonX = sw / 2 - buttonWidth / 2
            local buttonY = startY + (i - 1) * (buttonHeight + spacing)

            -- Button background
            if buttonHoverIndex == i then
                love.graphics.setColor(colors.buttonHover)
            else
                love.graphics.setColor(colors.buttonNormal)
            end
            love.graphics.rectangle("fill", buttonX, buttonY, buttonWidth, buttonHeight, 8, 8)

            -- Button border for hover
            if buttonHoverIndex == i then
                love.graphics.setColor(colors.accent)
                love.graphics.setLineWidth(2)
                love.graphics.rectangle("line", buttonX, buttonY, buttonWidth, buttonHeight, 8, 8)
            end

            -- Button text
            love.graphics.setColor(colors.text)
            love.graphics.setFont(Fonts.small)
            local text
            if diff.isCustom then
                text = diff.name
            else
                text = diff.name .. "\n" .. diff.width .. "x" .. diff.height .. " • " .. diff.mines .. " mines"
            end
            love.graphics.printf(text, buttonX, buttonY + (diff.isCustom and 18 or 10), buttonWidth, "center")

            -- Display best time next to button (only for non-custom difficulties)
            if not diff.isCustom then
                -- Use cached highscores if available, otherwise load them
                if not cachedHighscores then
                    cachedHighscores = Highscores.load()
                end
                local bestTime = cachedHighscores[diff.name]
                if bestTime then
                    local bestTimeStr = Highscores.formatTime(bestTime)
                    love.graphics.setFont(Fonts.small)
                    love.graphics.setColor(colors.accent)
                    love.graphics.print("Best: " .. bestTimeStr, buttonX + buttonWidth + 20, buttonY + buttonHeight / 2 - 10)
                end
            end
        end

        -- Instructions
        love.graphics.setColor(0.5, 0.5, 0.5)
        love.graphics.setFont(Fonts.tiny)
        love.graphics.printf("Click to select difficulty", 0, sh - 60, sw, "center")
    end
end

function Menu.drawCustomDialog(sw, sh)
    -- Semi-transparent overlay
    love.graphics.setColor(0, 0, 0, 0.7)
    love.graphics.rectangle("fill", 0, 0, sw, sh)

    -- Dialog box
    local boxWidth = 500
    local boxHeight = 400
    local boxX = sw / 2 - boxWidth / 2
    local boxY = sh / 2 - boxHeight / 2

    love.graphics.setColor(colors.buttonNormal)
    love.graphics.rectangle("fill", boxX, boxY, boxWidth, boxHeight, 10, 10)

    -- Title
    love.graphics.setFont(Fonts.large)
    love.graphics.setColor(colors.accent)
    love.graphics.printf("Custom Game", boxX, boxY + 30, boxWidth, "center")

    -- Input fields
    local inputWidth = 300
    local inputHeight = 40
    local inputX = boxX + (boxWidth - inputWidth) / 2

    local inputs = {
        {name = "width", label = "Width:", y = boxY + 120},
        {name = "height", label = "Height:", y = boxY + 200},
        {name = "mines", label = "Mines:", y = boxY + 280}
    }

    love.graphics.setFont(Fonts.normal)
    for _, input in ipairs(inputs) do
        -- Label
        love.graphics.setColor(colors.text)
        love.graphics.print(input.label, inputX, input.y - 30)

        -- Input box
        local isHovered = customHoverButton == input.name .. "_input"
        local isActive = customInputs.activeInput == input.name

        if isActive then
            love.graphics.setColor(colors.buttonHover)
        elseif isHovered then
            love.graphics.setColor(colors.buttonHover)
        else
            love.graphics.setColor(colors.buttonNormal)
        end
        love.graphics.rectangle("fill", inputX, input.y, inputWidth, inputHeight, 5, 5)

        -- Border for active input
        if isActive then
            love.graphics.setColor(colors.accent)
            love.graphics.setLineWidth(2)
            love.graphics.rectangle("line", inputX, input.y, inputWidth, inputHeight, 5, 5)
        end

        -- Input text
        love.graphics.setColor(colors.text)
        local displayText = customInputs[input.name]
        if isActive then
            displayText = displayText .. "|"  -- Cursor
        end
        love.graphics.print(displayText, inputX + 10, input.y + 8)
    end

    -- Validation error message
    if validationError then
        love.graphics.setFont(Fonts.small)
        love.graphics.setColor(0.9, 0.3, 0.3)
        love.graphics.printf(validationError, boxX, boxY + boxHeight - 130, boxWidth, "center")
    end

    -- Action buttons
    local buttonWidth = 180
    local buttonHeight = 50
    local spacing = 20
    local buttonsY = boxY + boxHeight - 70

    local startX = boxX + (boxWidth - buttonWidth * 2 - spacing) / 2

    -- Start button
    if customHoverButton == "start" then
        love.graphics.setColor(colors.buttonHover)
    else
        love.graphics.setColor(colors.buttonNormal)
    end
    love.graphics.rectangle("fill", startX, buttonsY, buttonWidth, buttonHeight, 8, 8)
    love.graphics.setColor(colors.text)
    love.graphics.printf("Start", startX, buttonsY + 13, buttonWidth, "center")

    -- Cancel button
    if customHoverButton == "cancel" then
        love.graphics.setColor(colors.buttonHover)
    else
        love.graphics.setColor(colors.buttonNormal)
    end
    love.graphics.rectangle("fill", startX + buttonWidth + spacing, buttonsY, buttonWidth, buttonHeight, 8, 8)
    love.graphics.setColor(colors.text)
    love.graphics.printf("Cancel", startX + buttonWidth + spacing, buttonsY + 13, buttonWidth, "center")
end

function Menu.mousepressed(x, y, button)
    if button ~= 1 then return nil end

    if showCustomDialog then
        -- Handle custom dialog clicks
        if customHoverButton == "start" then
            -- Validate and start custom game
            validationError = nil
            local w = tonumber(customInputs.width)
            local h = tonumber(customInputs.height)
            local m = tonumber(customInputs.mines)

            -- Check if values are valid numbers
            if not w or not h or not m then
                validationError = "Please enter valid numbers"
            elseif w < 5 or w > 50 or h < 5 or h > 50 then
                validationError = "Width and height must be 5-50"
            elseif m < 1 or m >= (w * h) then
                validationError = "Mines must be 1 to " .. (w * h - 1)
            else
                -- Valid input
                showCustomDialog = false
                customInputs.activeInput = nil
                validationError = nil
                return {name = "Custom", width = math.floor(w), height = math.floor(h), mines = math.floor(m)}
            end
        elseif customHoverButton == "cancel" then
            showCustomDialog = false
            customInputs.activeInput = nil
        elseif customHoverButton and customHoverButton:match("_input$") then
            -- Activate input field
            local inputName = customHoverButton:gsub("_input$", "")
            customInputs.activeInput = inputName
        else
            -- Clicked outside, deactivate input
            customInputs.activeInput = nil
        end
    else
        -- Handle main menu clicks
        if buttonHoverIndex > 0 then
            local diff = difficulties[buttonHoverIndex]
            if diff.isCustom then
                showCustomDialog = true
                customInputs.activeInput = nil
            else
                return diff
            end
        end
    end
    return nil
end

function Menu.keypressed(key)
    if showCustomDialog and customInputs.activeInput then
        -- Handle text input for custom dialog
        if key == "backspace" then
            local input = customInputs[customInputs.activeInput]
            customInputs[customInputs.activeInput] = input:sub(1, -2)
        elseif key == "return" or key == "tab" then
            -- Move to next input
            if customInputs.activeInput == "width" then
                customInputs.activeInput = "height"
            elseif customInputs.activeInput == "height" then
                customInputs.activeInput = "mines"
            else
                customInputs.activeInput = nil
            end
        elseif key == "escape" then
            customInputs.activeInput = nil
        end
    elseif key == "escape" then
        if showCustomDialog then
            showCustomDialog = false
            customInputs.activeInput = nil
        else
            love.event.quit()
        end
    end
end

function Menu.textinput(text)
    if showCustomDialog and customInputs.activeInput then
        -- Only allow digits
        if text:match("^%d$") then
            local currentValue = customInputs[customInputs.activeInput]
            -- Limit length to reasonable numbers
            if #currentValue < 3 then
                customInputs[customInputs.activeInput] = currentValue .. text
            end
        end
    end
end

return Menu
