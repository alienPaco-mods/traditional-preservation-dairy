-- Checks liquid rennet (TraditionalPreservationDairyRennet.lua) outside the game: slices off a dried stomach, what
-- brine takes them, the steeping clock by place, the strength it comes out at, its fading to spent, and the dose.
-- Run from the mod folder: luajit tests/test_rennet.lua
local H = dofile((os.getenv("TPCORE") or "../TraditionalPreservationCore") .. "/tests/harness.lua")
local check, near = H.check, H.near
H.useModPaths()
H.installClock(100)
H.installModData()
H.installEvents()
H.installGetText()
SandboxVars = { FoodRotSpeed = 3 }
function isClient() return false end
function getDebug() return false end

local WEIGHTS = { ["TraditionalPreservationDairy.DriedCalfStomach"] = 0.15, ["TraditionalPreservationDairy.DriedLambStomach"] = 0.06 }
local function food(fullType, extra)
    local made = { fullType = fullType, age = 0, modData = {}, class = "Food", weight = WEIGHTS[fullType] or 0.4,
        offAge = 90, offAgeMax = 180 }
    function made:getFullType() return self.fullType end
    function made:getDisplayName() return self.fullType end
    function made:getAge() return self.age end
    function made:setAge(age) self.age = age end
    function made:getModData() return self.modData end
    function made:getActualWeight() return self.weight end
    function made:setActualWeight(weight) self.weight = weight end
    function made:setCustomWeight(custom) self.custom = custom end
    function made:getOffAge() return self.offAge end
    function made:getOffAgeMax() return self.offAgeMax end
    function made:setOffAge(days) self.offAge = days end
    function made:setOffAgeMax(days) self.offAgeMax = days end
    function made:isRotten() return self.rotten == true end
    function made:isFrozen() return false end
    function made:isCooked() return false end
    function made:isBurnt() return false end
    for key, value in pairs(extra or {}) do made[key] = value end
    return made
end
function instanceof(object, class) return type(object) == "table" and (object.class == class or class == "InventoryItem") end
instanceItem = function(fullType) return food(fullType) end
ButcheringUtil = { getCarcassName = function() return "" end, getAnimalDef = function() return nil end,
    butcherAnimalFromGround = function() return "" end }
function setAnimalBodyData() end
getScriptManager = function()
    return { FindItem = function(_, fullType) return { getActualWeight = function() return WEIGHTS[fullType] or 0.4 end } end }
end

dofile("42/media/lua/shared/TraditionalPreservationDairy.lua")
local M = TraditionalPreservationDairy
local Weather = require "TraditionalPreservationCore/Weather"
local FluidAgeing = require "TraditionalPreservationCore/FluidAgeing"
local ItemFluid = require "TraditionalPreservationCore/ItemFluid"

local CALF, LAMB = "TraditionalPreservationDairy.DriedCalfStomach", "TraditionalPreservationDairy.DriedLambStomach"

-- Numbers agreed (2026-12-03)
check("a calf's stomach is 10 slices, a lamb's 3", M.slicesOf(food(CALF)) == 10 and M.slicesOf(food(LAMB)) == 3)
check("a full vat (60 L) needs 20 ml at full strength", near(M.rennetDoseMl(1), 20))
check("a third-strength rennet needs 60 ml", near(M.rennetDoseMl(1 / 3), 60))
check("100 ml of full strength sets 5 vats", near(M.STEEP_ML / M.rennetDoseMl(1), 5))
check("a full calf stomach sets 3,000 L, a lamb's 900 L",
    near(10 * M.STEEP_ML / M.rennetDoseMl(1) * 60, 3000) and near(3 * M.STEEP_ML / M.rennetDoseMl(1) * 60, 900))
check("strength halves each half-life", near(M.rennetStrengthAt(M.HALF_LIFE_HOURS), 0.5) and near(M.rennetStrengthAt(0), 1))
check("strength and age are each other's", near(M.rennetStrengthAt(M.rennetAgeFor(1 / 3)), 1 / 3))
check("a third-strength slice starts about 1.6 half-lives old", near(M.rennetAgeFor(1 / 3) / M.HALF_LIFE_HOURS, 1.585, 0.01))
check("spent at 10%: about 20 months cool", near(M.rennetStrengthAt(M.SPENT_HOURS), 0.1) and near(M.SPENT_HOURS / 24 / 30.4, 20, 0.5))
check("fading: 1 at 10 C and cooler above freezing, 2 at 20, 4 at 30, a quarter frozen", M.rennetRate(4) == 1
    and M.rennetRate(10) == 1 and M.rennetRate(20) == 2 and M.rennetRate(30) == 4 and M.rennetRate(-5) == 0.25)
check("steeping: full from 15 C, half at 5, none frozen", M.steepRate(20) == 1 and M.steepRate(15) == 1
    and M.steepRate(5) == 0.5 and M.steepRate(0) == 0 and M.steepRate(-3) == 0)
