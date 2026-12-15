-- Checks salted eggs in strong brine in TP Core's Brine Barrel (TraditionalPreservationDairySaltedEggs.lua) outside the
-- game: the agreed numbers, strong brine poured in (weak refused), fresh eggs straight in by the day's batch, each
-- weakening the brine, salt stirred back in, the cure by place and its stages, Take Ready and Take All furthest along
-- first, a batch's own take, a Salted Egg back in on its cure, frost only far below zero, the brine left at its
-- strength and drained so (user, sessions 98-99).
-- Run from the mod folder: luajit tests/test_salted_eggs.lua
local H = dofile((os.getenv("TPCORE") or "../TraditionalPreservationCore") .. "/tests/harness.lua")
local check, near = H.check, H.near
H.useModPaths()
H.installClock(0)
H.installModData()
H.installEvents()
H.installGetText()
local realClock = getGameTime
getGameTime = function()
    local clock = realClock()
    clock.getMonth = function() return 5 end
    clock.getDay = function() return 2 end
    return clock
end
SandboxVars = { FoodRotSpeed = 3 }
function isClient() return false end
function getDebug() return false end
function instanceof(object, class) return type(object) == "table" and (object.class == class or class == "InventoryItem") end
ButcheringUtil = { getCarcassName = function() return "" end, getAnimalDef = function() return nil end,
    butcherAnimalFromGround = function() return "" end }
function setAnimalBodyData() end
getScriptManager = function() return { FindItem = function() return { getActualWeight = function() return 0.4 end } end } end
Fluid = { Get = function(name) return { name = name } end }
function getItemNameFromFullType(fullType)
    return ({ ["Base.Egg"] = "Egg", ["Base.WildEggs"] = "Wild Egg", ["Base.TurkeyEgg"] = "Turkey Egg" })[fullType] or fullType
end

require "TraditionalPreservationDairy"
local M = TraditionalPreservationDairy
local BrineBarrel = require "TraditionalPreservationCore/BrineBarrel"
local Weather = require "TraditionalPreservationCore/Weather"

local FOOD = { ["Base.Egg"] = { hunger = -0.07, kcal = 63 }, ["Base.TurkeyEgg"] = { hunger = -0.12, kcal = 135 },
    ["Base.WildEggs"] = { hunger = -0.07, kcal = 63 } }
local function egg(fullType, extra)
    local made = { fullType = fullType or "Base.Egg", age = 1, offAge = 14, offAgeMax = 21, weight = 0.1 }
    local food = FOOD[made.fullType] or FOOD["Base.Egg"]
    made.hunger, made.kcal = food.hunger, food.kcal
    if made.fullType == M.SALTED_EGG then made.offAge, made.offAgeMax = 40, 60 end
    function made:getFullType() return self.fullType end
    function made:getAge() return self.age end
    function made:setAge(days) self.age = days end
    function made:getOffAge() return self.offAge end
    function made:getOffAgeMax() return self.offAgeMax end
    function made:isRotten() return self.age >= self.offAgeMax end
    function made:isCooked() return self.cooked == true end
    function made:isBurnt() return false end
    function made:isFertilized() return self.fertilized == true end
    function made:setName(name) self.name = name end
    function made:setCustomName() end
    function made:setUnhappyChange(v) self.unhappy = v end
    function made:setThirstChange(v) self.thirst = v end
    function made:getBaseHunger() return self.base or self.hunger end
    function made:setBaseHunger(v) self.base = v end
    function made:getHungChange() return self.hunger end
    function made:setHungChange(v) self.hunger = v end
    function made:getCalories() return self.kcal end
    function made:setCalories(v) self.kcal = v end
    for _, name in ipairs({ "Lipids", "Proteins", "Carbohydrates", "Weight", "ActualWeight" }) do
        made["get" .. name] = function(self) return self[name] or 1 end
        made["set" .. name] = function(self, v) self[name] = v end
    end
    local data = {}
    function made:getModData() return data end
    for key, value in pairs(extra or {}) do made[key] = value end
    return made
end
function instanceItem(fullType) return egg(fullType, { age = 0 }) end

