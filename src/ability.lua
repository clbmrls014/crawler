local Ability = {}
Ability.__index = Ability

function Ability.new(def)
    return setmetatable({ def=def, cooldown=0, trail=nil }, Ability)
end

-- Returns nil if blocked (cooldown or canUse), otherwise a result table.
-- { descended=true } if the exit was hit, {} for any other successful execution.
function Ability:try(entity, map, enemies)
    if self.cooldown > 0 then return nil end
    if self.def.canUse and not self.def.canUse(entity) then return nil end
    return self.def.use(entity, map, self, enemies)
end

-- Call once per turn (on successful player action).
function Ability:tickCooldown()
    if self.cooldown > 0 then self.cooldown = self.cooldown - 1 end
end

-- Call every frame with dt to fade trail tiles.
function Ability:updateTrail(dt)
    if not self.trail then return end
    local i = 1
    while i <= #self.trail do
        self.trail[i].t = self.trail[i].t - dt
        if self.trail[i].t <= 0 then
            table.remove(self.trail, i)
        else
            i = i + 1
        end
    end
    if #self.trail == 0 then self.trail = nil end
end

function Ability:statusText()
    local n = string.upper(self.def.name)
    return self.cooldown > 0 and (n .. " " .. self.cooldown) or (n .. " rdy")
end

function Ability:isReady()
    return self.cooldown == 0
end

return Ability
