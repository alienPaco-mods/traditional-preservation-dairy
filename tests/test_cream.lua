-- Checks cream rising and skimming (butter balance). Run from the mod folder: luajit tests/test_cream.lua
local H = dofile((os.getenv("TPCORE") or "../TraditionalPreservationCore") .. "/tests/harness.lua")
local check, near = H.check, H.near
H.useModPaths()
H.installClock(100)
H.installModData()
H.installEvents()

dofile("42/media/lua/shared/TraditionalPreservationDairy.lua")
local M = TraditionalPreservationDairy
local Weather = require "TraditionalPreservationCore/Weather"
-- Test items are tables with modData; anything else is a world object.
instanceof = function(object, class) return class == "InventoryItem" and type(object) == "table" and object.getModData ~= nil and object.getSprite == nil end

-- Per litre, from the fluid scripts.
local KCAL = { CowMilk = 615, SheepMilk = 823, Cream = 2330, SkimCowMilk = 312, SkimSheepMilk = 321, Buttermilk = 300 }
local BUTTER = 3200

-- The split
local cream, fluid, stays = M.creamSplit({ CowMilk = 10 }, 1)
check("10 L of cow's milk, full share: 1.5 L of cream", near(cream, 1.5) and fluid == "Cream")
check("and 8.5 L of skim, no whole milk left", near(stays.SkimCowMilk, 8.5) and stays.CowMilk == nil)
check("calories kept skimming cow's milk", near(cream * KCAL.Cream + stays.SkimCowMilk * KCAL.SkimCowMilk, 10 * KCAL.CowMilk, 5))
check("churning 1.5 L of cream: a Butter and a litre of buttermilk", near(1.5 * KCAL.Cream, BUTTER + KCAL.Buttermilk, 6))
cream, fluid, stays = M.creamSplit({ SheepMilk = 10 }, 1)
check("10 L of sheep's milk: 2.5 L of cream, 7.5 L of skim", near(cream, 2.5) and near(stays.SkimSheepMilk, 7.5))
check("calories kept skimming sheep's milk", near(cream * KCAL.Cream + stays.SkimSheepMilk * KCAL.SkimSheepMilk, 10 * KCAL.SheepMilk, 5))
cream, fluid, stays = M.creamSplit({ CowMilk = 10 }, 0.5)
check("half the share: 0.75 L of cream", near(cream, 0.75))
check("the rest keeps the fat: 5 L whole, 4.25 L skim", near(stays.CowMilk, 5) and near(stays.SkimCowMilk, 4.25))
check("half the share keeps the calories", near(cream * KCAL.Cream + stays.CowMilk * KCAL.CowMilk + stays.SkimCowMilk * KCAL.SkimCowMilk,
    10 * KCAL.CowMilk, 5))
check("volume kept", near(cream + stays.CowMilk + stays.SkimCowMilk, 10))
cream, fluid, stays = M.creamSplit({ SourCowMilk = 4, SheepMilk = 6 }, 1)
check("soured milk gives soured cream and skim", fluid == "SourCream" and near(stays.SourSkimCowMilk, 3.4) and near(stays.SkimSheepMilk, 4.5))
check("a mixed herd's cream adds up", near(cream, 4 * 0.15 + 6 * 0.25))

-- Rising speeds by temperature: a deep vessel slower when warm (24, 36, 48 hours), a pan always 24.
check("deep, 5 C and 10 C: an hour an hour (24 h)", near(M.deepRiseRate(5), 1) and near(M.deepRiseRate(10), 1))
check("deep, 15 C: two thirds (36 h)", near(M.CREAM_HOURS / M.deepRiseRate(15), 36))
check("deep, 20 C and warmer: half (48 h)", near(M.CREAM_HOURS / M.deepRiseRate(20), 48) and near(M.deepRiseRate(30), 0.5))
check("frozen: nothing rises", M.deepRiseRate(-2) == 0 and M.creamRiseRate(-2) == 0 and M.creamRiseRate(1) == 1)
check("a pan counts every unfrozen hour, a deep vessel its own", M.creamCount({ pan = true, hours = 24, work = 6 }) == 24
    and M.creamCount({ hours = 24, work = 18 }) == 18)
check("a pan at 25 C rises at 1, a deep vessel at a half", M.creamRateAt({ pan = true }, 25) == 1 and M.creamRateAt({}, 25) == 0.5)

-- The clock on a ledger
local ledger = M.newLedger(100)
ledger.temperature, ledger.seasonTemperature = 15, 15
local record = M.newCreamRecord(ledger, 100, "Basement", 10)
check("a new record isn't risen", not M.creamRisen(record) and M.creamHoursLeft(record) == 24)
-- 24 hours of one steady temperature: every place on the ledger gets its own.
local processes = { creamRise = M.creamRiseRate, creamDeep = M.deepRiseRate }
for hour = 1, 24 do Weather.advance(ledger, 100 + hour, 15, processes) end
M.advanceCream(record, ledger, 124, "Basement")
local basement = Weather.placeTemperature(ledger, "Basement")
check("24 h on: a deep vessel has counted them at the basement's speed", near(record.work, 24 * M.deepRiseRate(basement), 0.05)
    and near(record.hours, 24))
