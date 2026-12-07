-- Traditional Preservation (Dairy): cream rising (butter balance). Raw whole milk, cow's or sheep's, fresh or soured,
-- left untouched (nothing poured in or out) sets all its cream; Skim the Cream then takes it off as Cream and leaves
-- Skim Milk. How long it takes depends on the vessel and the warmth (user, 2026-11-28: deep vessels take longer, never
-- give less, so what stays is always plain Skim Milk). In cold milk a natural antibody (IgM) clumps the fat globules
-- and they rise fast: clear at 5 C, weak at 15 C, gone at 20 C. So a deep vessel (a bucket, a pot, a jar: any
-- container) needs 24 hours at 10 C or colder, about 36 at 15 C, 48 at 20 C or warmer, each hour counted at its
-- place's temperature (raw milk sours in about 36 hours at 20 C, so warm deep-set milk sours first: its cream still
-- rises, soured). A shallow Setting Pan needs 24 hours at any warmth: the cream has only a few inches to rise. Frozen,
-- nothing rises and the hours wait. Scalded milk throws no cream (heat kills the antibody), nor does milk already
-- skimmed, or mixed with anything. The cream is the milk's share: cow's 15%, sheep's 25%. Required by
-- TraditionalPreservationDairy.lua, whose M it adds to.
TraditionalPreservationDairy = TraditionalPreservationDairy or {}
local M = TraditionalPreservationDairy
local Weather = require "TraditionalPreservationCore/Weather"
local FluidAgeing = require "TraditionalPreservationCore/FluidAgeing"
local Container = require "TraditionalPreservationCore/Container"

M.CREAM_HOURS = 24
M.CREAM_KEY = "tpdCream"       -- an item's record; never rename it once the mod is out
-- Each raw whole milk and its cream share; soured milk sets as fresh does and gives soured cream and skim.
M.CREAM_SHARES = { CowMilk = 0.15, SourCowMilk = 0.15, SheepMilk = 0.25, SourSheepMilk = 0.25 }
-- Each raw whole milk's skim, and whether it is soured.
M.SKIM_OF = { CowMilk = "SkimCowMilk", SourCowMilk = "SourSkimCowMilk", SheepMilk = "SkimSheepMilk",
    SourSheepMilk = "SourSkimSheepMilk" }
M.SOURED_WHOLE = { SourCowMilk = true, SourSheepMilk = true }
-- How fast cream rises in a deep vessel by temperature: an hour an hour at 10 C, two thirds at 15 C (36 hours), half at
-- 20 C and warmer (48 hours).
M.DEEP_RISE_CURVE = { { 10, 1 }, { 15, 2 / 3 }, { 20, 0.5 } }
M.CREAM_RISE_PROCESS = "creamRise"    -- a Setting Pan's hours: every hour the milk is not frozen
M.CREAM_DEEP_PROCESS = "creamDeep"    -- a deep vessel's: the same hours, each at the deep rate
M.CREAM_FREEZE_C = 0

function M.creamRiseRate(celsius)
    return celsius > M.CREAM_FREEZE_C and 1 or 0
end

function M.deepRiseRate(celsius)
    if celsius <= M.CREAM_FREEZE_C then return 0 end
    return Weather.curve(M.DEEP_RISE_CURVE, celsius)
end

-- How a container's raw whole milk ({ name = litres }) splits when share (0 to 1) of its cream is skimmed: the cream
-- litres and its fluid, and what stays ({ name = litres }: each milk's skim, and the whole milk that keeps the fat
-- left down when less than all of it is taken: a container too small for all the cream). A milk of a litres, cream
-- fraction f, gives a·f·share of cream and leaves a·share·(1-f) of skim and a·(1-share) of whole milk, so its fat (a·f)
-- is all kept.
function M.creamSplit(amounts, share)
    local cream, stays, soured = 0, {}, false
    for milk, litres in pairs(amounts) do
        local f = M.CREAM_SHARES[milk]
        if f and litres > 0 then
            cream = cream + litres * f * share
            local skim = litres * share * (1 - f)
            local whole = litres * (1 - share)
            if skim > 0 then stays[M.SKIM_OF[milk]] = (stays[M.SKIM_OF[milk]] or 0) + skim end
            if whole > 0 then stays[milk] = (stays[milk] or 0) + whole end
            soured = soured or M.SOURED_WHOLE[milk] == true
        end
    end
    return cream, soured and M.SOUR_PRODUCTS[M.CREAM] or M.CREAM, stays
