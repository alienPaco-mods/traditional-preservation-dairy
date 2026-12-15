-- Checks eggs kept in limewater in TP Core's Brine Barrel (TraditionalPreservationDairyLimedEggs.lua) outside the game:
-- the agreed numbers, limewater poured in, fresh eggs straight in under it (no packing or seal), the keeping by place
-- and by season, the oldest out first as a vanilla egg named (Limed), a limed egg back in, more limewater on a ready
-- barrel, frost cracking the lot, the limewater left (user, 2026-12-14).
-- Run from the mod folder: luajit tests/test_limed_eggs.lua
local H = dofile((os.getenv("TPCORE") or "../TraditionalPreservationCore") .. "/tests/harness.lua")
local check, near = H.check, H.near
H.useModPaths()
H.installClock(0)
H.installModData()
H.installEvents()
H.installGetText()
local month = 3
local realClock = getGameTime
getGameTime = function()
    local clock = realClock()
    clock.getMonth = function() return month end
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

require "TraditionalPreservationDairy"
local M = TraditionalPreservationDairy
local BrineBarrel = require "TraditionalPreservationCore/BrineBarrel"
local Weather = require "TraditionalPreservationCore/Weather"
local Lime = require "TraditionalPreservationCore/Lime"

local function egg(fullType, extra)
    local made = { fullType = fullType or "Base.Egg", age = 1, offAge = 14, hunger = -0.07 }
    function made:getFullType() return self.fullType end
    function made:getBaseHunger() return self.base or self.hunger end
    function made:getHungChange() return self.hunger end
    function made:getAge() return self.age end
    function made:setAge(days) self.age = days end
    function made:getOffAge() return self.offAge end
    function made:isRotten() return self.age >= 21 end
    function made:isCooked() return self.cooked == true end
    function made:isBurnt() return false end
    function made:isFertilized() return self.fertilized == true end
    function made:getDisplayName() return "Egg" end
    function made:setName(name) self.name = name end
    function made:setCustomName() end
    function made:setUnhappyChange(v) self.unhappy = v end
    local data = {}
    function made:getModData() return data end
    for key, value in pairs(extra or {}) do made[key] = value end
    return made
end
function instanceItem(fullType) return egg(fullType, { age = 0 }) end

-- The agreed numbers
check("keeps 180 days at 5-8 C, about 90 at 15, about 6 weeks at 22", near(180 / M.limedKeepRate(6), 180)
    and near(180 / M.limedKeepRate(15), 90) and near(180 / M.limedKeepRate(22), 42, 1))
check("9 eggs a litre, 80 in 9 L at most", near(M.LIMEWATER_PER_EGG * 9, 1) and M.LIMED_MOST == 80 and M.LIMEWATER_MAX == 9)
check("put in from June to August: two thirds as long", M.limedSpeed(5) == 1.5 and M.limedSpeed(7) == 1.5
    and M.limedSpeed(4) == 1 and M.limedSpeed(8) == 1)
check("a kind of Core's put-in barrel, its liquid Core's Limewater", M.LIMED_KIND.putIn and M.LIMED_KIND.brine.fluid == Lime.LIMEWATER
    and M.LIMED_KIND.brine.ageing == Lime.FLUID_KIND)

-- What goes in
check("a part-eaten egg stays out (it would come out whole)", not M.isFreshEgg(egg(nil, { base = -0.07, hunger = -0.03 })))
check("fresh eggs of the three kinds", M.isFreshEgg(egg()) and M.isFreshEgg(egg("Base.WildEggs")) and M.isFreshEgg(egg("Base.TurkeyEgg")))
check("not older than 3 days, fertilised, cooked or another food", not M.isFreshEgg(egg(nil, { age = 3.5 }))
    and M.isFreshEgg(egg(nil, { age = 3 })) and not M.isFreshEgg(egg(nil, { fertilized = true }))
    and not M.isFreshEgg(egg(nil, { cooked = true })) and not M.isFreshEgg(egg("Base.Cheese")))

-- Limewater poured in, then eggs
local barrel = {}
check("limewater into an empty barrel claims it: a barrel of limewater", BrineBarrel.pourRefusal(barrel, M.LIMED_KIND) == nil
    and near(BrineBarrel.pourBrine(barrel, 1, nil, M.LIMED_KIND), 1) and BrineBarrel.stage(barrel) == "Brine"
    and barrel.kind == M.LIMED_KIND.id and not BrineBarrel.pressed(barrel))
check("1 L covers 9 eggs", BrineBarrel.putBackRoom(barrel) == 9)
local ledger = M.limedLedger()
ledger.seasonTemperature, ledger.groundTemperature = 6, 6
check("an egg goes straight in: ready, nothing laid on it, no salt", M.putLimed(barrel, egg(nil, { age = 0 }), ledger)
    and BrineBarrel.stage(barrel) == "Ready" and not BrineBarrel.pressed(barrel) and BrineBarrel.saltNeeded(barrel) == 0)
