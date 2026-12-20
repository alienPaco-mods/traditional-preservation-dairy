-- Traditional Preservation (Dairy): the pressed hard cheese (ROADMAP section 4, "Pressed hard cheese"; agreed with the
-- user session 91, mock art/cheese_press_mock.png). The vat sets as for the fresh cheese; once the curd is cut, a vat
-- stoked to COOK_C or warmer cooks it (the scald: 37-42 C gives good texture), COOK_HOURS in all, and a curd that goes
-- past TOUGH_C while it is in the vat is tough (cooked too hot: a skin that holds the moisture in). Taken before it has
-- cooked it is the fresh cheese's curd; cooked, Take the Curd ladles it into a cloth as Cheese (Pressing), in two
-- equal bundles past SPLIT_KG (a hoop holds HOOP_MOST_KG). The Cheese Press holds PRESS_MOST bundles, each pressed
-- PRESS_HOURS by time alone; Take Done gives an unsalted Green Cheese Wheel and the cloth back. Unsalted curd keeps
-- as Firm Curd from the moment it goes into its cloth: one clock, carried, in the press and on the wheel, until salted.
-- The whey the curd carries out of the vat (M.DRIP_ML_PER_L, a litre per 10 L of milk: the Draining Board's figure, our
-- estimate; no measured press figure found) runs out as it presses, most in the first hours, off the press's spout into
-- its 10 L bucket (as the Draining Board's: M.wheyIntoBucket).
-- The wheel: Salt the Wheel (a use of salt a kg) starts its ripening by place (rate 1 at 12 C, doubling every 10 C:
-- the 12 C optimum of the Cheddar study, slower cool, off-flavours past 18 C), young (a Cheese Wheel) at YOUNG_HOURS at
-- 12 C, mature at MATURE_HOURS; HOT_SPOIL_HOURS above HOT_C spoil it, as the brined cheese. Unsalted it keeps as Firm
-- Curd (about 2 days at 20 C); salted and uncut about a year at 12 C, 4 months at 20 C; it loses RIPE_LOSS of its
-- weight as it ripens, keeping its food. A Green Cheese Wheel can't be cut (user). Cut a Piece / Cut All gives Hard
-- Cheese pieces of PIECE_KG; a cut wheel keeps as its pieces, about 3 weeks at 20 C, 6 cold. Mature pieces cheer
-- (MATURE_UNHAPPY), tough ones don't (TOUGH_UNHAPPY). Yields per 10 L: Teagasc's farmhouse 0.11 kg a litre, Guelph's
-- Cheddar 10 kg per 100 kg, Manchega 20%. Required by TraditionalPreservationDairy.lua, whose M it adds to.
TraditionalPreservationDairy = TraditionalPreservationDairy or {}
local M = TraditionalPreservationDairy
local CauldronFluid = require "TraditionalPreservationCore/CauldronFluid"
local FluidAgeing = require "TraditionalPreservationCore/FluidAgeing"
local PlaceKeeping = require "TraditionalPreservationCore/PlaceKeeping"
local Portions = require "TraditionalPreservationCore/Portions"
local Station = require "TraditionalPreservationCore/Station"
local Weather = require "TraditionalPreservationCore/Weather"
local Fire = require "TraditionalPreservationCore/Fire"
local Tiles = require "TraditionalPreservationDairy/Tiles"

M.PRESSING = "TraditionalPreservationDairy.CheesePressing"
M.CHEESE_WHEEL = "TraditionalPreservationDairy.CheeseWheel"
M.CHEESE_WHEEL_CUT = "TraditionalPreservationDairy.CheeseWheelCut"
M.HARD_CHEESE = "TraditionalPreservationDairy.HardCheese"

-- Cooking the curd in the vat.
M.COOK_C = 37
M.TOUGH_C = 45
M.COOK_HOURS = 0.5
-- Pressed curd per 10 L of milk, kg (cow's 1.1 pressed, 1.0 ripe; sheep's 1.9 and 1.7; skim half).
M.HARD_YIELD = { CowMilk = 1.1, AnimalMilk = 1.1, SheepMilk = 1.9, SkimCowMilk = 0.55, SkimSheepMilk = 0.95 }
-- The cheese's food per kg pressed: the milk's less what its whey carries off (cow's 6,150 kcal in 10 L less 8.8 L of
-- whey at 245, in 1.1 kg; sheep's 8,230 less 8 L, in 1.9 kg); skim keeps the fresh skim cheese's food in its weight.
-- The rest of the food by the fresh cheese's shares (M.CHEESE_FOOD).
M.HARD_KCAL = { CowMilk = 3630, AnimalMilk = 3630, SheepMilk = 3300, SkimCowMilk = 1450, SkimSheepMilk = 1450 }
M.RIPE_LOSS = 0.1
M.SPLIT_KG = 4
M.HOOP_MOST_KG = 6
-- The press.
M.PRESS_HOURS = 12
M.PRESS_MOST = 2
M.PRESS_SPRITE = Tiles.PRESS
M.PRESS_WHEEL_OVERLAYS = Tiles.PRESS_WHEELS
M.PRESS_WHEY_OVERLAY = Tiles.PRESS_WHEY
M.PRESS_ML = 10000             -- the bucket, as the entity script's FluidContainer
-- The wheel. Hours at 12 C to young and to mature.
M.YOUNG_HOURS = 60 * 24
M.MATURE_HOURS = 180 * 24
M.RIPEN_CURVE = { { -2, 0 }, { 0, 0.43 }, { 4, 0.57 }, { 8, 0.76 }, { 12, 1 }, { 16, 1.32 }, { 20, 1.74 },
    { 25, 2.46 }, { 30, 3.48 } }
M.WHEEL_HOT_C = 25
M.WHEEL_HOT_HOURS = 72
-- An uncut salted wheel's keeping (days of age a day): a year at 12 C, about 4 months at 20 C (our estimate).
M.WHEEL_KEEP_CURVE = { { -2, 0 }, { 4, 0.6 }, { 12, 1 }, { 20, 3 }, { 25, 4 }, { 30, 6 } }
M.WHEEL_DAYS = { 365, 400 }
-- Unsalted it is curd in a crust: Firm Curd's days on the fresh cheese's curve (about 2 at 20 C).
M.UNSALTED_DAYS = { 3, 5 }
M.SALT_PER_KG = 1
M.PIECE_HUNGER_HARD = -0.2
M.MATURE_UNHAPPY = -10
M.TOUGH_UNHAPPY = 5
-- Save keys. Never rename them.
M.COOK_KEY = "tpdCook"              -- on the vat: hours the cut curd has cooked at COOK_C or more
M.TOUGH_KEY = "tpdTough"            -- on the vat: the curd went past TOUGH_C
M.HARD_KG_KEY = "tpdHardKg"         -- on the vat: the curd's kg pressed, worked out at the cut
M.HARD_FOOD_KEY = "tpdHardFood"     -- on the vat: its food per kg pressed
M.HARD_MILK_KEY = "tpdHardMilk"     -- on the vat: "Cow", "Sheep" or "Mixed", skim or not
M.PRESSING_KEY = "tpdPressing"      -- a Cheese (Pressing) item's record
M.PRESS_KEY = "tpdPress"            -- the press's record in its movableData: { wheels = { pressing records } }
M.WHEEL_KEY = "tpdWheel"            -- a wheel's record (whole or cut)
M.HARD_KEY = "tpdHard"              -- a Hard Cheese piece's: { mature, tough, milk }

local EPSILON = 1e-6

-- Cooking the curd

-- True once the cut curd has cooked its COOK_HOURS: it goes to the press.
function M.curdCooked(vat)
    return (vat[M.CURD_KG_KEY] or 0) > 0 and (vat[M.COOK_KEY] or 0) >= M.COOK_HOURS - EPSILON and not vat[M.ACID_CURD_KEY]
end

-- hours of the cut curd at celsius (the step's middle), hottestC the step's highest.
function M.stepCook(vat, hours, celsius, hottestC)
    -- An acid curd (TraditionalPreservationDairyAcidCurd) doesn't cook: steamed, tvorog dries instead.
    if (vat[M.CURD_KG_KEY] or 0) <= 0 or vat[M.ACID_CURD_KEY] then return end
    if hottestC > M.TOUGH_C then vat[M.TOUGH_KEY] = true end
    if celsius >= M.COOK_C and (vat[M.COOK_KEY] or 0) < M.COOK_HOURS then
        vat[M.COOK_KEY] = math.min((vat[M.COOK_KEY] or 0) + hours, M.COOK_HOURS)
    end
end

-- "Cooking" (at heat, not done), "Cooked", or nil with no cut curd or none cooked yet.
function M.cookState(vat)
    if (vat[M.CURD_KG_KEY] or 0) <= 0 or vat[M.ACID_CURD_KEY] then return nil end
    if M.curdCooked(vat) then return "Cooked" end
    if (vat[M.COOK_KEY] or 0) > 0 or (vat.tempC or 0) >= M.COOK_C then return "Cooking" end
    return nil
end

-- The pressed curd the vat's milk makes, from its parts at the cut: kg, food per kg, the milk's word.
function M.hardCurdOf(vat)
    local kg, kinds, skim = 0, {}, false
    local food = { calories = 0, carbohydrates = 0, lipids = 0, proteins = 0 }
    for name, ml in pairs(CauldronFluid.partsOf(vat)) do
        local partKg = ml / 10000 * (M.HARD_YIELD[name] or M.HARD_YIELD.CowMilk)
        local yield = M.CURD_YIELD[name] or M.CURD_YIELD.CowMilk
        local shares = M.CHEESE_FOOD[yield.skim and "skim" or "whole"]
        local kcal = M.HARD_KCAL[name] or M.HARD_KCAL.CowMilk
        for key, value in pairs(shares) do food[key] = food[key] + value * kcal / shares.calories * partKg end
        kg = kg + partKg
        kinds[(name == "SheepMilk" or name == "SkimSheepMilk") and "Sheep" or "Cow"] = true
        skim = skim or yield.skim
    end
    if kg > 0 then for key in pairs(food) do food[key] = food[key] / kg end end
    local milk = (kinds.Sheep and kinds.Cow) and "Mixed" or (kinds.Sheep and "Sheep" or "Cow")
    return kg, food, milk .. (skim and "Skim" or "")
end

-- Notes the hard cheese's curd on the vat at the cut (called by M.cutCurd before the milk goes).
function M.noteHardCurd(vat)
    local kg, food, milk = M.hardCurdOf(vat)
    vat[M.HARD_KG_KEY], vat[M.HARD_FOOD_KEY], vat[M.HARD_MILK_KEY] = kg, food, milk
    vat[M.COOK_KEY], vat[M.TOUGH_KEY] = nil, nil
end

function M.clearHardCurd(vat)
    vat[M.HARD_KG_KEY], vat[M.HARD_FOOD_KEY], vat[M.HARD_MILK_KEY] = nil, nil, nil
    vat[M.COOK_KEY], vat[M.TOUGH_KEY] = nil, nil
end

-- How many bundles the cooked curd fills: two past SPLIT_KG.
function M.bundlesFor(kg)
    return kg > M.SPLIT_KG + EPSILON and 2 or 1
end

-- The cloths the vat's curd needs from the inventory now (one for the fresh cheese or a small cooked curd, two for a
-- big one), as a list; and how many it needs.
function M.curdClothsFor(vat, inventory)
    local need = M.curdCooked(vat) and M.bundlesFor(vat[M.HARD_KG_KEY] or 0) or 1
    local cloths = {}
    for _, fullType in ipairs(M.STRAIN_CLOTHS) do
        local found = inventory:getAllTypeRecurse(fullType)
        for i = 0, found:size() - 1 do
            if #cloths < need then table.insert(cloths, found:get(i)) end
        end
    end
    return cloths, need
end

-- The cooked curd out of the vat into cloths: Cheese (Pressing) bundles, one a cloth. Returns the bundles (a list), or
-- nil and why ("Settling", "NoCurd", "NotCooked", "Cloths").
function M.curdIntoPressing(vat, cloths, inventory, now)
    if not M.curdCooked(vat) then return nil, "NotCooked" end
    local count = M.bundlesFor(vat[M.HARD_KG_KEY] or 0)
    if #cloths < count then return nil, "Cloths" end
    local kg, food, milk, tough = vat[M.HARD_KG_KEY], vat[M.HARD_FOOD_KEY], vat[M.HARD_MILK_KEY], vat[M.TOUGH_KEY] == true
    local curd, why = M.takeCurd(vat, now)
    if not curd then return nil, why end
    M.clearHardCurd(vat)
    local bundles = {}
    for index = 1, count do
        local cloth = cloths[index]
        local record = { kg = kg / count, food = food, milk = milk, tough = tough, cloth = cloth:getFullType(),
            cutAt = curd.cutAt, pressed = 0, dripMl = (curd.dripMl or 0) / count, collected = 0 }
        local container = cloth:getContainer()
        if container then container:DoRemoveItem(cloth) end
        table.insert(bundles, M.pressingOf(record, inventory))
    end
    return bundles
end

-- A Cheese (Pressing) item for a record, weighed (the curd, the whey still in it and its cloth); its unsalted clock
-- starts where it is now if it has none. Returns it.
function M.pressingOf(record, inventory)
    local item = inventory:AddItem(M.PRESSING)
    item:getModData()[M.PRESSING_KEY] = record
    local cloth = ScriptManager.instance:getItem(record.cloth)
    item:setActualWeight(record.kg + M.pressWheyLeftMl(record) / 1000 + (cloth and cloth:getActualWeight() or 0))
    item:setCustomWeight(true)
    M.lookPressing(item)
    return item
end

-- The whey a bundle has given up by its hours pressed (at or by now), ml: front-loaded, 1 - (1 - t)^2 of what it
-- carried over the PRESS_HOURS; and what is still in it.
function M.pressDrippedMl(record, now)
    local t = math.min(M.pressedHours(record, now or 0) / M.PRESS_HOURS, 1)
    return (record.dripMl or 0) * (1 - (1 - t) ^ 2)
end

function M.pressWheyLeftMl(record, now)
    return math.max((record.dripMl or 0) - M.pressDrippedMl(record, now), 0)
end

-- What has run off since the record last gave its whey, noted as given: the ml for the bucket.
function M.takePressDrip(record, now)
    local dripped = M.pressDrippedMl(record, now)
    local fresh = math.max(dripped - (record.collected or 0), 0)
    record.collected = math.max(dripped, record.collected or 0)
    return fresh
end

-- Brings a pressing record's unsalted clock up to now at place (by a fire: fire and holder), starting it if new.
function M.keepPressing(record, now, place, fire, holder)
    local ledger = M.HARD_KEEPER.ledger()
    place = place or (record.unsalted and record.unsalted.place) or Weather.DEFAULT_PLACE
    if not record.unsalted then
        record.unsalted = FluidAgeing.newFluidAge(M.WHEEL_UNSALTED, ledger, now, place)
    else
        FluidAgeing.advance(record.unsalted, M.WHEEL_UNSALTED, ledger, now, place)
    end
    if holder then FluidAgeing.noteFire(record.unsalted, fire, holder, now) end
    return record
end

-- A carried bundle's clock brought up to now where it is. Returns its record.
function M.lookPressing(item, now)
    local record = item:getModData()[M.PRESSING_KEY]
    if not record then return nil end
    local place, fire, holder = FluidAgeing.placeOfItem(item)
    return M.keepPressing(record, now or getGameTime():getWorldAgeHours(), place, fire, holder)
end

-- Days the unsalted curd has kept (on the unsalted curve), and whether it is past its rotten day.
function M.unsaltedDays(record)
    return record.unsalted and record.unsalted.age / 24 or 0
end

function M.pressingSpoiled(record)
    return M.unsaltedDays(record) >= M.UNSALTED_DAYS[2]
end

function M.isPressing(item)
    return item:getFullType() == M.PRESSING and item:getModData()[M.PRESSING_KEY] ~= nil
end

-- The press

function M.isPress(isoObject)
    return M.stationKind(isoObject) == "press"
end

function M.pressOf(station)
    local press = M.stationModData(Station.movableData(station), M.PRESS_KEY)
    press.wheels = press.wheels or {}
    return press
end

-- The press brought up to now: each wheel's unsalted clock at the press's place, the whey in the bucket aged, then
-- the whey pressed out since runs in. Returns the press.
function M.updatePress(station, now)
    now = now or getGameTime():getWorldAgeHours()
    local press = M.pressOf(station)
    M.fitBoard(station:getFluidContainer())
    local place, fire = Fire.placeOf(station)
    local ml = 0
    for _, record in ipairs(press.wheels) do
        M.keepPressing(record, now, place, fire, station)
        ml = ml + M.takePressDrip(record, now)
    end
    FluidAgeing.look(station, now)
    M.wheyIntoBucket(station, ml, now)
    return press
end

-- Hours a record has been pressed by now (time in the press before, and since it went in).
function M.pressedHours(record, now)
    return (record.pressed or 0) + (record.inAt and math.max(now - record.inAt, 0) or 0)
end

function M.pressHoursLeft(record, now)
    return math.max(M.PRESS_HOURS - M.pressedHours(record, now), 0)
end

function M.isPressed(record, now)
    return M.pressHoursLeft(record, now) <= EPSILON
end

-- Why a bundle can't go in ("Full", "NotPressing", "TooBig"), or nil.
function M.pressRefusal(press, record)
    if not record then return "NotPressing" end
    if #press.wheels >= M.PRESS_MOST then return "Full" end
    if record.kg > M.HOOP_MOST_KG + EPSILON then return "TooBig" end
    return nil
end

-- Pressed by now, and the rest.
function M.pressCounts(press, now)
    local pressed = 0
    for _, record in ipairs(press.wheels) do
        if M.isPressed(record, now) then pressed = pressed + 1 end
    end
    return pressed, #press.wheels - pressed
end

-- A carried bundle into the press: its record moves over and the item goes. Returns true when it went in.
function M.bundleIntoPress(station, item, now)
    local press = M.updatePress(station, now)
    local record = M.lookPressing(item, now)
    if M.pressRefusal(press, record) then return false end
    record.inAt = now
    table.insert(press.wheels, record)
    local container = item:getContainer()
    if container then container:DoRemoveItem(item) end
    return true
end

-- A record out of the press: its pressing so far kept on it (a bundle put back presses on).
local function outOfPress(record, now)
    record.pressed = math.min(M.pressedHours(record, now), M.PRESS_HOURS)
    record.inAt = nil
    return record
end

-- One record out (record: a piece list row's), or every one (record nil); done: only the pressed ones. A pressed one
-- comes out as an unsalted Green Cheese Wheel with its cloth back, Take All or Take Done alike (user, 2026-12-20: Take
-- All gave a pressed bundle back as a bundle, which only the press could make a wheel); one still pressing comes out
-- as the bundle it is. Returns how many came out.
function M.takeFromPress(station, inventory, now, done, record)
    local press, kept, taken = M.updatePress(station, now), {}, {}
    for _, inPress in ipairs(press.wheels) do
        local wanted = (record == nil or inPress == record) and (not done or M.isPressed(inPress, now))
        table.insert(wanted and taken or kept, inPress)
    end
    press.wheels = kept
    for _, out in ipairs(taken) do
        local pressed = M.isPressed(out, now)
        outOfPress(out, now)
        if pressed then
            M.wheelOf(out, inventory, now)
            inventory:AddItem(M.CLOTH_AFTER[out.cloth] or out.cloth)
        else
            M.pressingOf(out, inventory)
        end
    end
    return #taken
end

-- The wheel

local HARD_DAYS = { [M.HARD_CHEESE] = { 32, 45 }, [M.CHEESE_WHEEL_CUT] = { 32, 45 } }
M.HARD_DAYS = HARD_DAYS
-- Pieces and a cut wheel by place: these days a 15 C cellar's, about 3 weeks at 20 C, 6 or so cold (agreed).
M.HARD_KEEPER = PlaceKeeping.new({
    process = "hardCheese", curve = { { -2, 0 }, { 4, 0.7 }, { 15, 1 }, { 20, 1.5 }, { 25, 2 } },
    ledgerKey = "TraditionalPreservationDairyHardCheese", modDataKey = "tpdHardKeep", days = HARD_DAYS,
})
-- The whole wheel's clocks on the same ledger: ripening and the hours too warm are the cheese's own (no Food
-- Spoilage speed); its keeping and an unsalted wheel's go with Food Spoilage.
M.WHEEL_RIPEN = M.HARD_KEEPER.addAgeing("wheelRipen", M.RIPEN_CURVE)
M.WHEEL_RIPEN.speed = nil
M.WHEEL_HOT = M.HARD_KEEPER.addAgeing("wheelHot", { { M.WHEEL_HOT_C, 0 }, { M.WHEEL_HOT_C + 0.01, 1 } })
M.WHEEL_HOT.speed = nil
M.WHEEL_KEEP = M.HARD_KEEPER.addAgeing("wheelKeep", M.WHEEL_KEEP_CURVE)
M.WHEEL_UNSALTED = M.HARD_KEEPER.addAgeing("wheelUnsalted", M.CHEESE_AGE_CURVE)

-- A Cheese Wheel item for a pressed record: unsalted, at its pressed weight. Returns it.
function M.wheelOf(record, inventory, now)
    local item = inventory:AddItem(M.CHEESE_WHEEL)
    item:getModData()[M.WHEEL_KEY] = { kg = record.kg, food = record.food, milk = record.milk, tough = record.tough,
        salted = false, unsalted = record.unsalted }
    M.keepWheel(item, now)
    return item
end

function M.isWheel(item)
    return item:getFullType() == M.CHEESE_WHEEL and item:getModData()[M.WHEEL_KEY] ~= nil
end

function M.isCutWheel(item)
    return item:getFullType() == M.CHEESE_WHEEL_CUT and item:getModData()[M.WHEEL_KEY] ~= nil
end

-- How far it has ripened: 0 to 1 of young, and of mature.
function M.youngShare(wheel)
    return wheel.ripen and math.min(wheel.ripen.age / M.YOUNG_HOURS, 1) or 0
end

function M.matureShare(wheel)
    return wheel.ripen and math.min(wheel.ripen.age / M.MATURE_HOURS, 1) or 0
end

function M.isYoung(wheel)
    return wheel.salted and M.youngShare(wheel) >= 1 - EPSILON
end

function M.isMature(wheel)
    return wheel.salted and M.matureShare(wheel) >= 1 - EPSILON
end

-- Its kg now: what was pressed, less the water it gives up as it ripens to young.
function M.wheelKg(wheel)
    return wheel.kg * (1 - M.RIPE_LOSS * M.youngShare(wheel))
end

function M.isSpoiled(wheel)
    return wheel.spoiled == true or (wheel.hot ~= nil and wheel.hot.age >= M.WHEEL_HOT_HOURS - EPSILON)
end

-- The wheel's name and icon by its state: Green Cheese Wheel until young.
function M.nameWheel(item, wheel)
    local green = not M.isYoung(wheel)
    local name = getText(green and "IGUI_TraditionalPreservationDairy_GreenCheeseWheel" or "IGUI_TraditionalPreservationDairy_CheeseWheel")
    if item:getName() ~= name then
        item:setName(name)
        item:setCustomName(true)
    end
    item:getModData().customInventoryIcon = green and "media/textures/Item_GreenCheeseWheel.png" or nil
end

-- Brings a whole wheel up to now where it is (place, or where the item is): unsalted it keeps as curd; salted it
-- ripens, counts its hours too warm and keeps. Sets its age, days, weight and name. Returns its record.
function M.keepWheel(item, now, place)
    local wheel = item:getModData()[M.WHEEL_KEY]
    if not wheel then return nil end
    now = now or getGameTime():getWorldAgeHours()
    local ledger = M.HARD_KEEPER.ledger()
    local fire, holder
    if not place then place, fire, holder = FluidAgeing.placeOfItem(item) end
    place = place or Weather.DEFAULT_PLACE
    local function clock(key, kind)
        if not wheel[key] then
            wheel[key] = FluidAgeing.newFluidAge(kind, ledger, now, place)
        else
            FluidAgeing.advance(wheel[key], kind, ledger, now, place)
        end
        if holder then FluidAgeing.noteFire(wheel[key], fire, holder, now) end
        return wheel[key]
    end
    local days
    if not wheel.salted then
        days = M.UNSALTED_DAYS
        item:setAge(clock("unsalted", M.WHEEL_UNSALTED).age / 24)
    else
        days = M.WHEEL_DAYS
        clock("ripen", M.WHEEL_RIPEN)
        clock("hot", M.WHEEL_HOT)
        local keep = clock("keep", M.WHEEL_KEEP)
        if M.isSpoiled(wheel) then wheel.spoiled = true end
        item:setAge(wheel.spoiled and days[2] + 1 or keep.age / 24)
    end
    if item:getOffAge() ~= days[1] or item:getOffAgeMax() ~= days[2] then
        item:setOffAge(days[1])
        item:setOffAgeMax(days[2])
    end
    item:setActualWeight(M.wheelKg(wheel))
    item:setCustomWeight(true)
    M.nameWheel(item, wheel)
    return wheel
end

-- Why a wheel can't be salted ("Salted", "Rotten", "NoSalt"), or nil; and the uses it takes.
function M.saltUses(wheel)
    return math.max(math.ceil(wheel.kg * M.SALT_PER_KG - EPSILON), 1)
end

function M.saltRefusal(item, saltHave)
    local wheel = item:getModData()[M.WHEEL_KEY]
    if not wheel then return "NoRecord" end
    if wheel.salted then return "Salted" end
    if item:isRotten() then return "Rotten" end
    if (saltHave or 0) < M.saltUses(wheel) then return "NoSalt" end
    return nil
end

-- Salts the wheel: its ripening and keeping start now. Returns true.
function M.saltWheel(item, now)
    local wheel = M.keepWheel(item, now)
    if not wheel or wheel.salted then return false end
    wheel.salted, wheel.unsalted = true, nil
    item:setAge(0)
    M.keepWheel(item, now)
    return true
end

-- Hours until young and until mature at place's warmth now (nil where it doesn't ripen: frozen).
function M.ripenHoursLeft(wheel, place)
    local rate
    if place == FluidAgeing.FREEZER then
        rate = 0
    elseif place == FluidAgeing.FRIDGE then
        rate = Weather.curve(M.RIPEN_CURVE, FluidAgeing.FRIDGE_C)
    else
        rate = Weather.curve(M.RIPEN_CURVE, Weather.placeTemperature(M.HARD_KEEPER.ledger(), place or Weather.DEFAULT_PLACE))
    end
    local age = wheel.ripen and wheel.ripen.age or 0
    if rate <= 0 then return nil, nil end
    return math.max(M.YOUNG_HOURS - age, 0) / rate, math.max(M.MATURE_HOURS - age, 0) / rate
end

-- Cutting

-- Why a wheel (whole or cut) can't be cut ("Green", "Unsalted", "Rotten", "NoKnife"), or nil.
function M.cutRefusal(item, hasKnife)
    local wheel = item:getModData()[M.WHEEL_KEY]
    if not wheel then return "NoRecord" end
    if item:isRotten() then return "Rotten" end
    if M.isWheel(item) then
        if not wheel.salted then return "Unsalted" end
        if not M.isYoung(wheel) then return "Green" end
    end
    if not hasKnife then return "NoKnife" end
    return nil
end

-- The kg a wheel item holds now (a cut wheel its pieces left).
function M.cheeseKgOf(item)
    local wheel = item:getModData()[M.WHEEL_KEY]
    if not wheel then return 0 end
    if M.isCutWheel(item) then return wheel.left or 0 end
    return M.wheelKg(wheel)
end

-- A Hard Cheese piece: share of a whole piece, its food by the wheel's (per kg pressed: the ripe wheel keeps it all),
-- cheered by maturity, soured by toughness.
local function pieceOf(wheel, share, inventory, age)
    local piece = inventory:AddItem(M.HARD_CHEESE)
    local food = {}
    local ripeKg = wheel.kg * (1 - M.RIPE_LOSS)
    for key, value in pairs(wheel.food) do food[key] = value * wheel.kg / ripeKg end
    Portions.set(piece, M.pieceFood(food, M.PIECE_HUNGER_HARD), share, share)
    if share < 1 then
        piece:setActualWeight(M.PIECE_KG * share)
        piece:setCustomWeight(true)
    end
    local unhappy = (wheel.mature and M.MATURE_UNHAPPY or 0) + (wheel.tough and M.TOUGH_UNHAPPY or 0)
    if unhappy ~= 0 then piece:setUnhappyChange(unhappy) end
    piece:getModData()[M.HARD_KEY] = { mature = wheel.mature, tough = wheel.tough, milk = wheel.milk }
    M.HARD_KEEPER.keep(piece)
    if age and age > 0 then M.HARD_KEEPER.setAge(piece, age) end
    return piece
end

-- Cuts a piece (all false) or the whole wheel (all true) into the inventory. A whole wheel cut part-way becomes a cut
-- wheel (its kg left, its maturity as it was, keeping as its pieces from now). Returns the pieces made.
function M.cutWheel(item, inventory, all, now)
    if M.cutRefusal(item, true) then return 0 end
    local wheel, age
    if M.isWheel(item) then
        wheel = M.keepWheel(item, now)
        wheel.mature = M.isMature(wheel)
        wheel.left = M.wheelKg(wheel)
    else
        wheel = item:getModData()[M.WHEEL_KEY]
        M.HARD_KEEPER.keep(item, now)
        age = item:getAge()
    end
    local shares = M.pieceShares(wheel.left)
    if not all then shares = { shares[1] } end
    for _, share in ipairs(shares) do
        pieceOf(wheel, share, inventory, age)
        wheel.left = wheel.left - share * M.PIECE_KG
    end
    local container = item:getContainer()
    if wheel.left <= 0.01 then
        if container then container:DoRemoveItem(item) end
        return #shares
    end
    if M.isWheel(item) then
        local cut = (container or inventory):AddItem(M.CHEESE_WHEEL_CUT)
        cut:getModData()[M.WHEEL_KEY] = { kg = wheel.kg, food = wheel.food, milk = wheel.milk, tough = wheel.tough,
            mature = wheel.mature, left = wheel.left }
        M.HARD_KEEPER.keep(cut, now)
        M.weighCutWheel(cut)
        if container then container:DoRemoveItem(item) end
    else
        M.weighCutWheel(item)
    end
    return #shares
end

function M.weighCutWheel(item)
    item:setActualWeight(item:getModData()[M.WHEEL_KEY].left)
    item:setCustomWeight(true)
end
