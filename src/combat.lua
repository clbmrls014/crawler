local Combat = {}

function Combat.calcDamage(attacker)
    return math.max(1, attacker.stats.str + love.math.random(-1, 1))
end

return Combat
