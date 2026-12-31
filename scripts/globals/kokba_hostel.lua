-----------------------------------
-- Kokba Hostel
-- Party room in Aht Urhgan Whitegate, reserved one hour at a time
-- https://wiki.ffo.jp/html/5316.html
-- https://ffxiclopedia.fandom.com/wiki/Kokba_Hostel
-----------------------------------
xi = xi or {}
xi.kokbaHostel = xi.kokbaHostel or {}

-- Current party
xi.kokbaHostel.room = xi.kokbaHostel.room or { slot = 0, ownerId = 0, lineup = 0, password = '' }

-- Bookings saved this session
xi.kokbaHostel.bookings = xi.kokbaHostel.bookings or {}

xi.kokbaHostel.event =
{
    ENTRANCE         = 70,
    TIME_UP          = 72,
    CONFIRMED        = 76,
    LATE             = 77,
    EXIT             = 79,
    SETUP            = 80,
    ATTENDANT_OFFSET = 81, -- 81 to 84 per attendant
    BARD             = 89,
}

xi.kokbaHostel.price =
{
    ROOM = 498,
    ITEM = 100,
}

-- First param of the entrance event
xi.kokbaHostel.access =
{
    NONE       = 0,
    PASSWORD   = 1,
    ENTRY_ONLY = 2, -- Inside door, guests
    REMINDER   = 4, -- Inside door, shows the owner their password
    OWNER      = 5,
}

-- Any other option is the start of the slot being reserved, in seconds since VANADIEL_EPOCH
local entranceOption =
{
    ENTER       = 0xFFFFFFFF,
    RESERVE_NOW = 0xFFFFFFFE,
}

local attendantSelect =
{
    BUY    = 1,
    DIGEST = 2,
    MOVE   = 3,
}

-- Results sent back to the client with updateEvent
local reserveResult =
{
    TROUBLE = -1,
    NO_GIL  = -2,
}

local entryResult =
{
    NO_PACK = 0,
    PACK    = 1,
    NO_GIL  = -2,
    TROUBLE = -3,
}

local passwordResult =
{
    WRONG    = 1,
    CORRECT  = 2,
    INVALID  = 3, -- Asks for the password again
    ACCEPTED = 4,
}

local setupResult =
{
    TROUBLE = -1,
    READY   = 0,
    START   = 3, -- Used in startEvent, not updateEvent
}

-- Order matters, the attendant menu uses the index of each item
xi.kokbaHostel.partyPack =
{
    xi.item.WEDDING_BELL, -- Room owner only
    xi.item.CRACKER,
    xi.item.TWINKLE_SHOWER,
    xi.item.LITTLE_COMET,
    xi.item.KONRON_HASSEN,
    xi.item.KONGOU_INAHO,
    xi.item.MEIFU_GOMA,
    xi.item.AIRBORNE,
    xi.item.POPSTAR,
    xi.item.BRILLIANT_SNOW,
    xi.item.SPARKLING_HAND,
    xi.item.AIR_RIDER,
    xi.item.OUKA_RANMAN,
    xi.item.PAPILLION,
    xi.item.HUME_RICE_CAKE,
    xi.item.ELVAAN_RICE_CAKE,
    xi.item.TARUTARU_RICE_CAKE,
    xi.item.MITHRAN_RICE_CAKE,
    xi.item.PIECE_OF_HUME_MOCHI,
    xi.item.PIECE_OF_ELVAAN_MOCHI,
    xi.item.PIECE_OF_TARUTARU_MOCHI,
    xi.item.PIECE_OF_GALKA_MOCHI,
    xi.item.SERVING_OF_GREEN_CURRY,
    xi.item.SERVING_OF_BLACK_CURRY,
    xi.item.SERVING_OF_RED_CURRY,
    xi.item.PRIME_SEAFOOD_STEWPOT,
    xi.item.PRIME_CRAB_STEWPOT,
    xi.item.PRIME_BEEF_STEWPOT,
    xi.item.MIDWINTER_DREAM,
    xi.item.ROLL_OF_SYLVAN_EXCURSION,
    xi.item.SERVING_OF_DUSKY_INDULGENCE,
    xi.item.SERVING_OF_ELYSIAN_ECLAIR,
    xi.item.FLASK_OF_ORANGE_AU_LAIT,
    xi.item.FLASK_OF_APPLE_AU_LAIT,
    xi.item.FLASK_OF_PEAR_AU_LAIT,
    xi.item.FLASK_OF_PAMAMA_AU_LAIT,
    xi.item.FLASK_OF_PERSIKOS_AU_LAIT,
    xi.item.BOTTLE_OF_ORANGE_JUICE,
    xi.item.BOTTLE_OF_APPLE_JUICE,
    xi.item.BOTTLE_OF_MELON_JUICE,
    xi.item.BOTTLE_OF_TOMATO_JUICE,
    xi.item.BOTTLE_OF_GRAPE_JUICE,
    xi.item.BOTTLE_OF_PINEAPPLE_JUICE,
    xi.item.BOTTLE_OF_VAMPIRE_JUICE,
    xi.item.CUP_OF_CHOCO_DELIGHT,
    xi.item.CUP_OF_HEALING_TEA,
    xi.item.CUP_OF_WINDURSTIAN_TEA,
    xi.item.CUP_OF_CHOCOMILK,
    xi.item.POT_OF_ROYAL_TEA,
    xi.item.BOTTLE_OF_GOBLIN_DRINK,
    xi.item.BOTTLE_OF_YAGUDO_DRINK,
    xi.item.PITCHER_OF_HOMEMADE_HERBAL_TEA,
}

