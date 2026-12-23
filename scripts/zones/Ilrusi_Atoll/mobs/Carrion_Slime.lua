-----------------------------------
-- Area: Ilrusi Atoll (Extermination)
--  Mob: Carrion Slime
-----------------------------------
local ID = zones[xi.zone.ILRUSI_ATOLL]
-----------------------------------
---@type TMobEntity
local entity = {}

entity.onMobInitialize = function(mob)
    mob:setMod(xi.mod.HPP, -8)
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

    -- The carrion picked at instance creation brings out its family's Undead where it fell.
    local undead = GetMobByID(ID.mob.UNDEAD_SLIME, instance)
    if
        undead and
        mob:getID() == instance:getLocalVar('undeadTriggerId')
    then
        undead:setSpawn(mob:getXPos(), mob:getYPos(), mob:getZPos(), mob:getRotPos())
        SpawnMob(ID.mob.UNDEAD_SLIME, instance)
    end

    instance:setProgress(instance:getProgress() + 1)
end

return entity