for _ = 1, 8 do M.putLimed(barrel, egg(nil, { age = 0 }), ledger) end
check("9 in: covered, no more", M.limedLeft(barrel) == 9 and BrineBarrel.putBackRefusal(barrel, true) == "Covered"
    and not M.putLimed(barrel, egg(), ledger))
check("more limewater on the ready barrel covers more", BrineBarrel.topsUpBrine(barrel)
    and near(BrineBarrel.pourBrine(barrel, 1), 1) and BrineBarrel.putBackRoom(barrel) == 9)
check("a 3-day egg has used 3/14 of its keeping", M.putLimed(barrel, egg(nil, { age = 3 }), ledger)
    and near(barrel.eggs[10].keep, 3 / 14 * 180))

-- The keeping, at a cellar's 6 C
local function weather(days, celsius)
    for _ = 1, days * 24 do
        H.setHours(H.hours + 1)
        M.recordWeather(ledger, M.getHistory(), H.hours, celsius)
        require("TraditionalPreservationCore/Frost").recordWeather(H.hours, celsius)
    end
end
weather(30, 6)
BrineBarrel.update(barrel, ledger, "Basement")
local basementC = Weather.placeTemperature(ledger, "Basement")
check("30 days in the basement count as its rate's days of keeping", near(barrel.eggs[1].keep, 30 * M.limedKeepRate(basementC), 1))
local status = M.limedStatus(barrel, ledger, "Basement")
check("the window reads the oldest egg", near(status.progress, barrel.eggs[10].keep / 180) and status.past == 0 and status.daysLeft > 0)

-- Out: the oldest first, as a vanilla egg named (Limed)
local taken = M.takeLimed(barrel)
local out = M.limedEggOf(taken)
check("the oldest out first: the 3-day egg", near(taken.keep, barrel.eggs[1].keep + 3 / 14 * 180, 0.01))
check("a vanilla egg, named (Limed), lime taste, as far into 14 days as into 180", out.fullType == "Base.Egg"
    and out.name == "Egg (Limed)" and out.unhappy == M.LIMED_UNHAPPY and near(out.age, taken.keep / 180 * 14)
    and M.isLimed(out))
