local Items = {}

-- ── Definitions ───────────────────────────────────────────────────────────────

local Defs = {
    knife = {
        name  = "throwing knife",
        glyph = "/",
        color = { 0.85, 0.85, 0.3 },
        onPickup = function(player)
            local n = love.math.random(1, 3)
            player.inventory.knives = player.inventory.knives + n
            return "Picked up " .. n .. " knife" .. (n > 1 and "s" or "")
        end,
    },
    potion = {
        name  = "healing potion",
        glyph = "!",
        color = { 0.85, 0.3, 0.55 },
        onPickup = function(player)
            local heal = love.math.random(3, 6)
            player.stats.hp = player.stats.hp + heal
            return "Healed " .. heal .. " HP"
        end,
    },
    gold = {
        name  = "gold",
        glyph = "$",
        color = { 1, 0.78, 0.1 },
        onPickup = function(player)
            local amount = love.math.random(4, 14)
            player.inventory.gold = (player.inventory.gold or 0) + amount
            return "Picked up " .. amount .. " gold"
        end,
    },
}

-- Weighted pool: gold most common, potions rarest.
local Pool = {
    "gold", "gold", "gold",
    "knife", "knife",
    "potion",
}

-- ── Spawning ──────────────────────────────────────────────────────────────────

function Items.spawnForFloor(map, floor, startX, startY, enemies)
    local count = 3 + floor
    local list  = {}
    local used  = {}

    local function key(x, y) return y * (map.COLS + 1) + x end

    used[key(map.exit.x,  map.exit.y)]  = true
    used[key(startX,      startY)]       = true
    for _, e in ipairs(enemies or {}) do
        used[key(e.x, e.y)] = true
    end

    for _ = 1, count do
        local room = map.rooms[love.math.random(#map.rooms)]
        for _ = 1, 25 do
            local x = love.math.random(room.x1, room.x2)
            local y = love.math.random(room.y1, room.y2)
            local k = key(x, y)
            if not map.wallAt(x, y) and not used[k] then
                used[k] = true
                local typeName = Pool[love.math.random(#Pool)]
                local def      = Defs[typeName]
                list[#list + 1] = {
                    x        = x,
                    y        = y,
                    typeName = typeName,
                    glyph    = def.glyph,
                    color    = def.color,
                    name     = def.name,
                    onPickup = def.onPickup,
                }
                break
            end
        end
    end

    return list
end

return Items
