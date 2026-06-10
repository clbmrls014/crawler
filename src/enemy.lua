local Combat = require("src.combat")
local C      = require("src.constants")

local Enemy = {}
Enemy.__index = Enemy

-- ── Movement strategies ──────────────────────────────────────────────────────

local Moves = {}

local function shuffle(t)
    for i = #t, 2, -1 do
        local j = love.math.random(i)
        t[i], t[j] = t[j], t[i]
    end
end

-- Wanders randomly each turn.
function Moves.random(self, map, player)
    local dirs = {{0,-1},{0,1},{-1,0},{1,0}}
    shuffle(dirs)
    for _, d in ipairs(dirs) do
        if self:_tryMove(d[1], d[2], map, player) then return end
    end
end

-- Moves one step toward the player each turn.
function Moves.hunt(self, map, player)
    local dx = player.x - self.x
    local dy = player.y - self.y
    local sx = dx == 0 and 0 or (dx > 0 and 1 or -1)
    local sy = dy == 0 and 0 or (dy > 0 and 1 or -1)
    -- Prefer the axis with greater distance; fallback to secondary and reverses.
    local steps
    if math.abs(dx) >= math.abs(dy) then
        steps = {{sx,0},{0,sy},{-sx,0},{0,-sy}}
    else
        steps = {{0,sy},{sx,0},{0,-sy},{-sx,0}}
    end
    for _, s in ipairs(steps) do
        if (s[1] ~= 0 or s[2] ~= 0) then
            if self:_tryMove(s[1], s[2], map, player) then return end
        end
    end
end

-- Wanders with momentum: continues last direction unless blocked, then picks a new one.
function Moves.explore(self, map, player)
    if (self.lastDx ~= 0 or self.lastDy ~= 0)
       and self:_tryMove(self.lastDx, self.lastDy, map, player) then
        return
    end
    local dirs = {{0,-1},{0,1},{-1,0},{1,0}}
    shuffle(dirs)
    for _, d in ipairs(dirs) do
        if self:_tryMove(d[1], d[2], map, player) then return end
    end
end

-- ── Enemy definitions ────────────────────────────────────────────────────────

local Defs = {
    rat    = require("src.enemies.rat"),
    goblin = require("src.enemies.goblin"),
    shade  = require("src.enemies.shade"),
}

local DefNames = {"rat", "goblin", "shade"}

-- ── Constructor ──────────────────────────────────────────────────────────────

local function roll(lo, hi)
    return lo + love.math.random(0, math.max(0, hi - lo))
end

function Enemy.new(x, y, defName)
    local def = Defs[defName]
    assert(def, "Unknown enemy type: " .. tostring(defName))
    return setmetatable({
        x        = x,
        y        = y,
        name     = def.name,
        glyph    = def.glyph,
        color    = def.color,
        movement   = def.movement,
        aggressive = def.aggressive ~= false,
        lastDx     = 0,
        lastDy   = 0,
        bumpAnim = nil,
        stats    = {
            hp  = roll(def.hp[1],  def.hp[2]),
            str = roll(def.str[1], def.str[2]),
            dex = roll(def.dex[1], def.dex[2]),
            wis = roll(def.wis[1], def.wis[2]),
            int = roll(def.int[1], def.int[2]),
            per = roll(def.per[1], def.per[2]),
        },
    }, Enemy)
end

-- ── Internal move/attack ─────────────────────────────────────────────────────

-- Returns true if the step was taken (moved or attacked).
function Enemy:_tryMove(dx, dy, map, player)
    local nx = self.x + dx
    local ny = self.y + dy
    if not map.isWalkable(nx, ny) then return false end
    if nx == player.x and ny == player.y then
        local dmg = Combat.calcDamage(self)
        player.stats.hp = player.stats.hp - dmg
        self._attackedFor = dmg
        self.lastDx, self.lastDy = dx, dy
        self.bumpAnim = { dx=dx, dy=dy, t=0, duration=C.BUMP_DURATION }
        return true
    end
    self.x, self.y   = nx, ny
    self.lastDx, self.lastDy = dx, dy
    return true
end

-- ── Turn ─────────────────────────────────────────────────────────────────────

function Enemy:takeTurn(map, player)
    self._attackedFor = nil
    local movement = self.movement
    if self.aggressive and (player.invisible or 0) <= 0 then
        local dist = math.max(math.abs(player.x - self.x), math.abs(player.y - self.y))
        if dist <= self.stats.per * 2
           and map.losAt(self.x, self.y, player.x, player.y) then
            movement = "hunt"
        end
    end
    local fn = Moves[movement]
    if fn then fn(self, map, player) end
end

-- ── Spawning ─────────────────────────────────────────────────────────────────

function Enemy.spawnForFloor(map, floor)
    local count = 2 + floor
    local list  = {}
    local used  = {}

    local function key(x, y) return y * (map.COLS + 1) + x end

    -- Avoid spawning on exit tile.
    used[key(map.exit.x, map.exit.y)] = true

    -- Only spawn in rooms after the first (start room).
    local spawnRooms = {}
    for i = 2, #map.rooms do spawnRooms[#spawnRooms+1] = map.rooms[i] end
    if #spawnRooms == 0 then spawnRooms = map.rooms end

    for _ = 1, count do
        local room = spawnRooms[love.math.random(#spawnRooms)]
        for _ = 1, 20 do
            local x = love.math.random(room.x1, room.x2)
            local y = love.math.random(room.y1, room.y2)
            local k = key(x, y)
            if not map.wallAt(x, y) and not used[k] then
                used[k] = true
                local defName = DefNames[love.math.random(#DefNames)]
                list[#list+1] = Enemy.new(x, y, defName)
                break
            end
        end
    end

    return list
end

return Enemy
