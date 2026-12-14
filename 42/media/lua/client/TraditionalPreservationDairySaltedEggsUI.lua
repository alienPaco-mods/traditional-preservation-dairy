-- Traditional Preservation (Dairy): salted eggs in strong brine on TP Core's Brine Barrel (the barrel's menu and window
-- are Core's BrineBarrelUI; mock art/egg_barrel_mock.png 4). Its words are this mod's for its barrels: Pour In Brine,
-- Put In Egg, Take Ready, Take All, the brine's strength, frost, and every refusal. The window lists the batches under
-- the buttons (a row a batch: its eggs, the day they went in, its stage's bar; a right click takes from it); the
-- cells are the eggs on their sides (TPCell_Eggs) as the limed eggs'.
require "TraditionalPreservationDairyLimedEggsUI"   -- the eggs' icons (M.LIMED_ICONS)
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
local SALTED_ICON = "media/textures/Item_SaltedEgg.png"
local TAKE_ALL_ICON = "media/ui/Entity/Icon_Returned_48x48.png"
-- A batch's bar by its stage (the mock's).
local STAGE_COLOURS = { Curing = { 0.35, 0.6, 0.3 }, Ready = { 0.35, 0.7, 0.35 }, Overcured = { 0.75, 0.55, 0.2 },
    Deteriorating = { 0.6, 0.3, 0.25 }, Rotten = SPOILED_COLOUR }

local REFUSALS = { Stale = KEY .. "SaltedStale", Weak = KEY .. "SaltedWeak", NotBrine = KEY .. "SaltedNotBrine",
    Covered = KEY .. "SaltedCovered", NoBrine = KEY .. "SaltedNoBrine", Full = KEY .. "SaltedFull" }

local function refusalText(refusal)
    return say(REFUSALS[refusal] or ("IGUI_TraditionalPreservationCore_Barrel" .. refusal), M.SALTED_STRONG)
end

BrineBarrelUI.words({
    putBack = MENU .. "SaltedPutIn", putBackHelp = KEY .. "SaltedPutInHelp", pourBrine = MENU .. "SaltedPour",
    pourHelp = KEY .. "SaltedPourHelp", drainBrine = MENU .. "SaltedDrain", drainHelp = KEY .. "SaltedDrainHelp",
    brineOnly = KEY .. "SaltedOnly", infoBrine = KEY .. "SaltedInfoBrine", dropBrine = KEY .. "SaltedDropBrine",
    brineOverHeads = KEY .. "SaltedTankOver",
    stage = KEY .. "SaltedStage", help = KEY .. "SaltedHelp", note = KEY .. "SaltedNote", lore = KEY .. "SaltedLore",
    keepsFor = KEY .. "SaltedKeepsFor", keepsForever = KEY .. "SaltedKeepsStill", empty = MENU .. "SaltedEmpty",
    refusal = refusalText,
}, M.SALTED_KIND.id)

-- Vanilla's egg icons, and the Salted Egg's for one put back.
local PRODUCTS = {}
for _, fullType in ipairs(M.LIMED_ORDER) do
    table.insert(PRODUCTS, { which = M.LIMED_EGGS[fullType], fullType = fullType, icon = M.LIMED_ICONS[fullType] })
end
table.insert(PRODUCTS, { which = "salted", fullType = M.SALTED_EGG, icon = SALTED_ICON })

local function contentsText(barrel)
    return say(KEY .. "SaltedContents", M.saltedLeft(barrel))
end

-- The brine's strength in words, and its colour: strong, or too weak for fresh eggs.
local function strengthText(barrel)
    if BrineBarrel.strength(barrel) >= M.SALTED_STRONG - 1e-6 then return getText(KEY .. "SaltedStrong"), nil end
    return getText(KEY .. "SaltedWeakWord"), WRONG_COLOUR
end

