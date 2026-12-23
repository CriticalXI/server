-----------------------------------
-- Assault: Extermination
-- Instance 5502
-- Objective: Exterminate all monsters
-----------------------------------
local ID = zones[xi.zone.ILRUSI_ATOLL]
-----------------------------------

local content = InstanceAssault:new(
{
    zoneID           = xi.zone.ILRUSI_ATOLL,
    assaultID        = xi.assault.mission.EXTERMINATION,
    instanceID       = xi.assault.instance.EXTERMINATION,
    assaultArea      = xi.assault.assaultArea.ILRUSI_ATOLL,
    requiredOrders   = xi.keyItem.ILRUSI_ASSAULT_ORDERS,

    runeOfReleasePos = { x = 296.000, y = -3.694, z = 132.000, rot = 192 },
    ancientBoxPos    = { x = 294.000, y = -3.609, z = 132.000, rot = 192 },
    releasePos       = { x = 7, z = 8 }, -- "Unlocking Rune of Release (H-8)"

    wallNPCs         = { ID.npc._1jo, ID.npc._jj3, ID.npc._jj5, ID.npc._jjc },

    suggestedLevel   = 70,
    basePoints       = 1100,
    requiredProgress = 21, -- The 20 carrion and the one Undead

    entranceParams   =
    {
        instanceID   = xi.assault.instance.EXTERMINATION,
        entryEvent   = { 219, 43, -4, 0, 70, xi.assault.assaultArea.ILRUSI_ATOLL, 1 },
        confirmEvent = { 219, 4 },
        memberEvent  = { 222, 4 }, -- Capture needed
    },
})

content.mobs =
{
    { baseID = ID.mob.CARRION_CRAB, offset = 19 },
}

content.loot =
{
    appraisalReward =
    {
        {
            { itemId = xi.item.UNAPPRAISED_POLEARM,  weight = 3334 },
            { itemId = xi.item.UNAPPRAISED_FOOTWEAR, weight = 3333 },
            { itemId = xi.item.UNAPPRAISED_BOX,      weight = 3333 },
        },
    },

    bonusLoot =
    {
        {
            { itemId = xi.item.HI_POTION_P3,         weight = 10000 },
        },

        {
            { itemId = xi.item.NONE,                 weight =  2500 },
            { itemId = xi.item.HI_POTION_P3,         weight =  2500 },
            { itemId = xi.item.HI_ETHER_TANK,        weight =  2500 },
            { itemId = xi.item.HI_RERAISER,          weight =  2500 },
        },
    },
}

function content:onInstanceCreated(instance)
    InstanceAssault.onInstanceCreated(self, instance)

    -- Choose which of the 20 carrion spawns the Undead for this run
    instance:setLocalVar('undeadTriggerId', ID.mob.CARRION_CRAB + math.randomInt(0, 19))
end

return content:register()
