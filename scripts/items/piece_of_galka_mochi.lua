-----------------------------------
-- ID: 5206
-- Piece of Galka Mochi
-- Enchantment: 30Min, Costume - Galka Child
-----------------------------------
---@type TItem
local itemObject = {}

itemObject.onItemCheck = function(target, item, caster)
    if not target:canUseMisc(xi.zoneMisc.COSTUME) then
        return xi.msg.basic.CANT_BE_USED_IN_AREA
    end

    return 0
end

itemObject.onItemUse = function(target, user)
    target:addStatusEffect(xi.effect.COSTUME, { power = 178, duration = 1800, origin = user })
end

return itemObject