local looks =
{
    [ 0] = -- A: Hume male
    {
        { race = xi.race.HUME_M,   face =  1, head = 4096, body = 8230, hands = 12288, legs = 16515, feet = 20576 },
        { race = xi.race.HUME_M,   face =  2, head = 4096, body = 8231, hands = 12288, legs = 16515, feet = 20576 },
        { race = xi.race.HUME_M,   face =  5, head = 4096, body = 8216, hands = 12288, legs = 16515, feet = 20576 },
        { race = xi.race.HUME_M,   face =  7, head = 4096, body = 8215, hands = 12288, legs = 16515, feet = 20576 },
    },

    [ 1] = -- B: Hume female
    {
        { race = xi.race.HUME_F,   face =  0, head = 4096, body = 8223, hands = 12288, legs = 16415, feet = 20511 },
        { race = xi.race.HUME_F,   face =  4, head = 4096, body = 8223, hands = 12288, legs = 16415, feet = 20511 },
        { race = xi.race.HUME_F,   face =  7, head = 4096, body = 8223, hands = 12288, legs = 16415, feet = 20511 },
        { race = xi.race.HUME_F,   face = 14, head = 4096, body = 8223, hands = 12288, legs = 16415, feet = 20511 },
    },

    [ 2] = -- C: Elvaan male
    {
        { race = xi.race.ELVAAN_M, face =  1, head = 4096, body = 8288, hands = 12288, legs = 16515, feet = 20576 },
        { race = xi.race.ELVAAN_M, face =  3, head = 4096, body = 8288, hands = 12288, legs = 16515, feet = 20576 },
        { race = xi.race.ELVAAN_M, face =  1, head = 4221, body = 8288, hands = 12288, legs = 16515, feet = 20576 },
        { race = xi.race.ELVAAN_M, face =  3, head = 4215, body = 8288, hands = 12288, legs = 16515, feet = 20576 },
    },

    [ 3] = -- D: Elvaan female
    {
        { race = xi.race.ELVAAN_F, face =  0, head = 4096, body = 8211, hands = 12288, legs = 16515, feet = 20576 },
        { race = xi.race.ELVAAN_F, face =  5, head = 4096, body = 8211, hands = 12288, legs = 16515, feet = 20576 },
        { race = xi.race.ELVAAN_F, face = 10, head = 4096, body = 8293, hands = 12288, legs = 16515, feet = 20576 },
        { race = xi.race.ELVAAN_F, face = 14, head = 4096, body = 8293, hands = 12288, legs = 16515, feet = 20576 },
    },

    [ 4] = -- E: Tarutaru male
    {
        { race = xi.race.TARU_M,   face =  0, head = 4096, body = 8202, hands = 12288, legs = 16515, feet = 20576 },
        { race = xi.race.TARU_M,   face =  0, head = 4096, body = 8238, hands = 12288, legs = 16430, feet = 20526 },
        { race = xi.race.TARU_M,   face =  0, head = 4096, body = 8239, hands = 12288, legs = 16431, feet = 20527 },
        { race = xi.race.TARU_M,   face =  0, head = 4120, body = 8216, hands = 12288, legs = 16491, feet = 20587 },
    },

    [ 5] = -- F: Tarutaru female
    {
        { race = xi.race.TARU_F,   face =  2, head = 4096, body = 8299, hands = 12288, legs = 16491, feet = 20587 },
        { race = xi.race.TARU_F,   face =  4, head = 4096, body = 8249, hands = 12288, legs = 16441, feet = 20537 },
        { race = xi.race.TARU_F,   face =  9, head = 4096, body = 8322, hands = 12288, legs = 16514, feet = 20610 },
        { race = xi.race.TARU_F,   face = 14, head = 4096, body = 8323, hands = 12288, legs = 16515, feet = 20611 },
    },

    [ 6] = -- G: Mithra
    {
        { race = xi.race.MITHRA,   face =  0, head = 4096, body = 8223, hands = 12288, legs = 16415, feet = 20480 },
        { race = xi.race.MITHRA,   face =  9, head = 4096, body = 8223, hands = 12288, legs = 16415, feet = 20480 },
        { race = xi.race.MITHRA,   face = 10, head = 4096, body = 8223, hands = 12288, legs = 16415, feet = 20480 },
        { race = xi.race.MITHRA,   face = 13, head = 4096, body = 8223, hands = 12288, legs = 16415, feet = 20480 },
    },

    [ 7] = -- H: Galka
    {
        { race = xi.race.GALKA,    face = 11, head = 4096, body = 8223, hands = 12288, legs = 16415, feet = 20511 },
        { race = xi.race.GALKA,    face = 11, head = 4096, body = 8207, hands = 12288, legs = 16399, feet = 20495 },
        { race = xi.race.GALKA,    face = 11, head = 4096, body = 8248, hands = 12288, legs = 16399, feet = 20536 },
        { race = xi.race.GALKA,    face = 11, head = 4096, body = 8227, hands = 12288, legs = 16399, feet = 20495 },
    },

    [ 8] = -- I: Casual, male
    {
        { race = xi.race.HUME_M,   face =  6, head = 4096, body = 8235, hands = 12288, legs = 16533, feet = 20629 },
        { race = xi.race.ELVAAN_M, face =  0, head = 4096, body = 8236, hands = 12288, legs = 16533, feet = 20629 },
        { race = xi.race.TARU_M,   face = 10, head = 4096, body = 8326, hands = 12288, legs = 16518, feet = 20614 },
        { race = xi.race.GALKA,    face =  9, head = 4096, body = 8335, hands = 12288, legs = 16527, feet = 20623 },
    },

    [ 9] = -- J: Casual, female
    {
        { race = xi.race.HUME_F,   face =  2, head = 4096, body = 8241, hands = 12288, legs = 16533, feet = 20629 },
        { race = xi.race.ELVAAN_F, face = 11, head = 4096, body = 8240, hands = 12288, legs = 16394, feet = 20490 },
        { race = xi.race.TARU_F,   face =  6, head = 4096, body = 8241, hands = 12288, legs = 16533, feet = 20629 },
        { race = xi.race.MITHRA,   face =  8, head = 4096, body = 8240, hands = 12288, legs = 16394, feet = 20490 },
    },

    [10] = -- K: Beautiful Quartet
    {
        { race = xi.race.HUME_F,   face =  2, head = 4096, body = 8327, hands = 12288, legs = 16519, feet = 20615 },
        { race = xi.race.HUME_F,   face =  4, head = 4096, body = 8352, hands = 12288, legs = 16544, feet = 20640 },
        { race = xi.race.HUME_F,   face =  7, head = 4096, body = 8327, hands = 12288, legs = 16519, feet = 20615 },
        { race = xi.race.HUME_F,   face = 14, head = 4096, body = 8352, hands = 12288, legs = 16544, feet = 20640 },
    },

    [11] = -- L: Cutey Cats
    {
        { race = xi.race.MITHRA,   face =  0, head = 4096, body = 8327, hands = 12288, legs = 16519, feet = 20615 },
        { race = xi.race.MITHRA,   face =  9, head = 4096, body = 8352, hands = 12288, legs = 16544, feet = 20640 },
        { race = xi.race.MITHRA,   face = 10, head = 4096, body = 8327, hands = 12288, legs = 16519, feet = 20615 },
        { race = xi.race.MITHRA,   face = 13, head = 4096, body = 8352, hands = 12288, legs = 16544, feet = 20640 },
    },

    [12] = -- M: Party Animals
    {
        { race = xi.race.HUME_F,   face =  0, head = 4096, body = 8349, hands = 12445, legs = 16541, feet = 20637 },
        { race = xi.race.HUME_F,   face =  4, head = 4096, body = 8349, hands = 12445, legs = 16541, feet = 20637 },
        { race = xi.race.HUME_F,   face =  7, head = 4096, body = 8349, hands = 12445, legs = 16541, feet = 20637 },
        { race = xi.race.HUME_F,   face = 14, head = 4096, body = 8349, hands = 12445, legs = 16541, feet = 20637 },
    },

    [13] = -- N: Notorious Gals
    {
        { race = xi.race.MITHRA,   face =  0, head = 4096, body = 8349, hands = 12445, legs = 16541, feet = 20637 },
        { race = xi.race.MITHRA,   face =  9, head = 4096, body = 8349, hands = 12445, legs = 16541, feet = 20637 },
        { race = xi.race.MITHRA,   face = 10, head = 4096, body = 8349, hands = 12445, legs = 16541, feet = 20637 },
        { race = xi.race.MITHRA,   face = 13, head = 4096, body = 8349, hands = 12445, legs = 16541, feet = 20637 },
    },

    [14] = -- O: White Angels
    {
        { race = xi.race.HUME_F,   face =  2, head = 4212, body = 8308, hands = 12404, legs = 16500, feet = 20596 },
        { race = xi.race.HUME_F,   face =  4, head = 4212, body = 8308, hands = 12404, legs = 16500, feet = 20596 },
        { race = xi.race.MITHRA,   face =  0, head = 4212, body = 8308, hands = 12404, legs = 16500, feet = 20596 },
        { race = xi.race.MITHRA,   face =  9, head = 4212, body = 8308, hands = 12404, legs = 16500, feet = 20596 },
    },

    [15] = -- P: Al Zahbi Rumblers
    {
        { race = xi.race.HUME_M,   face = 12, head = 4096, body = 8192, hands = 12288, legs = 16416, feet = 20480 },
        { race = xi.race.HUME_M,   face =  8, head = 4096, body = 8192, hands = 12288, legs = 16416, feet = 20480 },
        { race = xi.race.ELVAAN_M, face = 15, head = 4096, body = 8192, hands = 12288, legs = 16416, feet = 20480 },
        { race = xi.race.GALKA,    face = 11, head = 4096, body = 8192, hands = 12288, legs = 16416, feet = 20480 },
    },
}

