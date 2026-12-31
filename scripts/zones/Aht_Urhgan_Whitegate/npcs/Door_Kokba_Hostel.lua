-----------------------------------
-- Area: Aht Urhgan Whitegate
-- Door: Kokba Hostel (Inside, both gates)
-----------------------------------
local ID = zones[xi.zone.AHT_URHGAN_WHITEGATE]
-----------------------------------
---@type TNpcEntity
local entity = {}

entity.onTrigger = function(player, npc)
    if npc:getID() == ID.npc.HOSTEL_ENTRANCE then
        local access     = xi.kokbaHostel.access
        local accessType = xi.kokbaHostel.isRoomOwner(player) and access.REMINDER or access.ENTRY_ONLY

        xi.kokbaHostel.startEntranceEvent(player, accessType)
    else
        player:startEvent(xi.kokbaHostel.event.EXIT)
    end
end

entity.onEventUpdate = function(player, csid, option, npc)
    -- Option 0 is the confirmation, 1 is sent when the player leaves
    if csid ~= xi.kokbaHostel.event.EXIT then
        xi.kokbaHostel.onEntranceEventUpdate(player, csid, option, npc)
    elseif option == 1 then
        xi.kokbaHostel.onLeave(player)
    end
end

return entity
