-- Traditional Preservation (Dairy): a salted stomach dried on TP Core's Drying Frame (Rack.kind "stomach"), for
-- rennet. It hangs only salted (a raw one is refused: salt it first in the tub), only on the frame. It dries by the
-- frame's place on this mod's ledger: usable at USABLE_HOURS at full speed, fully dry at FULL_HOURS, slower in the
-- cold, in damp air and in still air (DRY_TEMPERATURE_POINTS, DAMP_*, PLACE_SPEED); in the open nothing dries while
-- it rains. What can go wrong: a muggy season spoils it (MUGGY_*), as Fish & Meat's salt fish; while it is still
-- fresh (FRESH_UNTIL of USABLE_HOURS), rain on an open frame wets it (WET_*, within DAMAGE_CAP) and flies get at it
-- where they reach (FLY_*); above HEAT_ABOVE the rennet weakens (HEAT_LOSS). Agreed with the user 2026-11-29.
-- Taken down from USABLE_HOURS it is a Dried Calf or Lamb Stomach that keeps by how dry it was (KEEP_*); before that it
-- comes off as it was hung, its drying kept on it so it goes on where it stopped when hung again.
-- The weather it needs past a temperature (humidity, rain) comes from this mod's own ten-minute reading
-- (M.recordStomachWeather), kept as per-place totals on the ledger like Weather.advance's.
-- Required by TraditionalPreservationDairy.lua.
TraditionalPreservationDairy = TraditionalPreservationDairy or {}
local M = TraditionalPreservationDairy
local Weather = require "TraditionalPreservationCore/Weather"
local Fireside = require "TraditionalPreservationCore/Fireside"
local Rack = require "TraditionalPreservationCore/Rack"
local FluidAgeing = require "TraditionalPreservationCore/FluidAgeing"
local Tiles = require "TraditionalPreservationDairy/Tiles"

M.DRIED_STOMACHS = { ["TraditionalPreservationDairy.CalfStomach"] = "TraditionalPreservationDairy.DriedCalfStomach",
    ["TraditionalPreservationDairy.LambStomach"] = "TraditionalPreservationDairy.DriedLambStomach" }
-- A salted stomach's raw type (the tables above go by the raw one), and its animal for the frame's spots.
M.RAW_OF_SALTED = {}
for raw, salted in pairs(M.SALTED_STOMACHS) do M.RAW_OF_SALTED[salted] = raw end
M.RAW_OF_DRIED = {}
for raw, dried in pairs(M.DRIED_STOMACHS) do M.RAW_OF_DRIED[dried] = raw end
M.STOMACH_ANIMAL = { ["TraditionalPreservationDairy.CalfStomach"] = 0, ["TraditionalPreservationDairy.LambStomach"] = 1 }
-- Save keys on a salted stomach taken down early: the hours it dried and what spoiled it, so hanging it again goes on.
M.DRIED_KEY, M.DRY_SPOILED_KEY, M.DRY_WET_KEY = "tpdDried", "tpdDrySpoiled", "tpdDryWet"
-- The age a take-off added for what spoiled it: taken back off when it hangs again, as the next take-off adds the
-- whole of it again (spoiled and wet stay on the stomach).
M.LOST_AGE_KEY = "tpdLostAge"