-- Positions for each of the 4 attendants
local locations =
{
    [0] = { { 187.590, -6.000, -84.760, 128 }, { 187.590, -6.000, -81.559, 128 }, { 187.590, -6.000, -78.754, 128 }, { 187.590, -6.000, -75.220, 128 } },
    [1] = { { 175.744, -6.000, -93.862, 220 }, { 188.526, -6.000, -94.542, 161 }, { 187.909, -6.000, -65.408,  92 }, { 175.347, -6.000, -66.990,  32 } },
    [2] = { { 167.320, -6.000, -83.000,   0 }, { 167.320, -6.000, -81.000,   0 }, { 167.320, -6.000, -79.000,   0 }, { 167.320, -6.000, -77.000,   0 } },
    [3] = { { 172.890, -6.000, -83.443, 192 }, { 175.030, -6.000, -83.443, 192 }, { 175.030, -6.000, -77.559,  64 }, { 172.890, -6.000, -77.559,  64 } },
    [4] = { { 177.299, -6.000, -86.505, 208 }, { 184.817, -6.000, -81.815, 126 }, { 184.063, -6.000, -74.248, 150 }, { 182.199, -6.000, -71.608,  46 } },
    [5] = { { 178.485, -6.500, -92.740, 192 }, { 182.402, -6.500, -92.657, 192 }, { 178.395, -6.500, -90.536, 192 }, { 182.399, -6.500, -90.564, 192 } },
}

