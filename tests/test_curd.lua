-- Checks rennet in the copper vat and the set (TraditionalPreservationDairyCurd.lua) outside the game: the dose for
-- the milk, the set's speed by heat and dose, the quarter dose, ruin above 50 C, the curd locked in the vat, milk
-- poured in or out after the rennet, and a dose poured from a carried container (rules agreed 2026-12-03).
-- Run from the mod folder: luajit tests/test_curd.lua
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
function instanceof(object, class) return type(object) == "table" and (object.class == class or class == "InventoryItem") end
ButcheringUtil = { getCarcassName = function() return "" end, getAnimalDef = function() return nil end,
    butcherAnimalFromGround = function() return "" end }
function setAnimalBodyData() end
getScriptManager = function() return { FindItem = function() return { getActualWeight = function() return 0.4 end } end } end
Fluid = { Get = function(name) return { name = name } end }

dofile("42/media/lua/shared/TraditionalPreservationDairy.lua")
local M = TraditionalPreservationDairy
local CauldronFluid = require "TraditionalPreservationCore/CauldronFluid"
local KETTLE = { ml = 60000, litTau = 0.6, outTau = 1.5, bankedC = 35, bankedTau = 0.5 }

local function vat(litres, celsius, fluid)
    local v = {}
    CauldronFluid.pourInto(v, fluid or "CowMilk", litres * 1000, celsius, 0, KETTLE)
    return v
end

-- The agreed numbers
check("a full dose: 20 ml a 60 L vat at full strength, 13.3 for 40 L", near(M.fullDoseMl(60000), 20) and near(M.fullDoseMl(40000), 13.33, 0.01))
check("speed: none at 20 C or cooler, half at 28, full from 32", M.setSpeed(15) == 0 and M.setSpeed(20) == 0
    and near(M.setSpeed(28), 0.5) and M.setSpeed(32) == 1 and M.setSpeed(38) == 1)
local held = vat(40, 35)
M.addRennet(held, 13.333, 1)
check("a full dose at 35 C: 45 minutes", near(M.setHoursLeft(held), 0.75, 0.001) and M.rennetStage(held) == "Setting")
local half = vat(40, 28)
M.addRennet(half, 17, 0.4)
check("17 ml of a 40% jar is half a dose: 3 hours at 28 C", near(M.doseOf(half), 0.51, 0.01) and near(M.setHoursLeft(half), 2.94, 0.01))
local double = vat(40, 35)
M.addRennet(double, 40, 1)
check("three doses set only twice as fast", near(M.setHoursLeft(double), 0.375, 0.001))
local little = vat(40, 35)
M.addRennet(little, 3, 1)
check("under a quarter: no set", M.setHoursLeft(little) == nil and M.rennetStage(little) == "TooLittle")
M.addRennet(little, 1, 1)
check("topped up to a quarter or more, it sets", M.rennetStage(little) == "Setting" and M.setHoursLeft(little) ~= nil)
local cold = vat(40, 12)
M.addRennet(cold, 13.333, 1)
check("rennet in cold milk waits", M.rennetStage(cold) == "Waiting" and M.setHoursLeft(cold) == nil)

-- What can take rennet
check("no milk: refused", M.rennetRefusal({}) == "NoMilk")
check("water: refused", M.rennetRefusal(vat(10, 30, "Water")) == "NotMilk")
check("skim milk sets, cow's and sheep's", M.rennetRefusal(vat(10, 30, "SkimCowMilk")) == nil
    and M.rennetRefusal(vat(10, 30, "SkimSheepMilk")) == nil)
check("scalded milk: refused", M.rennetRefusal(vat(10, 30, "ScaldedCowMilk")) == "NotMilk")
local partSkim = vat(10, 30)
CauldronFluid.pourInto(partSkim, "SkimCowMilk", 10000, 30, 0, KETTLE)
check("whole and skim together (part-skimmed): sets", M.rennetRefusal(partSkim) == nil)
local blend = vat(10, 30)
CauldronFluid.pourInto(blend, "SheepMilk", 10000, 30, 0, KETTLE)
check("a cow's and sheep's blend: takes it", M.rennetRefusal(blend) == nil)
check("over 50 C: refused", M.rennetRefusal(vat(10, 55)) == "TooHot")

-- The set over time: a banked fire warms 40 L from 12 C, rennet in from the start.
local fire = { fireUntil = 100, banked = true }
local warming = vat(40, 12)
M.addRennet(warming, 13.333, 1)
M.advanceVat(warming, 1, 15, fire, KETTLE)
check("an hour on banked embers: warming, set under way", warming.tempC > 20 and M.rennetStage(warming) == "Setting"
    and (warming[M.SET_KEY] or 0) > 0 and (warming[M.SET_KEY] or 0) < 1)
M.advanceVat(warming, 4, 15, fire, KETTLE)
check("by 4 hours the curd has set, the rennet used", M.curdSet(warming) and warming[M.RENNET_KEY] == nil and M.rennetStage(warming) == "Set")

-- Locked once set
check("the set curd: nothing poured in, nothing filled out", CauldronFluid.cauldronRoom(warming, "CowMilk", 1000, KETTLE) == 0
    and not CauldronFluid.poursOut(warming) and CauldronFluid.lockedBy(warming) == "IGUI_TraditionalPreservationDairy_VatCurdLocked")