check("a slice in its 100 ml: its own strength", near(M.steepedStrength(0.8, 0.1), 0.8))
check("a slice in a litre: a tenth", near(M.steepedStrength(1, 1), 0.1))
check("ten slices in a litre: full", near(M.steepedStrength(10, 1), 1))

-- Fluids and containers
Fluid = { Get = function(name) return { name = name } end }
local function vessel(fluids, capacity)
    local c = { fluids = fluids, canEmpty = true }
    local function total() local t = 0 for _, l in pairs(c.fluids) do t = t + l end return t end
    function c:isEmpty() return total() <= 0 end
    function c:getAmount() return total() end
    function c:getSpecificFluidAmount(f) return self.fluids[f.name] or 0 end
    function c:adjustSpecificFluidAmount(f, l) self.fluids[f.name] = l > 0 and l or nil end
    function c:addFluid(name, l) if self.canEmpty then self.fluids[name] = (self.fluids[name] or 0) + l end end
    function c:Empty() self.fluids = {} end
    function c:setCanPlayerEmpty(can) self.canEmpty = can end
    function c:getCapacity() return capacity or 1 end
    function c:getPrimaryFluid()
        local best
        for name, l in pairs(self.fluids) do if not best or l > self.fluids[best] then best = name end end
        return best and { getFluidTypeString = function() return best end } or nil
    end
    function c:getPrimaryFluidAmount() local p = self:getPrimaryFluid() return p and self.fluids[p:getFluidTypeString()] or 0 end
    local data = {}
    local item = { class = "InventoryItem", getFluidContainer = function() return c end, getModData = function() return data end,
        getOutermostContainer = function() return nil end, getWorldItem = function() return nil end,
        getItemHeat = function() return 1 end, getFullType = function() return "Base.EmptyJar" end }
    return item, c, data
end

check("brine takes slices", M.soakLiquid(select(2, vessel({ Brine = 1 }))) ~= nil)
check("brine and water, half Brine: yes", M.soakLiquid(select(2, vessel({ Brine = 0.3, Water = 0.2 }))) ~= nil)
check("weaker than half: refused", select(2, M.soakLiquid(select(2, vessel({ Brine = 0.2, Water = 0.3 })))) == "RennetBrineWeak")
check("tainted water in it: refused", select(2, M.soakLiquid(select(2, vessel({ Brine = 0.5, TaintedWater = 0.1 })))) == "RennetNotBrine")
check("plain water: refused", select(2, M.soakLiquid(select(2, vessel({ Water = 1 })))) == "RennetNotBrine")
check("empty: refused", select(2, M.soakLiquid(select(2, vessel({})))) == "RennetNoBrine")
check("a litre takes 10 slices, 0.25 L two", M.slicesRoom({ litres = 1 }) == 10 and M.slicesRoom({ litres = 0.25 }) == 2)
check("less those already in", M.slicesRoom({ litres = 1 }, { slices = 4 }) == 6)

-- Slices off the stomach
local calf = food(CALF)
check("a dried stomach can be cut", M.sliceRefusal(calf) == nil)
check("a salted one can't", M.sliceRefusal(food("TraditionalPreservationDairy.SaltedCalfStomach")) == "RennetNotDried")
check("a rotten one can't", M.sliceRefusal(food(CALF, { rotten = true })) == "RennetStomachRotten")

-- Soaking: three slices of a full calf stomach in 0.3 L, a day at 20 C.
local ledger = M.getLedger()
local function weather(fromHour, hours, celsius)
    for hour = 1, hours do
        for _, field in ipairs({ "seasonTemperature", "threeDayTemperature", "dayTemperature", "groundTemperature" }) do
            ledger[field] = celsius
        end
        M.recordWeather(ledger, M.getHistory(), fromHour + hour, celsius)
    end
end
weather(100, 1, 20)
local jar, jarFluid, jarData = vessel({ Brine = 0.3 }, 1)
local put = M.soakSlices(calf, jar, 5, 101)
check("three slices fit in 0.3 L", put == 3)
check("the stomach has 7 left, 70% of its weight", M.slicesLeft(calf) == 7 and near(calf.weight, 0.105) and calf.custom == true)
check("the brine is steeping, kept in its vessel", jarFluid.fluids[M.STEEPING_RENNET] == 0.3 and jarFluid.fluids.Brine == nil
    and jarFluid.canEmpty == false)
check("no room for another slice", M.soakSlices(calf, jar, 1, 101) == nil)
local place = jarData[M.STEEP_KEY].place
weather(101, 12, 20)
local record = M.steepLook(jar, 113, place)
check("12 h in: steeping still, half done at the room's speed", record
    and near(record.work, 12 * M.steepRate(Weather.placeTemperature(ledger, place)), 0.5) and M.steepHoursLeft(record) > 0)
weather(113, 30, 20)
check("a day and more on: done", M.steepLook(jar, 143, place) == nil)
check("Liquid Rennet now, can be poured", jarFluid.fluids[M.LIQUID_RENNET] and near(jarFluid.fluids[M.LIQUID_RENNET], 0.3)
    and jarFluid.fluids[M.STEEPING_RENNET] == nil and jarFluid.canEmpty == true)