-----------------------------------
-- Slots
-----------------------------------

-- Start of the current hour
local function currentSlot()
    local now = GetSystemTime()

    return now - now % 3600
end

-- Returns who reserved the slot and who confirmed it, 0 if nobody has
local function getSlotHolders(slot)
    local booking = xi.kokbaHostel.bookings[slot]
    if not booking then
        return 0, 0
    end

    return booking.reservedBy, booking.confirmedBy
end

-- Reserve a slot for the player, or confirm it
local function holdSlot(player, slot, confirmed)
    xi.kokbaHostel.bookings[slot] =
    {
        reservedBy  = player:getID(),
        confirmedBy = confirmed and player:getID() or 0,
    }
end

-----------------------------------
-- Room
-----------------------------------

-- Check if the player is inside the hostel
xi.kokbaHostel.isInside = function(player)
    return player:getZone():isPointInTriggerArea(14, player:getPos())
end

-- Room is open once the password is set, until the slot ends
local function isRoomOpen()
    local room = xi.kokbaHostel.room

    return room.password ~= '' and room.slot == currentSlot()
end

-- Check if the player reserved the room for the current slot
xi.kokbaHostel.isRoomOwner = function(player)
    return isRoomOpen() and xi.kokbaHostel.room.ownerId == player:getID()
end

-- Room owner, or a guest that paid for the current slot
local function isAdmitted(player)
    if not isRoomOpen() then
        return false
    end

    return xi.kokbaHostel.isRoomOwner(player) or
        player:getCharVar('[Hostel]Admission') == xi.kokbaHostel.room.slot
end

-----------------------------------
-- Party pack
-----------------------------------