-- A container of Brine and water, as Core's Brine.waterAndBrine reads it.
local function jar(water, brine)
    local fluids = { Water = water, Brine = brine }
    local container = {}
    function container:isEmpty() return water + brine <= 0 end
    function container:getSpecificFluidAmount(fluid) return fluids[fluid.name] or 0 end
    function container:getAmount() return fluids.Water + fluids.Brine end
    return { getFluidContainer = function() return container end }
end

-- The agreed numbers
check("28 days at 20 C, half as fast at 10, a quarter at 5, none at 0, 1.4 times at 30", near(M.saltedCureRate(20), 1)
    and near(M.saltedCureRate(10), 0.5) and near(M.saltedCureRate(5), 0.25) and M.saltedCureRate(0) == 0
    and M.saltedCureRate(-5) == 0 and near(M.saltedCureRate(30), 1.4) and M.SALTED_CURE_DAYS == 28)
check("stages: curing, ready to 150%, overcured to 300%, deteriorating to 400%, then rotten", M.saltedStage(0.5) == "Curing"
    and M.saltedStage(1) == "Ready" and M.saltedStage(1.49) == "Ready" and M.saltedStage(1.5) == "Overcured"
    and M.saltedStage(3) == "Deteriorating" and M.saltedStage(4) == "Rotten")
check("80 eggs in 9 L, strong from 7 in 10, a full barrel takes 1 in 10 out", M.SALTED_MOST == 80 and M.SALTED_BRINE_MAX == 9
    and M.SALTED_STRONG == 7 and near(M.STRENGTH_PER_EGG * 80, 1))
check("a put-in kind of plain brine, Core's Brine", M.SALTED_KIND.putIn and M.SALTED_KIND.brine.plain
    and M.SALTED_KIND.brine.fluid == "Brine" and M.SALTED_KIND.brine.least == 7 and M.SALTED_KIND.cover)
check("strong brine freezes at -15 C", M.SALTED_FREEZE_C == -15 and M.SALTED_FROST.celsius == -15)

-- What pours in
check("Brine alone pours in at 10 in 10", select(2, BrineBarrel.pourable(jar(0, 1), M.SALTED_KIND)) == 10
    and near(BrineBarrel.pourable(jar(0, 1), M.SALTED_KIND), 1))
check("7 in 10 pours, 6 in 10 is refused", near(BrineBarrel.pourable(jar(0.3, 0.7), M.SALTED_KIND), 1)
    and BrineBarrel.pourable(jar(0.4, 0.6), M.SALTED_KIND) == 0)
local barrel = {}
check("9 L of Brine into an empty barrel: a barrel of strong brine", near(BrineBarrel.pourPlain(barrel, 9, 10, M.SALTED_KIND), 9)
    and BrineBarrel.stage(barrel) == "Brine" and barrel.kind == "saltedEggs" and near(BrineBarrel.strength(barrel), 10)
    and barrel.tpFluidAge == nil)
check("it drains as Brine and water at its strength", BrineBarrel.drainsPlain(barrel))

-- What goes in
check("a part-eaten egg stays out (it would come out whole)", not M.isSaltableEgg(egg(nil, { base = -0.07, hunger = -0.03 })))
check("fresh eggs of the three kinds; not fertilised, cooked, stale or another food", M.isSaltableEgg(egg())
    and M.isSaltableEgg(egg("Base.WildEggs")) and M.isSaltableEgg(egg("Base.TurkeyEgg")) and M.isSaltableEgg(egg(nil, { age = 13 }))
    and not M.isSaltableEgg(egg(nil, { age = 14 })) and not M.isSaltableEgg(egg(nil, { fertilized = true }))
    and not M.isSaltableEgg(egg(nil, { cooked = true })) and not M.isSaltableEgg(egg("Base.Cheese")))
local ledger = M.saltedLedger()
ledger.seasonTemperature, ledger.groundTemperature = 20, 20
check("an egg goes straight in: ready, nothing laid on it, no salt", M.putSalted(barrel, egg(), ledger)
    and BrineBarrel.stage(barrel) == "Ready" and not BrineBarrel.pressed(barrel) and BrineBarrel.saltNeeded(barrel) == 0)
