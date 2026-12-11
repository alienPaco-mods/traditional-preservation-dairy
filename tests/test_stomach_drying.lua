-- Checks a salted stomach drying on TP Core's Drying Frame (TraditionalPreservationDairyStomachDrying.lua) outside the
-- game: what hangs (salted only, the frame only), the drying by place, temperature, damp and rain, the flies, rain,
-- muggy season and heat, what comes down (dried by how dry, or salted with its drying kept), and the frame's looks.
-- Run from the mod folder: luajit tests/test_stomach_drying.lua
local H = dofile((os.getenv("TPCORE") or "../TraditionalPreservationCore") .. "/tests/harness.lua")
local check, near = H.check, H.near
H.useModPaths()
H.installClock(100)
H.installModData()
H.installEvents()
H.installGetText()
SandboxVars = { FoodRotSpeed = 3 }   -- Normal: x1
function isClient() return false end
function getDebug() return false end

local DAYS = { ["TraditionalPreservationDairy.SaltedCalfStomach"] = { 7, 14 }, ["TraditionalPreservationDairy.SaltedLambStomach"] = { 7, 14 },
    ["TraditionalPreservationDairy.DriedCalfStomach"] = { 90, 180 }, ["TraditionalPreservationDairy.DriedLambStomach"] = { 90, 180 } }
local WEIGHTS = { ["TraditionalPreservationDairy.CalfStomach"] = 0.4, ["TraditionalPreservationDairy.LambStomach"] = 0.15,
    ["TraditionalPreservationDairy.SaltedCalfStomach"] = 0.4, ["TraditionalPreservationDairy.SaltedLambStomach"] = 0.15,
    ["TraditionalPreservationDairy.DriedCalfStomach"] = 0.15, ["TraditionalPreservationDairy.DriedLambStomach"] = 0.06 }
local function food(fullType, extra)
    local days = DAYS[fullType] or { 2, 4 }
    local made = { fullType = fullType, age = 0, modData = {}, class = "Food", weight = WEIGHTS[fullType] or 0.4,
        offAge = days[1], offAgeMax = days[2] }
    function made:getFullType() return self.fullType end
    function made:getDisplayName() return self.fullType end
    function made:getAge() return self.age end
    function made:setAge(age) self.age = age end
    function made:getModData() return self.modData end
    function made:getActualWeight() return self.weight end
    function made:getOffAge() return self.offAge end
    function made:getOffAgeMax() return self.offAgeMax end
    function made:setOffAge(days) self.offAge = days end
    function made:setOffAgeMax(days) self.offAgeMax = days end
    function made:isRotten() return self.rotten == true end
    function made:isFrozen() return self.frozen == true end
    function made:isCooked() return self.cooked == true end
    function made:isBurnt() return false end
    for key, value in pairs(extra or {}) do made[key] = value end
    return made
end
function instanceof(object, class) return type(object) == "table" and object.class == class end
instanceItem = function(fullType) return food(fullType) end
ButcheringUtil = { getCarcassName = function() return "" end, getAnimalDef = function() return nil end,
    butcherAnimalFromGround = function() return "" end }
function setAnimalBodyData() end

dofile("42/media/lua/shared/TraditionalPreservationDairy.lua")
local M = TraditionalPreservationDairy
local Rack = require "TraditionalPreservationCore/Rack"
local CoreTiles = require "TraditionalPreservationCore/Tiles"
local Tiles = require "TraditionalPreservationDairy/Tiles"

local SALTED_CALF, SALTED_LAMB = "TraditionalPreservationDairy.SaltedCalfStomach", "TraditionalPreservationDairy.SaltedLambStomach"
local FRAME, BEAM = Rack.HANGERS[CoreTiles.RACKS.frame.base], Rack.HANGERS[CoreTiles.RACKS.medium.base]

-- A ledger with every place at celsius (rooms, the ground and the season too), then hours of that weather.
local now = 100
local function weather(ledger, hours, celsius, humidity, raining)
    for _ = 1, hours do
        for _, field in ipairs({ "temperature", "seasonTemperature", "threeDayTemperature", "dayTemperature", "groundTemperature" }) do
            ledger[field] = celsius
        end
        ledger.seasonHumidity = humidity
        now = now + 1
        ledger.lastHour = now
        M.recordStomachWeather(ledger, now, humidity, raining)
    end
end
local function newLedger()
    local ledger = M.newLedger(now)
    M.recordStomachWeather(ledger, now, 0.4, false)
    return ledger
end

