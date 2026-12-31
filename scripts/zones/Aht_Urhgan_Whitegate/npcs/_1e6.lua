-----------------------------------
-- Area: Aht Urhgan Whitegate
-- Door: Kokba Hostel (Entrance)
-----------------------------------
---@type TNpcEntity
local entity = {}

entity.onTrigger = function(player, npc)
    xi.kokbaHostel.onEntranceTrigger(player)
end

entity.onEventUpdate = function(player, csid, option, npc)
    xi.kokbaHostel.onEntranceEventUpdate(player, csid, option, npc)
end

return entity
