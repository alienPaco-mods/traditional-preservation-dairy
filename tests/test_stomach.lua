-- Checks the calf's and the lamb's stomach (TraditionalPreservationDairyStomach.lua) outside the game: the strength by
-- the age at slaughter, the age noted on the carcass, one stomach a young carcass butchered on the ground (none from a
-- rotten one or an adult, one from roadkill), Dairy's stomach batch in TP Core's Salting Tub (salt, hours by the place,
-- warm spoiling, the salted stomach out with its strength), and a stomach joining a stand-in batch of meat.
-- Run from the mod folder: luajit tests/test_stomach.lua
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

-- A food item: its type, age, weight and modData; the salted ones keep 7 / 14 days, the raw 2 / 4.
local DAYS = { ["TraditionalPreservationDairy.SaltedCalfStomach"] = { 7, 14 }, ["TraditionalPreservationDairy.SaltedLambStomach"] = { 7, 14 } }
local WEIGHTS = { ["TraditionalPreservationDairy.CalfStomach"] = 0.4, ["TraditionalPreservationDairy.LambStomach"] = 0.15 }
local function food(fullType, extra)
    local days = DAYS[fullType] or { 2, 4 }
    local made = { fullType = fullType, age = 0, modData = {}, class = "Food", weight = WEIGHTS[fullType] or 0.4 }
    function made:getFullType() return self.fullType end
    function made:getAge() return self.age end
    function made:setAge(age) self.age = age end
    function made:getModData() return self.modData end
    function made:getActualWeight() return self.weight end
    function made:getOffAge() return days[1] end
    function made:getOffAgeMax() return days[2] end
    function made:isRotten() return self.rotten == true end
    function made:isFrozen() return self.frozen == true end
    function made:isCooked() return self.cooked == true end
    function made:isBurnt() return false end
    for key, value in pairs(extra or {}) do made[key] = value end
    return made
end
function instanceof(object, class) return type(object) == "table" and object.class == class end
instanceItem = function(fullType) return food(fullType) end
local sent = 0
function sendAddItemToContainer() sent = sent + 1 end

-- Vanilla's butchering, stood in: the ground butcher gives a Beef and turns the carcass to bones.
local vanillaButchered = 0
ButcheringUtil = {
    getCarcassName = function(carcass) return carcass:getAnimalType() .. "angus" end,
    getAnimalDef = function(name) return name ~= "unknownangus" and {} or nil end,
    butcherAnimalFromGround = function(carcass, player)
        vanillaButchered = vanillaButchered + 1
        player:getInventory():AddItem("Base.Beef")
        carcass:getModData().skeleton, carcass:getModData().parts = "true", nil
        return "butchered"
    end,
}
function setAnimalBodyData(died, modData) modData.AnimalType = died:getAnimalType() end
-- The Butchering Hook's meat action: complete gives the parts (a Beef here), false if another player has the hook.
local hookBusy = false
ISRemoveMeatFromAnimal = {}
function ISRemoveMeatFromAnimal:complete()
    if hookBusy then return false end
    self.character:getInventory():AddItem("Base.Beef")
    return true
end

dofile("42/media/lua/shared/TraditionalPreservationDairy.lua")
local M = TraditionalPreservationDairy
local SaltingTub = require "TraditionalPreservationCore/SaltingTub"
local Weather = require "TraditionalPreservationCore/Weather"
local Tiles = require "TraditionalPreservationDairy/Tiles"

-- Strength
check("full strength to day 60", M.stomachStrength(0) == 1 and M.stomachStrength(60) == 1)
check("falling evenly to a third at day 180", near(M.stomachStrength(120), 2 / 3) and near(M.stomachStrength(180), 1 / 3))
check("never under a third, and full with no age known", near(M.stomachStrength(400), 1 / 3) and M.stomachStrength(nil) == 1)

-- The age at slaughter, noted as the animal dies
local calfData, cowData = {}, {}
setAnimalBodyData({ getAnimalType = function() return "cowcalf" end, getAge = function() return 90 end }, calfData)
setAnimalBodyData({ getAnimalType = function() return "cow" end, getAge = function() return 900 end }, cowData)
check("a calf's age goes on its carcass, vanilla's data too", calfData[M.SLAUGHTER_AGE_KEY] == 90 and calfData.AnimalType == "cowcalf")
check("an adult's doesn't", cowData[M.SLAUGHTER_AGE_KEY] == nil)

-- Butchering on the ground
local function carcass(animalType, modData)
    local data = { parts = true, animalRotStage = 0 }
    for key, value in pairs(modData or {}) do data[key] = value end
    return { getAnimalType = function() return animalType end, getModData = function() return data end,
        isAnimalSkeleton = function() return data.skeleton ~= nil end }