local fluidAge = jarData[FluidAgeing.KEY]
check("its age is the rennet kind's, at full strength", fluidAge and fluidAge.process == M.RENNET_PROCESS and fluidAge.age < 1)
local forecast = M.rennetForecast(jar, 143)
check("the tooltip: full strength, 20 ml a vat", forecast and near(forecast.strength, 1, 0.01) and near(forecast.doseMl, 20, 0.2))

-- A weak slice, alone in a litre: a tenth of a third, spent at once.
local lamb = food(LAMB)
lamb.modData[M.STRENGTH_KEY] = 1 / 3
local big, bigFluid = vessel({ Brine = 1 }, 1)
check("a lamb slice in a litre goes in", M.soakSlices(lamb, big, 1, 143) == 1 and M.slicesLeft(lamb) == 2)
big:getModData()[M.STEEP_KEY].work = M.STEEP_HOURS
M.steepLook(big, 143)
check("too weak to set anything: spent at once", bigFluid.fluids[M.SPENT_RENNET] ~= nil and bigFluid.fluids[M.LIQUID_RENNET] == nil)

-- Slices kept through a hanging: the drying's output carries them.
local cut = food(CALF)
M.setSlices(cut, 4)
local piece = { raw = "TraditionalPreservationDairy.CalfStomach", fullType = "TraditionalPreservationDairy.SaltedCalfStomach",
    dried = M.USABLE_HOURS + 100, spoiled = 0, wet = 0, strength = 1, slices = cut.modData[M.SLICES_KEY] }
local down = M.stomachOutput(piece, 200)
check("a part-cut stomach comes down with its slices", M.slicesLeft(down) == 4 and near(down.weight, 0.06))
local whole = M.stomachOutput({ raw = piece.raw, fullType = piece.fullType, dried = M.USABLE_HOURS, spoiled = 0, wet = 0,
    strength = 1 }, 200)
check("a whole one all of them", M.slicesLeft(whole) == 10)

-- Mixing by volume (user, 2026-12-03): 900 ml at full strength and 100 ml at a third make a litre at 93%.
check("the mix by volume", near(M.mixedStrength(0.9, 1, 0.1, 1 / 3), 0.9333, 0.001))
local function rennetJar(litres, strength, fluid)
    local item, c, data = vessel({ [fluid or M.LIQUID_RENNET] = litres }, 1)
    local fluidAge = FluidAgeing.newFluidAge(FluidAgeing.fluidKind(M.RENNET_PROCESS), M.getLedger(), 143, FluidAgeing.DEFAULT_PLACE)
    fluidAge.age = M.rennetAgeFor(strength)
    data[FluidAgeing.KEY] = fluidAge
    return item, c, data
end
-- A pour as the game runs it: Dairy notes, Core hands the older age at the start, the fluid moves, Dairy sets it back.
local function pour(source, target, litres)
    local action = {}
    M.beforeRennetPour(action, source, target, 143)
    FluidAgeing.pour(source, target, 143)
    local from, to = source:getFluidContainer(), target:getFluidContainer()
    for name, l in pairs(from.fluids) do
        local take = math.min(l, litres)
        from.fluids[name] = l - take > 0 and l - take or nil
        to.fluids[name] = (to.fluids[name] or 0) + take
        litres = litres - take
    end
    FluidAgeing.look(source, 143)
    FluidAgeing.look(target, 143)
    M.afterRennetPour(action, target, 143)
end
local strong, strongFluid = rennetJar(0.9, 1)
local weak = rennetJar(0.1, 1 / 3)
pour(weak, strong, 0.1)
check("weak into strong: a litre at 93%, not a third", near(M.rennetStrengthOf(strong, 143), 0.9333, 0.002)
    and near(strongFluid.fluids[M.LIQUID_RENNET], 1))
local empty, emptyFluid = vessel({}, 1)
pour(strong, empty, 0.5)
check("into an empty jar: its strength goes with it", near(M.rennetStrengthOf(empty, 143), 0.9333, 0.002))
local spent, spentFluid = rennetJar(0.5, 0.05, M.SPENT_RENNET)
local fresh = rennetJar(0.5, 1)
pour(fresh, spent, 0.5)
check("fresh onto spent: half and a bit, Fresh again", near(M.rennetStrengthOf(spent, 143), 0.525, 0.002)
    and near(spentFluid.fluids[M.LIQUID_RENNET] or 0, 1) and spentFluid.fluids[M.SPENT_RENNET] == nil)
local tooWeak, tooWeakFluid = rennetJar(0.9, 0.05, M.SPENT_RENNET)
local little = rennetJar(0.1, 0.5)
pour(little, tooWeak, 0.1)
check("a little onto much spent: still spent", tooWeakFluid.fluids[M.SPENT_RENNET] ~= nil and tooWeakFluid.fluids[M.LIQUID_RENNET] == nil)
local water, waterFluid = vessel({ Water = 0.5 }, 1)
local action = {}
M.beforeRennetPour(action, water, strong, 143)
check("water poured in: no rennet mix noted", action.tpdRennet == nil)

H.done()