check("no more rennet", M.rennetRefusal(warming) == "CurdSet")
check("not milk for the pot, the kefir pot or the crock", not M.kettleMilk(warming) and M.kettleMilk(vat(10, 30)))
local stoked = { fireUntil = 100, banked = false }
M.advanceVat(warming, 8, 15, stoked, KETTLE)
check("heat no longer undoes it", warming.tempC > M.RUIN_C and M.curdSet(warming))
CauldronFluid.take(warming)
M.advanceVat(warming, 9, 15, stoked, KETTLE)
check("emptied: no curd, no rennet left", warming[M.CURD_KEY] == nil and warming[M.RENNET_KEY] == nil)

-- Ruined: stoked before it set
local ruin = vat(40, 30)
M.addRennet(ruin, 3.4, 1)    -- a quarter dose: slow, so the heat catches it
M.advanceVat(ruin, 4, 15, stoked, KETTLE)
check("stoked past 50 C before it set: ruined, the milk stays milk", M.rennetStage(ruin) == "Ruined" and not M.curdSet(ruin)
    and ruin.fluid == "CowMilk" and ruin[M.RENNET_KEY] == nil)
check("too hot to add again", M.rennetRefusal(ruin) == "TooHot")
M.advanceVat(ruin, 20, 15, nil, KETTLE)
check("cooled, it takes rennet again and the ruin clears", M.rennetRefusal(ruin) == nil and M.addRennet(ruin, 10, 1) > 0
    and ruin[M.RUINED_KEY] == nil)

-- Milk in and out after the rennet
local thinned = vat(20, 35)
M.addRennet(thinned, 6.667, 1)
CauldronFluid.pourInto(thinned, "CowMilk", 20000, 35, 0, KETTLE)
M.reconcileRennet(thinned)
check("milk poured in after: the dose thins to half", near(M.doseOf(thinned), 0.5, 0.001))
CauldronFluid.take(thinned, 20000)
M.reconcileRennet(thinned)
check("half taken out takes half the rennet: the dose stays", near(M.doseOf(thinned), 0.5, 0.001) and near(thinned[M.RENNET_KEY], 3.333, 0.001))
thinned.fluid, thinned.parts = "SourCowMilk", nil
M.reconcileRennet(thinned)
check("soured before it set: the rennet is lost", thinned[M.RENNET_KEY] == nil)

-- Toppings
local topped = vat(60, 35)
check("a Full Dose for 60 L: 20 full-strength ml, a Double 40", near(M.toppingMl(topped, 1), 20) and near(M.toppingMl(topped, 2), 40))
M.addRennet(topped, 5, 1)
check("with 5 in, a Full Dose tops up 15", near(M.toppingMl(topped, 1), 15))

-- From a carried container (its strength as Rennet's tooltip reads it)
local function jar(litres, strength, steeping)
    local c = { fluids = { [M.LIQUID_RENNET] = litres } }
    function c:isEmpty() return (self.fluids[M.LIQUID_RENNET] or 0) <= 0 and not steeping end
    function c:getSpecificFluidAmount(f) return self.fluids[f.name] or 0 end
    function c:removeFluid(l) self.fluids[M.LIQUID_RENNET] = self.fluids[M.LIQUID_RENNET] - l end
    local data = steeping and { [M.STEEP_KEY] = {} } or {}
    return { class = "InventoryItem", strength = strength, getFluidContainer = function() return c end,
        getModData = function() return data end }, c
end
local realStrength = M.rennetStrengthOf
M.rennetStrengthOf = function(item) return item.strength end
local item, fluid = jar(0.25, 0.8)
local intoVat = vat(40, 35)
local plan = M.doseFrom(intoVat, item, 1, 100)
check("a Full Dose of an 80% jar for 40 L: about 17 ml", near(plan.ml, 16.67, 0.01) and not plan.short and near(plan.dose, 1))
check("a Double Dose: about 33 ml", near(M.doseFrom(intoVat, item, 2, 100).ml, 33.33, 0.01))
check("poured: the jar loses it, the milk has a full dose", near(M.rennetInto(intoVat, item, 1, 100), 16.67, 0.01)
    and near(fluid.fluids[M.LIQUID_RENNET], 0.25 - 0.01667, 0.0001) and near(M.doseOf(intoVat), 1, 0.001))
check("a full dose already in: Full refused, Double still takes", select(2, M.doseFrom(intoVat, item, 1, 100)) == "HasDose"
    and M.doseFrom(intoVat, item, 2, 100) ~= nil)
local last = jar(0.009, 0.8)
local short = M.doseFrom(vat(40, 35), last, 1, 100)
check("9 ml left: all of it, short, about half a dose", near(short.ml, 9) and short.short and near(short.dose, 0.54, 0.01))
check("spent rennet: refused", select(2, M.doseFrom(vat(40, 35), jar(0.1, 0.05), 1, 100)) == "Spent")
check("still steeping: refused", select(2, M.doseFrom(vat(40, 35), jar(0, nil, true), 1, 100)) == "Steeping")
M.rennetStrengthOf = realStrength

H.done()
