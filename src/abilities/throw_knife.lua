local TRAIL_DURATION = 0.25

return {
    name           = "throw knife",
    needsDirection = true,
    trailDuration  = TRAIL_DURATION,

    canUse = function(entity)
        if entity.lastDx == 0 and entity.lastDy == 0 then return false end
        return entity.inventory and (entity.inventory.knives or 0) > 0
    end,

    use = function(entity, map, inst, enemies)
        local dx, dy = entity.lastDx, entity.lastDy
        local range  = entity.stats.str + 2
        local dmg    = entity.stats.dex

        entity.inventory.knives = entity.inventory.knives - 1

        inst.trail = {}
        local hit
        for i = 1, range do
            local tx = entity.x + dx * i
            local ty = entity.y + dy * i
            if map.wallAt(tx, ty) then break end
            inst.trail[#inst.trail + 1] = { x = tx, y = ty, t = TRAIL_DURATION }
            for _, e in ipairs(enemies) do
                if e.x == tx and e.y == ty then
                    e.stats.hp = e.stats.hp - dmg
                    e.bumpAnim = { dx = dx, dy = dy, t = 0, duration = 0.12 }
                    hit = { tx = tx, ty = ty, value = dmg, name = e.name }
                    break
                end
            end
            if hit then break end
        end

        inst.cooldown = 0
        return hit and { knifeDamage = hit } or {}
    end,
}