M.DRY_KIND = "stomach"
M.USABLE_HOURS = 720      -- 30 days at full speed: dry enough to use
M.FULL_HOURS = 1440       -- 60 days: fully dry, keeps for years
-- Its speed by the place's temperature: full from 15 C, half at 5 C, a fifth at 0 C, very slow frozen.
M.DRY_TEMPERATURE_POINTS = { { -10, 0.05 }, { 0, 0.2 }, { 5, 0.5 }, { 15, 1 } }
-- By its place: the open air and under a roof full, a room with a window open as Fish & Meat's indoor rate, a shut
-- room or a basement in still air. Elsewhere (nothing says) a shut room's.
M.PLACE_SPEED = { Open = 1, Covered = 1, AiredRoom = 0.65, Sheltered = 0.4, Basement = 0.4 }
-- Damp outside air slows it, as Fish & Meat's frames: above DAMP_FROM humidity, down to DAMP_RATE in saturated air.
-- Only where the outside air reaches (the open, under a roof, an open window).
M.DAMP_FROM, M.DAMP_RATE = 0.5, 0.4
M.OUTSIDE_AIR = { Open = true, Covered = true, AiredRoom = true }
-- A muggy season (its mean above MUGGY_ABOVE, its humidity above MUGGY_HUMIDITY) spoils it: MUGGY_HOURS of that is
-- rotten, as Fish & Meat's salt fish (SALT_SPOIL_*). Indoors and below ground by the place's own temperature.
M.MUGGY_ABOVE, M.MUGGY_HUMIDITY, M.MUGGY_HOURS = 22, 0.4, 480
-- While it is fresh (under FRESH_UNTIL of USABLE_HOURS dried): rain on an open frame adds WET_DAMAGE each WET_HOURS,
-- within DAMAGE_CAP, as Fish & Meat's frames; flies above FLY_ABOVE add their share an hour, FLY_HOURS of them
-- rotten, by where they reach (FLY_SHARE: none in a shut room or below ground).
M.FRESH_UNTIL = 0.3
M.WET_HOURS, M.WET_DAMAGE, M.DAMAGE_CAP = 48, 0.05, 0.25
M.FLY_ABOVE, M.FLY_HOURS = 15, 240
M.FLY_SHARE = { Open = 1, Covered = 1, AiredRoom = 0.5 }
-- Above HEAT_ABOVE the rennet weakens: HEAT_LOSS of its strength an hour (points of the whole, never below none).
M.HEAT_ABOVE, M.HEAT_LOSS = 35, 0.02
-- Taken down dry enough to use it keeps KEEP_USABLE days fresh (and rotten at the second), fully dry KEEP_FULL,
-- evenly between.
M.KEEP_USABLE, M.KEEP_FULL = { 90, 180 }, { 1095, 2190 }

-- The ledger's totals a place each (Weather.catchUp reads them).
M.DRY_PROCESSES = { "stomachDry", "stomachMuggy", "stomachWet", "stomachFlies", "stomachHeat" }

function M.stomachDryRate(celsius, place, humidity, raining)
    if place == "Open" and raining then return 0 end
    local rate = Weather.curve(M.DRY_TEMPERATURE_POINTS, celsius) * (M.PLACE_SPEED[place] or M.PLACE_SPEED.Sheltered)
    if M.OUTSIDE_AIR[place] and humidity and humidity > M.DAMP_FROM then
        rate = rate * (1 - (1 - M.DAMP_RATE) * math.min((humidity - M.DAMP_FROM) / (1 - M.DAMP_FROM), 1))
    end
    return rate
end

-- The rates of every process at a place now, from the ledger's readings.
function M.stomachRates(ledger, place, humidity, raining)
    local celsius = Weather.placeTemperature(ledger, place)
    local season = M.OUTSIDE_AIR[place] and (ledger.seasonTemperature or celsius) or celsius
    local muggy = season > M.MUGGY_ABOVE and (ledger.seasonHumidity or 0) > M.MUGGY_HUMIDITY
    return { stomachDry = M.stomachDryRate(celsius, place, humidity, raining), stomachMuggy = muggy and 1 or 0,
        stomachWet = (place == "Open" and raining) and 1 or 0,
        stomachFlies = celsius > M.FLY_ABOVE and (M.FLY_SHARE[place] or 0) or 0,
        stomachHeat = celsius > M.HEAT_ABOVE and 1 or 0 }
end

-- A ledger from before these totals has none: each starts at nothing.
function M.fillStomachLedger(ledger)
    for _, process in ipairs(M.DRY_PROCESSES) do
        for _, place in ipairs(Weather.PLACES) do ledger[process .. place] = ledger[process .. place] or 0 end
    end
    return ledger
end