end
local inventoryItems = {}
local player = { getInventory = function()
    return { AddItem = function(_, fullType) local made = food(fullType) table.insert(inventoryItems, made) return made end }
end }
local function butcher(body)
    inventoryItems = {}
    local text = ButcheringUtil.butcherAnimalFromGround(body, player)
    local stomachs = {}
    for _, made in ipairs(inventoryItems) do
        if M.isStomach(made) then table.insert(stomachs, made) end
    end
    return stomachs, text
end
local calf = carcass("cowcalf", { [M.SLAUGHTER_AGE_KEY] = 120 })
local stomachs, text = butcher(calf)
check("a calf gives one Calf Stomach beside vanilla's parts, vanilla's text kept", #stomachs == 1
    and stomachs[1].fullType == "TraditionalPreservationDairy.CalfStomach" and #inventoryItems == 2 and text == "butchered")
check("its strength by the calf's age at slaughter", near(M.strengthOf(stomachs[1]), 2 / 3) and sent == 1)
check("its bones give none", #butcher(calf) == 0)
check("butchered again with the corpse kept (debug), still one a carcass", #butcher(carcass("lamb", { [M.STOMACH_TAKEN_KEY] = true })) == 0)
stomachs = butcher(carcass("lamb"))
check("a lamb gives a Lamb Stomach, full with no age noted", #stomachs == 1
    and stomachs[1].fullType == "TraditionalPreservationDairy.LambStomach" and M.strengthOf(stomachs[1]) == 1)
check("roadkill gives one too", #butcher(carcass("lamb", { roadKill = true })) == 1)
check("a rotten carcass gives none", #butcher(carcass("cowcalf", { animalRotStage = 1 })) == 0)
check("an adult gives none", #butcher(carcass("cow")) == 0 and #butcher(carcass("ewe")) == 0)
check("a calf unborn when its mother was butchered (age 0) gives none", #butcher(carcass("cowcalf", { [M.SLAUGHTER_AGE_KEY] = 0 })) == 0)
check("nor one 2 days old; 3 days old gives one", #butcher(carcass("lamb", { [M.SLAUGHTER_AGE_KEY] = 2 })) == 0
    and #butcher(carcass("lamb", { [M.SLAUGHTER_AGE_KEY] = 3 })) == 1)

-- Butchering on the hook: the animal there carries the carcass's modData (ButcheringUtil.createAnimalForHook).
local function hooked(animalType, modData)
    local data = {}
    for key, value in pairs(modData or {}) do data[key] = value end
    return { getAnimalType = function() return animalType end, getModData = function() return data end }
end
local function takeMeat(body)
    inventoryItems = {}
    local done = ISRemoveMeatFromAnimal.complete({ body = body, character = player })
    local found = {}
    for _, made in ipairs(inventoryItems) do
        if M.isStomach(made) then table.insert(found, made) end
    end
    return found, done
end
local hookedCalf = hooked("cowcalf", { [M.SLAUGHTER_AGE_KEY] = 180 })
stomachs = takeMeat(hookedCalf)
check("a calf on the hook gives its stomach with the meat, by its age", #stomachs == 1
    and stomachs[1].fullType == "TraditionalPreservationDairy.CalfStomach" and near(M.strengthOf(stomachs[1]), 1 / 3))
check("once: taking the meat again gives none", #takeMeat(hookedCalf) == 0)
check("a hooked lamb gives a Lamb Stomach", #takeMeat(hooked("lamb")) == 1)
check("nor on the hook under 3 days", #takeMeat(hooked("cowcalf", { [M.SLAUGHTER_AGE_KEY] = 1 })) == 0)
check("a rotten one or a grown one none", #takeMeat(hooked("lamb", { animalRotStage = 2 })) == 0 and #takeMeat(hooked("ewe")) == 0)
hookBusy = true
local busy, done = takeMeat(hooked("lamb"))
check("when vanilla gives nothing (the hook another player's) no stomach either", #busy == 0 and done == false)
hookBusy = false

-- The tub: Dairy's own stomach batch
local kind = SaltingTub.kindOf(M.STOMACH_KIND)
check("the stomach kind is on the tub, a tub's room, one start row", kind ~= nil and kind.capacity.weight == 50
    and kind.capacity.pieces == 35 and SaltingTub.method(M.SALT_STOMACH).kind == M.STOMACH_KIND)
local calfStomach = food("TraditionalPreservationDairy.CalfStomach", { modData = { [M.STRENGTH_KEY] = 0.8 } })
check("a fresh stomach goes in; rotten, frozen or cooked don't", SaltingTub.itemRefusal(calfStomach) == nil
    and SaltingTub.itemRefusal(food("TraditionalPreservationDairy.CalfStomach", { rotten = true })) == "StomachSpoilt"
    and SaltingTub.itemRefusal(food("TraditionalPreservationDairy.LambStomach", { frozen = true })) == "StomachSpoilt"
    and SaltingTub.itemRefusal(food("TraditionalPreservationDairy.LambStomach", { cooked = true })) == "StomachSpoilt")
check("a salted stomach doesn't go back in", SaltingTub.itemRefusal(food("TraditionalPreservationDairy.SaltedCalfStomach")) == "NotForTub")
local tub = {}
SaltingTub.put(tub, SaltingTub.piece(calfStomach, 100))
SaltingTub.put(tub, SaltingTub.piece(food("TraditionalPreservationDairy.LambStomach"), 100))
check("two stomachs: a stomach batch, 2 salt each, weighed as they are", tub.kind == M.STOMACH_KIND
    and SaltingTub.salt(tub) == 4 and near(SaltingTub.weight(tub), 0.55))
check("packing shows the stomachs in the salt, by facing", kind.look(tub, 1) == Tiles.PREFIX .. (Tiles.TUB_STOMACH + 1))
check("Salt the Stomachs takes 48 hours", SaltingTub.hours(tub, M.SALT_STOMACH) == 48
    and SaltingTub.startRefusal(tub, M.SALT_STOMACH, { salt = 4, board = true, stone = true }) == nil)

-- The cure by the tub's place on Dairy's ledger: 10 C in the open is full speed, 48 hours.
local ledger = M.newLedger(100)
local history = {}
local function weather(from, to, celsius)
    for hour = from + 1, to do M.recordWeather(ledger, history, hour, celsius) end
end
weather(0, 100, 10)
tub.place = "Open"
SaltingTub.start(tub, M.SALT_STOMACH, ledger)
weather(100, 147, 10)
SaltingTub.update(tub, 147, ledger)
local status = M.stomachTubStatus(tub)
check("47 hours at 10 C: still curing, an hour left", SaltingTub.stage(tub) == "Curing" and near(tub.cureDone, 47)
    and status.place == "Open")
weather(147, 148, 10)
SaltingTub.update(tub, 148, ledger)
check("48: cured, nothing spoiled", SaltingTub.stage(tub) == "Done" and tub.spoiled == 0)

-- A cold tub cures at half speed at -5 C; a warm one spoils above 20 C, as Fish & Meat's.
check("the cure's speed: half at -5 C, a quarter at -10, full from 2", near(M.stomachCureRate(-5), 0.5)
    and near(M.stomachCureRate(-10), 0.25) and M.stomachCureRate(2) == 1)
local warm = {}
SaltingTub.put(warm, SaltingTub.piece(food("TraditionalPreservationDairy.LambStomach"), 148))
warm.place = "Open"
SaltingTub.start(warm, M.SALT_STOMACH, ledger)
weather(148, 196, 30)
SaltingTub.update(warm, 196, ledger)
-- 48 hours at 30 C: 2 a warm hour (1 + 10 / 10), 96 at a quarter of 48: half spoiled.
check("48 hours at 30 C: cured, half its keeping gone", SaltingTub.stage(warm) == "Done" and near(warm.spoiled, 0.5))

-- Out: the salted stomach, its strength kept
SaltingTub.unseal(tub)
local taken = SaltingTub.take(tub)
local salted = SaltingTub.output(taken, 148)
check("a Salted Calf Stomach, its strength kept, fresh", salted.fullType == "TraditionalPreservationDairy.SaltedCalfStomach"
    and salted.modData[M.STRENGTH_KEY] == 0.8 and salted.age == 0)
SaltingTub.unseal(warm)
local warmSalted = SaltingTub.output(SaltingTub.take(warm), 220)
check("from the warm tub: half its 7 fresh days gone, and a day waiting", warmSalted.fullType == "TraditionalPreservationDairy.SaltedLambStomach"
    and near(warmSalted.age, 3.5 + 1))
local unpackedTub = {}
SaltingTub.put(unpackedTub, SaltingTub.piece(food("TraditionalPreservationDairy.LambStomach", { modData = { [M.STRENGTH_KEY] = 0.5 } }), 100))
local back = SaltingTub.unpacked(SaltingTub.unpack(unpackedTub, 124)[1])
check("unpacked, a stomach is raw again, a day older, its strength kept", back.fullType == "TraditionalPreservationDairy.LambStomach"
    and near(back.age, 1) and back.modData[M.STRENGTH_KEY] == 0.5)

-- With a batch of meat on the tub (Fish & Meat's, stood in): a stomach joins it, on the meat's clock
check("no meat kind, no join", not M.joinedMeat)
local meatKind = SaltingTub.kind({ id = "meat", capacity = { weight = 50, pieces = 35 },
    takes = function(thing) return thing.fullType == "Base.Beef" or thing.fullType == "Base.LegOfPork" end,
    refusal = function() return nil end,
    packedWeight = function(thing) return thing.weight end,
    piece = function(thing) return { tubWeight = thing.weight, salt = 2, timing = thing.weight,
        leg = thing.fullType == "Base.LegOfPork" or nil } end,
    unpacked = function(piece) return piece end,
    methods = { { id = "corn", cured = "Mod.Corned", startRefusal = function(meatTub)
        for _, piece in ipairs(meatTub.pieces) do if piece.leg then return "LegNeedsLongCure" end end
    end, hours = function(meatTub)
        local heaviest = 0
        for _, piece in ipairs(meatTub.pieces) do heaviest = math.max(heaviest, piece.timing) end
        return math.min(math.max(48 * heaviest / 0.5, 24), 48)
    end }, { id = "long", cured = "Mod.Country", hours = function() return 240 end } },
    start = function() end, update = function() return true end, output = function(meatTaken) return { corned = meatTaken.piece } end })
H.fire("OnGameBoot")
check("joined once the meat kind is there", M.joinedMeat and #meatKind.joins == 1)
local meatTub = {}
SaltingTub.put(meatTub, SaltingTub.piece(food("Base.Beef", { weight = 0.3 }), 100))
check("a steak batch alone: about 29 hours", near(SaltingTub.hours(meatTub, "corn"), 28.8))
check("a stomach goes in the meat", SaltingTub.putRefusal(meatTub, calfStomach) == nil)
SaltingTub.put(meatTub, SaltingTub.piece(calfStomach, 100, meatTub.kind))
check("as a join of the meat batch, its 48 hours the longest", meatTub.pieces[2].joined == M.STOMACH_KIND
    and meatTub.kind == "meat" and SaltingTub.hours(meatTub, "corn") == 48)
local kit = { salt = 99, board = true, stone = true }
local legTub = {}
SaltingTub.put(legTub, SaltingTub.piece(food("Base.LegOfPork", { weight = 5 }), 100))
check("no stomach on a leg: no cure would take both", SaltingTub.putRefusal(legTub, calfStomach) == "NoCure")
local stomachFirst = {}
SaltingTub.put(stomachFirst, SaltingTub.piece(calfStomach, 100))
check("nor a leg on stomachs", SaltingTub.putRefusal(stomachFirst, food("Base.LegOfPork", { weight = 5 })) == "NoCure"
    and SaltingTub.putRefusal(stomachFirst, food("Base.Beef", { weight = 0.3 })) == nil)
check("Corn the Meat only: the long cure refuses a batch with a stomach", SaltingTub.startRefusal(meatTub, "corn", kit) == nil
    and SaltingTub.startRefusal(meatTub, "long", kit) == "StomachCornOnly")
local stomachOnly = {}
SaltingTub.put(stomachOnly, SaltingTub.piece(calfStomach, 100))
check("an empty tub still starts a stomach batch of its own", stomachOnly.kind == M.STOMACH_KIND)
check("a tub of stomachs takes a steak", SaltingTub.putRefusal(stomachOnly, food("Base.Beef", { weight = 0.3 })) == nil)
SaltingTub.put(stomachOnly, SaltingTub.piece(food("Base.Beef", { weight = 0.3 }), 101, stomachOnly.kind))
check("and becomes a batch of meat, the stomach joined, its 48 hours the longest", stomachOnly.kind == "meat"
    and stomachOnly.pieces[1].kind == "meat" and stomachOnly.pieces[1].joined == M.STOMACH_KIND
    and SaltingTub.hours(stomachOnly, "corn") == 48)
SaltingTub.start(meatTub, "corn")
SaltingTub.update(meatTub, 200)
SaltingTub.unseal(meatTub)
SaltingTub.take(meatTub)
local fromMeat = SaltingTub.output(SaltingTub.take(meatTub), 200)
check("out of the meat comes a Salted Calf Stomach", fromMeat.fullType == "TraditionalPreservationDairy.SaltedCalfStomach"
    and fromMeat.modData[M.STRENGTH_KEY] == 0.8)

H.done()