for _ = 1, 11 do M.putSalted(barrel, egg(), ledger) end
M.putSalted(barrel, egg("Base.TurkeyEgg"), ledger)
check("the day's eggs of a kind are one batch: 12 Egg and 1 Turkey Egg", #barrel.batches == 2 and barrel.batches[1].count == 12
    and barrel.batches[2].fullType == "Base.TurkeyEgg" and M.saltedLeft(barrel) == 13)
check("13 fresh eggs took 13/80 of 1 in 10 out", near(BrineBarrel.strength(barrel), 10 - 13 / 80))

-- The cure
local function weather(days, celsius)
    for _ = 1, days * 24 do
        H.setHours(H.hours + 1)
        M.recordWeather(ledger, M.getHistory(), H.hours, celsius)
        require("TraditionalPreservationCore/Frost").recordWeather(H.hours, celsius)
    end
end
weather(14, 20)
BrineBarrel.update(barrel, ledger, "Open")
local openC = Weather.placeTemperature(ledger, "Open")
check("14 days in the open count at its rate", near(barrel.batches[1].cure, 14 * M.saltedCureRate(openC) / 28, 0.02))
-- The next day's eggs: a batch of their own.
H.setHours(H.hours + 24)
for _ = 1, 8 do M.putSalted(barrel, egg(), ledger) end
check("eggs on another day are a new batch", #barrel.batches == 3 and barrel.batches[3].count == 8 and barrel.batches[3].cure == 0)
local status = M.saltedStatus(barrel, ledger, "Open")
check("the window counts curing eggs and the soonest ready", status.counts.Curing == 21 and status.readyIn > 0
    and status.daysLeft and status.daysLeft <= status.readyIn + 1e-6)
check("nothing ready yet: Take Ready takes nothing", M.saltedLeft(barrel, "ready") == 0 and M.takeSalted(barrel, "ready") == nil)
barrel.batches[1].cure, barrel.batches[2].cure = 1.2, 2
status = M.saltedStatus(barrel, ledger, "Open")
check("12 ready, 1 overcured, 8 curing", status.counts.Ready == 12 and status.counts.Overcured == 1 and status.counts.Curing == 8)

-- Out
local taken = M.takeSalted(barrel, "ready")
local out = M.saltedEggOf(taken)
check("Take Ready: a ready egg, not the overcured one", near(taken.cure, 1.2) and taken.fullType == "Base.Egg")
check("a Salted Egg: Salted Egg, thirst 15, no unhappiness, fresh", out.fullType == M.SALTED_EGG and out.name == "Salted Egg"
    and near(out.thirst, 0.15) and out.unhappy == 0 and out.age == 0 and near(out:getModData()[M.SALTED_KEY].cure, 1.2))
local all = M.takeSalted(barrel, "all")
local turkey = M.saltedEggOf(all)
check("Take All: the furthest along first, the overcured turkey egg, with its egg's food", all.fullType == "Base.TurkeyEgg"
    and turkey.name == "Salted Turkey Egg (Overcured)" and near(turkey.thirst, 0.2) and turkey.unhappy == 5 and turkey.kcal == 135)
local own = M.takeSalted(barrel, barrel.batches[2].id)
check("a batch's own take: from the curing batch", own and own.cure == 0 and barrel.batches[2].count == 7)
local curing = M.saltedEggOf(own)
check("taken early: (Curing), its salt so far", curing.name == "Salted Egg (Curing)" and curing.thirst == 0)
check("a 1-day egg taken straight out keeps no more than it had: 1/14 of its fresh days used, of the 40",
    near(curing.age, 40 / 14, 0.01))
check("dipped and taken out, a 13-day egg is nearly stale; half cured it has half that; Ready none of it",
    near(M.saltedEggOf({ fullType = "Base.Egg", cure = 0, used = 13 / 14 }).age, 40 * 13 / 14, 0.01)
    and near(M.saltedEggOf({ fullType = "Base.Egg", cure = 0.5, used = 13 / 14 }).age, 20 * 13 / 14, 0.01)
    and M.saltedEggOf({ fullType = "Base.Egg", cure = 1, used = 13 / 14 }).age == 0)
check("deteriorating: +15 unhappy; rotten: rotten", M.saltedEggOf({ fullType = "Base.Egg", cure = 3.5 }).unhappy == 15
    and M.saltedEggOf({ fullType = "Base.Egg", cure = 4.2 }):isRotten())

-- Back in
out.age = 6
check("a Salted Egg goes back in on its own cure, its days out kept, the brine no weaker", (function()
    local before = BrineBarrel.strength(barrel)
    local ok = M.putSalted(barrel, out, ledger)
    local back = barrel.batches[#barrel.batches]
    return ok and back.back and near(back.cure, 1.2) and back.out == 6 and near(BrineBarrel.strength(barrel), before)
end)())
check("taken again it is 6 days out", M.saltedEggOf(M.takeSalted(barrel, barrel.batches[#barrel.batches].id)).age == 6)

-- Weak brine: fresh eggs refused, salt stirs it back
local weak = { stage = "Ready", kind = "saltedEggs", brine = 9, brineSalt = 6.2, press = false, batches = {} }
check("under 7 in 10 no fresh egg goes in, a salted one does", M.saltedPutRefusal(weak, egg()) == "Weak"
    and M.saltedPutRefusal(weak, out) == nil and not M.putSalted(weak, egg(), ledger))
check("salt to saturate: 9 L at 6.9 in 10 needs 14 uses", near(BrineBarrel.strength(weak), 6.89, 0.01) and BrineBarrel.saltRoom(weak) == 14)
check("none carried: refused", BrineBarrel.saltRefusal(weak, 0) == "SaltToStir")
check("5 uses stir in: 1 L more Brine's salt", BrineBarrel.stirInSalt(weak, 5) == 5 and near(weak.brineSalt, 7.2)
    and M.saltedPutRefusal(weak, egg()) == nil)
check("saturated takes no more", BrineBarrel.stirInSalt(weak, 50) == 9 and near(BrineBarrel.strength(weak), 10)
    and BrineBarrel.saltRefusal(weak, 5) == "Saturated")
check("covered: no salt", (function()
    weak.cover = true
    local refused = BrineBarrel.saltRefusal(weak, 5) == "CoverOn"
    weak.cover = nil
    return refused
end)())

-- The last egg out leaves the brine at its strength; drained, the rest keeps it
local last = { stage = "Ready", kind = "saltedEggs", brine = 3, brineSalt = 2.4, press = false,
    batches = { { id = 1, fullType = "Base.Egg", count = 1, cure = 1 } } }
M.takeSalted(last, "all")
check("the last egg out leaves 3 L at 8 in 10", BrineBarrel.stage(last) == "Brine" and near(last.brine, 3) and near(BrineBarrel.strength(last), 8))
check("eggs go back in under it", BrineBarrel.putBackRoom(last) == 27 and M.putSalted(last, egg(), ledger) and BrineBarrel.stage(last) == "Ready")
M.takeSalted(last, "all")
BrineBarrel.drainBrine(last, 1)
check("a litre drained: the 2 L left keep their strength (8 in 10 less the egg's salt in 3 L)", near(last.brine, 2)
    and near(BrineBarrel.strength(last), 8 - M.SALT_PER_EGG / 3 * 10))
check("an egg takes the same salt from any batch: 1/80 of 1 in 10 in 9 L, three times that in 3 L",
    near(M.SALT_PER_EGG / 9 * 10, 1 / 80) and near(M.SALT_PER_EGG / 3 * 10, 3 / 80))

-- Frost: a day at -8 leaves strong brine be; a day at -20 cracks the eggs
local cold = {}
BrineBarrel.pourPlain(cold, 1, 10, M.SALTED_KIND)
M.putSalted(cold, egg(), ledger)
BrineBarrel.update(cold, ledger, "Open")
weather(1, -8)
BrineBarrel.update(cold, ledger, "Open")
check("a day at -8 C in the open: still curing (not at all, too cold)", BrineBarrel.stage(cold) == "Ready")
weather(1, -25)
BrineBarrel.update(cold, ledger, "Open")
check("a day at -25 C: frozen hard, the eggs cracked", BrineBarrel.stage(cold) == "Spoiled" and cold.spoiledBy == "Frost")

-- The barrel's look
local Tiles = require "TraditionalPreservationDairy/Tiles"
check("eggs under brine; nothing for brine alone or empty", M.SALTED_KIND.look(barrel, 1) == Tiles.PREFIX .. (Tiles.BARREL_EGGS_BRINE + 1)
    and M.SALTED_KIND.look({ stage = "Brine", brine = 2 }, 0) == nil and M.SALTED_KIND.look({}, 0) == nil)

-- Its words and window (Core's BrineBarrelUI with the eggs' kind)
ISMoveableSpriteProps = {}
function ISMoveableSpriteProps:canPlaceMoveable() return true end
function ISMoveableSpriteProps:canPickUpMoveable() return true end
function ISMoveableSpriteProps:getInfoPanelFlagsPerTile() end
H.installMenus()
local realRequire = require
require = function(name)
    if name:find("^TraditionalPreservation") or name:find("^TimedActions/TP") then return realRequire(name) end
end
ISBaseTimedAction = H.class("ISBaseTimedAction")
local BrineBarrelUI = require "TraditionalPreservationCore/BrineBarrelUI"
dofile("42/media/lua/client/TraditionalPreservationDairyLimedEggsUI.lua")
dofile("42/media/lua/client/TraditionalPreservationDairySaltedEggsUI.lua")
require = realRequire
function getTexture(name) return name end
local window = { batches = { { id = 1, fullType = "Base.Egg", count = 12, cure = 0.64, month = 5, date = 2 },
    { id = 2, fullType = "Base.Egg", count = 8, cure = 1.2, month = 4, date = 11 },
    { id = 3, fullType = "Base.TurkeyEgg", count = 2, cure = 3.5, month = 2, date = 0 } },
    stage = "Ready", kind = "saltedEggs", brine = 9, brineSalt = 9, press = false }
local view = M.saltedStatus(window, ledger, "Basement")
local word, text = BrineBarrelUI.band(window, view)
check("the band: going rancid first", word == "Salted Eggs" and text == "2 eggs going rancid or rotten: take them out.")
window.batches[3] = nil
word, text = BrineBarrelUI.band(window, M.saltedStatus(window, ledger, "Basement"))
check("the band: ready and curing, the soonest ready", text:find("8 ready, 12 curing (ready in", 1, true) == 1)
local tank = BrineBarrelUI.brineHolding(window)
check("the tank: Brine, covers 20, strong", tank.name == "Brine" and tank.amount == "9.0 / 9.0 L" and tank.state == "covers 20"
    and tank.under == "strong")
local cells = BrineBarrelUI.holding(window, "drop")
check("the cells: eggs of 80, in brine", cells.amount == "20 / 80 eggs" and cells.state == "in brine")
local buttons = BrineBarrelUI.buttons(window, { salt = 0 }, function() end)
check("buttons: Take Ready (8), Take All (20), Stir In Salt greyed when saturated", buttons[1].title == "Take Ready (8)"
    and buttons[2].title == "Take All (20)" and buttons[3].title:find("Stir In Salt", 1, true) == 1 and not buttons[3].enabled)
local strongDrag = BrineBarrelUI.judgeBrine({}, { jar(0, 1) })
local weakDrag = BrineBarrelUI.judgeBrine({}, { jar(0.6, 0.4) })
check("dragged onto an empty barrel: strong brine starts salted eggs, a weaker mix the cheese (user, session 99)",
    strongDrag.kindId == "saltedEggs" and strongDrag.mode == "pour" and #strongDrag.take == 1
    and weakDrag.kindId == M.CHEESE_KIND.id and weakDrag.mode == "mix")
check("no text key is missing or misformatted", #H.textWarnings == 0)

H.done()
