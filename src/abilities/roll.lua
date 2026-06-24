local TRAIL_DURATION = 0.55

return {
    name           = "roll",
    needsDirection = true,
    trailDuration  = TRAIL_DURATION,

    canUse = function(entity)
        return entity.lastDx ~= 0 or entity.lastDy ~= 0
    end,

    use = function(entity, map, inst)
        local dex         = entity.stats.dex
        local landed_exit = false

        inst.trail = { {x = entity.x, y = entity.y, t = TRAIL_DURATION} }

        for _ = 1, dex do
            local nx = entity.x + entity.lastDx
            local ny = entity.y + entity.lastDy
            if not map.isWalkable(nx, ny) then break end
            entity.x = nx
            entity.y = ny
            inst.trail[#inst.trail + 1] = {x = entity.x, y = entity.y, t = TRAIL_DURATION}
            if entity.x == map.exit.x and entity.y == map.exit.y then
                landed_exit = true
            end
        end

        inst.cooldown = math.max(0, 20 - dex)
        return landed_exit and { descended = true } or {}
    end,
}