end

-- A record's count of rising hours: a Setting Pan's every unfrozen hour (hours), a deep vessel's at the deep rate
-- (work).
function M.creamCount(record)
    if record.pan then return record.hours or 0 end
    return record.work or 0
end

-- True once a record's milk has set its cream.
function M.creamRisen(record)
    return record ~= nil and M.creamCount(record) >= M.CREAM_HOURS
end

-- Rising hours still to count (0 once risen); in clock hours that is this over the rate where it stands now.
function M.creamHoursLeft(record)
    return math.max(M.CREAM_HOURS - M.creamCount(record), 0)
end

-- How fast a record's milk rises at celsius: 1 in a pan above freezing, the deep rate in any other vessel.
function M.creamRateAt(record, celsius)
    if record.pan then return M.creamRiseRate(celsius) end
    return M.deepRiseRate(celsius)
end

-- A new record for litres of milk, marked on the ledger now at place; pan: in a Setting Pan (the full share).
function M.newCreamRecord(ledger, now, place, litres, pan)
    return { litres = litres, hours = 0, work = 0, hour = now, place = place, pan = pan or nil,
        riseMarks = Weather.mark({}, ledger, M.CREAM_RISE_PROCESS), deepMarks = Weather.mark({}, ledger, M.CREAM_DEEP_PROCESS) }
end

local function sinceMark(ledger, process, marks, place)
    local total = ledger[process .. place] or 0
    return total - ((marks or {})[place] or total)
end