-- Bitmask of pack items the player still has, split over two 32 bit params
local function getPackMasks(player)
    local masks = { 0, 0 }

    for index, itemId in ipairs(xi.kokbaHostel.partyPack) do
        if player:hasItem(itemId, xi.inv.TEMP_ITEMS) then
            local word = math.floor((index - 1) / 32) + 1
            masks[word] = masks[word] + 2 ^ ((index - 1) % 32)
        end
    end

    return masks[1], masks[2]
end

-- Save remaining pack items so the player gets the same ones back when they return
local function savePack(player)
    if not isAdmitted(player) then
        return
    end

    local slot      = xi.kokbaHostel.room.slot
    local low, high = getPackMasks(player)

    -- Char vars are signed, so the first mask needs to be converted
    player:setCharVar('[Hostel]PackSlot', slot, slot + 3600)
    player:setCharVar('[Hostel]PackLow', bit.tobit(low), slot + 3600)
    player:setCharVar('[Hostel]PackHigh', high, slot + 3600)
end

-- Give the party pack, or whatever was left of it on a return visit
local function beginVisit(player)
    if player:getLocalVar('[Hostel]Visiting') == xi.kokbaHostel.room.slot then
        return
    end

    player:setLocalVar('[Hostel]Visiting', xi.kokbaHostel.room.slot)

    local masks = { 0xFFFFFFFF, 0xFFFFFFFF }

    if player:getCharVar('[Hostel]PackSlot') == xi.kokbaHostel.room.slot then
        masks = { player:getCharVar('[Hostel]PackLow'), player:getCharVar('[Hostel]PackHigh') }
    end

    -- Wedding Bell is the first item and only for the room owner
    if not xi.kokbaHostel.isRoomOwner(player) then
        masks[1] = bit.band(masks[1], 0xFFFFFFFE)
    end

    for index, itemId in ipairs(xi.kokbaHostel.partyPack) do
        local word = masks[math.floor((index - 1) / 32) + 1]

        if
            utils.mask.getBit(word, (index - 1) % 32) and
            not player:hasItem(itemId, xi.inv.TEMP_ITEMS)
        then
            player:addTempItem(itemId)
        end
    end
end

-----------------------------------
-- Attendants
-----------------------------------

-- Move an attendant to one of the menu locations
local function moveAttendant(npc, location)
    local pos = locations[location][npc:getID() - zones[xi.zone.AHT_URHGAN_WHITEGATE].npc.ATTENDANT_OFFSET + 1]

    npc:setPos(pos[1], pos[2], pos[3], pos[4])
    npc:setLocalVar('[Hostel]Location', location)
end

-- Set attendant looks and move them back to their default positions
local function setLineup(lineup)
    for index = 0, 3 do
        local look = looks[bit.band(bit.rshift(lineup, index * 4), 0xF)][index + 1]
        local npc  = assert(GetNPCByID(zones[xi.zone.AHT_URHGAN_WHITEGATE].npc.ATTENDANT_OFFSET + index))

        npc:setLook({ race = look.race, face = look.face })
        npc:setModelId(look.head, xi.slot.HEAD)
        npc:setModelId(look.body, xi.slot.BODY)
        npc:setModelId(look.hands, xi.slot.HANDS)
        npc:setModelId(look.legs, xi.slot.LEGS)
        npc:setModelId(look.feet, xi.slot.FEET)
        moveAttendant(npc, 0)
    end
end

-- Open the attendant menu
xi.kokbaHostel.onAttendantTrigger = function(player, npc)
    local index     = npc:getID() - zones[xi.zone.AHT_URHGAN_WHITEGATE].npc.ATTENDANT_OFFSET
    local low, high = getPackMasks(player)
    local food      = player:getStatusEffect(xi.effect.FOOD)

    player:startEvent(
        xi.kokbaHostel.event.ATTENDANT_OFFSET + index,
        low,
        high,
        npc:getLocalVar('[Hostel]Location'),
        xi.kokbaHostel.isRoomOwner(player) and 1 or 0,                -- Enables Wedding Bell and location menu
        food and math.floor(food:getTimeRemaining() * 60 / 1000) or 0 -- Food time remaining in 1/60 seconds
    )
end

-- Sell a pack item the player no longer has, returns false if refused
local function sellItem(player, itemIndex)
    local itemId = xi.kokbaHostel.partyPack[itemIndex + 1]
    if
        not itemId or
        player:hasItem(itemId, xi.inv.TEMP_ITEMS)
    then
        return false
    end

    if
        not xi.kokbaHostel.isInside(player) or
        not isAdmitted(player)
    then
        return false
    end

    if
        itemId == xi.item.WEDDING_BELL and
        not xi.kokbaHostel.isRoomOwner(player)
    then
        return false
    end

    if
        player:getGil() < xi.kokbaHostel.price.ITEM or
        not player:addTempItem(itemId)
    then
        return false
    end

    player:delGil(xi.kokbaHostel.price.ITEM)
    player:messageSpecial(zones[xi.zone.AHT_URHGAN_WHITEGATE].text.HOSTEL_PURCHASE, xi.kokbaHostel.price.ITEM, itemId)

    return true
