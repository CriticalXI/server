-----------------------------------
-- Area: Aht Urhgan Whitegate
--  NPC: Attendant (Kokba Hostel)
-----------------------------------
---@type TNpcEntity
local entity = {}

entity.onTrigger = function(player, npc)
    xi.kokbaHostel.onAttendantTrigger(player, npc)
end

entity.onEventUpdate = function(player, csid, option, npc)
    xi.kokbaHostel.onAttendantEventUpdate(player, npc, option)
end

entity.onEventFinish = function(player, csid, option, npc)
    xi.kokbaHostel.onAttendantEventFinish(player, option)
end

return entity