-- Brings a record up to now: the time since its last look counts at the place it was seen in then (a powered fridge
-- at its 4 C by the clock, a freezer not at all, by a fire at the fire's heat by the clock), on the ledger otherwise.
function M.advanceCream(record, ledger, now, place)
    local was, hours, work = record.place, 0, 0
    local clock = math.max(now - (record.hour or now), 0)
    if was == FluidAgeing.FRIDGE then
        hours, work = clock * M.creamRiseRate(FluidAgeing.FRIDGE_C), clock * M.deepRiseRate(FluidAgeing.FRIDGE_C)
    elseif was == FluidAgeing.FREEZER then
        hours, work = 0, 0
    elseif was and Weather.FIRE_PLACES[was] then
        local celsius = Weather.placeTemperature(ledger, was)
        hours, work = clock * M.creamRiseRate(celsius), clock * M.deepRiseRate(celsius)
    elseif was then
        hours = sinceMark(ledger, M.CREAM_RISE_PROCESS, record.riseMarks, was)
        work = sinceMark(ledger, M.CREAM_DEEP_PROCESS, record.deepMarks, was)
    end
    record.riseMarks = Weather.mark(record.riseMarks or {}, ledger, M.CREAM_RISE_PROCESS)
    record.deepMarks = Weather.mark(record.deepMarks or {}, ledger, M.CREAM_DEEP_PROCESS)
    record.hours = (record.hours or 0) + math.max(hours, 0)
    record.work = (record.work or 0) + math.max(work, 0)
    record.hour, record.place = now, place or was
    return record
end

-- Engine parts

local fluidObjects = {}
local function fluidOf(name)
    local fluid = fluidObjects[name]
    if fluid == nil then
        fluid = Fluid.Get(name) or false
        fluidObjects[name] = fluid
    end
    return fluid or nil
end

-- The raw whole milk in a container ({ name = litres }) and its total, or nil when it holds anything else or nothing.
function M.wholeMilkIn(container)
    if not container or container:isEmpty() then return nil end
    local found, total = {}, 0
    for milk in pairs(M.CREAM_SHARES) do
        local fluid = fluidOf(milk)
        local litres = fluid and container:getSpecificFluidAmount(fluid) or 0
        if litres > 0 then
            found[milk] = litres
            total = total + litres
        end
    end
    if total <= 0 or math.abs(container:getAmount() - total) > 0.001 then return nil end
    return found, total
end

-- Where an owner's milk is: an item by what holds it (a fridge, a freezer, a player, the floor), a Setting Pan by its
-- square (by a fire or not).
function M.creamPlaceOf(owner)
    if instanceof(owner, "InventoryItem") then return FluidAgeing.placeOfItem(owner) end
    return (M.placeOf(owner))
end

-- Brings an owner's cream up to now: an item, or a Setting Pan (a world object with a fluid container). A container of
-- raw whole milk keeps a record; one that holds anything else, or whose amount changed since (something poured in or
-- out), starts again. Returns the record, or nil.
function M.creamLook(item, now, place)
    local modData = item:getModData()
    local found, total = M.wholeMilkIn(Container.of(item))
    if not found then
        modData[M.CREAM_KEY] = nil
        return nil
    end
    now = now or getGameTime():getWorldAgeHours()
    place = place or M.creamPlaceOf(item) or FluidAgeing.DEFAULT_PLACE
    local ledger = M.getLedger()
    local record = modData[M.CREAM_KEY]
    if not record or math.abs((record.litres or 0) - total) > 0.001 then
        record = M.newCreamRecord(ledger, now, place, total, not instanceof(item, "InventoryItem") and M.isSettingPan(item))
        modData[M.CREAM_KEY] = record
    else
        M.advanceCream(record, ledger, now, place)
    end
    return record, found, total
end

local function hasFluid(item)
    return Container.of(item) ~= nil
end

-- Brings every fluid item in an item container (and the bags inside it) up to now: what a player carries every ten
-- minutes (the World), a loot window's containers as it shows them (the UI).
function M.creamLookIn(container, now)
    local items = container and container:getAllEvalRecurse(hasFluid)
    for i = 0, items and items:size() - 1 or -1 do M.creamLook(items:get(i), now) end
end

-- What a container's cream reads now, read-only (a tooltip's): { risen, hoursLeft, share, litres } or nil.
function M.creamForecast(item, now)
    local rest = M.creamRestIn(Container.of(item))
    if rest then return { risen = true, hoursLeft = 0, rate = 1, litres = rest.litres, rest = true } end
    local record = item:getModData()[M.CREAM_KEY]
    local found, total = M.wholeMilkIn(Container.of(item))
    if not record or not found or math.abs((record.litres or 0) - total) > 0.001 then return nil end
    local copy = {}
    for k, v in pairs(record) do copy[k] = v end
    local function marksCopy(marks)
        local out = {}
        for k, v in pairs(marks or {}) do out[k] = v end
        return out
    end
    copy.riseMarks, copy.deepMarks = marksCopy(record.riseMarks), marksCopy(record.deepMarks)
    now = now or getGameTime():getWorldAgeHours()
    M.advanceCream(copy, M.getLedger(), now, M.creamPlaceOf(item) or record.place)
    -- The rising hours left in clock hours at where it stands now; frozen (rate 0) it waits: frozen true.
    local place = M.creamPlaceOf(item) or record.place
    local celsius = place == FluidAgeing.FRIDGE and FluidAgeing.FRIDGE_C
        or (place == FluidAgeing.FREEZER and M.CREAM_FREEZE_C) or M.placeTemperature(M.getLedger(), place)
    local rate = M.creamRateAt(copy, celsius)
    local left = M.creamHoursLeft(copy)
    return { risen = M.creamRisen(copy), hoursLeft = rate > 0 and left / rate or left, frozen = rate <= 0 and left > 0,
        rate = rate, litres = (M.creamSplit(found, 1)) }
