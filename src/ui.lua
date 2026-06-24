local C  = require("src.constants")
local UI = {}

local TILE = C.TILE

local function drawTiles(map)
    for y = 1, map.ROWS do
        for x = 1, map.COLS do
            local vis = map.visibleAt(x, y)
            local exp = not vis and map.exploredAt(x, y)
            if vis or exp then
                if map.wallAt(x, y) then
                    love.graphics.setColor(vis and 0.6 or 0.22,
                                           vis and 0.3 or 0.11,
                                           vis and 0.1 or 0.04)
                else
                    love.graphics.setColor(vis and 0.15 or 0.06,
                                           vis and 0.15 or 0.06,
                                           vis and 0.2  or 0.09)
                end
                love.graphics.rectangle("fill", (x-1)*TILE, (y-1)*TILE, TILE, TILE)
            end
        end
    end
end

local function drawExit(map)
    if map.exploredAt(map.exit.x, map.exit.y) then
        local ex  = (map.exit.x - 1) * TILE
        local ey  = (map.exit.y - 1) * TILE
        local vis = map.visibleAt(map.exit.x, map.exit.y)
        love.graphics.setColor(vis and 1 or 0.4, vis and 0.85 or 0.34, vis and 0.1 or 0.04)
        love.graphics.rectangle("fill", ex + 4, ey + 4, TILE - 8, TILE - 8)
        love.graphics.setColor(0.08, 0.08, 0.08)
        love.graphics.printf(">", ex, ey + 4, TILE, "center")
    end
end

local TRAIL_COLORS = {
    default   = { 0.25, 0.85, 0.85 },
    ["throw knife"] = { 0.95, 0.85, 0.2 },
}

local function drawTrails(player)
    local pp = 4
    for _, ab in ipairs(player.abilities) do
        if ab.trail then
            local dur   = ab.def.trailDuration or 0.55
            local color = TRAIL_COLORS[ab.def.name] or TRAIL_COLORS.default
            for _, tile in ipairs(ab.trail) do
                local alpha = (tile.t / dur) * 0.75
                love.graphics.setColor(color[1], color[2], color[3], alpha)
                love.graphics.rectangle("fill",
                    (tile.x - 1) * TILE + pp,
                    (tile.y - 1) * TILE + pp,
                    TILE - pp * 2,
                    TILE - pp * 2
                )
            end
        end
    end
end

local function drawEnemies(map, enemies)
    local font      = love.graphics.getFont()
    local glyphOffY = math.floor((TILE - font:getHeight()) * 0.5)
    local pp        = 4
    for _, e in ipairs(enemies) do
        if map.visibleAt(e.x, e.y) then
            local bx, by = 0, 0
            if e.bumpAnim then
                local offset = math.sin(e.bumpAnim.t / e.bumpAnim.duration * math.pi) * 8
                bx = e.bumpAnim.dx * offset
                by = e.bumpAnim.dy * offset
            end
            love.graphics.setColor(e.color)
            love.graphics.rectangle("fill",
                (e.x-1)*TILE + pp + bx, (e.y-1)*TILE + pp + by,
                TILE - pp*2, TILE - pp*2)
            love.graphics.setColor(0.05, 0.05, 0.05)
            love.graphics.printf(e.glyph,
                (e.x-1)*TILE + bx, (e.y-1)*TILE + glyphOffY + by, TILE, "center")
        end
    end
end

