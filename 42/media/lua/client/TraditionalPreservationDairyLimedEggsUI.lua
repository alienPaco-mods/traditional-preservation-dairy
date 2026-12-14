-- Traditional Preservation (Dairy): eggs kept in limewater on TP Core's Brine Barrel (the barrel's menu and window are
-- Core's BrineBarrelUI). Its words are this mod's for its barrels: Pour In Limewater, Put In Egg, Take Egg, the oldest
-- egg's keeping, frost, and every refusal. No packing or seal (Core's put-in kind). The cells are eggs on their sides
-- (TPCell_Eggs, mock art/egg_barrel_mock.png A).
local BrineBarrelUI = require "TraditionalPreservationCore/BrineBarrelUI"
local BrineBarrel = require "TraditionalPreservationCore/BrineBarrel"
local UI = require "TraditionalPreservationCore/UI"
local InfoWindow = require "TraditionalPreservationCore/InfoWindow"

local M = TraditionalPreservationDairy
local say = UI.say
local KEY = "IGUI_TraditionalPreservationDairy_"
local MENU = "ContextMenu_TraditionalPreservationDairy_"
local EGG_COLOUR, SPOILED_COLOUR = { 0.86, 0.8, 0.66 }, { 0.35, 0.31, 0.24 }
local PATTERN = "media/textures/TPCell_Eggs.png"
local WRONG_COLOUR = { 0.86, 0.35, 0.27 }

local REFUSALS = { Stale = KEY .. "LimedStale", Mouldy = KEY .. "LimedFlat", NotBrine = KEY .. "LimedNotLimewater",
    Covered = KEY .. "LimedCovered", NoBrine = KEY .. "LimedNoLimewater", Full = KEY .. "LimedFull" }

local function refusalText(refusal)
    return say(REFUSALS[refusal] or ("IGUI_TraditionalPreservationCore_Barrel" .. refusal), M.LIMED_FRESH_DAYS)
end

BrineBarrelUI.words({
    putBack = MENU .. "LimedPutIn", putBackHelp = KEY .. "LimedPutInHelp", pourBrine = MENU .. "LimedPour",
    pourHelp = KEY .. "LimedPourHelp", drainBrine = MENU .. "LimedDrain", drainHelp = KEY .. "LimedDrainHelp",
    brineOnly = KEY .. "LimedOnly", infoBrine = KEY .. "LimedInfoLimewater", brineMouldy = KEY .. "LimedTankFlat",
    dropBrine = KEY .. "LimedDropLimewater", brineOverHeads = KEY .. "LimedTankOver",
    stage = KEY .. "LimedStage", help = KEY .. "LimedHelp", note = KEY .. "LimedNote", lore = KEY .. "LimedLore",
    keepsFor = KEY .. "LimedKeepsFor", empty = MENU .. "LimedEmpty",
    refusal = refusalText,
}, M.LIMED_KIND.id)

-- Vanilla's own egg icons.
M.LIMED_ICONS = { ["Base.Egg"] = "Item_Egg", ["Base.WildEggs"] = "Item_WildEggs", ["Base.TurkeyEgg"] = "Item_Egg_Turkey" }
local PRODUCTS = {}
for _, fullType in ipairs(M.LIMED_ORDER) do
    table.insert(PRODUCTS, { which = M.LIMED_EGGS[fullType], fullType = fullType, icon = M.LIMED_ICONS[fullType] })
end

local function contentsText(barrel)
    return say(KEY .. "LimedContents", M.limedLeft(barrel))
end