end

-- Handle purchases and moving the attendant
xi.kokbaHostel.onAttendantEventUpdate = function(player, npc, option)
    if type(option) ~= 'number' then
        return
    end

    local op    = bit.band(option, 0xFFFF)
    local value = bit.rshift(option, 16)

    if op == attendantSelect.BUY then
        local sold      = sellItem(player, value)
        local low, high = getPackMasks(player)

        -- Last param is 0 if the purchase failed
        player:updateEvent(low, high, 0, sold and 1 or 0)
    elseif
        op == attendantSelect.MOVE and
        locations[value] and
        xi.kokbaHostel.isRoomOwner(player)
    then
        moveAttendant(npc, value)
    end
end

-- Remove food if the player asked for it
xi.kokbaHostel.onAttendantEventFinish = function(player, option)
    if option == attendantSelect.DIGEST then
        player:delStatusEffect(xi.effect.FOOD)
    end
end

-----------------------------------
-- Entrance
-----------------------------------

-- Start the entrance event with the reserved slots and room state
xi.kokbaHostel.startEntranceEvent = function(player, accessType)
    local currentHour = currentSlot()
    local reservation = player:getCharVar('[Hostel]Reservation')
    local _, holder   = getSlotHolders(currentHour)
    local isInside    = accessType == xi.kokbaHostel.access.REMINDER or accessType == xi.kokbaHostel.access.ENTRY_ONLY

    -- Bitmask of reserved slots for the next 48 hours
    local masks = { 0, 0 }
    for index = 0, 47 do
        if getSlotHolders(currentHour + (index + 1) * 3600) ~= 0 then
            local word = math.floor(index / 32) + 1
            masks[word] = masks[word] + 2 ^ (index % 32)
        end
    end

    -- Client uses the server start time to block out slots that could have been reserved before a restart
    player:startEvent(xi.kokbaHostel.event.ENTRANCE, {
        [0] = accessType,
        [1] = masks[1],
        [2] = masks[2],
        [3] = isInside and 0 or xi.kokbaHostel.serverStart - xi.time.VANADIEL_EPOCH,
        [4] = reservation ~= 0 and reservation - xi.time.VANADIEL_EPOCH or 0,
        [6] = xi.kokbaHostel.room.lineup,
        [7] = holder ~= 0 and 1 or 0, -- Current slot is taken
    })
end

-- Handle check in, setup and entry at the entrance
xi.kokbaHostel.onEntranceTrigger = function(player)
    local slot        = currentSlot()
    local reservation = player:getCharVar('[Hostel]Reservation')
    local untilStart  = reservation - GetSystemTime()

    -- Player confirms their reservation by checking in up to 15 minutes early
    if untilStart > 0 and untilStart <= 900 then
        local _, confirmedBy = getSlotHolders(reservation)
        if confirmedBy == 0 then
            holdSlot(player, reservation, true)
            player:setLocalVar('[Hostel]Notified', reservation)
            player:startEvent(xi.kokbaHostel.event.CONFIRMED, reservation - xi.time.VANADIEL_EPOCH, 1)

            return
        end
    end

    -- Reserved slot has started but the room is not set up yet
    if
        reservation == slot and
        not isRoomOpen()
    then
        local _, confirmedBy = getSlotHolders(slot)

        if
            confirmedBy == player:getID() or
            player:getLocalVar('[Hostel]Notified') == slot
        then
            player:startEvent(xi.kokbaHostel.event.SETUP, setupResult.START)
        else
            -- Player never checked in, so anyone can still take the slot until attendants are picked
            player:setLocalVar('[Hostel]Notified', slot)
            player:startEvent(xi.kokbaHostel.event.LATE, slot - xi.time.VANADIEL_EPOCH, 1)
        end

        return
    end

    local accessType = xi.kokbaHostel.access.NONE
    if xi.kokbaHostel.isRoomOwner(player) then
        accessType = xi.kokbaHostel.access.OWNER
    elseif isRoomOpen() then
        accessType = xi.kokbaHostel.access.PASSWORD
    end

    xi.kokbaHostel.startEntranceEvent(player, accessType)
end

