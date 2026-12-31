-----------------------------------
-- Kokba Hostel
-- System time is stubbed and only moves when a test changes it
-----------------------------------
local ffi           = require('ffi')
local packetReader  = require('scripts.tests.helpers.packet_reader')
local raisingClient = require('scripts.tests.systems.chocobo_raising.client')
local zoning        = require('scripts.tests.helpers.zoning')

ffi.cdef [[
    typedef struct {
        uint16_t id : 9;
        uint16_t size : 7;
        uint16_t sync;
        uint32_t UniqueNo;
        uint16_t ActIndex;
        uint16_t padding00;
        uint8_t  String[16];
    } GP_CLI_COMMAND_PASSWARDS;
]]

describe('Kokba Hostel', function()
    local ID         = zones[xi.zone.AHT_URHGAN_WHITEGATE]
    local reserveNow = 0xFFFFFFFE
    local enter      = 0xFFFFFFFF
    local attendants = 0x10000
    local entrance   = { x = 169.853, y = -6.000, z = -63.926 }
    local exit       = { x = 107.108, y = -5.999, z = -96.100 }

    -- Start at least an hour ahead of the real time so char vars do not expire during a test
    local hour
    local now
    local serverStart

    -- Spawn a player with gil at the entrance
    local function visitor()
        local player = xi.test.world:spawnPlayer({ zone = xi.zone.AHT_URHGAN_WHITEGATE })
        player:setGil(5000)

        return player, raisingClient.forNPC(player, '_1e6')
    end

    -- Enter a password and return the result
    local function typePassword(client, password)
        local packet = ffi.new('GP_CLI_COMMAND_PASSWARDS', { UniqueNo = client.player:getID(), ActIndex = client.player:getTargID() })
        ffi.copy(packet.String, password)
        client.player.packets:clear()
        client.player.packets:send(0x060, packet, assert(ffi.sizeof(packet)))

        return assert(raisingClient.replies(client)[1], 'Expected an answer to the password')[0]
    end

    -- Reserve the current slot and finish the setup
    local function host(lineup)
        local player, client = visitor()

        raisingClient.talk(client)
        assert(raisingClient.send(client, reserveNow)[0] == xi.kokbaHostel.price.ROOM, 'Could not book the running hour')
        raisingClient.finish(client)

        local start = raisingClient.talk(client)
        assert(start.eventId == xi.kokbaHostel.event.SETUP, string.format('Expected the setup, got event %d', start.eventId))
        assert(raisingClient.send(client, attendants + (lineup or 0))[0] == 0, 'The setup was refused')
        assert(typePassword(client, 'mochi') == 4, 'The password was refused')
        raisingClient.finish(client)

        return player, client
    end

    local function restart(zone)
        xi.kokbaHostel.bookings = {}
        xi.kokbaHostel.room     = { slot = 0, ownerId = 0, lineup = 0, password = '' }
        xi.kokbaHostel.onInitialize(zone)
    end

    -- Enter the hostel and wait for the party pack
    local function goIn(player, client, password)
        raisingClient.talk(client)
        if password then
            assert(typePassword(client, password) == 2, 'Wrong password')
        end

        local reply, moved = player.events:updateWithPosition(nil, enter, entrance)
        raisingClient.finish(client)
        xi.test.world:tick()

        return reply, moved
    end

    local function goOut(player)
        player.entities:gotoAndTrigger(ID.npc.HOSTEL_ENTRANCE + 2)
        player.events:updateWithPosition(xi.kokbaHostel.event.EXIT, 1, exit)
        player.events:finish(nil, 1)
    end

    local function packSize(player)
        local count = 0
        for _, itemId in ipairs(xi.kokbaHostel.partyPack) do
            if player:hasItem(itemId, xi.inv.TEMP_ITEMS) then
                count = count + 1
            end
        end

        return count
    end

    -- Name is hidden on these messages, which sets the high bit of the message ID
    local function wasTold(player, messageId)
        for _, packet in ipairs(player.packets:getIncoming()) do
            if
                packet.type == 0x036 and
                bit.band(packetReader.readU16(packet.data, 0x0A), 0x7FFF) == messageId
            then
                return true
            end
        end

        return false
    end

    local function expectPutOut(player)
        now = now + 9
        local reply, moved = player.events:updateWithPosition(xi.kokbaHostel.event.TIME_UP, 0, exit)
        assert(reply == now % 60 and moved, 'The player is still inside')
        player.events:finish()
        assert(not xi.kokbaHostel.isInside(player), 'The player is still inside')
    end

    -- Load the zone and keep it ticking when no one else is there
    setup(function()
        local _ = xi.test.world:spawnPlayer({ zone = xi.zone.AHT_URHGAN_WHITEGATE })
    end)

    before_each(function()
        local realTime = GetSystemTime()
        hour = realTime - realTime % 3600 + 7200
        now  = hour + 600

        stub('GetSystemTime', function()
            return now
        end)

        -- Far enough back that all slots are available
        serverStart                = xi.kokbaHostel.serverStart
        xi.kokbaHostel.serverStart = hour - 3600 * 24 * 7

        -- Tick the zone for the new hour before anyone is inside
        xi.test.world:tick()
    end)

    after_each(function()
        xi.kokbaHostel.serverStart = serverStart
        xi.kokbaHostel.bookings    = {}
        xi.kokbaHostel.room        = { slot = 0, ownerId = 0, lineup = 0, password = '' }
    end)

    describe('reservations', function()
        it('offers only slots more than 48 hours after the server start', function()
            local player, client       = visitor()
            local start                = hour - xi.time.VANADIEL_EPOCH
            xi.kokbaHostel.serverStart = hour - 3600 * 10

            assert(raisingClient.talk(client).params[3] == start - 3600 * 10, 'The server start is not shown')
            assert(raisingClient.send(client, start + 3600 * 38)[0] == 0xFFFFFFFF, 'Booked a lost slot')
            assert(player:getGil() == 5000)
            assert(raisingClient.send(client, start + 3600 * 39)[0] == xi.kokbaHostel.price.ROOM)
        end)

        it('offers the current slot right after a server start', function()
            local _, client            = visitor()
            xi.kokbaHostel.serverStart = now

            raisingClient.talk(client)
            assert(raisingClient.send(client, reserveNow)[0] == xi.kokbaHostel.price.ROOM)
        end)

        it('reserves a later slot once and shows it as taken', function()
            local player, client = visitor()
            local slot           = hour + 3600 * 40

            raisingClient.talk(client)
            assert(raisingClient.send(client, slot - xi.time.VANADIEL_EPOCH)[0] == xi.kokbaHostel.price.ROOM)
            assert(raisingClient.send(client, slot + 3600 - xi.time.VANADIEL_EPOCH)[0] == 0xFFFFFFFF, 'Booked a second slot')
            raisingClient.finish(client)
            assert(player:getGil() == 5000 - xi.kokbaHostel.price.ROOM)

            local start = raisingClient.talk(client)
            assert(start.params[0] == 0 and start.params[1] == 0 and start.params[2] == 2 ^ 7, 'Slot 39 is not shown as taken')
            assert(start.params[4] == slot - xi.time.VANADIEL_EPOCH, 'The own reservation is not shown')
            raisingClient.finish(client)

            local _, rival = visitor()
            raisingClient.talk(rival)
            assert(raisingClient.send(rival, slot - xi.time.VANADIEL_EPOCH)[0] == 0xFFFFFFFF, 'Booked a taken slot')
        end)

        it('refuses invalid slots', function()
            local player, client = visitor()
            local start          = hour - xi.time.VANADIEL_EPOCH

            raisingClient.talk(client)
            for _, option in ipairs({ 0, start - 3600, start + 3600 + 1, start + 3600 * 49 }) do
                assert(raisingClient.send(client, option)[0] == 0xFFFFFFFF, string.format('Option %d was accepted', option))
            end

            player:setGil(xi.kokbaHostel.price.ROOM - 1)
            assert(raisingClient.send(client, start + 3600)[0] == 0xFFFFFFFE, 'Booked without the fee')
            assert(player:getGil() == xi.kokbaHostel.price.ROOM - 1)
        end)

        it('keeps the slot for a player who checks in early', function()
            local _, client = visitor()
            raisingClient.talk(client)
            raisingClient.send(client, hour + 3600 - xi.time.VANADIEL_EPOCH)
            raisingClient.finish(client)

            now = hour + 3600 - 900
            assert(raisingClient.talk(client).eventId == xi.kokbaHostel.event.CONFIRMED)
            raisingClient.finish(client)

            now = hour + 3600
            local _, rival = visitor()
            assert(raisingClient.talk(rival).params[7] == 1, 'The slot is not shown as occupied')
            assert(raisingClient.send(rival, reserveNow)[0] == 0xFFFFFFFF, 'A confirmed slot was taken over')

            assert(raisingClient.talk(client).eventId == xi.kokbaHostel.event.SETUP)
        end)

        it('lets another player take the slot if the owner is late', function()
            local _, client = visitor()
            raisingClient.talk(client)
            raisingClient.send(client, hour + 3600 - xi.time.VANADIEL_EPOCH)
            raisingClient.finish(client)

            now = hour + 3600 + 60
            assert(raisingClient.talk(client).eventId == xi.kokbaHostel.event.LATE)
            raisingClient.finish(client)

            host()

            assert(raisingClient.talk(client).params[0] == 1, 'The late owner is not asked for the password')
        end)

        it('refuses the setup after the slot is taken', function()
            local _, client = visitor()
            raisingClient.talk(client)
            raisingClient.send(client, hour + 3600 - xi.time.VANADIEL_EPOCH)
            raisingClient.finish(client)

            now = hour + 3600 + 60
            raisingClient.talk(client)
            raisingClient.finish(client)
            assert(raisingClient.talk(client).eventId == xi.kokbaHostel.event.SETUP)

            local _, rival = visitor()
            raisingClient.talk(rival)
            assert(raisingClient.send(rival, reserveNow)[0] == xi.kokbaHostel.price.ROOM)

            assert(raisingClient.send(client, attendants)[0] == 0xFFFFFFFF, 'Two players got the same slot')
        end)
    end)

    describe('entry', function()
        it('asks again after an empty password', function()
            local _, client = visitor()
            raisingClient.talk(client)
            raisingClient.send(client, reserveNow)
            raisingClient.finish(client)

            raisingClient.talk(client)
            assert(raisingClient.send(client, attendants)[0] == 0)
            assert(typePassword(client, '') == 3)
            assert(typePassword(client, 'mochi') == 4)
        end)

        it('gives the owner the full pack for free', function()
            local player, client = host()
            local gil            = player:getGil()
            local reply, moved   = goIn(player, client)

            assert(reply == 1 and moved, 'The owner was not let in')
            assert(player:getGil() == gil)
            assert(packSize(player) == 52, string.format('Expected 52 items, got %d', packSize(player)))
        end)

        it('does not send the server start from the inside door', function()
            local player, client = host()
            goIn(player, client)

            local params = raisingClient.talk(raisingClient.forNPC(player, ID.npc.HOSTEL_ENTRANCE)).params
            assert(params[0] == 4 and params[3] == 0)
        end)

        it('charges a guest once after the correct password', function()
            host()
            local guest, client = visitor()

            assert(raisingClient.talk(client).params[0] == 1)
            assert(typePassword(client, 'cake') == 1)

            local reply, moved = guest.events:updateWithPosition(nil, enter, entrance)
            assert(reply == -3 and not moved, 'Let in without the password')
            assert(guest:getGil() == 5000)
            raisingClient.finish(client)

            reply, moved = goIn(guest, client, 'mochi')
            assert(reply == 1 and moved, 'The guest was not let in')
            assert(guest:getGil() == 5000 - xi.kokbaHostel.price.ROOM)
            assert(packSize(guest) == 51 and not guest:hasItem(xi.item.WEDDING_BELL, xi.inv.TEMP_ITEMS))

            goOut(guest)
            local params = raisingClient.talk(client).params
            assert(params[0] == 1 and params[4] == 0, 'A paid guest has no reservation')
            raisingClient.finish(client)

            goIn(guest, client, 'mochi')
            assert(guest:getGil() == 5000 - xi.kokbaHostel.price.ROOM, 'The guest paid twice')

            local inside = raisingClient.talk(raisingClient.forNPC(guest, ID.npc.HOSTEL_ENTRANCE)).params
            assert(inside[0] == 2 and inside[3] == 0, 'Expected the entry only message')
        end)

        it('refuses a guest without enough gil', function()
            host()
            local guest, client = visitor()
            guest:setGil(xi.kokbaHostel.price.ROOM - 1)

            local reply, moved = goIn(guest, client, 'mochi')
            assert(reply == -2 and not moved)
            assert(packSize(guest) == 0)
        end)

        it('returns only what was left of the pack', function()
            local player, client = host()
            goIn(player, client)
            player:addStatusEffect(xi.effect.FOOD, { duration = 1800, origin = player })
            player:delItem(xi.item.CRACKER, 1, xi.inv.TEMP_ITEMS)

            goOut(player)
            assert(packSize(player) == 0, 'The pack was not taken back')
            player.assert.no:hasEffect(xi.effect.FOOD)

            local reply = goIn(player, client)
            assert(reply == 0, 'Announced a new pack')
            assert(packSize(player) == 51 and not player:hasItem(xi.item.CRACKER, xi.inv.TEMP_ITEMS))
        end)
    end)

    it('gives one pack per visit', function()
        local player, client = host()
        goIn(player, client)
        player:delItem(xi.item.CRACKER, 1, xi.inv.TEMP_ITEMS)

        player.entities:gotoAndTrigger(ID.npc.HOSTEL_ENTRANCE)
        player.events:updateWithPosition(nil, enter, entrance)
        player.events:finish()
        xi.test.world:tick()
        assert(packSize(player) == 51, string.format('Expected 51 items, got %d', packSize(player)))
    end)

    describe('a server restart', function()
        it('cancels a later reservation', function()
            local player, client = visitor()
            raisingClient.talk(client)
            raisingClient.send(client, hour + 3600 * 40 - xi.time.VANADIEL_EPOCH)
            raisingClient.finish(client)
            restart(player:getZone())

            local params = raisingClient.talk(client).params
            assert(params[2] == 0 and params[4] == 0, 'The reservation is still there')
            assert(raisingClient.send(client, reserveNow)[0] == xi.kokbaHostel.price.ROOM, 'Could not book again')
        end)

        it('ends the current party', function()
            local owner, client      = host()
            local guest, guestClient = visitor()
            goIn(guest, guestClient, 'mochi')
            goOut(guest)
            restart(owner:getZone())

            local params = raisingClient.talk(client).params
            assert(params[0] == 0 and params[4] == 0 and params[7] == 0, 'The room is still taken')
            raisingClient.finish(client)

            -- Guest has to pay again for the next party
            host()
            local gil   = guest:getGil()
            local reply = goIn(guest, guestClient, 'mochi')
            assert(reply == 1 and guest:getGil() == gil - xi.kokbaHostel.price.ROOM, 'The old admission still counts')
            assert(packSize(guest) == 51)
        end)
    end)

    describe('attendants', function()
        it('wear the chosen lineup', function()
            local player = host(0x3210)
            local second = assert(GetNPCByID(ID.npc.ATTENDANT_OFFSET + 1))
            player.packets:clear()
            player:sendEntityUpdateToPlayer(second, xi.entityUpdate.ENTITY_UPDATE, xi.updateType.UPDATE_ALL_MOB)

            local face, race, body
            for _, packet in ipairs(player.packets:getIncoming()) do
                if packet.type == 0x00E then
                    face = packet.data[0x32]
                    race = packet.data[0x33]
                    body = packetReader.readU16(packet.data, 0x36)
                end
            end

            assert(face == 4 and race == xi.race.HUME_F and body == 8223, 'The second attendant is not type B')
        end)

        it('sell only what is missing from the pack', function()
            local player, client = host()
            goIn(player, client)
            player:delItem(xi.item.CRACKER, 1, xi.inv.TEMP_ITEMS)

            local gil       = player:getGil()
            local attendant = raisingClient.forNPC(player, ID.npc.ATTENDANT_OFFSET)
            local start     = raisingClient.talk(attendant)
            assert(start.eventId == xi.kokbaHostel.event.ATTENDANT_OFFSET)
            assert(start.params[0] == 0xFFFFFFFD and start.params[1] == 0xFFFFF and start.params[3] == 1)

            assert(raisingClient.send(attendant, 1 + 2 * 65536)[3] == 0, 'Sold an item the player has')
            assert(raisingClient.send(attendant, 1 + 52 * 65536)[3] == 0, 'Sold an item that is not in the pack')
            assert(player:getGil() == gil)

            local reply = raisingClient.send(attendant, 1 + 1 * 65536)
            assert(reply[0] == 0xFFFFFFFF and reply[3] == 1)
            assert(player:getGil() == gil - xi.kokbaHostel.price.ITEM)
            assert(packSize(player) == 52)
        end)

        it('refuse to sell the Wedding Bell to a guest or anything without enough gil', function()
            host()
            local guest, client = visitor()
            goIn(guest, client, 'mochi')
            guest:delItem(xi.item.CRACKER, 1, xi.inv.TEMP_ITEMS)
            guest:setGil(xi.kokbaHostel.price.ITEM - 1)

            local attendant = raisingClient.forNPC(guest, ID.npc.ATTENDANT_OFFSET)
            assert(raisingClient.talk(attendant).params[3] == 0, 'Guest has the owner menu')
            assert(raisingClient.send(attendant, 1 + 1 * 65536)[3] == 0, 'Sold without enough gil')

            guest:setGil(5000)
            assert(raisingClient.send(attendant, 1)[3] == 0, 'Sold the Wedding Bell to a guest')
            assert(guest:getGil() == 5000)
        end)

        it('move for the owner but not for guests', function()
            local player, client = host()
            local guest, visit   = visitor()
            local attendant      = assert(GetNPCByID(ID.npc.ATTENDANT_OFFSET))
            goIn(player, client)
            goIn(guest, visit, 'mochi')

            guest.entities:gotoAndTrigger(ID.npc.ATTENDANT_OFFSET)
            guest.events:update(nil, 3 + 2 * 65536)
            assert(math.abs(attendant:getXPos() - 187.590) < 0.01, 'Moved for a guest')

            player.entities:gotoAndTrigger(ID.npc.ATTENDANT_OFFSET)
            player.events:update(nil, 3 + 2 * 65536)
            assert(math.abs(attendant:getXPos() - 167.320) < 0.01, 'Did not move for the owner')
        end)

        it('return to their default positions when the current slot is reserved', function()
            local attendant = assert(GetNPCByID(ID.npc.ATTENDANT_OFFSET))
            local _, client = visitor()
            attendant:setPos(178.485, -6.500, -92.740, 192)

            raisingClient.talk(client)
            raisingClient.send(client, reserveNow)
            assert(math.abs(attendant:getXPos() - 187.590) < 0.01)
        end)

        it('remove food effects', function()
            local player, client = host()
            goIn(player, client)
            player:addStatusEffect(xi.effect.FOOD, { duration = 1800, origin = player })

            player.entities:gotoAndTrigger(ID.npc.ATTENDANT_OFFSET + 3)
            player.events:finish(nil, 2)
            player.assert.no:hasEffect(xi.effect.FOOD)
        end)
    end)

    describe('zoning in at a spot inside', function()
        local function arriveAt(player, pos)
            assert(zoning.zoneOut(player, xi.zone.AHT_URHGAN_WHITEGATE, { pos.x, pos.y, pos.z, 0 }) == 'login', 'The player did not zone out')
            player.network:zoneIn()
            xi.test.world:skipTime(5)
            xi.test.world:tick()
        end

        local function arriveInside(player)
            player:gotoZone(xi.zone.BASTOK_MINES)
            player.network:drain()
            arriveAt(player, entrance)
        end

        it('gives the pack to a member of the current party', function()
            local player = host()
            arriveInside(player)

            assert(xi.kokbaHostel.isInside(player), 'The owner was moved out')
            assert(packSize(player) == 52, string.format('Expected 52 items, got %d', packSize(player)))
        end)

        it('gives back only what was left after a logout inside', function()
            local player, client = host()
            goIn(player, client)
            player:delItem(xi.kokbaHostel.partyPack[1], 1, xi.inv.TEMP_ITEMS)
            player:delItem(xi.kokbaHostel.partyPack[52], 1, xi.inv.TEMP_ITEMS)

            -- Zone out and back in to the same position, same as a logout
            player.network:drain()
            arriveAt(player, entrance)

            assert(xi.kokbaHostel.isInside(player), 'The owner was moved out')
            assert(packSize(player) == 50, string.format('Expected 50 items, got %d', packSize(player)))
            assert(not player:hasItem(xi.kokbaHostel.partyPack[1], xi.inv.TEMP_ITEMS))
            assert(not player:hasItem(xi.kokbaHostel.partyPack[52], xi.inv.TEMP_ITEMS))
        end)

        it('removes the owner after a server restart', function()
            local player, client = host()
            goIn(player, client)
            player.network:drain()
            restart(player:getZone())
            arriveAt(player, entrance)

            expectPutOut(player)
        end)

        it('gives a new pack to an owner who left the zone', function()
            local player, client = host()
            goIn(player, client)
            player:delItem(xi.kokbaHostel.partyPack[1], 1, xi.inv.TEMP_ITEMS)
            goOut(player)
            goIn(player, client)
            assert(packSize(player) == 51, string.format('Expected 51 items, got %d', packSize(player)))

            player:gotoZone(xi.zone.BASTOK_MINES)
            player.network:drain()
            arriveAt(player, exit)
            goIn(player, client)

            assert(packSize(player) == 52, string.format('Expected 52 items, got %d', packSize(player)))
        end)

        it('removes other players with the time up event', function()
            host()
            local stranger = visitor()
            arriveInside(stranger)

            expectPutOut(stranger)
        end)

        it('removes the owner after the slot has ended', function()
            local player = host()
            now = hour + 3600
            xi.test.world:tick()
            arriveInside(player)

            expectPutOut(player)
        end)

        it('only removes the player once if the minute changes while they load', function()
            local player = host()
            player:gotoZone(xi.zone.BASTOK_MINES)
            player.network:drain()
            now = hour + 3600
            xi.test.world:tick()

            zoning.zoneOut(player, xi.zone.AHT_URHGAN_WHITEGATE, { entrance.x, entrance.y, entrance.z, 0 })
            player.network:zoneIn()
            now = now + 60
            xi.test.world:tick()
            assert(player:isInEvent(), 'The event did not start')

            player.packets:clear()
            xi.test.world:skipTime(5)
            xi.test.world:tick()
            assert(not wasTold(player, ID.text.HOSTEL_SLOT_ENDED), 'Removed twice')
            expectPutOut(player)
        end)
    end)

    local function useItems(player)
        player:addStatusEffect(xi.effect.FOOD, { duration = 1800, origin = player })
        player:addStatusEffect(xi.effect.COSTUME, { power = 118, duration = 1800, origin = player })
        player:addStatusEffect(xi.effect.REFRESH, { power = 1, duration = 90, origin = player, tick = 3 })
        player:addStatusEffect(xi.effect.REGEN, { power = 12, duration = 60, origin = player, tick = 3, tier = 2 })
    end

    local function expectNoItemEffects(player)
        player.assert.no:hasEffect(xi.effect.FOOD)
        player.assert.no:hasEffect(xi.effect.COSTUME)
        player.assert.no:hasEffect(xi.effect.REFRESH)
    end

    it('removes item effects when warping out', function()
        local player, client = host()
        goIn(player, client)
        useItems(player)

        player.network:drain()
        zoning.zoneOut(player, xi.zone.BASTOK_MINES, { 0, 0, 0, 0 })
        player.network:zoneIn()
        assert(player:getZoneID() == xi.zone.BASTOK_MINES)
        expectNoItemEffects(player)
    end)

    it('removes all players when the slot ends', function()
        local player, client = host()
        goIn(player, client)
        useItems(player)

        now = hour + 3240
        player.packets:clear()
        xi.test.world:tick()
        assert(not wasTold(player, ID.text.HOSTEL_SLOT_ENDING), 'Warned too early')

        for minute = 55, 59 do
            now = hour + minute * 60
            player.packets:clear()
            xi.test.world:tick()
            assert(wasTold(player, ID.text.HOSTEL_SLOT_ENDING), string.format('No warning at minute %d', minute))
        end

        player.events:expectNotInEvent()

        now = hour + 3600
        xi.test.world:tick()

        expectPutOut(player)
        expectNoItemEffects(player)
        player.assert:hasEffect(xi.effect.REGEN)
        assert(packSize(player) == 0)
        assert(raisingClient.talk(client).params[0] == 0, 'The old owner still has access')
    end)

    it('gives a new pack for the next slot to a guest who was moved out by other means', function()
        host()
        local guest, client = visitor()
        goIn(guest, client, 'mochi')
        guest:delItem(xi.item.CRACKER, 1, xi.inv.TEMP_ITEMS)
        guest:setPos(exit.x, exit.y, exit.z)

        now = hour + 3600
        xi.test.world:tick()
        host()
        goIn(guest, client, 'mochi')
        assert(packSize(guest) == 51)
    end)

    it('waits for the current event to finish before removing the player', function()
        local player, client = host()
        goIn(player, client)
        player.entities:gotoAndTrigger(ID.npc.ATTENDANT_OFFSET)

        now = hour + 3600
        xi.test.world:tick()
        player.events:finish(xi.kokbaHostel.event.ATTENDANT_OFFSET, 0)

        expectPutOut(player)
    end)

    it('removes players that are not in the current party', function()
        local player, client = host()
        goIn(player, client)

        now = hour + 3600
        xi.test.world:tick()
        player.events:finish(xi.kokbaHostel.event.TIME_UP, 0)

        now = now + 60
        xi.test.world:tick()
        expectPutOut(player)
        assert(packSize(player) == 0)

        -- Next party is not removed
        local owner, visit = host()
        goIn(owner, visit)
        now = now + 60
        xi.test.world:tick()
        owner.events:expectNotInEvent()
    end)

    it('only shows a message at the exit door from outside', function()
        local player = visitor()
        player.packets:clear()
        player.entities:gotoAndTrigger('_1e8')
        player.events:expectNotInEvent()
        assert(wasTold(player, ID.text.HOSTEL_EXIT_ONLY))
    end)

    describe('Ohsi Shomahl', function()
        local function talkToBard(player)
            local client = raisingClient.forNPC(player, 'Ohsi_Shomahl')
            local params = raisingClient.talk(client).params
            raisingClient.finish(client)

            return params
        end

        it('introduces herself once', function()
            local player = visitor()

            assert(talkToBard(player)[4] == 0)
            assert(talkToBard(player)[4] == 1)
        end)

        it('shows every song', function()
            local params = talkToBard(visitor())

            assert(params[0] == 0)
            assert(params[1] == 0)
            assert(params[2] == 0)
            assert(params[3] == 0)
        end)
    end)
end)
