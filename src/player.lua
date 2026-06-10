local Ability        = require("src.ability")
local RollDef        = require("src.abilities.roll")
local ShoveDef       = require("src.abilities.shove")
local VanishDef      = require("src.abilities.vanish")
local ThrowKnifeDef  = require("src.abilities.throw_knife")
local C              = require("src.constants")

local Player = {}

Player.x         = 1
Player.y         = 1
Player.stats     = {}
Player.inventory = {}
Player.lastDx    = 0
Player.lastDy    = 0
Player.abilities = {}
Player.bumpAnim  = nil
Player.invisible = 0

function Player.init(x, y)
    Player.x        = x
    Player.y        = y
    Player.lastDx   = 0
    Player.lastDy   = 0
    Player.bumpAnim = nil
    Player.invisible = 0
    Player.stats = {
        hp  = 5 + love.math.random(1, 5),
        str = 1 + love.math.random(1, 5),
        dex = 1 + love.math.random(1, 5),
        wis = 1 + love.math.random(1, 5),
        int = 1 + love.math.random(1, 5),
    }
    Player.inventory = { knives = 5, gold = 0 }
    Player.abilities = {
        Ability.new(RollDef),        -- slot 1 → z
        Ability.new(ShoveDef),       -- slot 2 → x
        Ability.new(VanishDef),      -- slot 3 → c
        Ability.new(ThrowKnifeDef),  -- slot 4 → v
    }
end

function Player.descend(x, y)
    Player.x      = x
    Player.y      = y
    Player.lastDx = 0
    Player.lastDy = 0
end

function Player.tickEffects()
    if Player.invisible > 0 then Player.invisible = Player.invisible - 1 end
end

-- Returns true if the move lands on the exit tile.
function Player.tryMove(dx, dy, map)
    local nx = Player.x + dx
    local ny = Player.y + dy
    if map.isWalkable(nx, ny) then
        Player.x      = nx
        Player.y      = ny
        Player.lastDx = dx
        Player.lastDy = dy
        for _, ab in ipairs(Player.abilities) do
            ab:tickCooldown()
        end
        Player.tickEffects()
        return Player.x == map.exit.x and Player.y == map.exit.y
    end
    return false
end

-- Returns nil if the slot is empty or the ability is blocked,
-- otherwise a result table ({ descended=true } or {}).
function Player.useAbility(slot, map, enemies)
    local ab = Player.abilities[slot]
    if not ab then return nil end
    return ab:try(Player, map, enemies)
end

function Player.wait()
    for _, ab in ipairs(Player.abilities) do
        ab:tickCooldown()
    end
    Player.tickEffects()
end

function Player.updateAbilities(dt)
    for _, ab in ipairs(Player.abilities) do
        ab:updateTrail(dt)
    end
end

function Player.startBump(dx, dy)
    Player.bumpAnim = { dx=dx, dy=dy, t=0, duration=C.BUMP_DURATION }
end

function Player.updateBump(dt)
    if not Player.bumpAnim then return end
    Player.bumpAnim.t = Player.bumpAnim.t + dt
    if Player.bumpAnim.t >= Player.bumpAnim.duration then
        Player.bumpAnim = nil
    end
end

return Player
