-----------------------------------
-- Assault: Extermination
-- Covers what is specific to this assault: the roster, the Undead,
-- the kill count and the retail positions and level bands.
-----------------------------------
describe('Extermination', function()
    local ID = zones[xi.zone.ILRUSI_ATOLL]

    -- The 20 carrion are the 20 ids from the first Carrion Crab.
    local firstCarrionId = ID.mob.CARRION_CRAB
    local lastCarrionId  = ID.mob.CARRION_CRAB + 19

    local undeadIds = { ID.mob.UNDEAD_CRAB, ID.mob.UNDEAD_LEECH, ID.mob.UNDEAD_SLIME, ID.mob.UNDEAD_TOAD }

    local families =
    {
        { carrion = 'Carrion_Crab',  undeadId = ID.mob.UNDEAD_CRAB,  minLevel = 74, maxLevel = 77 },
        { carrion = 'Carrion_Leech', undeadId = ID.mob.UNDEAD_LEECH, minLevel = 74, maxLevel = 77 },
        { carrion = 'Carrion_Slime', undeadId = ID.mob.UNDEAD_SLIME, minLevel = 75, maxLevel = 77 },
        { carrion = 'Carrion_Toad',  undeadId = ID.mob.UNDEAD_TOAD,  minLevel = 76, maxLevel = 77 },
    }

    ---@type CClientEntityPair
    local player
    local instance

    local function enterExtermination(levelCap)
        player = xi.test.world:spawnPlayer({ zone = xi.zone.ARRAPAGO_REEF, level = 75 })
        player:setLocalVar('AssaultCap', levelCap)
        player:createInstance(xi.assault.instance.EXTERMINATION)
        xi.test.world:tick(xi.tick.TIME)

        instance = player:getInstance()
        assert(instance, 'the instance was not created')

        player:gotoZone(xi.zone.ILRUSI_ATOLL)
    end

    local function getMob(mobId)
        local mob = GetMobByID(mobId, instance)
        assert(mob, string.format('mob %d is not in the instance', mobId))

        return mob
    end

    local function getNPC(npcId)
        local npc = GetNPCByID(npcId, instance)
        assert(npc, string.format('npc %d is not in the instance', npcId))

        return npc
    end

    -- Carrion ids interleave the families, so find them by name.
    local function getCarrionIds(name)
        local carrionIds = {}
        for mobId = firstCarrionId, lastCarrionId do
            if getMob(mobId):getName() == name then
                table.insert(carrionIds, mobId)
            end
        end

        return carrionIds
    end

    -- Kills a mob and lets its death timer despawn it once, as in game.
    -- claimAndKillMob forces a despawn on top of the death timer, which despawns the mob twice.
    local function killMob(mob)
        mob:setHP(0)
        for _ = 1, 10 do
            xi.test.world:tickEntity(mob)
            if not mob:isSpawned() then
                return
            end

            xi.test.world:skipTime(4)
        end

        assert(false, string.format('%s did not despawn after dying', mob:getName()))
    end

    local function assertNear(label, pos, x, y, z)
        assert(
            math.abs(pos.x - x) < 0.01 and
            math.abs(pos.y - y) < 0.01 and
            math.abs(pos.z - z) < 0.01,
            string.format('%s is at (%.3f, %.3f, %.3f), expected (%.3f, %.3f, %.3f)', label, pos.x, pos.y, pos.z, x, y, z)
        )
    end

    local function assertNoUndead()
        for _, undeadId in ipairs(undeadIds) do
            assert(not getMob(undeadId):isSpawned(), string.format('%s spawned', getMob(undeadId):getName()))
        end
    end

    describe('without a level cap', function()
        before_each(function()
            enterExtermination(0)
        end)

        it('spawns the 20 carrion and holds every Undead back', function()
            for mobId = firstCarrionId, lastCarrionId do
                assert(getMob(mobId):isSpawned(), string.format('carrion %d did not spawn', mobId))
            end

            assertNoUndead()
        end)

        it('picks one of the 20 carrion to bring out the Undead', function()
            local triggerId = instance:getLocalVar('undeadTriggerId')

            assert(
                triggerId >= firstCarrionId and triggerId <= lastCarrionId,
                string.format('picked %d, not a carrion', triggerId)
            )
        end)

        it('rolls each carrion family inside its retail level band', function()
            for _, family in ipairs(families) do
                for _, carrionId in ipairs(getCarrionIds(family.carrion)) do
                    local level = getMob(carrionId):getMainLvl()

                    assert(
                        level >= family.minLevel and level <= family.maxLevel,
                        string.format('%s %d is level %d, expected %d-%d', family.carrion, carrionId, level, family.minLevel, family.maxLevel)
                    )
                end
            end
        end)

        it('uses the retail entry point, Rune and Lockbox spots, and opens four doors', function()
            local entryPos = instance:getEntryPos()
            assertNear('the entry point', entryPos, 299.999, -3.963, 134.999)
            assert(entryPos.rot == 64, string.format('the entry rotation is %d, expected 64', entryPos.rot))

            local rune    = getNPC(ID.npc.RUNE_OF_RELEASE)
            local lockbox = getNPC(ID.npc.ANCIENT_LOCKBOX)
            assertNear('the Rune of Release', rune:getPos(), 296.000, -3.694, 132.000)
            assertNear('the Ancient Lockbox', lockbox:getPos(), 294.000, -3.609, 132.000)
            assert(rune:getStatus() == xi.status.DISAPPEAR, 'the Rune of Release is visible before the objective')
            assert(lockbox:getStatus() == xi.status.DISAPPEAR, 'the Ancient Lockbox is visible before the objective')

            for _, doorId in ipairs({ ID.npc._1jo, ID.npc._jj3, ID.npc._jj5, ID.npc._jjc }) do
                assert(getNPC(doorId):getAnimation() == xi.animation.OPEN_DOOR, string.format('door %d is closed', doorId))
            end

            for _, doorId in ipairs({ ID.npc._1jj, ID.npc._1jq }) do
                assert(getNPC(doorId):getAnimation() == xi.animation.CLOSE_DOOR, string.format('door %d is open', doorId))
            end
        end)

        for _, family in ipairs(families) do
            it(string.format('brings out the Undead where the picked %s fell', family.carrion), function()
                local triggerId = getCarrionIds(family.carrion)[1]
                instance:setLocalVar('undeadTriggerId', triggerId)

                -- Away from every spawn point, so the Undead can only land there by following the carrion.
                local trigger = getMob(triggerId)
                trigger:setPos(299.999, -3.963, 134.999)
                killMob(trigger)

                -- The spawn point, not the current position: the world ticks after the spawn let the Undead roam.
                local deathPos = trigger:getPos()
                local undead   = getMob(family.undeadId)
                assert(undead:isSpawned(), string.format('%s did not spawn', undead:getName()))
                assertNear(undead:getName(), undead:getSpawnPos(), deathPos.x, deathPos.y, deathPos.z)
                assert(undead:getMainLvl() == 78, string.format('%s is level %d, expected 78', undead:getName(), undead:getMainLvl()))

                for _, undeadId in ipairs(undeadIds) do
                    if undeadId ~= family.undeadId then
                        assert(not getMob(undeadId):isSpawned(), string.format('%s also spawned', getMob(undeadId):getName()))
                    end
                end
            end)
        end

        it('brings out no Undead when any other carrion falls', function()
            local leechIds = getCarrionIds('Carrion_Leech')
            instance:setLocalVar('undeadTriggerId', leechIds[1])

            killMob(getMob(leechIds[2]))

            assertNoUndead()
            assert(instance:getProgress() == 1, string.format('progress is %d, expected 1', instance:getProgress()))
        end)

        it('completes when the 20 carrion and the Undead are all gone', function()
            instance:setLocalVar('undeadTriggerId', firstCarrionId)

            for mobId = firstCarrionId, lastCarrionId do
                killMob(getMob(mobId))
            end

            assert(instance:getProgress() == 20, string.format('progress is %d after the carrion, expected 20', instance:getProgress()))
            assert(not instance:completed(), 'completed before the Undead fell')

            killMob(getMob(ID.mob.UNDEAD_CRAB))

            assert(instance:completed(), 'did not complete after the 21st kill')
            assert(getNPC(ID.npc.RUNE_OF_RELEASE):getStatus() == xi.status.NORMAL, 'the Rune of Release stayed hidden')
            assert(getNPC(ID.npc.ANCIENT_LOCKBOX):getStatus() == xi.status.NORMAL, 'the Ancient Lockbox stayed hidden')
        end)

        it('does not count the mobs a failed run removes', function()
            instance:setLocalVar('undeadTriggerId', lastCarrionId)

            for mobId = firstCarrionId, firstCarrionId + 2 do
                killMob(getMob(mobId))
            end

            instance:fail()

            assert(instance:getProgress() == 3, string.format('progress is %d, expected 3', instance:getProgress()))
            assert(not instance:completed(), 'a failed run completed')
            assertNoUndead()
        end)
    end)

    describe('at a level 50 cap', function()
        before_each(function()
            enterExtermination(50)
        end)

        it('lowers every carrion by 25 levels', function()
            for _, family in ipairs(families) do
                for _, carrionId in ipairs(getCarrionIds(family.carrion)) do
                    local level = getMob(carrionId):getMainLvl()

                    assert(
                        level >= family.minLevel - 25 and level <= family.maxLevel - 25,
                        string.format('%s %d is level %d, expected %d-%d', family.carrion, carrionId, level, family.minLevel - 25, family.maxLevel - 25)
                    )
                end
            end
        end)

        it('lowers the Undead by 25 levels', function()
            local triggerId = getCarrionIds('Carrion_Slime')[1]
            instance:setLocalVar('undeadTriggerId', triggerId)

            killMob(getMob(triggerId))

            local undead = getMob(ID.mob.UNDEAD_SLIME)
            assert(undead:isSpawned(), 'the Undead Slime did not spawn')
            assert(undead:getMainLvl() == 53, string.format('the Undead Slime is level %d, expected 53', undead:getMainLvl()))
        end)
    end)
end)
