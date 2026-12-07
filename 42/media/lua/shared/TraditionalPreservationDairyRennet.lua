-- Traditional Preservation (Dairy): liquid rennet, soaked out of a dried stomach a slice at a time (ROADMAP section 4,
-- "After the churn"; numbers agreed with the user 2026-12-03). A Dried Calf Stomach is SLICES of a calf, a lamb's
-- fewer; a slice is cut with a sharp knife and soaked in STEEP_ML of brine (Core's Brine, at least STEEP_BRINE_SHARE
-- of the liquid, the rest clean water) in any carried container: cutting and soaking are one action, no slice item.
-- The brine turns to Liquid Rennet (Steeping), which stays in its vessel (Core's ItemFluid.staysIn) until it has
-- soaked STEEP_HOURS at full speed by its place (STEEP_POINTS), then it is Liquid Rennet (Fresh). Its strength is the
-- slices' strengths over the litres they soaked in (a slice in more brine than its share is weaker), and is carried as
-- an age on TP Core's FluidAgeing ("rennet" kind): a weaker rennet starts older. Poured together, two rennets mix by
-- volume (user, 2026-12-03): the target's age is set back from the weighted strength after Core's pour hands over the
-- older one (M.beforeRennetPour, M.afterRennetPour, hooked by the World). It loses half its strength each HALF_LIFE_HOURS at the reference (10 C or cooler), faster warm
-- (RENNET_POINTS), and below SPENT_STRENGTH it is Liquid Rennet (Spent). Full strength sets FULL_DOSE_RATIO of its own
-- volume of milk (1:3,000: 20 ml a full 60 L vat). The vat's rennet slot and the set are TraditionalPreservationDairyCurd's.
-- Required by TraditionalPreservationDairy.lua, whose M it adds to.
TraditionalPreservationDairy = TraditionalPreservationDairy or {}
local M = TraditionalPreservationDairy
local Weather = require "TraditionalPreservationCore/Weather"
local FluidAgeing = require "TraditionalPreservationCore/FluidAgeing"
local Container = require "TraditionalPreservationCore/Container"
local ItemFluid = require "TraditionalPreservationCore/ItemFluid"
local Brine = require "TraditionalPreservationCore/Brine"

M.STEEPING_RENNET = "SteepingRennet"
M.LIQUID_RENNET = "LiquidRennet"
M.SPENT_RENNET = "SpentRennet"

-- Slices a dried stomach is cut into, by its raw type: about 3,000 L of milk a full calf's, 900 L a lamb's.
M.SLICES = { ["TraditionalPreservationDairy.CalfStomach"] = 10, ["TraditionalPreservationDairy.LambStomach"] = 3 }
-- Save keys: slices left on a dried stomach (nil: all of them), a container's steeping record. Never rename them.
M.SLICES_KEY = "tpdSlices"
M.STEEP_KEY = "tpdSteep"
M.STEEP_ML = 100
M.STEEP_BRINE_SHARE = 0.5
M.STEEP_HOURS = 24
-- Soaking by the place's temperature: full from 15 C, half at 5 C, nothing frozen.
M.STEEP_POINTS = { { 0, 0 }, { 5, 0.5 }, { 15, 1 } }
M.STEEP_PROCESS = "rennetSteep"
M.RENNET_PROCESS = "rennet"
-- Strength lost: half each HALF_LIFE_HOURS at 10 C or cooler (a fridge counts at its 4 C), twice as fast each 10 C
-- warmer, a quarter as fast frozen outside (a powered freezer stops it, as Core counts nothing there).
M.HALF_LIFE_HOURS = 4380
M.RENNET_POINTS = { { 0, 0.25 }, { 2, 1 }, { 10, 1 }, { 20, 2 }, { 30, 4 }, { 40, 8 } }
M.SPENT_STRENGTH = 0.1
M.SPENT_HOURS = M.HALF_LIFE_HOURS * math.log(1 / M.SPENT_STRENGTH) / math.log(2)
-- Full strength sets 3,000 times its volume of milk.
M.FULL_DOSE_RATIO = 3000
M.VAT_LITRES = 60
M.SLICE_TAG = "SHARP_KNIFE"

local EPSILON = 0.001

function M.steepRate(celsius)
    return Weather.curve(M.STEEP_POINTS, celsius)
end

function M.rennetRate(celsius)
    return Weather.curve(M.RENNET_POINTS, celsius)
end

-- Strength and age, each the other's: strength halves each HALF_LIFE_HOURS of age.
function M.rennetStrengthAt(age)
    return 0.5 ^ ((age or 0) / M.HALF_LIFE_HOURS)
end

function M.rennetAgeFor(strength)
    if strength >= 1 then return 0 end
    if strength <= 0 then return M.SPENT_HOURS end
    return M.HALF_LIFE_HOURS * math.log(1 / strength) / math.log(2)
end

-- Millilitres of rennet at strength that set litres of milk (a full vat when litres is nil).
function M.rennetDoseMl(strength, litres)
    return (litres or M.VAT_LITRES) * 1000 / M.FULL_DOSE_RATIO / math.max(strength, M.SPENT_STRENGTH)
end

-- The strength of rennet soaked from slices whose strengths add up to strengthSum, in litres of brine.
function M.steepedStrength(strengthSum, litres)
    if litres <= 0 then return 0 end
    return math.min(strengthSum * M.STEEP_ML / 1000 / litres, 1)
end

FluidAgeing.register({
    process = M.RENNET_PROCESS,
    rate = M.rennetRate,
    -- It never turns, only weakens to spent.
    turnHours = M.SPENT_HOURS,
    spoilHours = M.SPENT_HOURS,
    fresh = { [M.LIQUID_RENNET] = M.LIQUID_RENNET },
    spoiled = { [M.LIQUID_RENNET] = M.SPENT_RENNET },
    getLedger = function() return M.getLedger() end,
})

-- The steeping brine stays in its vessel while the slices soak (it can still be thrown away).
ItemFluid.staysIn(M.STEEPING_RENNET)

-- The stomach's slices

function M.slicesOf(item)
    local raw = M.RAW_OF_DRIED and M.RAW_OF_DRIED[item:getFullType()]
    return raw and M.SLICES[raw] or 0
end

function M.slicesLeft(item)
    return item:getModData()[M.SLICES_KEY] or M.slicesOf(item)
end

-- Sets the slices left on a dried stomach, its weight their share of a whole one's.
function M.setSlices(item, left)
    local whole = M.slicesOf(item)
    if whole <= 0 then return end
    item:getModData()[M.SLICES_KEY] = left < whole and left or nil
    local script = getScriptManager and getScriptManager():FindItem(item:getFullType())
    local weight = script and script:getActualWeight() or item:getActualWeight()
    item:setActualWeight(weight * left / whole)
    if item.setCustomWeight then item:setCustomWeight(left < whole) end
end

-- Why slices can't be cut from an item, or nil: only a dried stomach, not rotten, with a slice left.
function M.sliceRefusal(item)
    if not M.isDriedStomach(item) then return "RennetNotDried" end
    if item:isRotten() then return "RennetStomachRotten" end
    if M.slicesLeft(item) <= 0 then return "RennetNoSlices" end
    return nil
end

-- The brine

local fluidObjects = {}
local function fluidOf(name)
    local fluid = fluidObjects[name]
    if fluid == nil then
        fluid = Fluid.Get(name) or false
        fluidObjects[name] = fluid
    end
    return fluid or nil
end

local function amountOf(container, name)
    local fluid = fluidOf(name)
    return fluid and container:getSpecificFluidAmount(fluid) or 0
end

-- What a container holds to soak in: { brine, water, litres } when it holds only Brine and clean water, at least
-- STEEP_BRINE_SHARE Brine; or its steeping record's litres when it is steeping already. Nil, reason otherwise.
function M.soakLiquid(container)
    if not container or container:isEmpty() then return nil, "RennetNoBrine" end
    local total = container:getAmount()
    local steeping = amountOf(container, M.STEEPING_RENNET)
    if steeping > 0 then
        if math.abs(steeping - total) > EPSILON then return nil, "RennetNotBrine" end
        return { litres = steeping, steeping = true }
    end
    local brine, water = amountOf(container, Brine.FLUID), amountOf(container, Brine.WATER)
    if brine <= 0 or math.abs(brine + water - total) > EPSILON then return nil, "RennetNotBrine" end
    if brine < total * M.STEEP_BRINE_SHARE - EPSILON then return nil, "RennetBrineWeak" end
    return { brine = brine, water = water, litres = total }
end

-- How many more slices a container's liquid takes: STEEP_ML each, less those already in.
function M.slicesRoom(liquid, record)
    local most = math.floor(liquid.litres * 1000 / M.STEEP_ML + EPSILON)
    return math.max(most - (record and record.slices or 0), 0)
end

-- The steeping clock

function M.newSteepRecord(ledger, now, place)
    return { slices = 0, strength = 0, work = 0, hour = now, place = place, marks = Weather.mark({}, ledger, M.STEEP_PROCESS) }
end

-- Brings a steeping record up to now: the time since its last look counts at the place it was seen in then (a
-- powered fridge at its 4 C by the clock, a freezer not at all, by a fire at its heat by the clock), on the ledger
-- otherwise.
function M.advanceSteep(record, ledger, now, place)
    local was, work = record.place, 0
    local clock = math.max(now - (record.hour or now), 0)
    if was == FluidAgeing.FRIDGE then
        work = clock * M.steepRate(FluidAgeing.FRIDGE_C)
    elseif was == FluidAgeing.FREEZER then
        work = 0
    elseif was and Weather.FIRE_PLACES[was] then
        work = clock * M.steepRate(Weather.placeTemperature(ledger, was))
    elseif was then
        local total = ledger[M.STEEP_PROCESS .. was] or 0
        work = total - ((record.marks or {})[was] or total)
    end
    record.marks = Weather.mark(record.marks or {}, ledger, M.STEEP_PROCESS)
    record.work = (record.work or 0) + math.max(work, 0)
    record.hour, record.place = now, place or was
    return record
end

function M.steepHoursLeft(record)
    return math.max(M.STEEP_HOURS - (record.work or 0), 0)
end

-- Engine parts

local function placeOfItem(item)
    return FluidAgeing.placeOfItem(item) or FluidAgeing.DEFAULT_PLACE
end

-- Swaps all of a container's fluid for litres of name (whatever its lock: the steeping brine stays in).
local function fillWith(container, name, litres)
    container:Empty()
    container:setCanPlayerEmpty(true)
    container:addFluid(name, litres)
    container:setCanPlayerEmpty(ItemFluid.canEmpty(name))
end

-- The steeping done: Liquid Rennet at the slices' strength, its age on the rennet kind from that strength.
local function finishSteep(item, record, now, place)
    local container = Container.of(item)
    local litres = amountOf(container, M.STEEPING_RENNET)
    local strength = M.steepedStrength(record.strength, litres)
    local modData = item:getModData()
    modData[M.STEEP_KEY] = nil
    modData[ItemFluid.KEY] = nil
    fillWith(container, M.LIQUID_RENNET, litres)
    local kind = FluidAgeing.fluidKind(M.RENNET_PROCESS)
    local fluidAge = FluidAgeing.newFluidAge(kind, M.getLedger(), now, place)
    fluidAge.age = M.rennetAgeFor(strength)
    modData[FluidAgeing.KEY] = nil
    FluidAgeing.receive(modData, fluidAge, false, place)
    FluidAgeing.look(item, now, place)
end

-- Brings a container's steeping up to now, finishing it once soaked. A container with no steeping brine forgets its
-- record (thrown away). Returns the record while it steeps, or nil.
function M.steepLook(item, now, place)
    local container = Container.of(item)
    local modData = item:getModData()
    local record = modData[M.STEEP_KEY]
    if not container or amountOf(container, M.STEEPING_RENNET) <= 0 then
        modData[M.STEEP_KEY] = nil
        return nil
    end
    now = now or getGameTime():getWorldAgeHours()
    place = place or placeOfItem(item)
    if not record then
        -- Steeping brine with no record (a debug fill): plain brine soaked for nothing, no strength.
        record = M.newSteepRecord(M.getLedger(), now, place)
        modData[M.STEEP_KEY] = record
    end
    M.advanceSteep(record, M.getLedger(), now, place)
    if M.steepHoursLeft(record) <= 0 then
        finishSteep(item, record, now, place)
        return nil
    end
    return record
end

local function hasFluid(item)
    return Container.of(item) ~= nil
end

-- Brings every steeping container in an item container (and the bags inside it) up to now.
function M.steepLookIn(container, now)
    local items = container and container:getAllEvalRecurse(hasFluid)
    for i = 0, items and items:size() - 1 or -1 do M.steepLook(items:get(i), now) end
end

-- Cuts count slices off a dried stomach into a container of brine: the brine becomes steeping rennet (all of it, at
-- once), and the soaking starts over for every slice in it. Returns the slices put in, or nil and a reason.
function M.soakSlices(stomach, vessel, count, now)
    now = now or getGameTime():getWorldAgeHours()
    local refusal = M.sliceRefusal(stomach)
    if refusal then return nil, refusal end
    local container = vessel:getFluidContainer()
    local place = placeOfItem(vessel)
    local record = M.steepLook(vessel, now, place)
    local liquid, why = M.soakLiquid(container)
    if not liquid then return nil, why end
    count = math.min(count, M.slicesLeft(stomach), M.slicesRoom(liquid, record))
    if count <= 0 then return nil, "RennetNoRoom" end
    local ledger = M.getLedger()
    if not record then
        record = M.newSteepRecord(ledger, now, place)
        fillWith(container, M.STEEPING_RENNET, liquid.litres)
    end
    record.slices = record.slices + count
    record.strength = record.strength + count * M.strengthOf(stomach)
    record.work, record.hour, record.place = 0, now, place
    record.marks = Weather.mark({}, ledger, M.STEEP_PROCESS)
    vessel:getModData()[M.STEEP_KEY] = record
    ItemFluid.look(vessel, now)
    M.setSlices(stomach, M.slicesLeft(stomach) - count)
    return count
end

-- The carried containers a stomach's slices can soak in, the most room first: { item, room } each.
function M.soakVessels(character, stomach)
    local vessels = {}
    local items = character:getInventory():getAllEvalRecurse(hasFluid)
    local now = getGameTime():getWorldAgeHours()
    for i = 0, items:size() - 1 do
        local item = items:get(i)
        local record = M.steepLook(item, now)
        local liquid = M.soakLiquid(item:getFluidContainer())
        local room = liquid and M.slicesRoom(liquid, record) or 0
        if room > 0 then table.insert(vessels, { item = item, room = room }) end
    end
    table.sort(vessels, function(a, b) return a.room > b.room end)
    return vessels
end

-- What a container's rennet reads now, read-only (a tooltip's): steeping { slices, hoursLeft, frozen, strength } or
-- liquid { strength, doseMl, halfDays (nil: not weakening here) }, or nil.
function M.rennetForecast(item, now)
    local container = Container.of(item)
    if not container or container:isEmpty() then return nil end
    now = now or getGameTime():getWorldAgeHours()
    local record = item:getModData()[M.STEEP_KEY]
    local steeping = amountOf(container, M.STEEPING_RENNET)
    if steeping > 0 then
        if not record then return nil end
        local copy = { slices = record.slices, strength = record.strength, work = record.work, hour = record.hour,
            place = record.place, marks = {} }
        for k, v in pairs(record.marks or {}) do copy.marks[k] = v end
        local place = placeOfItem(item)
        local ledger = M.getLedger()
        M.advanceSteep(copy, ledger, now, place)
        local celsius = place == FluidAgeing.FRIDGE and FluidAgeing.FRIDGE_C
            or (place == FluidAgeing.FREEZER and 0) or Weather.placeTemperature(ledger, place)
        local rate = M.steepRate(celsius)
        local left = M.steepHoursLeft(copy)
        return { steeping = true, slices = copy.slices, hoursLeft = rate > 0 and left / rate or left,
            frozen = rate <= 0 and left > 0, strength = M.steepedStrength(copy.strength, steeping) }
    end
    if amountOf(container, M.LIQUID_RENNET) <= 0 then return nil end
    local saved = item:getModData()[FluidAgeing.KEY]
    local kind = FluidAgeing.fluidKind(M.RENNET_PROCESS)
    local age = 0
    if saved and saved.process == M.RENNET_PROCESS then
        age = FluidAgeing.advance(FluidAgeing.copy(saved), kind, M.getLedger(), now, placeOfItem(item)).age
    end
    local strength = M.rennetStrengthAt(age)
    local forecast = FluidAgeing.forecast(item, now)
    local perDay = forecast and forecast.rate and forecast.rate * 24 or 0
    return { strength = strength, doseMl = M.rennetDoseMl(strength),
        halfDays = perDay > 0 and M.HALF_LIFE_HOURS / perDay or nil }