check("a limed egg goes back in with its clock", M.isFreshEgg(out) and M.putLimed(barrel, out, ledger)
    and near(barrel.eggs[#barrel.eggs].keep, taken.keep))
local staleLimed = egg(nil, { age = 15 })
staleLimed:getModData()[M.LIMED_KEY] = 1
check("a limed egg past its fresh days stays out", not M.isFreshEgg(staleLimed))

-- Summer eggs
month = 6
local summer = {}
BrineBarrel.pourBrine(summer, 2, nil, M.LIMED_KIND)
M.putLimed(summer, egg(nil, { age = 0 }), ledger)
weather(10, 6)
BrineBarrel.update(summer, ledger, "Basement")
check("an egg put in in July keeps at 1.5 times the pace", near(summer.eggs[1].keep, 10 * 1.5 * M.limedKeepRate(basementC), 0.5))
month = 3

-- Past its keeping: one egg at a time, the barrel keeps
local old = { stage = "Ready", kind = M.LIMED_KIND.id, brine = 1, press = false, eggs = { { fullType = "Base.Egg", keep = 270, speed = 1 },
    { fullType = "Base.Egg", keep = 10, speed = 1 } } }
check("an egg past its keeping is counted", M.limedStatus(old, ledger, "Basement").past == 1)
local rotten = M.limedEggOf(M.takeLimed(old))
check("taken out it is well past fresh: rotten at 1.5 times its keeping", near(rotten.age, 21) and rotten:isRotten()
    and BrineBarrel.stage(old) == "Ready")
M.takeLimed(old)
check("the last egg out leaves the limewater", BrineBarrel.stage(old) == "Brine" and near(old.brine, 1))

-- Frost cracks the lot
local cold = {}
BrineBarrel.pourBrine(cold, 1, nil, M.LIMED_KIND)
M.putLimed(cold, egg(nil, { age = 0 }), ledger)
BrineBarrel.update(cold, ledger, "Open")
weather(1, -8)
BrineBarrel.update(cold, ledger, "Open")
check("a day frozen in the open: the eggs cracked, the barrel spoiled", BrineBarrel.stage(cold) == "Spoiled" and cold.spoiledBy == "Frost")
check("the basement never froze", BrineBarrel.stage(barrel) == "Ready")

-- The cover and the air: uncovered, the limewater goes flat in 30 days; covered it keeps; flat, the eggs age as any egg
local open = {}
BrineBarrel.pourBrine(open, 2, nil, M.LIMED_KIND)
M.putLimed(open, egg(nil, { age = 0 }), ledger)
local covered = {}
BrineBarrel.pourBrine(covered, 2, nil, M.LIMED_KIND)
M.putLimed(covered, egg(nil, { age = 0 }), ledger)
BrineBarrel.update(open, ledger, "Basement")
BrineBarrel.update(covered, ledger, "Basement")
check("a plank covers it: shut, nothing in or out", BrineBarrel.cover(covered, H.hours) and BrineBarrel.shutBy(covered) == "CoverOn"
    and M.takeLimed(covered) == nil and BrineBarrel.putBackRefusal(covered, true) == "CoverOn"
    and BrineBarrel.pourRefusal(covered) == "CoverOn" and not BrineBarrel.cover(covered, H.hours))
weather(29, 6)
BrineBarrel.update(open, ledger, "Basement")
BrineBarrel.update(covered, ledger, "Basement")
check("29 days: the open barrel's limewater has a day left, the covered one all 30", near(BrineBarrel.airLeft(open), 24, 0.5)
    and near(BrineBarrel.airLeft(covered), 720) and not open.brineSpoiled)
local keptBeforeFlat = open.eggs[1].keep
weather(2, 6)
BrineBarrel.update(open, ledger, "Basement")
BrineBarrel.update(covered, ledger, "Basement")
check("31 days uncovered: flat; nothing more goes in", open.brineSpoiled and BrineBarrel.putBackRefusal(open, true) == "Mouldy"
    and M.limedStatus(open, ledger, "Basement").flat and not covered.brineSpoiled)
weather(2, 6)
local keptAtFlat = open.eggs[1].keep
BrineBarrel.update(open, ledger, "Basement")
check("under flat limewater an egg ages as any egg: 2 days of vanilla's in keeping days (180 / 14 a day)",
    near(open.eggs[1].keep - keptAtFlat, 2 * 180 / 14, 0.5))
check("flat, the window's days left ignore a summer egg's speed, as its ageing does", (function()
    local summer = open.eggs[1].speed
    for _, each in ipairs(open.eggs) do each.speed = 1.5 end
    local status = M.limedStatus(open, ledger, "Basement")
    local days = status.daysLeft and status.daysLeft * status.rate
    for _, each in ipairs(open.eggs) do each.speed = summer end
    return status.flat and days ~= nil and near(days, 180 - open.eggs[1].keep, 0.01)
end)())
check("the 2 days it went flat in: a day of the cellar's keeping, a day as any egg", near(keptAtFlat - keptBeforeFlat,
    M.limedKeepRate(basementC) + 180 / 14, 1))
check("uncovered, the plank comes off and the eggs come out", BrineBarrel.uncover(covered, H.hours) and covered.cover == nil
    and M.takeLimed(covered) ~= nil and BrineBarrel.stage(covered) == "Brine")
local lastOut = M.takeLimed(open)
check("the last egg out of a flat barrel leaves flat limewater, drained as Flat Limewater", lastOut and open.brineSpoiled
    and BrineBarrel.brineFluid(open) == Lime.FLAT and BrineBarrel.pourRefusal(open) == "Mouldy")

-- The barrel's look
local Tiles = require "TraditionalPreservationDairy/Tiles"
check("eggs under limewater, grey once flat; limewater alone; nothing empty", M.LIMED_KIND.look(barrel, 1) == Tiles.PREFIX .. (Tiles.BARREL_EGGS + 1)
    and M.LIMED_KIND.look({ stage = "Ready", eggs = { {} }, brineSpoiled = true }, 0) == Tiles.PREFIX .. Tiles.BARREL_EGGS_FLAT
    and M.LIMED_KIND.look({ stage = "Brine", brine = 2 }, 0) == Tiles.PREFIX .. Tiles.BARREL_LIMEWATER
    and M.LIMED_KIND.look({}, 0) == nil)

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
require = realRequire
local word, text = BrineBarrelUI.band(barrel, M.limedStatus(barrel, ledger, "Basement"))
check("ready: the oldest egg's keeping in the band", word == "Eggs in Limewater" and text:find("10 eggs; the oldest keeps", 1, true) ~= nil)
check("frost in the band", select(2, BrineBarrelUI.band(cold, M.limedStatus(cold, ledger, "Open"))) == "Frozen: the limewater cracked every egg.")
local only = {}
BrineBarrel.pourBrine(only, 2, nil, M.LIMED_KIND)
check("limewater only: room for 18 eggs", select(2, BrineBarrelUI.band(only, M.limedStatus(only, ledger, "Basement")))
    == "2.0 L of limewater: room for 18 eggs.")
local cells = BrineBarrelUI.holding(barrel, "drop")
check("the cells: eggs of 80, under limewater, eggs dragged on go in", cells.amount == "10 / 80 eggs" and cells.state == "under limewater"
    and cells.drop == "drop")
local tank = BrineBarrelUI.brineHolding(barrel)
check("the tank is the limewater's", tank.name == "Limewater" and tank.amount == "2.0 / 9.0 L")
local judged = BrineBarrelUI.judgeBrine(only, {})
check("an empty drag pours nothing", #judged.take == 0)
check("no text key is missing or misformatted", #H.textWarnings == 0)

H.done()