-- The band: ready (the counts, the soonest ready), brine only, spoiled by frost.
local function band(barrel, status)
    local stage = status.stage
    if stage == BrineBarrel.READY then
        local counts = status.counts
        local ready, curing = counts.Ready or 0, counts.Curing or 0
        local past = (counts.Overcured or 0) + (counts.Deteriorating or 0) + (counts.Rotten or 0)
        local text = say(KEY .. "SaltedBandCounts", ready, curing)
        if status.readyIn then text = text .. " " .. say(KEY .. "SaltedBandReadyIn", UI.keepTime(status.readyIn)) end
        if (counts.Deteriorating or 0) + (counts.Rotten or 0) > 0 then
            return getText(KEY .. "SaltedStageReady"), say(KEY .. "SaltedBandSpoiling", (counts.Deteriorating or 0) + (counts.Rotten or 0)),
                InfoWindow.BAND_AT_RISK
        end
        if past > 0 then text = text .. " " .. say(KEY .. "SaltedBandOvercured", past) end
        return getText(KEY .. "SaltedStageReady"), text, InfoWindow.BAND_WORKING
    elseif stage == BrineBarrel.BRINE then
        return getText(KEY .. "SaltedStageBrine"), say(KEY .. "SaltedBandOnly", string.format("%.1f", status.brine),
            math.min(math.floor(status.brine / M.SALTED_BRINE_PER_EGG + 1e-6), M.SALTED_MOST), strengthText(barrel)),
            BrineBarrel.strength(barrel) >= M.SALTED_STRONG - 1e-6 and InfoWindow.BAND_WAITING or InfoWindow.BAND_AT_RISK
    elseif stage == BrineBarrel.SPOILED then
        return getText(KEY .. "SaltedStageSpoiled"), getText(KEY .. "SaltedBandFrost"), InfoWindow.BAND_AT_RISK
    end
    return getText(KEY .. "SaltedStageEmpty"), say(KEY .. "SaltedBandEmpty", M.SALTED_MOST), InfoWindow.BAND_IDLE
end

-- The Station block's rows: the curing speed here while eggs are in, and the brine's strength.
local function rows(status)
    local list = {}
    if status.stage == BrineBarrel.READY then table.insert(list, { KEY .. "SaltedInfoSpeed", UI.percent(status.rate or 0) }) end
    if status.stage == BrineBarrel.READY or status.stage == BrineBarrel.BRINE then
        local strong = status.strength >= M.SALTED_STRONG - 1e-6
        table.insert(list, { KEY .. "SaltedInfoBrine", getText(strong and KEY .. "SaltedStrong" or KEY .. "SaltedWeakWord") })
    end
    return list
end

-- Eggs dragged onto a ready barrel or one of brine: fresh ones and salted ones in, as many as it covers.
local function judgePutBack(barrel, items)
    local judged = { take = {}, lines = {} }
    local room, refusal = BrineBarrel.putBackRoom(barrel), nil
    for _, item in ipairs(items) do
        if not M.SALTED_KIND.isPortion(item) then
            refusal = refusal or "NotEgg"
        elseif not M.isSaltableEgg(item) then
            refusal = refusal or "Stale"
        elseif M.saltedPutRefusal(barrel, item) then
            refusal = refusal or M.saltedPutRefusal(barrel, item)
        elseif #judged.take >= room then
            refusal = refusal or "Covered"
        else
            table.insert(judged.take, item)
        end
    end
    if #judged.take > 0 then table.insert(judged.lines, say(KEY .. "SaltedDropIn", #judged.take, room)) end
    if refusal then
        judged.refused = refusal == "NotEgg" and getText(KEY .. "SaltedDropNotEgg") or refusalText(refusal)
        if #judged.take == 0 then judged.lines = { judged.refused } end
    end
    return judged
end

local function judgeDrop()
    return { take = {}, lines = { getText(KEY .. "SaltedNoBrine") } }
end

-- The cells: the eggs' share of a full barrel; eggs dragged on go in.
local function holding(barrel, drop)
    local stage = BrineBarrel.stage(barrel)
    local eggs = M.saltedLeft(barrel)
    local cells = { kind = "cells", name = getText("IGUI_TraditionalPreservationCore_BarrelInfoContents"),
        share = math.min(eggs / M.SALTED_MOST, 1), colour = EGG_COLOUR, parts = { { pattern = PATTERN, weight = 1 } },
        drop = (stage == BrineBarrel.READY or stage == BrineBarrel.BRINE) and drop or nil }
    if stage == BrineBarrel.SPOILED then
        cells.amount, cells.state, cells.stateColour, cells.colour = say(KEY .. "SaltedContents", eggs), getText(KEY .. "SaltedHoldsCracked"),
            WRONG_COLOUR, SPOILED_COLOUR
        cells.parts = nil
    elseif stage == BrineBarrel.READY then
        cells.amount, cells.state = say(KEY .. "SaltedHoldsOf", eggs, M.SALTED_MOST), getText(KEY .. "SaltedHoldsIn")
    else
        cells.amount, cells.state = getText(KEY .. "SaltedNothing"), getText(KEY .. "SaltedHoldsPourFirst")
    end
    return cells
