local Highscores = {}

-- Get the config directory path
local function getConfigPath()
    -- Check if we're on Windows
    local appdata = os.getenv("APPDATA")
    if appdata then
        -- Windows: use %APPDATA%/sweeper
        return appdata .. "\\sweeper"
    end

    -- Unix-like systems: use ~/.config/sweeper
    local home = os.getenv("HOME")
    if not home then
        error("Could not determine home directory")
    end

    return home .. "/.config/sweeper"
end

-- Get the path separator for the current OS
local function getPathSeparator()
    if os.getenv("APPDATA") then
        return "\\"
    else
        return "/"
    end
end

-- Get the highscores file path
local function getHighscoresFilePath()
    local sep = getPathSeparator()
    return getConfigPath() .. sep .. "highscores.json"
end

-- Ensure the config directory exists
local function ensureConfigDirExists()
    local configDir = getConfigPath()

    -- Create directory using platform-specific command
    if os.getenv("APPDATA") then
        -- Windows: use mkdir (will create parent directories automatically)
        os.execute('mkdir "' .. configDir .. '" 2>nul')
    else
        -- Unix-like: use mkdir -p
        os.execute('mkdir -p "' .. configDir .. '"')
    end
end

-- Simple JSON encoding for our highscores structure
local function encodeJSON(data)
    local result = "{\n"
    local first = true
    for key, value in pairs(data) do
        if not first then
            result = result .. ",\n"
        end
        first = false
        result = result .. '  "' .. key .. '": ' .. tostring(value)
    end
    result = result .. "\n}"
    return result
end

-- Simple JSON decoding for our highscores structure
local function decodeJSON(str)
    local data = {}
    -- Remove whitespace and braces
    str = str:gsub("^%s*{%s*", ""):gsub("%s*}%s*$", "")

    -- Parse each key-value pair
    for key, value in str:gmatch('"([^"]+)"%s*:%s*([%d.]+)') do
        data[key] = tonumber(value)
    end

    return data
end

-- Load highscores from file
function Highscores.load()
    local filePath = getHighscoresFilePath()

    -- Try to read the file
    local file = io.open(filePath, "r")
    if not file then
        -- No file exists yet, return default (no highscores)
        return {
            Easy = nil,
            Medium = nil,
            Hard = nil
        }
    end

    local content = file:read("*all")
    file:close()

    if content == "" then
        return {
            Easy = nil,
            Medium = nil,
            Hard = nil
        }
    end

    local success, data = pcall(decodeJSON, content)
    if not success then
        -- Failed to parse, return defaults
        return {
            Easy = nil,
            Medium = nil,
            Hard = nil
        }
    end

    return data
end

-- Save highscores to file
function Highscores.save(data)
    ensureConfigDirExists()

    local filePath = getHighscoresFilePath()
    local file = io.open(filePath, "w")

    if not file then
        print("Warning: Could not save highscores to " .. filePath)
        return false
    end

    local json = encodeJSON(data)
    file:write(json)
    file:close()

    return true
end

-- Get the highscore for a specific difficulty
function Highscores.get(difficultyName)
    local data = Highscores.load()
    return data[difficultyName]
end

-- Check if a time is a new highscore, and update if it is
-- Returns true if it's a new highscore, false otherwise
function Highscores.checkAndUpdate(difficultyName, time)
    -- Don't track highscores for custom games
    if difficultyName == "Custom" then
        return false
    end

    local data = Highscores.load()
    local currentBest = data[difficultyName]

    -- If no highscore exists, or new time is better (lower)
    if not currentBest or time < currentBest then
        data[difficultyName] = time
        Highscores.save(data)
        return true
    end

    return false
end

-- Format time in seconds to a nice string
function Highscores.formatTime(seconds)
    if not seconds then
        return "—"
    end

    if seconds < 60 then
        return string.format("%ds", math.floor(seconds))
    else
        local mins = math.floor(seconds / 60)
        local secs = math.floor(seconds % 60)
        return string.format("%dm %ds", mins, secs)
    end
end

return Highscores
