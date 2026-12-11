-- Traditional Preservation (Dairy): the calf's and the lamb's stomach (the abomasum), for rennet. One comes off each
-- calf or lamb butchered, on the ground or when its meat comes off a Butchering Hook (vanilla hooks calves; Fish & Meat
-- hooks lambs too), roadkill too, never from a rotten carcass.
-- Its strength is the animal's age at slaughter: full to STRENGTH_FULL_DAYS, falling evenly to STRENGTH_LEAST at
-- STRENGTH_LEAST_DAYS (weaning swaps the calf's chymosin for pepsin). The carcass keeps no age, so the wrap of the
-- global setAnimalBodyData writes it there as the animal dies.
-- Salted in TP Core's Salting Tub (SaltingTub.kind "stomach"): SALT a stomach, CURE_HOURS at full speed by the tub's
-- place on this mod's ledger, the cure's speed and its warm spoiling as Fish & Meat's tub (TUB_CURE_POINTS,
-- WARM_ABOVE). With Fish & Meat on, a stomach also goes in a batch of meat (SaltingTub.joins) and cures on its clock.
-- Out of the tub it is a Salted Calf or Lamb Stomach, its strength kept. Required by TraditionalPreservationDairy.lua.
TraditionalPreservationDairy = TraditionalPreservationDairy or {}
local M = TraditionalPreservationDairy
local Weather = require "TraditionalPreservationCore/Weather"
local Wrap = require "TraditionalPreservationCore/Wrap"
local SaltingTub = require "TraditionalPreservationCore/SaltingTub"
local FluidAgeing = require "TraditionalPreservationCore/FluidAgeing"
local Tiles = require "TraditionalPreservationDairy/Tiles"
require "Definitions/animal/ButcheringUtil"

