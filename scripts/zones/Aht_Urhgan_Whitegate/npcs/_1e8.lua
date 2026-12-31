-----------------------------------
-- Area: Aht Urhgan Whitegate
-- Door: Kokba Hostel (Exit)
-----------------------------------
local ID = zones[xi.zone.AHT_URHGAN_WHITEGATE]
-----------------------------------
---@type TNpcEntity
local entity = {}

entity.onTrigger = function(player, npc)
    player:messageText(npc, ID.text.HOSTEL_EXIT_ONLY, false, 6)
end

return entity
