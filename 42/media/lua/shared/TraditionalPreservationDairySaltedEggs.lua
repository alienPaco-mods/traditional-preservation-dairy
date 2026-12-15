-- Traditional Preservation (Dairy): salted eggs in strong brine in TP Core's Brine Barrel (WIP/TPCore/NewChains_Design.md
-- section 3; user, session 98-99; mock art/egg_barrel_mock.png 4). Core's Brine, SALTED_STRONG in 10 at least (about
-- 18% salt; Xu 2017 found 20% best), is poured into an empty barrel, SALTED_BRINE_MAX litres at most; fresh eggs (Egg,
-- Wild Egg, Turkey Egg, not stale, fertilised, cooked or rotten) go straight in under it, SALTED_BRINE_PER_EGG a litre
-- each, SALTED_MOST at most: no packing, no seal (Core's put-in kind of plain brine). The eggs take up salt: each fresh
-- one takes the same salt, SALT_PER_EGG litres of Brine's worth (a full barrel of 80 about 1 in 10, from the salt in a
-- cured egg; a smaller batch weakens its smaller brine the same per egg), and
-- under SALTED_STRONG no fresh egg goes in until salt is stirred in (Core's Stir In Salt) or stronger brine poured.
-- The eggs cure in batches, the eggs of a kind put in on one day together (a batch's row in the window's piece list),
-- each batch on its own clock by place: SALTED_CURE_DAYS at 20 C on CURE_CURVE (half as fast at 10 C, a quarter at 5,
-- none at 0, 1.4 times at 30). Its stages by the share of a cure: Curing to 1, Ready to READY_UNTIL, Overcured
-- (saltier) to OVERCURED_UNTIL, Deteriorating (the yolk's oil goes rancid) to ROTTEN_FROM, then Rotten. Take Ready
-- gives the ready eggs, furthest along first; Take All any, furthest along first; a batch's row takes its own. An egg
-- comes out as a Salted Egg with its egg's food, its stage in its name, thirst and unhappiness, and keeps
-- vanilla's way (its script's 40 days); its stage stays as it came out, and put back it cures on from there, its days
-- out kept. One taken out before it is Ready keeps only what its cure earned: a batch remembers the share of its fresh
-- days its oldest egg had used going in, and the egg comes out that share of the 40 days old, less by its cure (none
-- left at Ready), so a stale-ish egg dipped and taken out gains nothing. Strong brine freezes only at SALTED_FREEZE_C: frozen through there, the eggs crack and the barrel spoils.
-- The last egg out leaves the brine at its strength, to drain (as Brine and water) or take eggs again.
-- Required by TraditionalPreservationDairy.lua, whose M it adds to.
TraditionalPreservationDairy = TraditionalPreservationDairy or {}
local M = TraditionalPreservationDairy
local Weather = require "TraditionalPreservationCore/Weather"
local Fire = require "TraditionalPreservationCore/Fire"
local Frost = require "TraditionalPreservationCore/Frost"
local BrineBarrel = require "TraditionalPreservationCore/BrineBarrel"
local Brine = require "TraditionalPreservationCore/Brine"

M.SALTED_EGG = "TraditionalPreservationDairy.SaltedEgg"
M.SALTED_MOST = 80                          -- as the limed eggs: 9 L over 80 eggs
M.SALTED_BRINE_PER_EGG = 1 / 9
M.SALTED_BRINE_MAX = 9
M.SALTED_STRONG = 7                         -- Brine litres in 10: the weakest the eggs go into (agreed)
M.STRENGTH_PER_EGG = 1 / 80                 -- a full barrel of fresh eggs takes about 1 in 10 out (agreed)
M.SALT_PER_EGG = M.SALTED_BRINE_MAX * M.STRENGTH_PER_EGG / 10   -- Brine litres' worth of salt an egg takes, any batch
M.SALTED_CURE_DAYS = 28                     -- at 20 C (Xu 2017: 28-35 days in 20% brine)
M.READY_UNTIL = 1.5                         -- days 28-42 at 20 C
M.OVERCURED_UNTIL = 3
M.ROTTEN_FROM = 4                           -- about 16 weeks at 20 C
M.SALTED_THIRST = 15
M.OVERCURED_THIRST, M.OVERCURED_UNHAPPY = 5, 5     -- on top
M.DETERIORATING_UNHAPPY = 15
M.SALTED_FREEZE_C = -15                     -- strong brine (agreed)
M.SALTED_FROST = Frost.point(M.SALTED_FREEZE_C)
M.SALTED_PROCESS = "saltedCure"
M.SALTED_KEY = "tpdSalted"                  -- item modData: { cure, from }. Never rename.
M.SALTED_CURING, M.SALTED_READY, M.SALTED_OVERCURED = "Curing", "Ready", "Overcured"
M.SALTED_DETERIORATING, M.SALTED_ROTTEN = "Deteriorating", "Rotten"

-- The cure, a day's share of SALTED_CURE_DAYS against 20 C.
local CURE_CURVE = { { 0, 0 }, { 5, 0.25 }, { 10, 0.5 }, { 20, 1 }, { 30, 1.4 } }
function M.saltedCureRate(celsius) return Weather.curve(CURE_CURVE, celsius) end
M.SALTED_PROCESSES = { [M.SALTED_PROCESS] = M.saltedCureRate }

local function ledgerOf(ledger)
    return Weather.fillLedger(ledger or M.getLedger(), M.SALTED_PROCESSES)
end
M.saltedLedger = ledgerOf

-- A batch's stage by its cure (a share of SALTED_CURE_DAYS at 20 C).
function M.saltedStage(cure)
    if cure < 1 then return M.SALTED_CURING end
    if cure < M.READY_UNTIL then return M.SALTED_READY end
    if cure < M.OVERCURED_UNTIL then return M.SALTED_OVERCURED end
    if cure < M.ROTTEN_FROM then return M.SALTED_DETERIORATING end
    return M.SALTED_ROTTEN
end

-- The cure at which a stage ends (nil for Rotten).
local STAGE_ENDS = { Curing = 1, Ready = M.READY_UNTIL, Overcured = M.OVERCURED_UNTIL, Deteriorating = M.ROTTEN_FROM }
function M.saltedStageEnd(stage) return STAGE_ENDS[stage] end

-- Eggs in the barrel: of a batch (which a number), ready ones ("ready"), or all (nil or "all").
function M.saltedLeft(barrel, which)
    local count = 0
    for _, batch in ipairs(barrel.batches or {}) do
        if which == nil or which == "all" or batch.id == which
            or (which == "ready" and M.saltedStage(batch.cure) == M.SALTED_READY) then
            count = count + batch.count
        end
    end
    return count
end

function M.isSalted(item)
    return item:getFullType() == M.SALTED_EGG
end

-- Whether an egg can go in: a fresh egg not stale, fertilised, cooked or rotten; a Salted Egg not yet stale, cooked
-- or rotten; neither with any of it eaten (it would come out whole).
function M.isSaltableEgg(item)
    if item:isCooked() or item:isBurnt() or item:isRotten() or not M.isWholeEgg(item) then return false end
    if M.isSalted(item) then
        local data = item:getModData()[M.SALTED_KEY]
        return item:getAge() < item:getOffAge() and (not data or (data.cure or 0) < M.ROTTEN_FROM)
    end
    if not M.LIMED_EGGS[item:getFullType()] then return false end
    if item.isFertilized and item:isFertilized() then return false end
    return item:getAge() < item:getOffAge()
end

-- Why an egg can't go in now: "Weak" (a fresh egg into brine under SALTED_STRONG), or nil.
function M.saltedPutRefusal(barrel, item)
    if not M.isSalted(item) and BrineBarrel.strength(barrel) < M.SALTED_STRONG - 1e-6 then return "Weak" end
    return nil
end

-- The clock: each batch's cure, by place; frozen through at SALTED_FREEZE_C, the eggs crack and the barrel spoils.
local function update(barrel, ledger, place)
    if BrineBarrel.stage(barrel) ~= BrineBarrel.READY then return end
    ledger = ledgerOf(ledger)
    local now = getGameTime():getWorldAgeHours()
    local days = Fire.catchUp(barrel, barrel.cureMarks, ledger, M.SALTED_PROCESS, place, M.saltedCureRate) / 24
    for _, batch in ipairs(barrel.batches or {}) do batch.cure = batch.cure + days / M.SALTED_CURE_DAYS end
    barrel.frost = barrel.frost or Frost.newRecord(M.SALTED_FROST, now, place)
    local hours = Frost.catchUp(barrel.frost, M.SALTED_FROST, now, place, barrel)
    if Frost.frozenThrough(barrel.frost, hours) and M.frostDamage() then
        barrel.stage, barrel.spoiledBy = BrineBarrel.SPOILED, "Frost"
    end
end

local function placeTemperature(ledger, place)
    if Fire.isFirePlace(place) then return Fire.fireC(place, ledger) end
    return Weather.placeTemperature(ledger, place)
end

-- How the barrel is doing at place: the counts by stage, the soonest curing batch's days to ready, and the days to
-- the next change of any batch (daysLeft, Core's "keeps for").
function M.saltedStatus(barrel, ledger, place)
    ledger = ledgerOf(ledger)
    local temperature = placeTemperature(ledger, place)
    local stage = BrineBarrel.stage(barrel)
    local status = { place = place, temperature = temperature, stage = stage, brine = BrineBarrel.brineOf(barrel),
        strength = BrineBarrel.strength(barrel), covered = barrel.cover == true, counts = {} }
    status.rate = M.saltedCureRate(temperature)
    local perDay = status.rate / M.SALTED_CURE_DAYS
    for _, batch in ipairs(stage == BrineBarrel.READY and barrel.batches or {}) do
        local batchStage = M.saltedStage(batch.cure)
        status.counts[batchStage] = (status.counts[batchStage] or 0) + batch.count
        local ends = STAGE_ENDS[batchStage]
        if ends and perDay > 0 then
            local days = (ends - batch.cure) / perDay
            status.daysLeft = math.min(status.daysLeft or days, days)
            if batchStage == M.SALTED_CURING then status.readyIn = math.min(status.readyIn or days, days) end
        end
    end
    return status
end

-- Days a batch takes at the rate here to reach its stage's end (nil when nothing moves or it is rotten).
function M.batchDaysLeft(batch, rate)
    local ends = STAGE_ENDS[M.saltedStage(batch.cure)]
    if not ends or rate <= 0 then return nil end
    return (ends - batch.cure) / (rate / M.SALTED_CURE_DAYS)
end

-- The batch to take from: a batch's own (which a number), else the furthest along, ready ones only for "ready".
local function batchFor(barrel, which)
    local best
    for index, batch in ipairs(barrel.batches or {}) do
        local fits = batch.count > 0 and (batch.id == which or which == nil or which == "all"
            or (which == "ready" and M.saltedStage(batch.cure) == M.SALTED_READY))
        if fits and (not best or batch.cure > barrel.batches[best].cure) then best = index end
    end
    return best
end

-- Takes an egg out of a ready barrel: { fullType, cure, out }, or nil. The last one leaves the brine at its strength.
function M.takeSalted(barrel, which)
    if BrineBarrel.stage(barrel) ~= BrineBarrel.READY or BrineBarrel.shut(barrel) then return nil end
    local index = batchFor(barrel, which)
    if not index then return nil end
    local batch = barrel.batches[index]
    batch.count = batch.count - 1
    local taken = { fullType = batch.fullType, cure = batch.cure, out = batch.out or 0, used = batch.used or 0 }
    if batch.count <= 0 then table.remove(barrel.batches, index) end
    if M.saltedLeft(barrel) == 0 then
        taken.last = true
        local brine, salt = BrineBarrel.brineOf(barrel), barrel.brineSalt
        BrineBarrel.clear(barrel)
        if brine > 0 then
            BrineBarrel.holdBrine(barrel, brine)
            barrel.brineSalt = salt
        end
    end
    return taken
end

-- The Salted Egg for a taken one: its egg's food and weight, its stage in its name with its thirst and unhappiness,
-- its days out of the brine; rotten, as rotten as its script lets it be.
function M.saltedEggOf(taken)
    local item = instanceItem(M.SALTED_EGG)
    local egg = instanceItem(taken.fullType)
    if egg then
        item:setBaseHunger(egg:getBaseHunger())
        item:setHungChange(egg:getHungChange())
        item:setCalories(egg:getCalories())
        item:setLipids(egg:getLipids())
        item:setProteins(egg:getProteins())
        item:setCarbohydrates(egg:getCarbohydrates())
        item:setWeight(egg:getWeight())
        item:setActualWeight(egg:getActualWeight())
    end
    local stage = M.saltedStage(taken.cure)
    local thirst, unhappy = M.SALTED_THIRST, 0
    if stage == M.SALTED_CURING then
        thirst = M.SALTED_THIRST * math.max(taken.cure, 0)
    elseif stage == M.SALTED_OVERCURED then
        thirst, unhappy = M.SALTED_THIRST + M.OVERCURED_THIRST, M.OVERCURED_UNHAPPY
    elseif stage == M.SALTED_DETERIORATING or stage == M.SALTED_ROTTEN then
        thirst, unhappy = M.SALTED_THIRST + M.OVERCURED_THIRST, M.DETERIORATING_UNHAPPY
    end
    item:setThirstChange(thirst / 100)
    item:setUnhappyChange(unhappy)
    local name = getText("IGUI_TraditionalPreservationDairy_SaltedName", getItemNameFromFullType(taken.fullType))
    if stage ~= M.SALTED_READY then name = getText("IGUI_TraditionalPreservationDairy_SaltedNameStage", name,
        getText("IGUI_TraditionalPreservationDairy_SaltedEggStage" .. stage)) end
    item:setName(name)
    item:setCustomName(true)
    -- Before Ready, the share of its fresh days the egg had used, less by its cure, on top of its days out.
    local unearned = stage == M.SALTED_CURING and (taken.used or 0) * (1 - math.max(taken.cure, 0)) * item:getOffAge() or 0
    item:setAge(stage == M.SALTED_ROTTEN and item:getOffAgeMax() or (taken.out or 0) + unearned)
    item:getModData()[M.SALTED_KEY] = { cure = taken.cure, from = taken.fullType }
    return item
end

-- Puts an egg under the brine: a fresh one into the day's batch of its kind (the brine a little weaker for it), a
-- Salted Egg into a batch of its own at its cure, its days out kept. A barrel of brine only is ready from the first.
-- Returns true if it went in.
function M.putSalted(barrel, item, ledger)
    if not M.isSaltableEgg(item) or BrineBarrel.putBackRefusal(barrel, true) or M.saltedPutRefusal(barrel, item) then return false end
    local now = getGameTime():getWorldAgeHours()
    if BrineBarrel.stage(barrel) == BrineBarrel.BRINE then
        local brine, salt = barrel.brine, barrel.brineSalt
        BrineBarrel.clear(barrel)
        BrineBarrel.claim(barrel, M.SALTED_KIND)
        barrel.stage, barrel.brine, barrel.brineSalt, barrel.batches, barrel.press = BrineBarrel.READY, brine, salt, {}, false
        barrel.cureMarks = Weather.mark({}, ledgerOf(ledger), M.SALTED_PROCESS)
        barrel.frost = nil
    end
    barrel.nextBatch = (barrel.nextBatch or 0) + 1
    local time = getGameTime()
    local day = math.floor(now / 24)
    if M.isSalted(item) then
        local data = item:getModData()[M.SALTED_KEY] or {}
        table.insert(barrel.batches, { id = barrel.nextBatch, fullType = data.from or "Base.Egg", count = 1, cure = data.cure or 1,
            out = item:getAge(), day = day, month = time:getMonth(), date = time:getDay(), back = true })
        return true
    end
    barrel.brineSalt = math.max((barrel.brineSalt or 0) - M.SALT_PER_EGG, 0)
    local used = item:getOffAge() > 0 and math.min(item:getAge() / item:getOffAge(), 1) or 0
    for _, batch in ipairs(barrel.batches) do
        if not batch.back and batch.fullType == item:getFullType() and batch.day == day then
            batch.count = batch.count + 1
            batch.used = math.max(batch.used or 0, used)
            return true
        end
    end
    table.insert(barrel.batches, { id = barrel.nextBatch, fullType = item:getFullType(), count = 1, cure = 0, day = day,
        month = time:getMonth(), date = time:getDay(), used = used })
    return true
end

-- The barrel's look (tools/egg_art.py): the eggs under their brine; nothing while covered (Core draws the board),
-- empty or brine only.
local Tiles = require "TraditionalPreservationDairy/Tiles"
local function look(barrel, face)
    local stage = BrineBarrel.stage(barrel)
    if (stage == BrineBarrel.READY or stage == BrineBarrel.SPOILED) and M.saltedLeft(barrel) > 0 then
        return Tiles.PREFIX .. (Tiles.BARREL_EGGS_BRINE + face)
    end
    return nil
end

M.SALTED_KIND = BrineBarrel.kind({
    id = "saltedEggs",
    putIn = true,
    cover = true,
    getLedger = function() return ledgerOf() end,
    capacity = M.SALTED_MOST,
    brine = { fluid = Brine.FLUID, plain = true, least = M.SALTED_STRONG, perPiece = M.SALTED_BRINE_PER_EGG,
        max = M.SALTED_BRINE_MAX },
    occupied = function(barrel) return M.saltedLeft(barrel) end,
    update = update,
    status = function(barrel, ledger, place) return M.saltedStatus(barrel, ledger, place) end,
    portionsLeft = function(barrel, which) return M.saltedLeft(barrel, which) end,
    take = function(barrel, which) return M.takeSalted(barrel, which) end,
    output = function(taken) return M.saltedEggOf(taken) end,
    isPortion = function(item) return (M.isSalted(item) and "salted") or M.LIMED_EGGS[item:getFullType()] end,
    isFresh = function(item) return M.isSaltableEgg(item) end,
    putBack = function(barrel, item, ledger) return M.putSalted(barrel, item, ledger) end,
    putBackRefusal = function(barrel, item) return M.saltedPutRefusal(barrel, item) end,
    look = look,
})
