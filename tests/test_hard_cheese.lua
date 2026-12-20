-- Checks the pressed hard cheese (TraditionalPreservationDairyHardCheese.lua) outside the game: cooking the cut curd
-- (30 min at 37 C or more, tough past 45 C), the yield and food by milk, Take the Curd into one cloth or two past
-- 4 kg, the press (two hoops, 12 hours, Take Done and Take All), the unsalted clock from the cloth to the wheel, Salt
-- the Wheel, ripening to young and mature, cutting into Hard Cheese (numbers agreed session 91).
-- Run from the mod folder: luajit tests/test_hard_cheese.lua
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
local Weather = require "TraditionalPreservationCore/Weather"
local KETTLE = { ml = 60000, litTau = 0.6, outTau = 1.5, bankedC = 35, bankedTau = 0.5 }

local function vat(litres, celsius, fluid)
    local v = {}
    CauldronFluid.pourInto(v, fluid or "CowMilk", litres * 1000, celsius, 0, KETTLE)
    return v
end

local function cutVat(litres, fluid)
    local v = vat(litres, 35, fluid)
    v[M.CURD_KEY] = true
    M.cutCurd(v, 100, KETTLE)
    return v
end

-- Yield and food
local kg, food, milk = M.hardCurdOf(vat(10, 35))
check("10 L of cow's milk: 1.1 kg pressed, 3,630 kcal a kg, cow's", near(kg, 1.1) and near(food.calories, 3630) and milk == "Cow")
kg, food, milk = M.hardCurdOf(vat(10, 35, "SheepMilk"))
check("10 L of sheep's: 1.9 kg, 3,300 kcal a kg", near(kg, 1.9) and near(food.calories, 3300) and milk == "Sheep")
local blend = vat(10, 35)
CauldronFluid.pourInto(blend, "SkimSheepMilk", 10000, 35, 0, KETTLE)
kg, _, milk = M.hardCurdOf(blend)
check("cow's and skim sheep's: 1.1 + 0.95 kg, mixed skim", near(kg, 2.05) and milk == "MixedSkim")

-- Cooking the cut curd
local cut = cutVat(20)
check("cut: 2.2 kg pressed noted, not cooked", near(cut[M.HARD_KG_KEY], 2.2) and not M.curdCooked(cut) and M.cookState(cut) == nil)
M.stepCook(cut, 0.25, 36, 36)
check("36 C doesn't cook it", (cut[M.COOK_KEY] or 0) == 0)
M.stepCook(cut, 0.2, 39, 40)
check("20 min at 39 C: cooking", near(cut[M.COOK_KEY], 0.2) and M.cookState(cut) == "Cooking" and not cut[M.TOUGH_KEY])
M.stepCook(cut, 0.3, 40, 41)
check("30 min in all: cooked, held at 30", M.curdCooked(cut) and near(cut[M.COOK_KEY], 0.5) and M.cookState(cut) == "Cooked")
M.stepCook(cut, 0.1, 44, 46)
check("past 45 C: tough, even once cooked", cut[M.TOUGH_KEY] == true)

-- Over time on a stoked fire: the vat climbs, the curd cooks
local stoked = cutVat(20)
stoked.lastHour = 100
M.advanceVat(stoked, 100.5, 18, { fireUntil = 200, banked = false }, KETTLE)
check("half an hour stoked from 35 C: cooking or cooked", (stoked[M.COOK_KEY] or 0) > 0)