-- The stomach of each young animal (vanilla's stage types), and what salting makes of each.
M.STOMACHS = { cowcalf = "TraditionalPreservationDairy.CalfStomach", lamb = "TraditionalPreservationDairy.LambStomach" }
M.SALTED_STOMACHS = { ["TraditionalPreservationDairy.CalfStomach"] = "TraditionalPreservationDairy.SaltedCalfStomach",
    ["TraditionalPreservationDairy.LambStomach"] = "TraditionalPreservationDairy.SaltedLambStomach" }
-- Save keys: the age at slaughter on the carcass (days), whether its stomach has been taken, the strength on a stomach.
M.SLAUGHTER_AGE_KEY = "tpdAgeDays"
M.STOMACH_TAKEN_KEY = "tpdStomachTaken"
M.STRENGTH_KEY = "tpdStrength"

-- Strength by the age at slaughter (agreed 2026-11-28): x1 to day 60, falling evenly to a third at day 180, the end
-- of the calf and lamb stage. A stomach with no age known (from before this build, or spawned) is taken as full.
M.STRENGTH_FULL_DAYS = 60
M.STRENGTH_LEAST_DAYS = 180
M.STRENGTH_LEAST = 1 / 3
-- The youngest a calf or lamb gives a stomach (user, 2026-12-11): the abomasum makes its rennet from about birth, as
-- the young one starts to suckle. A calf or lamb still unborn when its mother is butchered (vanilla leaves it dead
-- beside her, age 0) gives none. A carcass with no age noted (from before the age was kept) still does.
M.STOMACH_MIN_DAYS = 3

function M.oldEnoughForStomach(modData)
    local age = modData[M.SLAUGHTER_AGE_KEY]
    return age == nil or age >= M.STOMACH_MIN_DAYS
end

function M.stomachStrength(ageDays)
    if not ageDays or ageDays <= M.STRENGTH_FULL_DAYS then return 1 end
    local share = math.min((ageDays - M.STRENGTH_FULL_DAYS) / (M.STRENGTH_LEAST_DAYS - M.STRENGTH_FULL_DAYS), 1)
    return 1 - share * (1 - M.STRENGTH_LEAST)
end

function M.isStomach(item)
    return M.SALTED_STOMACHS[item:getFullType()] ~= nil
end

-- A stomach's strength (1 when it has none on it).
function M.strengthOf(item)
    return item:getModData()[M.STRENGTH_KEY] or 1
end

-- Butchering

-- The stomach a carcass would give now, or nil: a calf's or a lamb's with its parts still on, not a skeleton, not
-- rotten, and not taken already (vanilla's debug butcher keeps the corpse). Asked before vanilla turns it to bones.
function M.stomachFrom(carcass)
    local modData = carcass:getModData()
    local fullType = M.STOMACHS[carcass:getAnimalType()]
    if not fullType or not modData.parts or modData[M.STOMACH_TAKEN_KEY] then return nil end
    if not M.oldEnoughForStomach(modData) then return nil end
    if carcass:isAnimalSkeleton() or (modData.animalRotStage or 0) > 0 then return nil end
    if not ButcheringUtil.getAnimalDef(ButcheringUtil.getCarcassName(carcass)) then return nil end
    return fullType
end

-- Gives the player the carcass's stomach, its strength by the age it died at.
function M.giveStomach(carcass, player, fullType)
    local modData = carcass:getModData()
    modData[M.STOMACH_TAKEN_KEY] = true
    local inventory = player:getInventory()
    local item = inventory:AddItem(fullType)
    item:getModData()[M.STRENGTH_KEY] = M.stomachStrength(modData[M.SLAUGHTER_AGE_KEY])
    sendAddItemToContainer(inventory, item)
    return item
end

-- Vanilla gives a carcass's parts by rows scaled by size, skill and the ground's x0.6, never under 1, so a row can't
-- give exactly one: the stomach comes here, once a carcass, both ways of butchering it.
Wrap.method("ButcheringUtil", "butcherAnimalFromGround", function(vanilla, carcass, player, keepCorpse)
    local fullType = not isClient() and M.stomachFrom(carcass) or nil
    local text = vanilla(carcass, player, keepCorpse)
    if fullType then M.giveStomach(carcass, player, fullType) end
    return text
end)

-- The hook's animal (an IsoAnimal rebuilt from the carcass, its modData the carcass's, so the age at slaughter with it)
-- gives its stomach when its meat comes off (ISRemoveMeatFromAnimal.complete), once.
function M.stomachFromHook(animal)
    local modData = animal and animal:getModData()
    local fullType = modData and M.STOMACHS[animal:getAnimalType()]
    if not fullType or modData[M.STOMACH_TAKEN_KEY] or (modData.animalRotStage or 0) > 0 then return nil end
    if not M.oldEnoughForStomach(modData) then return nil end
    return fullType
end

Wrap.method("ISRemoveMeatFromAnimal", "complete", function(vanilla, self)
    local fullType = not isClient() and M.stomachFromHook(self.body) or nil
    local done = vanilla(self)
    if fullType and done ~= false then M.giveStomach(self.body, self.character, fullType) end
    return done
end)

-- The carcass keeps no age of its own: noted as the animal dies (vanilla calls setAnimalBodyData by name).
Wrap.method("_G", "setAnimalBodyData", function(vanilla, died, modData)
    vanilla(died, modData)
    if M.STOMACHS[died:getAnimalType()] then modData[M.SLAUGHTER_AGE_KEY] = died:getAge() end
end)

-- The Salting Tub

M.STOMACH_KIND = "stomach"
M.SALT_STOMACH = "saltStomach"   -- the start row
M.STOMACH_SALT = 2               -- uses of salt a stomach, inside and out
M.STOMACH_CURE_HOURS = 48
M.STOMACH_TUB = { weight = 50, pieces = 35 }   -- as Fish & Meat's tub
-- The cure's speed by the place's temperature, and its warm spoiling, as Fish & Meat's tub: full from 2 C; above
-- WARM_ABOVE the batch takes spoilage at WARM_SHARE of raw meat's RAW_SPOIL_HOURS rate, as much again each 10 C over.
M.TUB_CURE_POINTS = { { -10, 0.25 }, { -5, 0.5 }, { 2, 1 } }
M.WARM_ABOVE = 20
M.WARM_SHARE = 0.25
M.RAW_SPOIL_HOURS = 48
M.STOMACH_CURE = "stomachCure"
M.STOMACH_WARM = "stomachWarm"
-- In a batch of meat the stomach's timing is a Beef's weight (Fish & Meat's MEAT_PRESS_WEIGHT): its 48 hours.
M.STOMACH_TIMING = 0.5

function M.stomachCureRate(celsius)
    return Weather.curve(M.TUB_CURE_POINTS, celsius)
end

function M.stomachWarmRate(celsius)
    local warmth = celsius - M.WARM_ABOVE
    return warmth > 0 and 1 + warmth / 10 or 0
end

-- The tub's processes on this mod's ledger (TraditionalPreservationDairy.lua adds them to its PROCESSES).
M.STOMACH_PROCESSES = { [M.STOMACH_CURE] = M.stomachCureRate, [M.STOMACH_WARM] = M.stomachWarmRate }

-- Why a stomach can't go in a tub, or nil.
function M.stomachRefusal(item)
    if not M.isStomach(item) or not instanceof(item, "Food") then return "NotForTub" end
    if item:isRotten() or item:isFrozen() or item:isCooked() or item:isBurnt() then return "StomachSpoilt" end
    return nil
end

-- A stomach as the tub keeps it.
function M.stomachPiece(item, hour)
    return { fullType = item:getFullType(), age = item:getAge(), hour = hour, strength = M.strengthOf(item),
        tubWeight = item:getActualWeight(), salt = M.STOMACH_SALT, timing = M.STOMACH_TIMING }
end

-- A packed stomach again, as Unpack gives it back.
function M.stomachUnpacked(piece)
    local item = instanceItem(piece.fullType)
    item:getModData()[M.STRENGTH_KEY] = piece.strength
    item:setAge(piece.age)
    return item
end

-- A taken stomach, salted: its strength kept, the warm cure's share off its keeping, and the days it has waited in
-- the tub since the cure ended, at vanilla's pace (as Fish & Meat's cured pieces).
function M.saltedStomach(taken, now)
    local piece = taken.piece
    local salted = instanceItem(M.SALTED_STOMACHS[piece.fullType])
    salted:getModData()[M.STRENGTH_KEY] = piece.strength
    local spoiled, age = taken.spoiled or 0, 0
    if spoiled > 0 then age = spoiled >= 1 and salted:getOffAgeMax() or salted:getOffAge() * spoiled end
    local waited = taken.doneHour and now and math.max(now - taken.doneHour, 0) / 24 * FluidAgeing.foodRotSpeed() or 0
    salted:setAge(age + waited)
    return salted
end

local function ledgerOf(ledger)
    return Weather.fillLedger(ledger or M.getLedger(), M.STOMACH_PROCESSES)
end

-- The tub's place on the ledger: where the World saw it (Weather.placeOf), or a room.
local function placeOf(tub)
    return tub.place or FluidAgeing.DEFAULT_PLACE
end

local function startCure(tub, _, ledger)
    ledger = ledgerOf(ledger)
    tub.cureHours, tub.cureDone, tub.warmHours = M.STOMACH_CURE_HOURS, 0, 0
    tub.cureMarks = Weather.mark({}, ledger, M.STOMACH_CURE)
    tub.warmMarks = Weather.mark({}, ledger, M.STOMACH_WARM)
end

-- Hours of cure since the last look, by the tub's place now; true once it has had them all.
local function updateCure(tub, _, ledger)
    ledger = ledgerOf(ledger)
    local place = placeOf(tub)
    tub.cureDone = tub.cureDone + Weather.catchUp(tub.cureMarks, ledger, M.STOMACH_CURE, place)
    tub.warmHours = tub.warmHours + Weather.catchUp(tub.warmMarks, ledger, M.STOMACH_WARM, place)
    return tub.cureDone >= tub.cureHours
end

-- What a warm cure took from the batch's keeping.
function M.stomachSpoiled(tub)
    return math.min((tub.warmHours or 0) * M.WARM_SHARE / M.RAW_SPOIL_HOURS, 1)
end

local function cureDone(tub)
    tub.spoiled = M.stomachSpoiled(tub)
end

-- The window's and menu's reading of a tub of stomachs: its place and temperature, and while it cures its progress.
function M.stomachTubStatus(tub)
    local ledger = ledgerOf()
    local place = placeOf(tub)
    local celsius = Weather.placeTemperature(ledger, place)
    local status = { place = place, temperature = celsius, stage = SaltingTub.stage(tub) }
    if status.stage == SaltingTub.CURING then
        local rate = ledger[M.STOMACH_CURE .. place .. "Rate"] or M.stomachCureRate(celsius)
        local left = math.max((tub.cureHours or 0) - (tub.cureDone or 0), 0)
        status.progress = math.min((tub.cureDone or 0) / tub.cureHours, 1)
        status.hoursLeft = rate > 0 and left / rate or nil
        status.rate = rate
        status.spoiled = M.stomachSpoiled(tub)
        status.spoiling = M.stomachWarmRate(celsius) > 0
    end
    return status
end

local function tubLook(_, face)
    return Tiles.PREFIX .. (Tiles.TUB_STOMACH + face)
end

local function takes(item) return M.isStomach(item) end

SaltingTub.kind({
    id = M.STOMACH_KIND,
    owner = "Dairy",
    capacity = M.STOMACH_TUB,
    takes = takes,
    -- Spoilt stomachs aren't offered at all.
    listed = function(item) return M.stomachRefusal(item) ~= "StomachSpoilt" end,
    refusal = M.stomachRefusal,
    packedWeight = function(item) return item:getActualWeight() end,
    piece = M.stomachPiece,
    unpacked = M.stomachUnpacked,
    methods = { { id = M.SALT_STOMACH, cured = "TraditionalPreservationDairy.SaltedCalfStomach",
        hours = function() return M.STOMACH_CURE_HOURS end } },
    start = startCure,
    update = updateCure,
    done = cureDone,
    status = M.stomachTubStatus,
    output = M.saltedStomach,
    look = tubLook,
})

-- With Fish & Meat on, a stomach goes in a batch of meat too, under Corn the Meat only (never fish),
-- cured on the meat's clock; the longest piece sets the time. Joined once every mod's Lua has loaded.
function M.joinMeat()
    if M.joinedMeat or not SaltingTub.kindOf("meat") then return end
    M.joinedMeat = true
    -- Corn the Meat only: Country Cure's ten days are for meat dried after in the Smokehouse.
    SaltingTub.joins("meat", { id = M.STOMACH_KIND, kind = M.STOMACH_KIND, methods = { corn = true },
        methodRefusal = "StomachCornOnly", takes = takes, refusal = M.stomachRefusal,
        listed = function(item) return M.stomachRefusal(item) ~= "StomachSpoilt" end,
        packedWeight = function(item) return item:getActualWeight() end, piece = M.stomachPiece,
        unpacked = M.stomachUnpacked, output = M.saltedStomach })
end

Events.OnGameBoot.Add(M.joinMeat)
M.joinMeat()