-- One reading (after M.recordWeather moved the ledger's temperature on): the hours since the last, at each place's
-- rates now, added to its totals; the season's humidity moved on too.
function M.recordStomachWeather(ledger, now, humidity, raining)
    M.fillStomachLedger(ledger)
    local hours = now - (ledger.stomachHour or now)
    ledger.stomachHour = now
    if humidity then Weather.seasonHumidity(ledger, humidity, math.max(hours, 0)) end
    ledger.humidity, ledger.raining = humidity, raining or nil
    for _, place in ipairs(Weather.PLACES) do
        for process, rate in pairs(M.stomachRates(ledger, place, humidity, raining)) do
            ledger[process .. place .. "Rate"] = rate
            if hours > 0 then ledger[process .. place] = ledger[process .. place] + rate * hours end
        end
    end
end

-- Where a frame stands, as the ledger keeps it: one of Weather's places, else a shut room's.
local function ledgerPlace(place)
    for _, known in ipairs(Weather.PLACES) do
        if known == place then return place end
    end
    return "Sheltered"
end
M.stomachLedgerPlace = ledgerPlace

function M.isSaltedStomach(item)
    return M.RAW_OF_SALTED[item:getFullType()] ~= nil
end

function M.isDriedStomach(item)
    return M.RAW_OF_DRIED[item:getFullType()] ~= nil
end

-- The hours a salted or dried stomach has dried (a dried one with none on it, spawned: just usable).
function M.driedHours(item)
    local dried = item:getModData()[M.DRIED_KEY]
    if dried then return dried end
    return M.isDriedStomach(item) and M.USABLE_HOURS or 0
end

-- The frame takes stomachs: salted ones hang, and dried ones not yet fully dry hang again to finish; raw ones are
-- refused (salt them first).
local function takes(item)
    return M.isSaltedStomach(item) or M.isDriedStomach(item) or M.isStomach(item)
end

-- Why a stomach can't hang here, or nil: raw ("StomachSaltFirst"), spoilt ("StomachSpoilt"), off the frame
-- ("StomachFrameOnly").
function M.dryRefusal(item, hanger)
    if not M.isSaltedStomach(item) and not M.isDriedStomach(item) then return "StomachSaltFirst" end
    if M.driedHours(item) >= M.FULL_HOURS then return "StomachFullyDry" end
    if item:isRotten() or item:isCooked() or item:isBurnt() then return "StomachSpoilt" end
    if hanger and hanger.name ~= "frame" then return "StomachFrameOnly" end
    return nil
end

-- A stomach hung: what it carries over from an earlier hanging, marked on the ledger now.
local function newPiece(item, place, now, ledger)
    ledger = M.fillStomachLedger(ledger or M.getLedger())
    local modData = item:getModData()
    local raw = M.RAW_OF_SALTED[item:getFullType()] or M.RAW_OF_DRIED[item:getFullType()]
    -- Its age less what an earlier take-off added for spoiling (that comes back whole at the next take-off). A dried
    -- one hung again keeps those days as kept (shelf), as its keeping goes on from there.
    local age = math.max(item:getAge() - (modData[M.LOST_AGE_KEY] or 0), 0)
    local shelf = M.isDriedStomach(item) and age or nil
    local piece = { fullType = M.SALTED_STOMACHS[raw], raw = raw, weight = item:getActualWeight(),
        name = item:getDisplayName(), age = age, shelf = shelf, hour = now, place = place,
        strength = M.strengthOf(item), dried = M.driedHours(item), spoiled = modData[M.DRY_SPOILED_KEY] or 0, wet = modData[M.DRY_WET_KEY] or 0,
        slices = modData[M.SLICES_KEY], marks = {} }
    for _, process in ipairs(M.DRY_PROCESSES) do piece.marks[process] = Weather.mark({}, ledger, process) end
    return piece
end

-- The share of keeping lost, and whether that is all of it.
function M.stomachLost(piece)
    local lost = (piece.spoiled or 0) + (piece.wet or 0)
    return lost, lost >= 1
end

function M.stomachFresh(piece)
    return piece.dried < M.FRESH_UNTIL * M.USABLE_HOURS
end

-- Brings a hanging stomach up to now at place (Core's Rack.update); returns whether it dried at all.
-- By a fire (TP Core's Fireside, as the racks' other kinds: user, 2026-12-27, "stomachs feel fire on rack"): each
-- process's rate at the fire's heat. The fire draws the air, so a shut room or a basement dries at an aired room's speed
-- (or its own if faster); the fire's air is dry (no damp, no muggy season); flies as where it stands; no rain indoors.
function M.stomachFireRate(process, celsius, placeWithoutFire)
    if process == "stomachDry" then
        local speed = math.max(M.PLACE_SPEED[placeWithoutFire] or M.PLACE_SPEED.Sheltered, M.PLACE_SPEED.AiredRoom)
        return Weather.curve(M.DRY_TEMPERATURE_POINTS, celsius) * speed
    elseif process == "stomachFlies" then
        return celsius > M.FLY_ABOVE and (M.FLY_SHARE[placeWithoutFire] or 0) or 0
    elseif process == "stomachHeat" then
        return celsius > M.HEAT_ABOVE and 1 or 0
    end
    return 0
end

-- A hanging stomach's rate of a process now: by the fire noted at its last look while its fuel lasts, else its
-- place's (the ledger's).
function M.stomachRate(piece, ledger, process, now)
    now = now or getGameTime():getWorldAgeHours()
    if piece.firePlace and (piece.fireUntil == nil or piece.fireUntil > now) then
        return M.stomachFireRate(process, Fireside.fireC(piece.firePlace, ledger) or 0, piece.placeWithoutFire)
    end
    return ledger[process .. ledgerPlace(piece.place) .. "Rate"] or 0
end

local function updatePiece(piece, place, now, _, ledger, fireside)
    ledger = M.fillStomachLedger(ledger or M.getLedger())
    place = ledgerPlace(place)
    piece.place = place
    local gains = {}
    for _, process in ipairs(M.DRY_PROCESSES) do
        if piece.firePlace then
            -- The stretch since the last look by the fire noted then, the rest at the place without it (Fireside).
            gains[process] = Fireside.catchUp(piece, piece.marks[process], ledger, process, piece.firePlace,
                function(celsius) return M.stomachFireRate(process, celsius, piece.placeWithoutFire) end)
        else
            gains[process] = Weather.catchUp(piece.marks[process], ledger, process, place)
        end
    end
    -- Noted for the next stretch: the fire's place, until its fuel runs out, and where it stands without it.
    piece.firePlace = fireside and fireside.place or nil
    piece.fireUntil = fireside and fireside.untilHour or nil
    piece.placeWithoutFire = fireside and place or nil
    local fresh = M.stomachFresh(piece)
    piece.dried = piece.dried + gains.stomachDry
    piece.spoiled = piece.spoiled + gains.stomachMuggy / M.MUGGY_HOURS
    if fresh then
        piece.spoiled = piece.spoiled + gains.stomachFlies / M.FLY_HOURS
        piece.wet = math.min(piece.wet + gains.stomachWet / M.WET_HOURS * M.WET_DAMAGE, M.DAMAGE_CAP)
    end
    piece.strength = math.max(piece.strength - gains.stomachHeat * M.HEAT_LOSS, 0)
    return gains.stomachDry > 0
end

local function finished(piece)
    local _, rotten = M.stomachLost(piece)
    return piece.dried >= M.FULL_HOURS or rotten
end

function M.stomachProgress(piece)
    local _, rotten = M.stomachLost(piece)
    return math.min(piece.dried / M.FULL_HOURS, 1), rotten
end

-- What keeping a dried stomach has: its fresh and rotten days by how dry it was taken down.
function M.driedKeeping(dried)
    local share = math.min(math.max((dried - M.USABLE_HOURS) / (M.FULL_HOURS - M.USABLE_HOURS), 0), 1)
    return M.KEEP_USABLE[1] + share * (M.KEEP_FULL[1] - M.KEEP_USABLE[1]),
        M.KEEP_USABLE[2] + share * (M.KEEP_FULL[2] - M.KEEP_USABLE[2])
end

-- Its age from what it lost of its keeping (all of it: rotten).
local function lostAge(item, lost)
    if lost >= 1 then return item:getOffAgeMax() end
    return item:getOffAge() * lost
end

-- What a stomach comes down as: dried from USABLE_HOURS (its keeping by how dry, aged since it finished on the
-- frame), else the salted one as it was hung with its drying kept on it. Its strength goes with it.
function M.stomachOutput(piece, now)
    local lost = M.stomachLost(piece)
    local item
    if piece.dried >= M.USABLE_HOURS then
        item = instanceItem(M.DRIED_STOMACHS[piece.raw])
        local fresh, rotten = M.driedKeeping(piece.dried)
        item:setOffAge(fresh)
        item:setOffAgeMax(rotten)
        local waited = piece.doneHour and now and math.max(now - piece.doneHour, 0) / 24 * FluidAgeing.foodRotSpeed() or 0
        local lostDays = lostAge(item, lost)
        item:setAge(lostDays + waited + (piece.shelf or 0))
        local modData = item:getModData()
        modData[M.DRIED_KEY], modData[M.DRY_SPOILED_KEY], modData[M.DRY_WET_KEY] = piece.dried, piece.spoiled, piece.wet
        modData[M.LOST_AGE_KEY] = lostDays
        -- A stomach part cut for rennet (TraditionalPreservationDairyRennet) keeps the slices it had left.
        if piece.slices then M.setSlices(item, piece.slices) end
    else
        item = instanceItem(piece.fullType)
        local modData = item:getModData()
        modData[M.DRIED_KEY], modData[M.DRY_SPOILED_KEY], modData[M.DRY_WET_KEY] = piece.dried, piece.spoiled, piece.wet
        local lostDays = lostAge(item, lost)
        modData[M.LOST_AGE_KEY] = lostDays
        item:setAge(lost >= 1 and item:getOffAgeMax() or (piece.age or 0) + lostDays)
    end
    item:getModData()[M.STRENGTH_KEY] = piece.strength
    return item
end

function M.stomachOutputType(piece)
    if piece.dried >= M.USABLE_HOURS then return M.DRIED_STOMACHS[piece.raw] end
    return piece.fullType
end

-- A hanging stomach's stage on the frame: 0 salted, 1 drying (from half way to usable), 2 dried (usable).
function M.dryingStage(piece)
    if piece.dried >= M.USABLE_HOURS then return 2 end
    if piece.dried >= M.USABLE_HOURS / 2 then return 1 end
    return 0
end

-- A spot's look: its least dry stomach's stage, rotten if any rotted; a calf's and a lamb's apart (group).
local function spotLook(pieces)
    local stage, rotten = 2, false
    for _, piece in ipairs(pieces) do
        local _, lostAll = M.stomachLost(piece)
        rotten = rotten or lostAll
        stage = math.min(stage, M.dryingStage(piece))
    end
    local look = rotten and Tiles.STOMACH_LOOKS - 1 or stage
    return M.STOMACH_ANIMAL[pieces[1].raw] * Tiles.STOMACH_LOOKS + look
end

-- A spot's sprite (Tiles.STOMACH_SPOTS on: by look, then spot, then facing).
function M.stomachSpotSprite(look, slot, faceIndex)
    return Tiles.PREFIX .. (Tiles.STOMACH_SPOTS + (look * Tiles.FRAME_SPOTS + slot - 1) * Tiles.FACE_COUNT + faceIndex)
end

Rack.kind({
    id = M.DRY_KIND,
    owner = "Dairy",
    takes = takes,
    refusal = M.dryRefusal,
    piece = newPiece,
    update = updatePiece,
    finished = finished,
    progress = M.stomachProgress,
    output = M.stomachOutput,
    outputType = M.stomachOutputType,
    group = function(piece) return M.STOMACH_ANIMAL[piece.raw] end,
    spot = spotLook,
    sprite = function(_, look, slot, faceIndex) return M.stomachSpotSprite(look, slot, faceIndex) end,
})