-- Cloths and bundles
check("one bundle up to 4 kg, two past it", M.bundlesFor(4) == 1 and M.bundlesFor(4.4) == 2)
ScriptManager = { instance = { getItem = function() return { getActualWeight = function() return 0.1 end } end } }
local function fakeItem(fullType, container)
    local data, food = {}, {}
    local made = { fullType = fullType, food = food, age = 0, offAge = 1, offAgeMax = 2 }
    function made:getFullType() return fullType end
    function made:getModData() return data end
    function made:getContainer() return container end
    function made:setActualWeight(w) self.weight = w end
    function made:setCustomWeight() end
    function made:setAge(days) self.age = days end
    function made:getAge() return self.age end
    function made:getOffAge() return self.offAge end
    function made:getOffAgeMax() return self.offAgeMax end
    function made:setOffAge(d) self.offAge = d end
    function made:setOffAgeMax(d) self.offAgeMax = d end
    function made:isRotten() return self.age >= self.offAgeMax end
    function made:getOutermostContainer() return nil end
    function made:getName() return self.name or fullType end
    function made:setName(name) self.name = name end
    function made:setCustomName() end
    function made:getWorldItem() return nil end
    function made:setUnhappyChange(v) self.unhappy = v end
    for _, key in ipairs({ "HungChange", "BaseHunger", "Calories", "Carbohydrates", "Lipids", "Proteins" }) do
        made["set" .. key] = function(_, v) food[key] = v end
    end
    return made
