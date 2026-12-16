-- Checks the acid curd (TraditionalPreservationDairyAcidCurd.lua) outside the game: tvorog from soured milk held warm
-- in a kettle (the cauldron banked, the vat banked slower, steamed dry, too cool none), paneer from steaming milk and
-- vinegar (a short dose its share), the yields and food (curd and whey never more than the milk), Take the Curd's
-- record carrying the kind, the draining kinds, and the hard cheese leaving it alone (agreed 2026-12-16).
-- Run from the mod folder: luajit tests/test_acid_curd.lua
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
local CAULDRON = CauldronFluid.CAULDRON
local VAT = { ml = 60000, litTau = 0.6, outTau = 1.5, bankedC = 35, bankedTau = 0.5 }

local function kettle(litres, celsius, fluid, size)
    local k = {}
    CauldronFluid.pourInto(k, fluid, litres * 1000, celsius, 0, size or CAULDRON)
    return k
end

-- Held over a banked fire from 0 to hours (no fire: fire nil).
local function hold(k, hours, size, banked)
    local fire = { fireUntil = 1e9, banked = banked ~= false }
    CauldronFluid.advanceWatched(k, hours, 15, fire, size or CAULDRON)
    return k
end

-- Yields and food
local kg, food, wheyMl, dripMl = M.acidCurdOf({ SourCowMilk = 10000 }, "tvorog")
check("tvorog, 10 L of whole cow's milk: 1.8 kg, 7.2 L whey in the kettle, 1 L dripping", near(kg, 1.8)
    and near(wheyMl, 7200) and near(dripMl, 1000))
check("its food: the milk's less the whey's, about 230 kcal per 100 g", near(food.calories, (6150 - 8.2 * 245) / 1.8, 0.1))
local skimKg, skimFood = M.acidCurdOf({ SourSkimCowMilk = 10000 }, "tvorog")
check("skim: 1.6 kg, no negative fat", near(skimKg, 1.6) and skimFood.lipids == 0 and skimFood.proteins > 150)
check("paneer whole 2.0, skim 1.2", near(M.acidCurdOf({ CowMilk = 10000 }, "paneer"), 2.0)
    and near(M.acidCurdOf({ ScaldedSkimCowMilk = 10000 }, "paneer"), 1.2))
check("a short dose: its share", near(M.acidCurdOf({ CowMilk = 9000 }, "paneer", 2 / 3), 1.2))
for _, case in ipairs({ { "SourCowMilk", "tvorog" }, { "SourSheepMilk", "tvorog" }, { "SourSkimSheepMilk", "tvorog" },
        { "CowMilk", "paneer" }, { "SkimSheepMilk", "paneer" } }) do
    local curdKg, curdFood = M.acidCurdOf({ [case[1]] = 10000 }, case[2])
    local milk = M.MILK_FOOD[M.SOUR_MILK_OF[case[1]] or case[1]]
    check("curd and whey never more than the milk: " .. case[1],
        curdFood.calories * curdKg + M.SOURED_WHEY_FOOD.calories * (10 - curdKg) <= milk.calories * 10 + 1e-6)
end

-- Tvorog in the cauldron: banked, 50 C
local banked = hold(kettle(20, 50, "SourCowMilk"), 1.05)
check("an hour banked: Soured Whey with tvorog under it", banked.fluid == M.SOURED_WHEY and M.acidCurdIn(banked) == "tvorog"
    and near(banked[M.CURD_KG_KEY], 3.6) and near(banked.ml, 14400, 1))
check("locked until taken", CauldronFluid.lockedBy(banked) ~= nil)
check("just under the hour: still forming", M.tvorogStage(hold(kettle(20, 50, "SourCowMilk"), 0.9)) == "Forming")
local skimBlend = kettle(10, 50, "SourCowMilk")
CauldronFluid.pourInto(skimBlend, "SourSkimCowMilk", 10000, 50, 0, CAULDRON)
check("a blend of soured whole and skim: each part its yield", near(M.acidCurdOf(CauldronFluid.partsOf(skimBlend), "tvorog"), 3.4))
local cool = kettle(20, 20, "SourCowMilk")
CauldronFluid.advanceWatched(cool, 5, 20, nil, CAULDRON)
check("too cool (20 C): none, says so", M.tvorogStage(cool) == "TooCool" and cool.fluid == "SourCowMilk")
check("fresh milk: no tvorog", M.tvorogStage(hold(kettle(20, 50, "CowMilk"), 2)) == nil)

