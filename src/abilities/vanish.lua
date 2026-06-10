return {
    name = "vanish",

    use = function(entity, map, inst)
        entity.invisible = entity.stats.wis
        inst.cooldown = math.max(0, 20 - entity.stats.wis)
        return {}
    end,
}