end

-- Mixing by volume

-- The strength of litres a and b of rennet at strengths sa and sb, poured together.
function M.mixedStrength(litresA, strengthA, litresB, strengthB)
    local total = litresA + litresB
    if total <= 0 then return 0 end
    return (litresA * strengthA + litresB * strengthB) / total
end

-- Litres of liquid rennet in a container, fresh or spent.
function M.rennetLitresIn(container)
    if not container then return 0 end
    return amountOf(container, M.LIQUID_RENNET) + amountOf(container, M.SPENT_RENNET)
end

-- The strength of an owner's rennet brought up to now, or nil when it holds none (or none on the rennet kind).
function M.rennetStrengthOf(owner, now)
    if M.rennetLitresIn(Container.of(owner)) <= 0 then return nil end
    local fluidAge, kind = FluidAgeing.look(owner, now)
    if not fluidAge or kind.process ~= M.RENNET_PROCESS then return nil end
    return M.rennetStrengthAt(fluidAge.age)
end

-- Before a pour (ahead of Core's, which gives the target the older age): what each end holds, noted on the action.
function M.beforeRennetPour(action, source, target, now)
    action.tpdRennet = nil
    local sourceStrength = source and target and M.rennetStrengthOf(source, now)
    if not sourceStrength then return end
    action.tpdRennet = { litres = M.rennetLitresIn(target:getFluidContainer()),
        strength = M.rennetStrengthOf(target, now) or 0, source = sourceStrength }
end

-- After it (once Core has looked at both ends): the target's age from the strength mixed by volume, and any spent
-- share made fresh again when the mix is strong enough.
function M.afterRennetPour(action, target, now)
    local before = action.tpdRennet
    action.tpdRennet = nil
    if not before or not target then return end
    local container = target:getFluidContainer()
    local moved = M.rennetLitresIn(container) - before.litres
    if moved <= EPSILON then return end
    local fluidAge, kind = FluidAgeing.look(target, now)
    if not fluidAge or kind.process ~= M.RENNET_PROCESS then return end
    local strength = M.mixedStrength(before.litres, before.strength, moved, before.source)
    fluidAge.age = M.rennetAgeFor(strength)
    local spent = amountOf(container, M.SPENT_RENNET)
    if strength > M.SPENT_STRENGTH and spent > 0 then
        container:adjustSpecificFluidAmount(fluidOf(M.SPENT_RENNET), 0)
        container:addFluid(M.LIQUID_RENNET, spent)
    end
    FluidAgeing.apply(container, fluidAge, kind)
end