check("risen once its own count reaches 24", M.creamRisen(record) == (M.deepRiseRate(basement) >= 0.999))
local fridge = M.newCreamRecord(ledger, 124, "Fridge", 5)
M.advanceCream(fridge, ledger, 148, "Fridge")
check("a fridge: 24 h by the clock, risen", M.creamRisen(fridge))
local freezer = M.newCreamRecord(ledger, 124, "Freezer", 5)
M.advanceCream(freezer, ledger, 148, "Freezer")
check("a freezer: nothing", freezer.hours == 0 and not M.creamRisen(freezer))

-- A container: only raw whole milk sets, and a pour starts it again.
local amounts = {}
Fluid = { Get = function(name) return { name = name } end }
local function container(fluids)
    local c = { fluids = fluids }
    function c:isEmpty() local t = 0 for _, l in pairs(self.fluids) do t = t + l end return t <= 0 end
    function c:getAmount() local t = 0 for _, l in pairs(self.fluids) do t = t + l end return t end
    function c:getSpecificFluidAmount(f) return self.fluids[f.name] or 0 end
    function c:adjustSpecificFluidAmount(f, l) self.fluids[f.name] = l > 0 and l or nil end
    function c:addFluid(name, l) self.fluids[name] = (self.fluids[name] or 0) + l end
    function c:getCapacity() return 20 end
    return c
end
check("raw whole milk sets", M.wholeMilkIn(container({ CowMilk = 5 })) ~= nil)
check("soured milk sets", M.wholeMilkIn(container({ SourSheepMilk = 5 })) ~= nil)
check("scalded milk throws no cream", M.wholeMilkIn(container({ ScaldedCowMilk = 5 })) == nil)
check("skimmed milk doesn't set again", M.wholeMilkIn(container({ CowMilk = 5, SkimCowMilk = 4 })) == nil)
check("milk with water doesn't", M.wholeMilkIn(container({ CowMilk = 5, Water = 1 })) == nil)
check("nothing doesn't", M.wholeMilkIn(container({})) == nil)

local milk = container({ CowMilk = 10 })
local modData = {}
local item = { getFluidContainer = function() return milk end, getModData = function() return modData end }
-- The look reads Dairy's own ledger.
local global = M.getLedger()
for hour = 1, 24 do Weather.advance(global, 100 + hour, 15, processes) end
local first = M.creamLook(item, 124, "Basement")
check("a look starts a record", first and first.litres == 10 and first.hours == 0)
for hour = 25, 36 do Weather.advance(global, 100 + hour, 15, processes) end
M.creamLook(item, 136, "Basement")
check("twelve hours on: 12 h counted", near(modData[M.CREAM_KEY].hours, 12))
milk.fluids.CowMilk = 9
M.creamLook(item, 136, "Basement")
check("a pour starts it again", near(modData[M.CREAM_KEY].hours, 0) and modData[M.CREAM_KEY].litres == 9)
milk.fluids.ScaldedCowMilk = 1
M.creamLook(item, 136, "Basement")
check("anything else mixed in: no record", modData[M.CREAM_KEY] == nil)

-- Skimming: a risen container into a smaller empty one.
local function vesselItem(fluids, capacity)
    local c = container(fluids)
    c.getCapacity = function() return capacity end
    local data = {}
    return { getFluidContainer = function() return c end, getModData = function() return data end,
        getOutermostContainer = function() return nil end, getWorldItem = function() return nil end,
        getItemHeat = function() return 1 end, getFullType = function() return "Base.Bucket" end }, c, data
end
local bucket, bucketFluid, bucketData = vesselItem({ CowMilk = 10 }, 10)
M.creamLook(bucket, 136, "Basement")
local big, bigFluid, bigData = vesselItem({ CowMilk = 10 }, 10)
M.creamLook(big, 136, "Basement")
for hour = 37, 84 do Weather.advance(global, 100 + hour, 15, processes) end
local pot, potFluid = vesselItem({}, 2)
local whole = M.skimCream(big, pot, 184)
check("skim into room for it all: 1.5 L of cream, 8.5 L of plain skim, no whole milk left", near(whole, 1.5)
    and near(bigFluid.fluids.SkimCowMilk, 8.5) and bigFluid.fluids.CowMilk == nil)
