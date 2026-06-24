local Map    = require("src.map")
local Player = require("src.player")
local Enemy  = require("src.enemy")
local Items  = require("src.items")
local Combat = require("src.combat")
local Input  = require("src.input")
local C      = require("src.constants")

local Game = {}

Game.floor              = 1
Game.enemies            = {}
Game.items              = {}
Game.dmgNumbers         = {}
Game.log                = {}
Game.pendingAbilitySlot = nil

local LOG_MAX = 8

local function addLog(text, color)
    Game.log[#Game.log + 1] = { text = text, color = color or {0.8, 0.8, 0.8} }
    if #Game.log > LOG_MAX then table.remove(Game.log, 1) end
end

local function dirName(dx, dy)
    if dx ==  1 then return "east"  end
    if dx == -1 then return "west"  end
    if dy ==  1 then return "south" end
    if dy == -1 then return "north" end
end

local function enemyAt(x, y)
    for i, e in ipairs(Game.enemies) do
        if e.x == x and e.y == y then return i, e end
    end
end

local function spawnEnemies()
    Game.enemies = Enemy.spawnForFloor(Map, Game.floor)
end

local function spawnItems()
    local sx, sy = Map.startPos()
    Game.items = Items.spawnForFloor(Map, Game.floor, sx, sy, Game.enemies)
end

local function checkPickup()
    for i, item in ipairs(Game.items) do
        if item.x == Player.x and item.y == Player.y then
            local msg = item.onPickup(Player)
            if msg then addLog(msg, {0.75, 0.9, 0.65}) end
            table.remove(Game.items, i)
            break
        end
    end
end

local function tickEnemies()
    -- Ensure FOV reflects the player's current position before snapshotting.
    Map.computeFov(Player.x, Player.y, C.SIGHT_RADIUS)

    local wasVisible = {}
    for _, e in ipairs(Game.enemies) do
        wasVisible[e] = Map.visibleAt(e.x, e.y)
    end

    for _, e in ipairs(Game.enemies) do
        if e.stats.hp > 0 then e:takeTurn(Map, Player) end
    end

    -- Log any attacks on the player that happened from visible enemies.
    for _, e in ipairs(Game.enemies) do
        if e._attackedFor and wasVisible[e] then
            addLog("The " .. e.name .. " hits you for " .. e._attackedFor, {0.9, 0.3, 0.3})
        end
    end

    local alive = {}
    for _, e in ipairs(Game.enemies) do
        if e.stats.hp > 0 then alive[#alive+1] = e end
    end
    Game.enemies = alive

    -- Recompute FOV after enemies moved to detect who left sight.
    Map.computeFov(Player.x, Player.y, C.SIGHT_RADIUS)

    for _, e in ipairs(Game.enemies) do
        if wasVisible[e] and not Map.visibleAt(e.x, e.y) then
            local dir = dirName(e.lastDx, e.lastDy)
            addLog("The " .. e.name .. " fled " .. (dir or "away"), {0.45, 0.45, 0.5})
        end
    end
end

local function descend()
    Game.floor = Game.floor + 1
    Game.log   = {}
    Map.generate()
    Player.descend(Map.startPos())
    spawnEnemies()
    spawnItems()
    addLog("You descend to floor " .. Game.floor, {0.5, 0.7, 0.9})
end

-- Fires ability in slot and processes its result.
-- Returns true  → ability descended (caller must return immediately).
-- Returns false → ability fired normally (caller should tickEnemies).
-- Returns nil   → ability blocked by cooldown or canUse (no turn consumed).
local function applyAbility(slot)
    local result = Player.useAbility(slot, Map, Game.enemies)
    if not result then
        addLog("Can't use " .. Player.abilities[slot].def.name, {0.5, 0.5, 0.5})
        return nil
    end
    if result.descended then
        descend()
        return true
    end
    if result.wallDamage then
        local wd = result.wallDamage
        Game.dmgNumbers[#Game.dmgNumbers+1] = {
            tx=wd.tx, ty=wd.ty, value=wd.value,
            t=C.DMG_DURATION, duration=C.DMG_DURATION
        }
    end
    if result.knifeDamage then
        local kd = result.knifeDamage
        Game.dmgNumbers[#Game.dmgNumbers+1] = {
            tx=kd.tx, ty=kd.ty, value=kd.value,
            t=C.DMG_DURATION, duration=C.DMG_DURATION
        }
        local killed = false
        local alive  = {}
        for _, e in ipairs(Game.enemies) do
            if e.stats.hp > 0 then
                alive[#alive+1] = e
            elseif not killed and e.x == kd.tx and e.y == kd.ty then
                killed = true
            end
        end
        Game.enemies = alive
        if killed then
            addLog("Your knife killed the " .. kd.name, {0.9, 0.85, 0.4})
        else
            addLog("Your knife hit the " .. kd.name .. " for " .. kd.value, {0.8, 0.8, 0.8})
        end
    end
    return false
end

function Game.load()
    Map.generate()
    Player.init(Map.startPos())
    spawnEnemies()
    spawnItems()
end

function Game.keypressed(key)
    if Input.isRestart(key) then
        Game.pendingAbilitySlot = nil
        Game.floor = 1
        Game.log   = {}
        Map.generate()
        Player.init(Map.startPos())
        spawnEnemies()
        spawnItems()
        return
    end

    if Player.stats.hp <= 0 then return end

    -- Direction selection phase: player chose an ability that needs a facing direction.
    if Game.pendingAbilitySlot then
        if Input.isCancel(key) or Input.isWait(key) then
            Game.pendingAbilitySlot = nil
            return
        end
        local dx, dy = Input.directionFor(key)
        if dx ~= 0 or dy ~= 0 then
            Player.lastDx = dx
            Player.lastDy = dy
            local slot = Game.pendingAbilitySlot
            Game.pendingAbilitySlot = nil
            local r = applyAbility(slot)
            if r == nil then return end
            if r then return end
            tickEnemies()
        end
        return
    end

    if Input.isWait(key) then
        Player.wait()
        tickEnemies()
        return
    end

    local dx, dy = Input.directionFor(key)
    if dx ~= 0 or dy ~= 0 then
        local tx = Player.x + dx
        local ty = Player.y + dy
        local ei, target = enemyAt(tx, ty)
        if ei then
            Player.invisible = 0
            Player.lastDx    = dx
            Player.lastDy    = dy
            local dmg = Combat.calcDamage(Player)
            target.stats.hp = target.stats.hp - dmg
            Game.dmgNumbers[#Game.dmgNumbers+1] = {
                tx=tx, ty=ty, value=dmg, t=C.DMG_DURATION, duration=C.DMG_DURATION
            }
            Player.startBump(dx, dy)
            target.bumpAnim = { dx=-dx, dy=-dy, t=0, duration=C.BUMP_DURATION }
            if target.stats.hp <= 0 then
                addLog("You killed the " .. target.name, {0.9, 0.85, 0.4})
                table.remove(Game.enemies, ei)
            else
                addLog("You hit the " .. target.name .. " for " .. dmg, {0.8, 0.8, 0.8})
            end
            Player.tickEffects()
        else
            if Player.tryMove(dx, dy, Map) then
                descend()
                return
            else
                checkPickup()
            end
        end
        tickEnemies()
        return
    end

    local slot = Input.abilityKeys[key]
    if slot then
        local ab = Player.abilities[slot]
        if not ab then return end
        if ab.def.needsDirection and ab.cooldown == 0 then
            Game.pendingAbilitySlot = slot
            return
        end
        local r = applyAbility(slot)
        if r == nil then return end
        if r then return end
        tickEnemies()
    end
end

function Game.update(dt)
    Player.updateAbilities(dt)
    Player.updateBump(dt)
    for _, e in ipairs(Game.enemies) do
        if e.bumpAnim then
            e.bumpAnim.t = e.bumpAnim.t + dt
            if e.bumpAnim.t >= e.bumpAnim.duration then e.bumpAnim = nil end
        end
    end
    for i = #Game.dmgNumbers, 1, -1 do
        Game.dmgNumbers[i].t = Game.dmgNumbers[i].t - dt
        if Game.dmgNumbers[i].t <= 0 then table.remove(Game.dmgNumbers, i) end
    end
    Map.computeFov(Player.x, Player.y, C.SIGHT_RADIUS)
end

return Game
