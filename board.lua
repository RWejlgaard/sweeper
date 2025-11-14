local Board = {}
Board.__index = Board

function Board.new(width, height, mineCount)
    local self = setmetatable({}, Board)
    self.width = width
    self.height = height
    self.mineCount = mineCount
    self.cells = {}
    self.firstClick = true

    -- Initialize cells
    for y = 1, height do
        self.cells[y] = {}
        for x = 1, width do
            self.cells[y][x] = {
                isMine = false,
                isRevealed = false,
                isFlagged = false,
                adjacentMines = 0
            }
        end
    end

    return self
end

function Board:placeMines(excludeX, excludeY)
    local minesPlaced = 0
    local positions = {}

    -- Create list of all valid positions (excluding first click and neighbors)
    for y = 1, self.height do
        for x = 1, self.width do
            local isExcluded = false

            -- Exclude first click position and its neighbors
            if excludeX and excludeY then
                for dy = -1, 1 do
                    for dx = -1, 1 do
                        if x == excludeX + dx and y == excludeY + dy then
                            isExcluded = true
                            break
                        end
                    end
                    if isExcluded then break end
                end
            end

            if not isExcluded then
                table.insert(positions, {x = x, y = y})
            end
        end
    end

    -- Randomly place mines
    while minesPlaced < self.mineCount and #positions > 0 do
        local index = love.math.random(1, #positions)
        local pos = table.remove(positions, index)
        self.cells[pos.y][pos.x].isMine = true
        minesPlaced = minesPlaced + 1
    end

    -- Calculate adjacent mine counts
    for y = 1, self.height do
        for x = 1, self.width do
            if not self.cells[y][x].isMine then
                self.cells[y][x].adjacentMines = self:countAdjacentMines(x, y)
            end
        end
    end

    self.firstClick = false
end

function Board:countAdjacentMines(x, y)
    local count = 0
    for dy = -1, 1 do
        for dx = -1, 1 do
            if dx ~= 0 or dy ~= 0 then
                local nx, ny = x + dx, y + dy
                if self:isValid(nx, ny) and self.cells[ny][nx].isMine then
                    count = count + 1
                end
            end
        end
    end
    return count
end

function Board:isValid(x, y)
    return x >= 1 and x <= self.width and y >= 1 and y <= self.height
end

function Board:revealCell(x, y)
    if not self:isValid(x, y) then return false end

    local cell = self.cells[y][x]
    if cell.isRevealed or cell.isFlagged then return false end

    -- Place mines on first click
    if self.firstClick then
        self:placeMines(x, y)
    end

    cell.isRevealed = true

    -- If it's a mine, game over
    if cell.isMine then
        return true -- Hit a mine
    end

    -- If no adjacent mines, reveal neighbors recursively
    if cell.adjacentMines == 0 then
        for dy = -1, 1 do
            for dx = -1, 1 do
                if dx ~= 0 or dy ~= 0 then
                    self:revealCell(x + dx, y + dy)
                end
            end
        end
    end

    return false -- Safe cell
end

function Board:toggleFlag(x, y)
    if not self:isValid(x, y) then return end

    local cell = self.cells[y][x]
    if cell.isRevealed then return end

    cell.isFlagged = not cell.isFlagged
end

function Board:chordReveal(x, y)
    if not self:isValid(x, y) then return false end

    local cell = self.cells[y][x]
    if not cell.isRevealed or cell.adjacentMines == 0 then return false end

    -- Count adjacent flags
    local flagCount = 0
    for dy = -1, 1 do
        for dx = -1, 1 do
            if dx ~= 0 or dy ~= 0 then
                local nx, ny = x + dx, y + dy
                if self:isValid(nx, ny) and self.cells[ny][nx].isFlagged then
                    flagCount = flagCount + 1
                end
            end
        end
    end

    -- Only chord if flag count matches adjacent mines
    if flagCount == cell.adjacentMines then
        local hitMine = false
        for dy = -1, 1 do
            for dx = -1, 1 do
                if dx ~= 0 or dy ~= 0 then
                    local nx, ny = x + dx, y + dy
                    if self:isValid(nx, ny) and not self.cells[ny][nx].isFlagged then
                        if self:revealCell(nx, ny) then
                            hitMine = true
                        end
                    end
                end
            end
        end
        return hitMine
    end

    return false
end

function Board:checkWin()
    for y = 1, self.height do
        for x = 1, self.width do
            local cell = self.cells[y][x]
            -- If any non-mine cell is not revealed, game is not won
            if not cell.isMine and not cell.isRevealed then
                return false
            end
        end
    end
    return true
end

function Board:revealAllMines()
    for y = 1, self.height do
        for x = 1, self.width do
            if self.cells[y][x].isMine then
                self.cells[y][x].isRevealed = true
            end
        end
    end
end

function Board:getFlagCount()
    local count = 0
    for y = 1, self.height do
        for x = 1, self.width do
            if self.cells[y][x].isFlagged then
                count = count + 1
            end
        end
    end
    return count
end

return Board