local function drawPlayer(player)
    local pp  = 4
    local pox, poy = 0, 0
    if player.bumpAnim then
        local offset = math.sin(player.bumpAnim.t / player.bumpAnim.duration * math.pi) * 8
        pox = player.bumpAnim.dx * offset
        poy = player.bumpAnim.dy * offset
    end

    local alpha = (player.invisible or 0) > 0 and 0.3 or 1.0
    love.graphics.setColor(0.9, 0.9, 0.9, alpha)
    love.graphics.rectangle("fill",
        (player.x-1)*TILE + pp + pox,
        (player.y-1)*TILE + pp + poy,
        TILE - pp*2,
        TILE - pp*2
    )

    if player.lastDx ~= 0 or player.lastDy ~= 0 then
        local cx = (player.x - 1) * TILE + TILE * 0.5 + pox
        local cy = (player.y - 1) * TILE + TILE * 0.5 + poy
        local s  = 4
        local dx, dy = player.lastDx, player.lastDy
        local tx, ty = cx + dx * s,          cy + dy * s
        local bx, by = cx - dx * (s * 0.5),  cy - dy * (s * 0.5)
        local px, py = -dy * (s * 0.5),       dx * (s * 0.5)
        love.graphics.setColor(0.15, 0.15, 0.2, alpha)
        love.graphics.polygon("fill", tx, ty, bx + px, by + py, bx - px, by - py)
    end
end

local function drawItems(map, items)
    if not items then return end
    local font      = love.graphics.getFont()
    local glyphOffY = math.floor((TILE - font:getHeight()) * 0.5)
    for _, item in ipairs(items) do
        local vis = map.visibleAt(item.x, item.y)
        local exp = not vis and map.exploredAt(item.x, item.y)
        if vis or exp then
            local r, g, b = item.color[1], item.color[2], item.color[3]
            local alpha   = vis and 1.0 or 0.35
            love.graphics.setColor(r * 0.3, g * 0.3, b * 0.3, alpha)
            love.graphics.rectangle("fill",
                (item.x - 1) * TILE + 6,
                (item.y - 1) * TILE + 6,
                TILE - 12, TILE - 12)
            love.graphics.setColor(r, g, b, alpha)
            love.graphics.printf(item.glyph,
                (item.x - 1) * TILE,
                (item.y - 1) * TILE + glyphOffY,
                TILE, "center")
        end
    end
end

local DIRS = { {0,-1}, {0,1}, {-1,0}, {1,0} }

local function drawDirectionPrompt(player, abilities, pendingSlot)
    if not pendingSlot then return end
    for _, d in ipairs(DIRS) do
        local tx = (player.x + d[1] - 1) * TILE
        local ty = (player.y + d[2] - 1) * TILE
        love.graphics.setColor(0.3, 0.7, 1.0, 0.18)
        love.graphics.rectangle("fill", tx, ty, TILE, TILE)
        -- small triangle pointing outward from player centre into adjacent tile
        local cx  = tx + TILE * 0.5
        local cy  = ty + TILE * 0.5
        local s   = 5
        local fdx, fdy = d[1], d[2]
        love.graphics.setColor(0.3, 0.7, 1.0, 0.75)
        love.graphics.polygon("fill",
            cx + fdx * s,                      cy + fdy * s,
            cx - fdx * s + (-fdy * s * 0.6),   cy - fdy * s + ( fdx * s * 0.6),
            cx - fdx * s - (-fdy * s * 0.6),   cy - fdy * s - ( fdx * s * 0.6))
    end
end

local function drawDamageNumbers(dmgNumbers)
    for _, dn in ipairs(dmgNumbers) do
        local progress = 1 - dn.t / dn.duration
        local nx = (dn.tx - 1) * TILE
        local ny = (dn.ty - 1) * TILE - 4 - progress * 20
        love.graphics.setColor(0.95, 0.15, 0.15, dn.t / dn.duration)
        love.graphics.printf("-" .. dn.value, nx, ny, TILE, "center")
    end
end

