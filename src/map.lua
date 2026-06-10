local Map = {}

Map.COLS  = 25
Map.ROWS  = 25
Map.walls = {}
Map.rooms = {}
Map.exit     = {}
Map.visible  = {}
Map.explored = {}

local function wallKey(x, y)
    return y * (Map.COLS + 1) + x
end

-- Bresenham ray; returns false if any intermediate tile is a wall.
function Map.losAt(x1, y1, x2, y2)
    local dx = math.abs(x2 - x1)
    local dy = math.abs(y2 - y1)
    local sx = x1 < x2 and 1 or -1
    local sy = y1 < y2 and 1 or -1
    local err = dx - dy
    local x, y = x1, y1
    while x ~= x2 or y ~= y2 do
        local e2 = 2 * err
        if e2 > -dy then err = err - dy; x = x + sx end
        if e2 <  dx then err = err + dx; y = y + sy end
        if (x ~= x2 or y ~= y2) and Map.walls[wallKey(x, y)] then return false end
    end
    return true
end

function Map.isWalkable(x, y)
    if x < 1 or x > Map.COLS or y < 1 or y > Map.ROWS then return false end
    return not Map.walls[wallKey(x, y)]
end

local function carveRect(x1, y1, x2, y2)
    for y = y1, y2 do
        for x = x1, x2 do
            Map.walls[wallKey(x, y)] = nil
        end
    end
end

local function roomCenter(r)
    return math.floor((r.x1 + r.x2) / 2),
           math.floor((r.y1 + r.y2) / 2)
end

local function carveCorridor(x1, y1, x2, y2)
    if love.math.random(2) == 1 then
        carveRect(math.min(x1,x2), y1, math.max(x1,x2), y1)
        carveRect(x2, math.min(y1,y2), x2, math.max(y1,y2))
    else
        carveRect(x1, math.min(y1,y2), x1, math.max(y1,y2))
        carveRect(math.min(x1,x2), y2, math.max(x1,x2), y2)
    end
end

local function overlaps(a, b, pad)
    pad = pad or 1
    return not (a.x2 + pad < b.x1 or b.x2 + pad < a.x1 or
                a.y2 + pad < b.y1 or b.y2 + pad < a.y1)
end

function Map.generate()
    Map.walls    = {}
    Map.rooms    = {}
    Map.visible  = {}
    Map.explored = {}

    for y = 1, Map.ROWS do
        for x = 1, Map.COLS do
            Map.walls[wallKey(x, y)] = true
        end
    end

    local function tryPlace(w, h)
        for _ = 1, 30 do
            local x1 = love.math.random(2, Map.COLS - w)
            local y1 = love.math.random(2, Map.ROWS - h)
            local r  = {x1=x1, y1=y1, x2=x1+w-1, y2=y1+h-1}
            local ok = true
            for _, existing in ipairs(Map.rooms) do
                if overlaps(r, existing) then ok = false; break end
            end
            if ok then
                Map.rooms[#Map.rooms + 1] = r
                carveRect(r.x1, r.y1, r.x2, r.y2)
                return true
            end
        end
        return false
    end

    for _ = 1, 2 do
        tryPlace(love.math.random(7, 9), love.math.random(5, 7))
    end
    for _ = 1, 80 do
        if #Map.rooms >= 10 then break end
        tryPlace(love.math.random(3, 5), love.math.random(3, 4))
    end

    if #Map.rooms > 1 then
        local connected   = {Map.rooms[1]}
        local unconnected = {}
        for i = 2, #Map.rooms do unconnected[#unconnected+1] = Map.rooms[i] end

        while #unconnected > 0 do
            local bestDist = math.huge
            local bestU, bestC

            for ui, ur in ipairs(unconnected) do
                local ux, uy = roomCenter(ur)
                for ci, cr in ipairs(connected) do
                    local cx, cy = roomCenter(cr)
                    local d = math.abs(ux-cx) + math.abs(uy-cy)
                    if d < bestDist then
                        bestDist = d
                        bestU, bestC = ui, ci
                    end
                end
            end

            local ux, uy = roomCenter(unconnected[bestU])
            local cx, cy = roomCenter(connected[bestC])
            carveCorridor(ux, uy, cx, cy)
            connected[#connected+1] = table.remove(unconnected, bestU)
        end
    end

    for _ = 1, 3 do
        if #Map.rooms >= 2 then
            local a = love.math.random(1, #Map.rooms)
            local b = love.math.random(1, #Map.rooms - 1)
            if b >= a then b = b + 1 end
            local ax, ay = roomCenter(Map.rooms[a])
            local bx, by = roomCenter(Map.rooms[b])
            carveCorridor(ax, ay, bx, by)
        end
    end

    -- Exit goes in the room farthest (Manhattan) from the start room.
    local sx, sy = roomCenter(Map.rooms[1])
    local best, bestDist = Map.rooms[1], -1
    for i = 2, #Map.rooms do
        local rx, ry = roomCenter(Map.rooms[i])
        local d = math.abs(rx - sx) + math.abs(ry - sy)
        if d > bestDist then bestDist = d; best = Map.rooms[i] end
    end
    Map.exit.x, Map.exit.y = roomCenter(best)
end

function Map.wallAt(x, y)
    return Map.walls[wallKey(x, y)]
end

function Map.startPos()
    return roomCenter(Map.rooms[1])
end

-- Recomputes which tiles are visible from (px, py) within radius (Chebyshev).
-- Updates Map.visible (current frame) and Map.explored (persistent).
function Map.computeFov(px, py, radius)
    Map.visible = {}
    for ry = -radius, radius do
        for rx = -radius, radius do
            if math.max(math.abs(rx), math.abs(ry)) <= radius then
                local tx, ty = px + rx, py + ry
                if tx >= 1 and tx <= Map.COLS and ty >= 1 and ty <= Map.ROWS then
                    if Map.losAt(px, py, tx, ty) then
                        local k = wallKey(tx, ty)
                        Map.visible[k]  = true
                        Map.explored[k] = true
                    end
                end
            end
        end
    end
end

function Map.visibleAt(x, y)
    return Map.visible[wallKey(x, y)]
end

function Map.exploredAt(x, y)
    return Map.explored[wallKey(x, y)]
end

return Map