end

-- Take Ready (the ready eggs, furthest along first) and Take All (any, furthest along first).
local function takeRows(barrel)
    return {
        { title = say(KEY .. "SaltedTakeReady", M.saltedLeft(barrel, "ready")), which = "ready", left = M.saltedLeft(barrel, "ready"), icon = SALTED_ICON },
        { title = say(KEY .. "SaltedTakeAll", M.saltedLeft(barrel)), which = "all", left = M.saltedLeft(barrel), icon = TAKE_ALL_ICON },
    }
end

-- A batch's bar: its share through its stage, and what it says.
local SHARE_FROM = { Curing = 0, Ready = 1, Overcured = M.READY_UNTIL, Deteriorating = M.OVERCURED_UNTIL }
local function batchBar(batch, rate)
    local stage = M.saltedStage(batch.cure)
    local ends = M.saltedStageEnd(stage)
    local share = ends and (batch.cure - SHARE_FROM[stage]) / (ends - SHARE_FROM[stage]) or 1
    local days = M.batchDaysLeft(batch, rate)
    local text
    if stage == M.SALTED_CURING then
        text = days and say(KEY .. "SaltedBarCuring", UI.percent(batch.cure), UI.keepTime(days)) or say(KEY .. "SaltedBarCuringStill", UI.percent(batch.cure))
    elseif stage == M.SALTED_READY then
        text = days and say(KEY .. "SaltedBarReady", UI.keepTime(days)) or getText(KEY .. "SaltedBarReadyStill")
    else
        text = getText(KEY .. "SaltedBar" .. stage)
    end
    return math.max(math.min(share, 1), 0), text, stage
end

local WARNINGS = { Overcured = KEY .. "SaltedWarnThirst", Deteriorating = KEY .. "SaltedWarnSpoils" }

-- The piece list: a row a batch.
local function pieceRows(barrel, status, take)
    local list = {}
    for _, batch in ipairs(barrel.batches or {}) do
        local share, text, stage = batchBar(batch, status.rate or 0)
        local month = getText("Sandbox_StartMonth_option" .. tostring((batch.month or 0) + 1))
        local name = say(batch.back and KEY .. "SaltedRowBack" or KEY .. "SaltedRow", batch.count,
            getItemNameFromFullType(batch.fullType), (batch.date or 0) + 1, month)
        local id, count = batch.id, batch.count
        local taken = { fullType = batch.fullType, cure = batch.cure, out = batch.out or 0 }
        table.insert(list, {
            icon = getTexture(batch.back and SALTED_ICON or M.LIMED_ICONS[batch.fullType]),
            name = name, warning = WARNINGS[stage] and say(WARNINGS[stage], M.OVERCURED_THIRST) or nil,
            share = share, colour = STAGE_COLOURS[stage], text = text, order = batch.cure,
            item = function() return M.saltedEggOf(taken) end, itemKey = id,
            menu = function(context)
                if BrineBarrel.shut(barrel) then return end
                context:addOption(getText(KEY .. "SaltedRowTakeOne"), nil, function() take(id, 1) end)
                if count > 1 then context:addOption(say(KEY .. "SaltedRowTakeAll", count), nil, function() take(id, count) end) end
            end,
        })
    end
    return list
end

local function pieceLabel(barrel)
    return say(KEY .. "SaltedListLabel", M.saltedLeft(barrel), #(barrel.batches or {}))
end

BrineBarrelUI.kind(M.SALTED_KIND.id, {
    packs = function() return {} end,
    products = function() return PRODUCTS end,
    contents = contentsText,
    band = band,
    rows = rows,
    holding = holding,
    judgeDrop = judgeDrop,
    judgePutBack = judgePutBack,
    takeRows = takeRows,
    pieceRows = pieceRows,
    pieceSection = KEY .. "SaltedSection",
    pieceLabel = pieceLabel,
    strength = strengthText,
    -- Brine's pale sea green, as Core's.
    brineColour = { 0.561, 0.737, 0.545 },
})
