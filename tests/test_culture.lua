-- Checks the culture in the vat's milk (TraditionalPreservationDairyCulture.lua) outside the game: about 1% of the milk,
-- only raw milk before the rennet, milk poured in or taken out after, heat killing it, a yogurt used whole, a
-- container's Whey (Souring) or kefir up to a full dose, and the dose going with the cut curd (user, session 89).
-- Run from the mod folder: luajit tests/test_culture.lua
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

require "TraditionalPreservationDairy"
require "TraditionalPreservationDairyYoghurt"
local M = TraditionalPreservationDairy
local CauldronFluid = require "TraditionalPreservationCore/CauldronFluid"
local FluidAgeing = require "TraditionalPreservationCore/FluidAgeing"
FluidAgeing.clearIfEmpty = function() end
local KETTLE = { ml = 60000, litTau = 0.6, outTau = 1.5, bankedC = 35, bankedTau = 0.5 }

local function vat(litres, celsius, fluid)
    local v = {}
    CauldronFluid.pourInto(v, fluid or "CowMilk", litres * 1000, celsius, 0, KETTLE)
    return v
end

-- A container holding litres of one fluid.
local function jarOf(fluid, litres)
    local held = litres
    local container = {
        isEmpty = function() return held <= 0 end,
        getPrimaryFluid = function() return { getFluidTypeString = function() return fluid end } end,
        getPrimaryFluidAmount = function() return held end,
        getSpecificFluidAmount = function() return 0 end,
        getAmount = function() return held end,
        removeFluid = function(_, l) held = held - l end,
    }
    return { getFullType = function() return "Base.EmptyJar" end, isRotten = function() return false end,
        getFluidContainer = function() return container end, left = function() return held end }
end

local milk = vat(40, 30)
check("40 L of raw milk: none cultured, 0.4 L makes a full dose", M.cultureDose(milk) == 0 and near(M.cultureNeedMl(milk), 400)
    and M.cultureRefusal(milk) == nil)
local whey = jarOf("SouringWhey", 1)
check("Whey (Souring) is a culture, Soured Whey and water aren't", M.cultureFluidIn(whey) > 0
    and M.cultureFluidIn(jarOf("SouredWhey", 1)) == 0 and M.cultureFluidIn(jarOf("Water", 1)) == 0)
check("a jar of 1 L of Whey (Souring): 0.4 L goes in, a full dose", near(M.cultureInto(milk, whey), 400)
    and near(whey.left(), 0.6) and near(M.cultureDose(milk), 1) and M.cultureRefusal(milk) == "HasCulture")
local kefir = jarOf("CowKefir", 0.1)
local short = vat(20, 30)
local plan = M.cultureFrom(short, kefir)
check("0.1 L of kefir for 20 L: short, half a dose", plan.short and near(M.cultureInto(short, kefir), 100)
    and near(M.cultureDose(short), 0.5))

CauldronFluid.pourInto(milk, "CowMilk", 20000, 30, 0, KETTLE)
M.reconcileCulture(milk)
check("20 L more milk poured in: two thirds cultured", near(M.cultureDose(milk), 2 / 3))
CauldronFluid.take(milk, 30000)
M.reconcileCulture(milk)
check("half taken out: still two thirds", near(M.cultureDose(milk), 2 / 3, 0.01))

local hot = vat(20, 30)
M.cultureInto(hot, jarOf("SouringWhey", 1))
hot.tempC = 60
M.reconcileCulture(hot)
check("above 50 C the heat kills it", M.cultureDose(hot) == 0 and hot[M.CULTURE_KEY] == nil and M.cultureRefusal(hot) == "TooHot")

local renneted = vat(20, 30)
M.addRennet(renneted, 6.67, 1)
check("not after the rennet", M.cultureRefusal(renneted) == "RennetIn")
check("not into scalded milk or whey", M.cultureRefusal(vat(20, 30, "ScaldedCowMilk")) == "NotMilk"
    and M.cultureRefusal(vat(20, 30, "SweetWhey")) == "NotMilk")

-- A yogurt goes in whole: a cup's 250 ml, a full dose for 25 L
local cup = { getFullType = function() return M.YOGHURT end, isRotten = function() return false end,
    getContainer = function() return { DoRemoveItem = function() end } end }
local given = {}
local character = { getInventory = function() return { AddItem = function(_, t) table.insert(given, t) end } end }
local forCup = vat(25, 30)
check("a cup of Yogurt: 250 ml, a full dose for 25 L, the cup back empty", near(M.cultureInto(forCup, cup, character), 250)
    and near(M.cultureDose(forCup), 1) and given[1] == M.EMPTY_CUP)

-- The dose goes with the curd
local cultured = vat(10, 33)
M.cultureInto(cultured, jarOf("SouringWhey", 1))
M.addRennet(cultured, M.fullDoseMl(10000), 1)
M.stepSet(cultured, 1, 33, 33)
check("set with the culture kept", M.curdSet(cultured) and near(M.cultureDose(cultured), 1))
M.cutCurd(cultured, 100, KETTLE)
check("cut: the vat's culture gone, the curd's kept", cultured[M.CULTURE_KEY] == nil and near(cultured[M.CURD_CULTURE_KEY], 1))
local curd = M.takeCurd(cultured, 101)
check("taken: the curd carries it to its record", near(curd.culture, 1) and near(M.drainRecord(curd, "Base.RippedSheets", 101).culture, 1)
    and M.firmHoursOf(M.drainRecord(curd, "Base.RippedSheets", 101)) == 20)

H.done()