-- What hangs
local rack = {}
check("a salted stomach hangs on the frame", Rack.refusal(rack, FRAME, "Open", food(SALTED_CALF)) == nil)
check("a raw one is refused: salt it first", Rack.refusal(rack, FRAME, "Open", food("TraditionalPreservationDairy.CalfStomach")) == "StomachSaltFirst")
check("the frame only", Rack.refusal(rack, BEAM, "Open", food(SALTED_CALF)) == "StomachFrameOnly")
check("not a rotten one", Rack.refusal(rack, FRAME, "Open", food(SALTED_CALF, { rotten = true })) == "StomachSpoilt")
check("a dried one not fully dry hangs again, a fully dry one is refused",
    Rack.refusal(rack, FRAME, "Open", food("TraditionalPreservationDairy.DriedCalfStomach")) == nil
    and Rack.refusal(rack, FRAME, "Open", food("TraditionalPreservationDairy.DriedCalfStomach", { modData = { [M.DRIED_KEY] = 1440 } })) == "StomachFullyDry")

-- Drying by place, temperature and the damp
local function driedIn(place, celsius, humidity, hours)
    local ledger = newLedger()
    local frame = {}
    local piece = Rack.hang(frame, food(SALTED_CALF), place, now, ledger)
    weather(ledger, hours, celsius, humidity, false)
    Rack.update(frame, place, now, nil, ledger)
    return piece
