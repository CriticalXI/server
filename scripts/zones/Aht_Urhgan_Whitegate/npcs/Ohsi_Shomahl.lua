-----------------------------------
-- Area: Aht Urhgan Whitegate
--  NPC: Ohsi Shomahl (Kokba Hostel)
-----------------------------------
---@type TNpcEntity
local entity = {}

entity.onTrigger = function(player, npc)
    -- First 4 params are bitmasks that hide songs, one for each album
    -- Capture needed
    player:startEvent(xi.kokbaHostel.event.BARD, 0, 0, 0, 0, player:getLocalVar('[Hostel]MetBard'))
end

entity.onEventFinish = function(player, csid, option, npc)
    if csid == xi.kokbaHostel.event.BARD then
        player:setLocalVar('[Hostel]MetBard', 1)
    end
end

return entity