-- Returns the fee on success, otherwise a reserveResult
local function reserve(player, slot)
    local currentHour = currentSlot()

    if
        slot % 3600 ~= 0 or
        slot < currentHour or
        slot > currentHour + 48 * 3600 or
        player:getCharVar('[Hostel]Reservation') ~= 0
    then
        return reserveResult.TROUBLE
    end

    -- Current slot can still be taken if it was never confirmed
    -- Slots that were open before the last server start are blocked, same as what the client shows
    local reservedBy, confirmedBy = getSlotHolders(slot)
    local isRunning               = slot == currentHour
    if
        confirmedBy ~= 0 or
        (not isRunning and reservedBy ~= 0) or
        (not isRunning and slot - 48 * 3600 <= xi.kokbaHostel.serverStart)
    then
        return reserveResult.TROUBLE
    end

    if player:getGil() < xi.kokbaHostel.price.ROOM then
        return reserveResult.NO_GIL
    end

    player:delGil(xi.kokbaHostel.price.ROOM)
    player:setCharVar('[Hostel]Reservation', slot, slot + 3600)
    holdSlot(player, slot, isRunning)
    player:messageSpecial(zones[xi.zone.AHT_URHGAN_WHITEGATE].text.HOSTEL_PAY_FEE, xi.kokbaHostel.price.ROOM)

    -- Reset attendants in case the last party moved them
    if isRunning then
        for index = 0, 3 do
            moveAttendant(assert(GetNPCByID(zones[xi.zone.AHT_URHGAN_WHITEGATE].npc.ATTENDANT_OFFSET + index)), 0)
        end
    end

    return xi.kokbaHostel.price.ROOM
end

local function enter(player)
    local room = xi.kokbaHostel.room

    if
        not xi.kokbaHostel.isRoomOwner(player) and
        (not isRoomOpen() or player:getLocalVar('[Hostel]Password') ~= room.slot)
    then
        player:updateEvent(entryResult.TROUBLE)
        player:setLocalVar('noPosUpdate', 1)

        return
    end

    if not isAdmitted(player) then
        if player:getGil() < xi.kokbaHostel.price.ROOM then
            player:updateEvent(entryResult.NO_GIL)
            player:setLocalVar('noPosUpdate', 1)

            return
        end

        player:delGil(xi.kokbaHostel.price.ROOM)
        player:setCharVar('[Hostel]Admission', room.slot, room.slot + 3600)
        player:messageSpecial(zones[xi.zone.AHT_URHGAN_WHITEGATE].text.HOSTEL_PAY_FEE, xi.kokbaHostel.price.ROOM)
    end

    local hasOpenedPack = player:getCharVar('[Hostel]PackSlot') == room.slot
    player:updateEvent(hasOpenedPack and entryResult.NO_PACK or entryResult.PACK, 1)

    -- Give the pack after the player has been warped inside
    player:timer(100, function(playerArg)
        if
            xi.kokbaHostel.isInside(playerArg) and
            isAdmitted(playerArg)
        then
            beginVisit(playerArg)
        end
    end)
end

-- Handle the password, entering and new reservations
local function onMenuUpdate(player, option)
    if type(option) == 'string' then
        if
            not isRoomOpen() or
            option ~= xi.kokbaHostel.room.password
        then
            player:updateEvent(passwordResult.WRONG)

            return
        end

        player:setLocalVar('[Hostel]Password', xi.kokbaHostel.room.slot)
        player:updateEvent(passwordResult.CORRECT)
        player:updateEventString(option, option, option, option)

        return
    end

    if option == entranceOption.ENTER then
        enter(player)

        return
    end

    local slot = option + xi.time.VANADIEL_EPOCH
    if option == entranceOption.RESERVE_NOW then
        slot = currentSlot()
    end

    player:updateEvent(reserve(player, slot))
end

-- Attendants are picked first, then the password is set
local function onSetupUpdate(player, npc, option)
    local room           = xi.kokbaHostel.room
    local slot           = currentSlot()
    local _, confirmedBy = getSlotHolders(slot)

    -- Slot was taken by someone else or has already ended
    if
        player:getCharVar('[Hostel]Reservation') ~= slot or
        (confirmedBy ~= 0 and confirmedBy ~= player:getID()) or
        isRoomOpen()
    then
        player:updateEvent(setupResult.TROUBLE)

        return
    end

    if type(option) == 'string' then
        -- Attendants need to be picked first and the password can't be empty
        if
            room.slot ~= slot or
            option == ''
        then
            player:updateEvent(passwordResult.INVALID)

            return
        end

        room.password = option
        player:updateEvent(passwordResult.ACCEPTED)
        player:updateEventString(option, option, option, option)

        return
    end

    room.slot     = slot
    room.ownerId  = player:getID()
    room.lineup   = bit.band(option, 0xFFFF)
    room.password = ''

    holdSlot(player, slot, true)
    setLineup(room.lineup)

    player:messageText(npc, zones[xi.zone.AHT_URHGAN_WHITEGATE].text.HOSTEL_ATTENDANTS_SELECTED, false, 6)
    player:updateEvent(setupResult.READY)