check("skim: risen after 48 basement hours", bigData[M.CREAM_KEY] == nil)
local jar, jarFluid = vesselItem({}, 1)
local moved = M.skimCream(bucket, jar, 184)
check("skim: as much cream as the jar holds", near(moved, 1) and near(jarFluid.fluids.Cream, 1))
check("skim: too small a container leaves the rest as cream on the skim, volume kept", near(bucketFluid:getAmount(), 9)
    and near(bucketFluid.fluids.SkimCowMilk, 8.5) and near(bucketFluid.fluids.Cream, 0.5) and bucketFluid.fluids.CowMilk == nil)
local kcal = jarFluid.fluids.Cream * KCAL.Cream + bucketFluid.fluids.SkimCowMilk * KCAL.SkimCowMilk + bucketFluid.fluids.Cream * KCAL.Cream
check("skim: calories kept", near(kcal, 10 * KCAL.CowMilk, 10))
check("skim: the record is gone and the rest won't set again", bucketData[M.CREAM_KEY] == nil and M.wholeMilkIn(bucketFluid) == nil)
local rest = M.creamForecast(bucket, 184)
check("the cream left reads risen, ready to skim", rest and rest.risen and near(rest.litres, 0.5))
local jar2, jar2Fluid = vesselItem({}, 1)
check("skim the rest into another container: 0.5 L", near(M.skimCream(bucket, jar2, 184), 0.5) and near(jar2Fluid.fluids.Cream, 0.5))
check("and what stays is plain skim milk", bucketFluid.fluids.Cream == nil and near(bucketFluid.fluids.SkimCowMilk, 8.5)
    and M.creamForecast(bucket, 184) == nil)
-- Put down on the floor, the engine moves the fluid onto the world item: the cream still sets and reads (Core 0.1.95).
local floorFluid = container({ CowMilk = 10 })
local floorData = {}
local floored = { getFluidContainer = function() return nil end, getModData = function() return floorData end,
    getOutermostContainer = function() return nil end, getItemHeat = function() return 1 end,
    getFullType = function() return "Base.Bucket" end,
    getWorldItem = function()
        return { getFluidContainer = function() return floorFluid end, getSquare = function() return nil end }
    end }
check("a bucket on the floor: its milk sets a record", M.creamLook(floored, 136, "Basement") ~= nil and floorData[M.CREAM_KEY] ~= nil)
local floorRead = M.creamForecast(floored, 140)
check("and its tooltip reads the cream rising", floorRead ~= nil and not floorRead.risen and floorRead.hoursLeft > 0)
local fresh = vesselItem({ CowMilk = 5 }, 5)
check("skim: not risen yet is refused", select(2, M.skimCream(fresh, vesselItem({}, 2), 184)) == "NotRisen")

-- A Setting Pan: a world object with its milk in a fluid container; the full share whatever the warmth.
local panMilk = container({ CowMilk = 5 })
local panData = {}
local pan = { getFluidContainer = function() return panMilk end, getModData = function() return panData end,
    getSprite = function() return { getName = function() return "traditionalpreservationdairy_01_34" end } end }
check("the pan is a Setting Pan", M.isSettingPan(pan) and not M.isIncubator(pan) and not M.isCrock(pan))
check("its other face too", M.stationKind({ getSprite = function() return { getName = function() return "traditionalpreservationdairy_01_35" end } end }) == "pan")
for hour = 85, 108 do Weather.advance(global, 100 + hour, 25, processes) end
local panRecord = M.creamLook(pan, 208, "Sheltered")
check("a pan's record knows it is a pan", panRecord.pan == true)
local warm = M.newCreamRecord(global, 208, "Sheltered", 5)
for hour = 109, 132 do Weather.advance(global, 100 + hour, 25, processes) end
M.creamLook(pan, 232, "Sheltered")
M.advanceCream(warm, global, 232, "Sheltered")
check("24 warm hours: the pan's cream has risen", M.creamRisen(panData[M.CREAM_KEY]))
check("a bucket beside it in a warm room hasn't: it needs longer (between 24 and 48 hours)",
    not M.creamRisen(warm) and warm.work >= 12 - 0.05 and warm.work < 24)

-- Skim yogurt and kefir
check("skim sets and ferments: it is milk to the pot", M.MILKS.SkimCowMilk and M.MILKS.ScaldedSkimSheepMilk)
check("skim yogurt keeps the skim's food", M.MILK_FOOD.ScaldedSkimCowMilk.calories == 312)
check("Yogurt (Skim) when more than half is skim", M.isSkimParts({ ScaldedSkimCowMilk = 3, ScaldedCowMilk = 2 }))
check("half and half is not skim", not M.isSkimParts({ ScaldedSkimCowMilk = 1, ScaldedCowMilk = 1 }))
check("whole milk is not skim", not M.isSkimParts({ CowMilk = 1 }) and not M.isSkimParts({}))
check("skim makes skim kefir", M.KEFIRS.SkimCowMilk == "SkimCowKefir" and M.KEFIRS.ScaldedSkimSheepMilk == "SkimSheepKefir")

H.done()
