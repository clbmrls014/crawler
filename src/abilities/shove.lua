local C = require("src.constants")

return {
    name           = "shove",
    needsDirection = true,

    canUse = function(entity)
        return entity.lastDx ~= 0 or entity.lastDy ~= 0
    end,

    use = function(entity, map, inst, enemies)
        local dx, dy = entity.lastDx, entity.lastDy

        local target
        for _, e in ipairs(enemies) do
            if e.x == entity.x + dx and e.y == entity.y + dy then
                target = e
                break
            end
        end
        if not target then return nil end

        local remaining = entity.stats.str
        local wallDamage
        while remaining > 0 do
            local nx, ny = target.x + dx, target.y + dy
            if map.isWalkable(nx, ny) then
                target.x, target.y = nx, ny
                remaining = remaining - 1
            else
                wallDamage = { tx = target.x, ty = target.y, value = remaining }
                target.stats.hp = target.stats.hp - remaining
                remaining = 0
            end
        end

        target.bumpAnim = { dx=dx, dy=dy, t=0, duration=C.BUMP_DURATION }
        inst.cooldown = math.max(0, 15 - entity.stats.str)

        if wallDamage then
            return { wallDamage = wallDamage }
        end
        return {}
    end,
}