local function drawSidebar(player, floor, log, pendingSlot)
    local font  = love.graphics.getFont()
    local lineH = font:getHeight() + 3
    local padX  = 10
    local sx    = C.MAP_W + padX
    local sy    = 8

    -- background
    love.graphics.setColor(0.04, 0.04, 0.06)
    love.graphics.rectangle("fill", C.MAP_W, 0, C.SIDEBAR_W, C.MAP_H)
    -- left border
    love.graphics.setColor(0.18, 0.18, 0.22)
    love.graphics.line(C.MAP_W, 0, C.MAP_W, C.MAP_H)

    local function separator()
        sy = sy + 4
        love.graphics.setColor(0.18, 0.18, 0.22)
        love.graphics.line(C.MAP_W + 6, sy, C.MAP_W + C.SIDEBAR_W - 6, sy)
        sy = sy + 7
    end

    -- floor
    love.graphics.setColor(0.55, 0.55, 0.6)
    love.graphics.print("FLOOR  " .. floor, sx, sy)
    sy = sy + lineH

    separator()

    -- stats
    local s = player.stats
    local statRows = {
        { "HP ",  s.hp,  {0.85, 0.3,  0.3 } },
        { "STR",  s.str, {0.75, 0.75, 0.75} },
        { "DEX",  s.dex, {0.75, 0.75, 0.75} },
        { "WIS",  s.wis, {0.75, 0.75, 0.75} },
        { "INT",  s.int, {0.75, 0.75, 0.75} },
    }
    for _, row in ipairs(statRows) do
        love.graphics.setColor(row[3])
        love.graphics.print(row[1] .. "  " .. row[2], sx, sy)
        sy = sy + lineH
    end

    separator()

    -- inventory
    local knives = player.inventory and (player.inventory.knives or 0) or 0
    local gold   = player.inventory and (player.inventory.gold   or 0) or 0
    love.graphics.setColor(knives > 0 and {0.95, 0.85, 0.2} or {0.35, 0.35, 0.35})
    love.graphics.print("KNIVES " .. knives, sx, sy)
    sy = sy + lineH
    love.graphics.setColor(gold > 0 and {1, 0.78, 0.1} or {0.35, 0.35, 0.35})
    love.graphics.print("GOLD   " .. gold, sx, sy)
    sy = sy + lineH

    if (player.invisible or 0) > 0 then
        love.graphics.setColor(0.5, 0.85, 0.5)
        love.graphics.print("INVIS  " .. player.invisible, sx, sy)
        sy = sy + lineH
    end

    separator()

    -- abilities
    for i, ab in ipairs(player.abilities) do
        if i == pendingSlot then
            love.graphics.setColor(0.3, 0.7, 1.0)
            love.graphics.print(string.upper(ab.def.name) .. " dir?", sx, sy)
        else
            love.graphics.setColor(ab:isReady() and {0.3, 0.9, 0.9} or {0.35, 0.35, 0.35})
            love.graphics.print(ab:statusText(), sx, sy)
        end
        sy = sy + lineH
    end

    -- log
    if log and #log > 0 then
        separator()
        local wrapW = C.SIDEBAR_W - padX - 6
        for i, entry in ipairs(log) do
            if sy >= C.MAP_H - 4 then break end
            local age   = #log - i
            local alpha = math.max(0.35, 1.0 - age * 0.1)
            love.graphics.setColor(entry.color[1], entry.color[2], entry.color[3], alpha)
            love.graphics.printf(entry.text, sx, sy, wrapW, "left")
            local _, wrapped = font:getWrap(entry.text, wrapW)
            sy = sy + #wrapped * lineH
        end
    end
end

local function drawDeadOverlay(player)
    if player.stats.hp <= 0 then
        love.graphics.setColor(0, 0, 0, 0.6)
        love.graphics.rectangle("fill", 0, 0, C.MAP_W, C.MAP_H)
        love.graphics.setColor(0.85, 0.2, 0.2)
        love.graphics.printf("YOU DIED", 0, C.MAP_H * 0.4, C.MAP_W, "center")
        love.graphics.setColor(0.6, 0.6, 0.6)
        love.graphics.printf("press R to restart", 0, C.MAP_H * 0.4 + 20, C.MAP_W, "center")
    end
end

function UI.draw(map, player, floor, enemies, dmgNumbers, items, log, pendingSlot)
    love.graphics.clear(0.08, 0.08, 0.08)
    drawTiles(map)
    drawExit(map)
    drawItems(map, items)
    drawTrails(player)
    drawEnemies(map, enemies)
    drawPlayer(player)
    drawDirectionPrompt(player, player.abilities, pendingSlot)
    drawDamageNumbers(dmgNumbers)
    drawSidebar(player, floor, log, pendingSlot)
    drawDeadOverlay(player)
end

return UI