end
local inventory = { items = {} }
function inventory:AddItem(fullType) local made = fakeItem(fullType, self) table.insert(self.items, made) return made end
function inventory:DoRemoveItem(item) for i, it in ipairs(self.items) do if it == item then table.remove(self.items, i) return end end end
function inventory:getAllTypeRecurse(fullType)
    local found = {}
    for _, it in ipairs(self.items) do if it.fullType == fullType then table.insert(found, it) end end
    return { size = function() return #found end, get = function(_, i) return found[i + 1] end }
end
local function count(fullType)
    local n = 0
    for _, it in ipairs(inventory.items) do if it.fullType == fullType then n = n + 1 end end
    return n
end
local FluidAgeing = require "TraditionalPreservationCore/FluidAgeing"
FluidAgeing.placeOfItem = function() return "Inside" end

local big = cutVat(40)
big[M.COOK_KEY] = M.COOK_HOURS
inventory:AddItem("Base.RippedSheets")
local cloths, need = M.curdClothsFor(big, inventory)
check("40 L cooked: 4.4 kg wants two cloths, one carried", need == 2 and #cloths == 1)
check("one cloth: refused", M.curdIntoPressing(big, cloths, inventory, 100.5) == nil)
inventory:AddItem("Base.CheeseCloth")
cloths = M.curdClothsFor(big, inventory)
check("the fresh cheese's way refuses a cooked curd", M.curdIntoCloth(big, cloths[1], inventory, 100.5) == nil)
local bundles = M.curdIntoPressing(big, cloths, inventory, 100.5)
check("two cloths: two Cheese (Pressing) of 2.2 kg, the cloths gone, the vat's curd out", #bundles == 2
    and near(bundles[1]:getModData()[M.PRESSING_KEY].kg, 2.2) and count("Base.RippedSheets") == 0
    and count(M.PRESSING) == 2 and big[M.CURD_KG_KEY] == nil and big[M.HARD_KG_KEY] == nil)
check("each bundle: its curd, its 2 L of whey (a litre per 10 L of milk, halved) and its cloth, its unsalted clock started",
    near(bundles[1].weight, 4.3) and near(bundles[1]:getModData()[M.PRESSING_KEY].dripMl, 2000)
    and bundles[1]:getModData()[M.PRESSING_KEY].unsalted ~= nil)

-- The press
local press = { wheels = {} }
Fluid = { Get = function(name) return { name = name } end }
FluidFilter = { FilterType = { Whitelist = 1 }, new = function()
    local f = { names = {} }
    function f:setFilterType() end
    function f:add(fluid) self.names[fluid.name] = true end
    return f
end }
local bucket = { litres = 0, locked = false }
function bucket:getWhitelist() return self.whitelist end
function bucket:setWhitelist(w) self.whitelist = w end
function bucket:isInputLocked() return self.locked end
function bucket:setInputLocked(l) self.locked = l end
function bucket:getCapacity() return 10 end
function bucket:getAmount() return self.litres end
function bucket:isEmpty() return self.litres <= 0 end
function bucket:addFluid(_, litres) assert(not self.locked, "added while locked") self.litres = self.litres + litres end
function bucket:getPrimaryFluid() return nil end
local stationData = {}
FluidAgeing.look = function() end   -- the bucket's whey ageing is the Draining Board's (tests/test_board.lua)
local station = { class = "IsoObject", getSquare = function() return nil end, getFluidContainer = function() return bucket end,
    getModData = function() return stationData end, hasModData = function() return true end }
local Station = require "TraditionalPreservationCore/Station"
Station.movableData = function() station.data = station.data or {} return station.data end
M.stationModData = function(movable, key) movable[key] = movable[key] or press return movable[key] end
local Fire = require "TraditionalPreservationCore/Fire"
Fire.placeOf = function() return "Inside" end
check("a bundle goes in", M.bundleIntoPress(station, bundles[1], 101) and #press.wheels == 1 and count(M.PRESSING) == 1)
check("too big for a hoop: refused", M.pressRefusal({ wheels = {} }, { kg = 6.5 }) == "TooBig")
M.bundleIntoPress(station, bundles[2], 105)
check("two in: full", M.pressRefusal(press, { kg = 1 }) == "Full")
local pressed, pressing = M.pressCounts(press, 113)
check("at 113: the first pressed (12 h), the second 8 h in", pressed == 1 and pressing == 1
    and near(M.pressHoursLeft(press.wheels[2], 113), 4))
check("whey front-loaded: three quarters of a bundle's in the first 6 hours, all by 12", near(M.pressDrippedMl({ dripMl = 2000,
    pressed = 6 }), 1500) and near(M.pressDrippedMl({ dripMl = 2000, pressed = 12 }), 2000))
M.updatePress(station, 113)
check("by 113 the bucket holds the first's 2 L and the second's 1.78 L, shut to the player", near(bucket.litres, 2 + 2 * (1 - (1 / 3) ^ 2), 0.01)
    and bucket.locked and bucket.whitelist.names[M.SWEET_WHEY])
check("Take Done takes only the pressed one: a wheel and its cloth back (the Cheesecloth, the first one used)",
    M.takeFromPress(station, inventory, 113, true) == 1 and count(M.CHEESE_WHEEL) == 1 and count("Base.CheeseCloth") == 1
    and #press.wheels == 1)
check("Take All gives the other back as a bundle, 8 h pressed", M.takeFromPress(station, inventory, 113) == 1
    and count(M.PRESSING) == 1 and #press.wheels == 0)
local back
for _, it in ipairs(inventory.items) do if it.fullType == M.PRESSING then back = it end end
M.bundleIntoPress(station, back, 120)
check("put back, it presses on: 4 h to go", near(M.pressHoursLeft(press.wheels[1], 120), 4))
check("Take All once it is pressed: a wheel and its cloth back, not a bundle (user, 2026-12-20)",
    M.takeFromPress(station, inventory, 125) == 1 and count(M.CHEESE_WHEEL) == 2 and count(M.PRESSING) == 0
    and count("Base.RippedSheetsDirty") == 1 and #press.wheels == 0)
-- That second wheel leaves the inventory, so the wheel checks below work on the first one alone.
for i = #inventory.items, 1, -1 do
    if inventory.items[i].fullType == M.CHEESE_WHEEL then table.remove(inventory.items, i) break end
end

-- The wheel
local wheelItem
for _, it in ipairs(inventory.items) do if it.fullType == M.CHEESE_WHEEL then wheelItem = it end end
local wheel = wheelItem:getModData()[M.WHEEL_KEY]
check("out of the press: unsalted, 2.2 kg, a Green Cheese Wheel, its days a Firm Curd's", not wheel.salted
    and near(wheelItem.weight, 2.2) and wheelItem.name == getText("IGUI_TraditionalPreservationDairy_GreenCheeseWheel")
    and wheelItem.offAge == 3 and wheelItem.offAgeMax == 5)
check("its unsalted clock came on from the bundle (started at the cloth)", wheel.unsalted ~= nil and wheel.unsalted.hour ~= nil)
check("unsalted it keeps about 2 days at 20 C", near(3 / M.CHEESE_AGE_CURVE[4][2], 2))
check("no salt: refused; 3 uses for 2.2 kg", M.saltRefusal(wheelItem, 2) == "NoSalt" and M.saltUses(wheel) == 3
    and M.saltRefusal(wheelItem, 3) == nil)
check("can't cut it green and unsalted", M.cutRefusal(wheelItem, true) == "Unsalted")
check("salted: ripening and keeping start, a year's days", M.saltWheel(wheelItem, 114) and wheel.salted
    and wheel.ripen ~= nil and wheelItem.offAge == 365 and wheelItem.offAgeMax == 400 and wheelItem.age == 0)
check("salted twice: no", M.saltRefusal(wheelItem, 10) == "Salted")
check("ripening: rate 1 at 12 C, x1.74 at 20, x0.57 at 4", near(Weather.curve(M.RIPEN_CURVE, 12), 1)
    and near(Weather.curve(M.RIPEN_CURVE, 20), 1.74) and near(Weather.curve(M.RIPEN_CURVE, 4), 0.57))
check("young at 60 days at 12 C, about 35 at 20", near(M.YOUNG_HOURS / 24, 60) and near(60 / 1.74, 34.5, 0.1))
check("still green: can't cut", M.cutRefusal(wheelItem, true) == "Green")
wheel.ripen.age = M.YOUNG_HOURS
M.nameWheel(wheelItem, wheel)
check("young: a Cheese Wheel, 10% lighter (1.98 kg)", M.isYoung(wheel) and near(M.wheelKg(wheel), 1.98)
    and wheelItem.name == getText("IGUI_TraditionalPreservationDairy_CheeseWheel") and wheelItem:getModData().customInventoryIcon == nil)
check("no knife: refused", M.cutRefusal(wheelItem, false) == "NoKnife")
check("72 h above 25 C spoils it", not M.isSpoiled(wheel) and M.isSpoiled({ hot = { age = 72 } }))
check("keeps uncut a year at 12 C, about 4 months at 20", near(365 / M.WHEEL_KEEP_CURVE[3][2], 365)
    and near(365 / M.WHEEL_KEEP_CURVE[4][2], 122, 1))

-- Cutting
M.keepWheel = function(item) return item:getModData()[M.WHEEL_KEY] end
local made = M.cutWheel(wheelItem, inventory, false, 115)
local cutWheel
for _, it in ipairs(inventory.items) do if it.fullType == M.CHEESE_WHEEL_CUT then cutWheel = it end end
check("Cut a Piece: one Hard Cheese, the wheel now a cut wheel of 1.73 kg", made == 1 and count(M.HARD_CHEESE) == 1
    and count(M.CHEESE_WHEEL) == 0 and cutWheel and near(cutWheel:getModData()[M.WHEEL_KEY].left, 1.73) and near(cutWheel.weight, 1.73))
local piece
for _, it in ipairs(inventory.items) do if it.fullType == M.HARD_CHEESE then piece = it end end
check("a young cow's piece: about 1,000 kcal (all the food in the ripe weight), hunger -20, no cheer",
    near(piece.food.Calories, 3630 * 1.1 / 0.99 * 0.25, 1) and near(piece.food.HungChange, -0.2) and piece.unhappy == nil
    and piece:getModData()[M.HARD_KEY].mature == false)
check("Cut All: the rest, 7 pieces (6 and nine tenths), the cut wheel gone", M.cutWheel(cutWheel, inventory, true, 116) == 7
    and count(M.CHEESE_WHEEL_CUT) == 0 and count(M.HARD_CHEESE) == 8)
local matureTough = inventory:AddItem(M.CHEESE_WHEEL)
matureTough:getModData()[M.WHEEL_KEY] = { kg = 1, food = food, milk = "Sheep", tough = true, salted = true,
    ripen = { age = M.MATURE_HOURS } }
M.cutWheel(matureTough, inventory, true, 117)
local last = inventory.items[#inventory.items]
check("a mature, tough wheel's pieces: -10 and +5, -5 unhappiness", last.unhappy == -5
    and last:getModData()[M.HARD_KEY].mature == true and last:getModData()[M.HARD_KEY].tough == true)
check("pieces keep about 3 weeks at 20 C, 6 or so at 4 C", near(32 / M.HARD_KEEPER.ageRate(20), 21.3, 0.1)
    and near(32 / M.HARD_KEEPER.ageRate(4), 45.7, 0.1))

H.done()