end
check("full speed in the open at 20 C", near(driedIn("Open", 20, 0.4, 100).dried, 100))
check("under a roof as fast", near(driedIn("Covered", 20, 0.4, 100).dried, 100))
check("a room with a window open 0.65", near(driedIn("AiredRoom", 20, 0.4, 100).dried, 65))
check("a shut room in still air 0.4, never waiting", near(driedIn("Sheltered", 20, 0.4, 100).dried, 40))
-- By a fire (TP Core's Rack.now notes it): its heat, and its draught gives a shut room an aired room's speed.
local function driedByFire(place, celsius, fireside, hours)
    local ledger = newLedger()
    local frame = {}
    local piece = Rack.hang(frame, food(SALTED_CALF), place, now, ledger)
    Rack.update(frame, place, now, nil, ledger, fireside)
    weather(ledger, hours, celsius, 0.4, false)
    Rack.update(frame, place, now, nil, ledger, fireside)
    return piece
end
local cold = driedByFire("Sheltered", -3, nil, 100)
local banked = driedByFire("Sheltered", -3, { place = "Embers", mode = "Banked" }, 100)
check("a cold shut room by a banked fire: 24 C at an aired room's speed", near(banked.dried, 100 * M.stomachDryRate(24, "AiredRoom", 0.4))
    and banked.dried > cold.dried * 5 and banked.firePlace == "Embers")
check("and the window reads the fire's rate", near(M.stomachRate(banked, newLedger(), "stomachDry", now - 1), M.stomachDryRate(24, "AiredRoom", 0.4)))
local outFire = driedByFire("Sheltered", -3, { place = "Embers", mode = "Banked", untilHour = now + 50 }, 100)
check("its fuel out half way: half the fire's drying, and the room's for the rest", outFire.dried < banked.dried
    and outFire.dried > banked.dried / 2)
check("half at 5 C, a fifth at 0 C", near(M.stomachDryRate(5, "Open", 0.4), 0.5) and near(M.stomachDryRate(0, "Open", 0.4), 0.2))
check("very slow frozen", near(M.stomachDryRate(-10, "Open", 0.4), 0.05))
check("damp outside air slows it to 0.4 saturated, 0.7 at 75%", near(M.stomachDryRate(20, "Open", 1), 0.4)
    and near(M.stomachDryRate(20, "Open", 0.75), 0.7))
check("a shut room doesn't mind the damp outside", near(M.stomachDryRate(20, "Sheltered", 1), 0.4))
check("nothing dries in the open while it rains, under a roof it does", M.stomachDryRate(20, "Open", 0.4, true) == 0
    and near(M.stomachDryRate(20, "Covered", 0.4, true), 1))

-- What can go wrong
local ledger = newLedger()
local wetFrame = {}
local wet = Rack.hang(wetFrame, food(SALTED_CALF), "Open", now, ledger)
weather(ledger, 48, 10, 0.9, true)
Rack.update(wetFrame, "Open", now, nil, ledger)
check("rain on an open frame while fresh: 48 hours wet takes 5%", near(wet.wet, 0.05) and wet.dried == 0)
weather(ledger, 480, 10, 0.9, true)
Rack.update(wetFrame, "Open", now, nil, ledger)
check("within the 25% cap", near(wet.wet, M.DAMAGE_CAP))

ledger = newLedger()
local fliesFrame = {}
local flies = Rack.hang(fliesFrame, food(SALTED_CALF), "Open", now, ledger)
for _ = 1, 100 do
    weather(ledger, 1, 20, 1, false)   -- saturated air: it dries at 0.4, so it stays fresh the whole time
    Rack.update(fliesFrame, "Open", now, nil, ledger)
end
check("flies in the open above 15 C while fresh: 100 of 240 hours", near(flies.spoiled, 100 / 240, 1e-6))
check("flies: half through an open window, none in a shut room or below ground, none at 15 C",
    M.stomachRates(ledger, "AiredRoom", 0.4).stomachFlies == 0.5 and M.stomachRates(ledger, "Sheltered", 0.4).stomachFlies == 0
    and M.stomachRates(ledger, "Basement", 0.4).stomachFlies == 0)
local cool = newLedger()
weather(cool, 1, 15, 0.4, false)
check("no flies at 15 C", M.stomachRates(cool, "Open", 0.4).stomachFlies == 0)
local dryFrame = {}
local past = Rack.hang(dryFrame, food(SALTED_CALF, { modData = { [M.DRIED_KEY] = 300 } }), "Open", now, ledger)
weather(ledger, 24, 20, 0.4, false)
Rack.update(dryFrame, "Open", now, nil, ledger)
check("past 30% of usable the flies leave it be", past.spoiled == 0 and past.dried > 300)

local muggy = newLedger()
weather(muggy, 1, 25, 0.6, false)
check("a muggy season spoils it (above 22 C, humidity over 40%)", M.stomachRates(muggy, "Open", 0.6).stomachMuggy == 1)
weather(muggy, 1, 21, 0.6, false)
check("not at 21 C", M.stomachRates(muggy, "Open", 0.6).stomachMuggy == 0)
weather(muggy, 1, 25, 0.3, false)
check("nor in dry air", M.stomachRates(muggy, "Open", 0.3).stomachMuggy == 0)

ledger = newLedger()
local hotFrame = {}
local hot = Rack.hang(hotFrame, food(SALTED_CALF, { modData = { [M.STRENGTH_KEY] = 0.9 } }), "Open", now, ledger)
weather(ledger, 10, 36, 0.3, false)
Rack.update(hotFrame, "Open", now, nil, ledger)
check("above 35 C the rennet loses 2 points of strength an hour", near(hot.strength, 0.7))

-- What comes down
local function hungFor(dried, spoiled)
    local frame = {}
    local piece = Rack.hang(frame, food(SALTED_LAMB, { modData = { [M.STRENGTH_KEY] = 0.8 } }), "Open", now, newLedger())
    piece.dried, piece.spoiled = dried, spoiled or 0
    return piece
end
local early = Rack.output(hungFor(300), now)
check("before 30 days it comes down salted, its drying kept", early:getFullType() == SALTED_LAMB
    and early:getModData()[M.DRIED_KEY] == 300 and early:getModData()[M.STRENGTH_KEY] == 0.8)
local again = Rack.hang({}, early, "Open", now, newLedger())
check("hung again it goes on from there", again.dried == 300)
local usable = Rack.output(hungFor(720), now)
check("from 30 days: a Dried Lamb Stomach, its strength kept, 90 / 180 days", usable:getFullType() == "TraditionalPreservationDairy.DriedLambStomach"
    and usable:getModData()[M.STRENGTH_KEY] == 0.8 and near(usable:getOffAge(), 90) and near(usable:getOffAgeMax(), 180))
local halfway = Rack.output(hungFor(1080), now)
check("keeping evenly between", near(halfway:getOffAge(), (90 + 1095) / 2) and near(halfway:getOffAgeMax(), (180 + 2190) / 2))
local full = Rack.output(hungFor(1440), now)
check("fully dry at 60 days: about 3 years", near(full:getOffAge(), 1095) and near(full:getOffAgeMax(), 2190))
check("a dried one carries its drying", usable:getModData()[M.DRIED_KEY] == 720)
usable:setAge(10)
check("a usable one not fully dry hangs again", M.dryRefusal(usable, FRAME) == nil)
local rehung = Rack.hang({}, usable, "Open", now, newLedger())
check("and goes on from 30 days, the days it has kept with it", rehung.dried == 720 and rehung.shelf == 10
    and rehung.raw == "TraditionalPreservationDairy.LambStomach")
rehung.dried = 1440
local finishedAgain = Rack.output(rehung, now)
check("down again fully dry, about 3 years less what it kept", near(finishedAgain:getOffAge(), 1095) and near(finishedAgain:getAge(), 10)
    and finishedAgain:getModData()[M.STRENGTH_KEY] == 0.8)
check("a fully dry one won't hang again", M.dryRefusal(full, FRAME) == "StomachFullyDry")
-- Spoiling counts once, however many times it hangs: a take-off adds its age, the next hanging takes it back off.
local damaged = Rack.output(hungFor(800, 0.2), now)
local damagedAge = damaged:getAge()
check("a damaged one comes down a fifth into its 90 days or so", near(damagedAge, 0.2 * damaged:getOffAge()))
local hungTwice = Rack.hang({}, damaged, "Open", now, newLedger())
check("hung again, the spoiling's days come back off its age", near(hungTwice.shelf, 0) and near(hungTwice.spoiled, 0.2))
local downTwice = Rack.output(hungTwice, now)
check("and down again it carries the spoiling once", near(downTwice:getAge(), 0.2 * downTwice:getOffAge()))
local earlyDamaged = Rack.output(hungFor(300, 0.3), now)
local earlyAgain = Rack.output(Rack.hang({}, earlyDamaged, "Open", now, newLedger()), now)
check("a salted one down twice early: the spoiling once too", near(earlyAgain:getAge(), earlyDamaged:getAge()))
local spoiledDown = Rack.output(hungFor(720, 0.5), now)
check("what spoiled it comes off its keeping", near(spoiledDown:getAge(), 45))
check("finished at 60 days or rotten", Rack.kindOf(hungFor(1440)).finished(hungFor(1440)) and Rack.kindOf(hungFor(10, 1)).finished(hungFor(10, 1))
    and not Rack.kindOf(hungFor(1000)).finished(hungFor(1000)))

-- The frame's looks: by the calf's or lamb's, the least dry one's stage, rotten if any rotted
local kind = Rack.kindOf(hungFor(0))
local calfPiece = Rack.hang({}, food(SALTED_CALF), "Open", now, newLedger())
check("a calf's salted look 0, a lamb's dried 6, rotten 3", kind.spot({ calfPiece }) == 0 and kind.spot({ hungFor(720) }) == Tiles.STOMACH_LOOKS + 2
    and kind.spot({ hungFor(10, 1) }) == Tiles.STOMACH_LOOKS + 3)
check("drying from half way to usable", kind.spot({ hungFor(400) }) == Tiles.STOMACH_LOOKS + 1)
check("a spot's sprite from the frame's tiles", kind.sprite(FRAME, 6, 3, 1) == Tiles.PREFIX .. (Tiles.STOMACH_SPOTS + (6 * Tiles.FRAME_SPOTS + 2) * 2 + 1))
check("calf and lamb take their own spots", kind.group(calfPiece) == 0 and kind.group(hungFor(0)) == 1)

-- Rack Info and the menu, the stomachs' part (Core's RackUI asks the kind)
local realRequire = require
require = function(name)
    if name:find("^TraditionalPreservation") or name:find("^TimedActions/TP") then return realRequire(name) end