end

-- Send updates to the entrance menu or the room setup
xi.kokbaHostel.onEntranceEventUpdate = function(player, csid, option, npc)
    if csid == xi.kokbaHostel.event.ENTRANCE then
        onMenuUpdate(player, option)
    elseif csid == xi.kokbaHostel.event.SETUP then
        onSetupUpdate(player, npc, option)
    end
end

-----------------------------------
-- Leaving
-----------------------------------

-- Remove effects gained from items inside the hostel
local function removeEffects(player)
    player:setLocalVar('[Hostel]Visiting', 0)
    player:delStatusEffect(xi.effect.FOOD)

    -- Capture needed
    player:delStatusEffect(xi.effect.COSTUME)

    -- Drinks are tier 0, but so are Battery Charge and Regeneration so those are removed as well
    local drinkEffects =
    {
        xi.effect.REGEN,
        xi.effect.REFRESH, -- Capture needed
    }

    for _, effectId in ipairs(drinkEffects) do
        local effect = player:getStatusEffect(effectId)
        if effect and effect:getTier() == 0 then
            player:delStatusEffect(effectId)
        end
    end
end

-- Clean up everything from the party, the event handles the warp out
xi.kokbaHostel.onLeave = function(player)
    removeEffects(player)
    savePack(player)
    player:delContainerItems(xi.inv.TEMP_ITEMS)

    -- Reset zone music in case the bard was playing a song
    player:changeMusic(xi.musicSlot.ZONE_DAY, 178)
    player:changeMusic(xi.musicSlot.ZONE_NIGHT, 178)
end

-- Used when the slot ends and when a player logs back in after it has ended
local function endVisit(player)
    player:messageText(player, zones[xi.zone.AHT_URHGAN_WHITEGATE].text.HOSTEL_SLOT_ENDED, false, 6)

    player:startEvent(xi.kokbaHostel.event.TIME_UP)
end

-- Answer the time up event before it warps the player out
xi.kokbaHostel.onTimeUpEventUpdate = function(player)
    player:updateEvent(GetSystemTime() % 60, 1)
    xi.kokbaHostel.onLeave(player)
end

-----------------------------------
-- Zone
-----------------------------------

-- Record the server start and reset all reservations
xi.kokbaHostel.onInitialize = function(zone)
    xi.kokbaHostel.serverStart = GetSystemTime() - zone:getUptime()

    -- Reservations do not carry over a restart, so clear anything left on players
    ClearCharVarFromAll('[Hostel]Reservation')
    ClearCharVarFromAll('[Hostel]Admission')
    ClearCharVarFromAll('[Hostel]PackSlot')
end

-- Save the pack on logout, otherwise remove item effects
xi.kokbaHostel.onZoneOut = function(player)
    if player:getLocalVar('[Hostel]Visiting') == 0 then
        return
    end

    -- Player logged out inside, save the pack for when they return
    if xi.kokbaHostel.isInside(player) then
        savePack(player)

        return
    end

    removeEffects(player)
end

-- Return the pack to players who logged out inside, or remove them if the slot ended
xi.kokbaHostel.afterZoneIn = function(player)
    -- Player left the zone any other way, so they get a new pack next time
    if not xi.kokbaHostel.isInside(player) then
        if player:getCharVar('[Hostel]PackSlot') ~= 0 then
            player:setCharVar('[Hostel]PackSlot', 0)
        end

        return
    end

    -- Slot ended while the player was logged out, onZoneTick may have started the event already
    if not isAdmitted(player) then
        if not player:isInEvent() then
            endVisit(player)
        end

        return
    end

    beginVisit(player)
end

-- Remove players when the slot ends and warn them for the last 5 minutes
xi.kokbaHostel.onZoneTick = function(zone)
    local minute     = math.floor(GetSystemTime() / 60)
    local lastMinute = zone:getLocalVar('[Hostel]LastMinute')

    -- Only run once per minute
    if minute == lastMinute then
        return
    end

    zone:setLocalVar('[Hostel]LastMinute', minute)

    local isOver = math.floor(minute / 60) ~= math.floor(lastMinute / 60)
    if isOver then
        xi.kokbaHostel.bookings[currentSlot() - 3600] = nil
    end

    for _, player in pairs(zone:getPlayers()) do
        if xi.kokbaHostel.isInside(player) then
            if not isAdmitted(player) then
                -- Let the event queue on the hour, otherwise wait for the player to finish their event
                if isOver or not player:isInEvent() then
                    endVisit(player)
                end
            elseif minute % 60 >= 55 then
                player:messageText(player, zones[xi.zone.AHT_URHGAN_WHITEGATE].text.HOSTEL_SLOT_ENDING, false, 6)
            end
        end
    end
end