end

-- The cream left on a container's skim after a skim into a container too small for all of it: { litres, fluid } when
-- it holds only cream and skim milk (both of some), else nil. It is risen cream, skimmed as any (user, 2026-11-28: the
-- rest goes into another container, not mixed back down).
local CREAM_FLUIDS = { Cream = true, SourCream = true }
function M.creamRestIn(container)
    if not container or container:isEmpty() then return nil end
    local cream, creamName, skim = 0, nil, 0
    for name in pairs(CREAM_FLUIDS) do
        local fluid = fluidOf(name)
        local litres = fluid and container:getSpecificFluidAmount(fluid) or 0
        if litres > 0 then cream, creamName = cream + litres, name end
    end
    for _, name in pairs(M.SKIM_OF) do
        local fluid = fluidOf(name)
        skim = skim + (fluid and container:getSpecificFluidAmount(fluid) or 0)
    end
    if cream <= 0.001 or skim <= 0.001 or math.abs(container:getAmount() - cream - skim) > 0.001 then return nil end
    return { litres = cream, fluid = creamName }
end

-- Skims a risen container's cream into target (an empty container), as much as fits: what doesn't fit stays on the
-- skim as cream, for another container. Both keep the milk's age. Returns the cream litres moved, or nil with a
-- reason ("NotRisen", "NoRoom").
function M.skimCream(source, target, now)
    now = now or getGameTime():getWorldAgeHours()
    local targetContainer = target:getFluidContainer()
    if not targetContainer or not targetContainer:isEmpty() or targetContainer:getCapacity() <= 0 then return nil, "NoRoom" end
    local container = Container.of(source)
    local fluidAge = FluidAgeing.sourceFluidAge(source, now)
    local litres, creamFluid
    local rest = M.creamRestIn(container)
    if rest then
        -- The cream a smaller container left: as much as this one holds.
        litres, creamFluid = math.min(rest.litres, targetContainer:getCapacity()), rest.fluid
        container:adjustSpecificFluidAmount(fluidOf(creamFluid), rest.litres - litres)
    else
        local record, found = M.creamLook(source, now)
        if not record or not M.creamRisen(record) then return nil, "NotRisen" end
        local cream, fluidName, stays = M.creamSplit(found, 1)
        if cream <= 0 then return nil, "NotRisen" end
        litres, creamFluid = math.min(cream, targetContainer:getCapacity()), fluidName
        for milk in pairs(found) do
            local fluid = fluidOf(milk)
            if fluid then container:adjustSpecificFluidAmount(fluid, 0) end
        end
        for name, amount in pairs(stays) do container:addFluid(name, amount) end
        if cream - litres > 0.001 then container:addFluid(creamFluid, cream - litres) end
        source:getModData()[M.CREAM_KEY] = nil
    end
    if fluidAge then FluidAgeing.receive(target:getModData(), fluidAge, false) end
    targetContainer:addFluid(creamFluid, litres)
    FluidAgeing.look(source, now)
    FluidAgeing.look(target, now)
    return litres
end

-- A container that can take the skimmed cream: empty, carried, and not the milk's own.
function M.creamTargets(character, source)
    local targets = {}
    local items = character:getInventory():getItems()
    for i = 0, items:size() - 1 do
        local item = items:get(i)
        local container = item ~= source and item:getFluidContainer()
        if container and container:isEmpty() and container:getCapacity() > 0 and container:canPlayerEmpty() then
            table.insert(targets, item)
        end
    end
    table.sort(targets, function(a, b) return a:getFluidContainer():getCapacity() > b:getFluidContainer():getCapacity() end)
    return targets
end

M.SKIM_SKILL = 1      -- Cooking
M.SKIM_XP = 2         -- Cooking XP a skimming