end
H.installMenus()
ISPanel = H.class("ISPanel")
ISCollapsableWindow = H.class("ISCollapsableWindow")
ISBaseTimedAction = H.class("ISBaseTimedAction")
ISMoveableSpriteProps = {}
function ISMoveableSpriteProps:canPlaceMoveable() return true end
function ISMoveableSpriteProps:canPickUpMoveable() return true end
function getScriptManager() return { FindItem = function() return nil end } end
function getItemNameFromFullType(fullType) return (fullType:gsub("^[^.]*%.", "")) end
dofile("42/media/lua/client/TraditionalPreservationDairyStomachUI.lua")
local StomachUI = TraditionalPreservationDairyStomachUI
local station = { getSprite = function() return { getName = function() return CoreTiles.RACK_SPRITES[1] end } end }
local shownLedger = M.getLedger()
M.recordStomachWeather(shownLedger, now, 0.4, false)
local shownFrame = {}
Rack.hang(shownFrame, food(SALTED_CALF), "Open", now, shownLedger)
local shown = StomachUI.view(station, shownFrame, "Open")
check("Rack Info: the stomach's row, the load, Take Done greyed", #shown.pieces == 1 and shown.pieces[1].tab ~= nil
    and shown.holding.kind == "cells" and #shown.doneIds == 0 and shown.waitText ~= nil and shown.band[3] ~= nil)
local judged = StomachUI.dropJudge(shownFrame, FRAME, "Open", { food(SALTED_LAMB), food("TraditionalPreservationDairy.CalfStomach") })
check("a drag hangs the salted, refuses the raw", #judged.take == 1 and judged.refused ~= nil)
local rows = StomachUI.hangGroups(shownFrame, FRAME, "Open", { getInventory = function() return nil end })
check("no stomachs carried, no Hang group", #rows == 0)

H.done()