-- The band: ready (the oldest egg's keeping, or eggs past it), limewater only, spoiled by frost.
local function band(barrel, status)
    local stage = status.stage
    if stage == BrineBarrel.READY then
        if status.flat then
            return getText(KEY .. "LimedStageReady"), say(KEY .. "LimedBandFlatEggs", M.limedLeft(barrel)), InfoWindow.BAND_AT_RISK
        end
        if not status.covered and status.airLeft and status.airLeft < 7 * 24 then
            return getText(KEY .. "LimedStageReady"), say(KEY .. "LimedBandGoingFlat", UI.durationText(status.airLeft)), InfoWindow.BAND_AT_RISK
        end
        if (status.past or 0) > 0 then
            return getText(KEY .. "LimedStageReady"), say(KEY .. "LimedBandPast", status.past), InfoWindow.BAND_AT_RISK
        end
        local text = status.daysLeft and say(KEY .. "LimedBandReady", M.limedLeft(barrel), UI.keepTime(status.daysLeft))
            or say(KEY .. "LimedContents", M.limedLeft(barrel))
        return getText(KEY .. "LimedStageReady"), text, InfoWindow.BAND_WORKING
    elseif stage == BrineBarrel.BRINE then
        if barrel.brineSpoiled then
            return getText(KEY .. "LimedStageBrine"), getText(KEY .. "LimedFlat"), InfoWindow.BAND_AT_RISK
        end
        return getText(KEY .. "LimedStageBrine"), say(KEY .. "LimedBandOnly", string.format("%.1f", status.brine),
            math.min(math.floor(status.brine / M.LIMEWATER_PER_EGG + 1e-6), M.LIMED_MOST)), InfoWindow.BAND_WAITING
    elseif stage == BrineBarrel.SPOILED then
        return getText(KEY .. "LimedStageSpoiled"), getText(KEY .. "LimedBandFrost"), InfoWindow.BAND_AT_RISK
    end
    return getText(KEY .. "LimedStageEmpty"), say(KEY .. "LimedBandEmpty", M.LIMED_MOST), InfoWindow.BAND_IDLE
end

-- The Station block's rows: the keeping's speed here while eggs are in, and the air: covered, flat, or how long
-- uncovered until it is.
local function rows(status)
    local list = {}
    if status.stage == BrineBarrel.READY and status.rate then table.insert(list, { KEY .. "LimedInfoSpeed", UI.percent(status.rate) }) end
    if status.stage == BrineBarrel.READY or status.stage == BrineBarrel.BRINE then
        local air = status.flat and getText(KEY .. "LimedAirFlat") or status.covered and getText(KEY .. "LimedAirCovered")
            or say(KEY .. "LimedAirOpen", UI.durationText(status.airLeft or 0))
        table.insert(list, { KEY .. "LimedInfoAir", air })
    end
    return list
end

-- Eggs dragged onto a ready barrel or one of limewater: fresh ones in, as many as it covers, oldest first.
local function judgePutBack(barrel, items)
    local judged = { take = {}, lines = {} }
    local room, refusal = BrineBarrel.putBackRoom(barrel), nil
    local eggs = {}
    for _, item in ipairs(items) do
        if not M.LIMED_EGGS[item:getFullType()] then
            refusal = refusal or "NotEgg"
        elseif not M.isFreshEgg(item) then
            refusal = refusal or "Stale"
        else
            table.insert(eggs, item)
        end
    end
    table.sort(eggs, function(a, b) return a:getAge() > b:getAge() end)
    for _, item in ipairs(eggs) do
        if #judged.take >= room then refusal = refusal or "Covered" break end
        table.insert(judged.take, item)
    end
    if barrel.brineSpoiled then judged.take, refusal = {}, "Mouldy" end
    if #judged.take > 0 then table.insert(judged.lines, say(KEY .. "LimedDropIn", #judged.take, room)) end
    if refusal then
        judged.refused = refusal == "NotEgg" and getText(KEY .. "LimedDropNotEgg") or refusalText(refusal)
        if #judged.take == 0 then judged.lines = { judged.refused } end
    end
    return judged
end

-- Nothing packs: eggs go in under limewater poured first.
local function judgeDrop()
    return { take = {}, lines = { getText(KEY .. "LimedNoLimewater") } }
end

-- The cells: the eggs' share of a full barrel, in the eggs' pattern; eggs dragged on go in.
local function holding(barrel, drop)
    local stage = BrineBarrel.stage(barrel)
    local eggs = M.limedLeft(barrel)
    local cells = { kind = "cells", name = getText("IGUI_TraditionalPreservationCore_BarrelInfoContents"),
        share = math.min(eggs / M.LIMED_MOST, 1), colour = EGG_COLOUR, parts = { { pattern = PATTERN, weight = 1 } },
        drop = (stage == BrineBarrel.READY or stage == BrineBarrel.BRINE) and drop or nil }
    if stage == BrineBarrel.SPOILED then
        cells.amount, cells.state, cells.stateColour, cells.colour = say(KEY .. "LimedContents", eggs), getText(KEY .. "LimedHoldsCracked"),
            WRONG_COLOUR, SPOILED_COLOUR
        cells.parts = nil
    elseif stage == BrineBarrel.READY then
        cells.amount, cells.state = say(KEY .. "LimedHoldsOf", eggs, M.LIMED_MOST), getText(KEY .. "LimedHoldsUnder")
    else
        cells.amount, cells.state = getText(KEY .. "LimedNothing"), getText(KEY .. "LimedHoldsPourFirst")
    end
    return cells
end

BrineBarrelUI.kind(M.LIMED_KIND.id, {
    packs = function() return {} end,
    products = function() return PRODUCTS end,
    contents = contentsText,
    band = band,
    rows = rows,
    holding = holding,
    judgeDrop = judgeDrop,
    judgePutBack = judgePutBack,
    -- Limewater's clear, faintly milky white; flat, its chalky grey.
    brineColour = { 0.86, 0.9, 0.88 },
    mouldyColour = { 0.62, 0.62, 0.58 },
})
