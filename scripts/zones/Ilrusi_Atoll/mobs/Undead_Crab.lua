-----------------------------------
-- Area: Ilrusi Atoll (Extermination)
--  Mob: Undead Crab
-----------------------------------
---@type TMobEntity
local entity = {}

entity.onMobInitialize = function(mob)
    mob:setMod(xi.mod.HPP, 39) -- Capture needed
end

entity.onMobSpawn = function(mob)
    xi.assault.adjustMobLevel(mob)
end

-- A kill counts toward the objective when the body despawns.
entity.onMobDespawn = function(mob)
    local instance = mob:getInstance()
    if
        not instance or
        instance:failed()
    then
        return
    end

    instance:setProgress(instance:getProgress() + 1)
end

return entity