-- Steamed: dry
local stoked = hold(kettle(10, 80, "SourCowMilk"), 1.5, CAULDRON, false)
check("stoked past steaming: dry tvorog", M.acidCurdIn(stoked) == "tvorogDry")
local later = hold(kettle(20, 50, "SourCowMilk"), 1.05)
CauldronFluid.advanceWatched(later, 4, 15, { fireUntil = 1e9, banked = false }, CAULDRON)
check("formed, then stoked to steaming: dries", M.acidCurdIn(later) == "tvorogDry")

-- The vat: banked 35 C, about 3 h
local vat = kettle(20, 35, "SourCowMilk", VAT)
M.advanceVat(vat, 2.5, 15, { fireUntil = 1e9, banked = true }, VAT)
check("the vat at 35 C: still forming at 2.5 h", M.tvorogStage(vat) == "Forming")
M.advanceVat(vat, 4, 15, { fireUntil = 1e9, banked = true }, VAT)
check("formed by 4 h, not cooked for the press", M.acidCurdIn(vat) == "tvorog" and not M.curdCooked(vat) and M.cookState(vat) == nil)

-- Paneer in the cauldron
local vinegar = { uses = 2 }
function vinegar:getCurrentUses() return self.uses end
function vinegar:Use() self.uses = self.uses - 1 end
local character = { getInventory = function() return { getAllTagRecurse = function(_, _, list)
    list:add(vinegar)
    return list
end } end }
ArrayList = ArrayList or { new = function()
    local list = { items = {} }
    function list:add(item) table.insert(self.items, item) end
    function list:size() return #self.items end
    function list:get(i) return self.items[i + 1] end
    return list
end }
ItemTag = ItemTag or { VINEGAR = "VINEGAR" }
local cold = kettle(9, 60, "CowMilk")
check("not steaming: refused", M.paneerRefusal(cold) == "NotHot")
local hot = kettle(9, 90, "CowMilk")
check("9 L takes 3 uses", M.paneerUsesFor(hot.ml) == 3)
local uses, curd = M.paneerInto(hot, character, 1, CAULDRON)
check("2 uses carried: two thirds of the curd, vinegar used", uses == 2 and near(curd, 1.2) and vinegar.uses == 0
    and M.acidCurdIn(hot) == "paneer" and hot.fluid == M.SOURED_WHEY)
check("soured milk takes no vinegar", M.paneerRefusal(kettle(9, 90, "SourCowMilk")) == "NotMilk")

-- Taking it: the record carries its kind; the drains and the pieces
M.reconcileAcidCurd(banked)
local taken = M.takeCurd(banked, 2)
check("taken: kind tvorog, kettle cleared", taken.kind == "tvorog" and M.acidCurdIn(banked) == nil and near(taken.kg, 3.6))
local record = M.drainRecord(taken, "Base.Cheesecloth", 2)
check("tvorog drains 8 h, doesn't firm", M.drainHoursOf(record) == 8 and not M.firms(record))
check("paneer drains 1 h", M.drainHoursOf({ kind = "paneer" }) == 1)
check("all bundles known", M.DRAINING_BUNDLES[M.DRAINING_TVOROG] and M.DRAINING_BUNDLES[M.DRAINING_PANEER]
    and M.DRAINING_BUNDLES[M.DRAINING_CHEESE])
check("keeps as Firm Curd", M.CHEESE_DAYS[M.TVOROG][1] == 3 and M.CHEESE_DAYS[M.PANEER][2] == 5)

-- Emptied, it forgets
local emptied = hold(kettle(20, 50, "SourCowMilk"), 1.05)
CauldronFluid.take(emptied)
M.reconcileAcidCurd(emptied)
check("emptied: no curd left behind", emptied[M.CURD_KG_KEY] == nil and emptied[M.ACID_CURD_KEY] == nil)

H.done()
