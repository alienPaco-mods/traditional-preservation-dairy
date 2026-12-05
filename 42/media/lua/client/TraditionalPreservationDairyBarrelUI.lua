-- Traditional Preservation (Dairy): the brined cheese on TP Core's Brine Barrel, its menu rows and its Info window's
-- pieces (mock art/brined_cheese_mock.png; the barrel's menu and window are Core's BrineBarrelUI). Its words are this
-- mod's for its barrels: Pack Firm Curd, Salt and Seal, the ripening, the brine's strength in the cheese's words
-- (too weak, right, too strong), and every refusal. The Brined Cheese's keeping out of the brine in its tooltip.
local BrineBarrelUI = require "TraditionalPreservationCore/BrineBarrelUI"
local BrineBarrel = require "TraditionalPreservationCore/BrineBarrel"
local UI = require "TraditionalPreservationCore/UI"
local InfoWindow = require "TraditionalPreservationCore/InfoWindow"
local PlaceKeepingUI = require "TraditionalPreservationCore/PlaceKeepingUI"
local KeepingTooltip = require "TraditionalPreservationCore/KeepingTooltip"

local M = TraditionalPreservationDairy
local say = UI.say
local KEY = "IGUI_TraditionalPreservationDairy_"
local MENU = "ContextMenu_TraditionalPreservationDairy_"
local CURD_ICON = "media/textures/Item_FirmCurd.png"
local CHEESE_ICON = "media/textures/Item_BrinedCheese.png"
local PATTERN = "media/textures/TPCell_Cheese.png"
local LOAD_COLOUR, SPOILED_COLOUR = { 0.82, 0.8, 0.7 }, { 0.35, 0.31, 0.24 }
local RIGHT_COLOUR, WRONG_COLOUR = { 0.8, 0.8, 0.65 }, { 0.86, 0.35, 0.27 }

local REFUSALS = {
    Sealed = KEY .. "BarrelSealed", Pressed = KEY .. "BarrelPressed", Full = KEY .. "BarrelFull", TooFew = KEY .. "BarrelTooFew",
    NoBrine = KEY .. "BarrelNoBrine", NoSalt = KEY .. "BarrelNoSalt", NoCloth = "IGUI_TraditionalPreservationCore_BarrelNoCloth",
    NoBoard = KEY .. "BarrelNoBoard", NoStone = "IGUI_TraditionalPreservationCore_BarrelNoStone", NoneCarried = KEY .. "BarrelNoneCarried",
    NotReady = "IGUI_TraditionalPreservationCore_BarrelNotReady", Mouldy = "IGUI_TraditionalPreservationCore_BarrelMouldy",
    Covered = "IGUI_TraditionalPreservationCore_BarrelCovered", Stale = KEY .. "BarrelStale",
    NoContainer = "IGUI_TraditionalPreservationCore_BarrelNoContainer", NotBrine = KEY .. "BarrelNotBrine",
    NotPressed = KEY .. "BarrelNotPressed", Fermenting = KEY .. "BarrelRipening", NoStarterBrine = "IGUI_TraditionalPreservationCore_BarrelNoStarter",
    HasStarter = "IGUI_TraditionalPreservationCore_BarrelNoStarter", Drawn = "IGUI_TraditionalPreservationCore_BarrelNoStarter",
}

local function refusalText(refusal, barrel)
    local key = REFUSALS[refusal] or ("IGUI_TraditionalPreservationCore_Barrel" .. refusal)
    return say(key, M.CHEESE_LEAST, BrineBarrel.saltNeeded(barrel), string.format("%.1f",
        math.max(BrineBarrel.brineNeeded(barrel) - (barrel.brine or 0), 0)))
end

BrineBarrelUI.words({
    unpack = MENU .. "BarrelUnpack", compress = MENU .. "BarrelSeal", unsealLid = MENU .. "BarrelLiftLid",
    stage = KEY .. "BarrelStage", help = KEY .. "BarrelHelp", note = KEY .. "BarrelNote",
    compressHelp = KEY .. "BarrelSealHelp", unpackHelp = KEY .. "BarrelUnpackHelp", unsealHelp = KEY .. "BarrelLiftLidHelp",
    brineOverHeads = KEY .. "BarrelBrineOverCheese", noteDrag = KEY .. "BarrelNoteDrag", lore = KEY .. "BarrelLore",
    infoContents = "IGUI_TraditionalPreservationCore_BarrelInfoContents", infoWork = KEY .. "BarrelInfoRipening",
    putBackHelp = KEY .. "BarrelPutBackHelp", pourHelp = KEY .. "BarrelPourHelp", mixHelp = KEY .. "BarrelMixHelp",
    refusal = refusalText,
}, M.CHEESE_KIND.id)

-- What it packs: Firm Curd.
local function packs(barrel)
    return { { label = MENU .. "BarrelPackCurd", fullType = M.FIRM_CURD, icon = CURD_ICON, refusal = M.cheesePackRefusal(barrel),
        room = M.CHEESE_MOST - M.cheeseOccupied(barrel) } }
end

local PRODUCTS = { { which = "cheese", fullType = M.BRINED_CHEESE, icon = CHEESE_ICON } }

local function piecesIn(barrel)
    if barrel.pieces then return M.cheeseOccupied(barrel) end
    return M.cheesePieces(barrel)
end

local function contentsText(barrel)
    return say(KEY .. (barrel.pieces and "BarrelContentsCheese" or "BarrelContentsCurd"), piecesIn(barrel))
end

-- The brine's strength in the cheese's words, and its colour: the tank's line under its amount.
local function strength(barrel)
    local value = BrineBarrel.strength(barrel)
    local band = M.brineBand(value)
    local stage = BrineBarrel.stage(barrel)
    if stage == BrineBarrel.BRINE or (stage == BrineBarrel.READY and barrel.pieces) then
        -- Salted: its strength, and whether it is Brine (Cheese) yet (old brine: the head start).
        local percent = string.format("%.0f%%", value * 2.6)
        local turns = M.brineTurnsIn(barrel)
        local text
        if turns == 0 then
            text = say(KEY .. "BarrelStrengthTurned", percent, getText("Fluid_Name_CheeseBrine"))
        elseif turns then
            text = say(KEY .. "BarrelStrengthTurnsIn", percent, string.format("%.0f", math.max(math.ceil(turns / 24), 1)))
        else
            text = say(KEY .. "BarrelStrengthTurnsRipe", percent, string.format("%.0f", M.BRINE_AGED_HOURS / 24))
        end
        return text, band == "Right" and RIGHT_COLOUR or WRONG_COLOUR
    end
    return say(KEY .. "BarrelStrength" .. band, string.format("%.0f%%", value * 2.6)), band == "Right" and RIGHT_COLOUR or WRONG_COLOUR
end

-- The band: empty, packing (brine too weak or too strong first), too warm, stalled, ripening, ready, spoiled, brine.
local function band(barrel, status)
    local stage = status.stage
    if stage == BrineBarrel.EMPTY then
        return getText(KEY .. "BarrelStageEmpty"), say(KEY .. "BarrelBandEmpty", M.CHEESE_LEAST, M.CHEESE_MOST), InfoWindow.BAND_IDLE
    elseif stage == BrineBarrel.PACKING then
        local pieces = M.cheesePieces(barrel)
        if (barrel.brine or 0) > 0 and M.brineBand(BrineBarrel.strength(barrel)) ~= "Right" then
            return getText(KEY .. "BarrelStagePacking"), getText(KEY .. "BarrelBandBrine" .. M.brineBand(BrineBarrel.strength(barrel))),
                InfoWindow.BAND_AT_RISK
        end
        local need = BrineBarrel.brineNeeded(barrel) - (barrel.brine or 0)
        local text
        if pieces < M.CHEESE_LEAST then
            text = say(KEY .. "BarrelBandPackingFew", pieces, M.CHEESE_LEAST)
        elseif need > 1e-6 then
            text = say(KEY .. "BarrelBandPackingBrine", pieces, string.format("%.1f", need))
        else
            text = say(KEY .. "BarrelBandPacking", pieces, BrineBarrel.saltNeeded(barrel))
        end
        if (barrel.oldBrine or 0) > 0 then text = text .. say(KEY .. "BarrelBandOldBrine", UI.percent(M.oldBrineSpeed(barrel) - 1)) end
        return getText(KEY .. "BarrelStagePacking"), text, InfoWindow.BAND_WAITING
    elseif stage == BrineBarrel.SPOILED then
        return getText(KEY .. "BarrelStageSpoiled"), getText(KEY .. "BarrelBandSpoiled" .. (barrel.spoiledBy or "Old")), InfoWindow.BAND_AT_RISK
    elseif stage == BrineBarrel.BRINE then
        if barrel.brineSpoiled then
            return getText(KEY .. "BarrelStageBrine"), say(KEY .. "BarrelBandBrineMouldy", string.format("%.1f", status.brine)), InfoWindow.BAND_AT_RISK
        end
        return getText(KEY .. "BarrelStageBrine"), say(KEY .. "BarrelBandBrineOnly", string.format("%.1f", status.brine)), InfoWindow.BAND_WAITING
    elseif stage == BrineBarrel.READY then
        if M.cheesePieces(barrel) > 0 then
            local need = BrineBarrel.brineNeeded(barrel) - (barrel.brine or 0)
            local text = need > 1e-6 and say(KEY .. "BarrelBandTopUpBrine", M.cheesePieces(barrel), string.format("%.1f", need))
                or say(KEY .. "BarrelBandTopUp", M.cheesePieces(barrel), BrineBarrel.saltNeeded(barrel))
            return getText(KEY .. "BarrelStageReady"), text, InfoWindow.BAND_WAITING
        end
        if status.ripening and M.cheeseLeft(barrel) == 0 then
            -- Nothing ripe yet: the barrel ripens, as a batch did.
            if status.temperature > M.CHEESE_HOT_C then
                return getText(KEY .. "BarrelBandTooWarm"), say(KEY .. "BarrelBandTooWarmText", string.format("%.0f", status.hotHours), M.CHEESE_HOT_C,
                    M.CHEESE_HOT_HOURS), InfoWindow.BAND_AT_RISK
            end
            if barrel.band == "Weak" then
                return getText(KEY .. "BarrelStageFermenting"), getText(KEY .. "BarrelBandWeakRipening"), InfoWindow.BAND_AT_RISK
            end
            if not status.ripenHoursLeft then
                return getText(KEY .. "BarrelStageFermenting"), getText(KEY .. "BarrelBandStalled"), InfoWindow.BAND_WAITING
            end
            local text = say(KEY .. "BarrelBandRipening", UI.durationText(status.ripenHoursLeft))
            if (barrel.speed or 1) > 1 then text = text .. say(KEY .. "BarrelBandOldBrine", UI.percent(barrel.speed - 1)) end
            return getText(KEY .. "BarrelStageFermenting"), text, InfoWindow.BAND_WORKING
        end
        if status.ripening then
            if status.temperature > M.CHEESE_HOT_C then
                return getText(KEY .. "BarrelBandTooWarm"), say(KEY .. "BarrelBandTooWarmText", string.format("%.0f", status.hotHours), M.CHEESE_HOT_C,
                    M.CHEESE_HOT_HOURS), InfoWindow.BAND_AT_RISK
            end
            local when = status.ripenHoursLeft and UI.durationText(status.ripenHoursLeft) or getText(KEY .. "BarrelBandStalled")
            return getText(KEY .. "BarrelStageReady"), say(KEY .. "BarrelBandReadyRipening", M.cheeseLeft(barrel), status.ripening, when), InfoWindow.BAND_WORKING
        end
        local text = status.daysLeft and say(KEY .. "BarrelBandReady", string.format("%.0f", status.daysLeft)) or getText(KEY .. "BarrelKeepsFrozen")
        return getText(KEY .. "BarrelStageReady"), text, InfoWindow.BAND_WORKING
    end
    if status.temperature > M.CHEESE_HOT_C then
        return getText(KEY .. "BarrelBandTooWarm"), say(KEY .. "BarrelBandTooWarmText", string.format("%.0f", status.hotHours), M.CHEESE_HOT_C, M.CHEESE_HOT_HOURS),
            InfoWindow.BAND_AT_RISK
    end
    if barrel.band == "Weak" then
        return getText(KEY .. "BarrelStageFermenting"), getText(KEY .. "BarrelBandWeakRipening"), InfoWindow.BAND_AT_RISK
    end
    if not status.hoursLeft then
        return getText(KEY .. "BarrelStageFermenting"), getText(KEY .. "BarrelBandStalled"), InfoWindow.BAND_WAITING
    end
    return getText(KEY .. "BarrelStageFermenting"), say(KEY .. "BarrelBandRipening", UI.durationText(status.hoursLeft)), InfoWindow.BAND_WORKING
end

-- The Station block's rows while it ripens: its speed and the hours too warm.
local function rows(status)
    if status.ripening then
        return { { KEY .. "BarrelInfoSpeed", UI.percent(status.ripenRate or 0) },
            { KEY .. "BarrelInfoTooWarm", say(KEY .. "BarrelInfoTooWarmValue", string.format("%.0f", status.hotHours or 0), M.CHEESE_HOT_C, M.CHEESE_HOT_HOURS) } }
    end
    if status.stage ~= BrineBarrel.FERMENTING then return {} end
    return { { KEY .. "BarrelInfoSpeed", UI.percent(status.rate) },
        { KEY .. "BarrelInfoTooWarm", say(KEY .. "BarrelInfoTooWarmValue", string.format("%.0f", status.hotHours), M.CHEESE_HOT_C, M.CHEESE_HOT_HOURS) } }
end

local function cellsShare(pieces)
    return math.min(pieces / M.CHEESE_MOST, 1)
end

-- Firm Curd dragged onto the barrel: as many as it takes, with the first reason one is left out.
local function judgeDrop(barrel, items)
    local judged = { take = {}, lines = {} }
    local pieces, refusal = M.cheeseOccupied(barrel), BrineBarrel.kindRefusal(barrel, M.CHEESE_KIND)
    -- Packing, or a ready barrel's top-up (lid off): the barrel's own refusal, Full counted here as the drag adds.
    local closed = M.cheesePackRefusal(barrel)
    if closed == "Full" then closed = nil end
    for _, item in ipairs(items) do
        local fullType = item:getFullType()
        local why
        if fullType == M.FRESH_CHEESE then why = "FreshCheese"
        elseif fullType ~= M.FIRM_CURD then why = "NotCurd"
        elseif closed then why = closed
        elseif item:isRotten() then why = "Rotten"
        elseif pieces >= M.CHEESE_MOST then why = "Full" end
        if why then
            refusal = refusal or why
        elseif not BrineBarrel.kindRefusal(barrel, M.CHEESE_KIND) then
            table.insert(judged.take, item)
            pieces = pieces + 1
        end
    end
    local Holds = require "TraditionalPreservationCore/Holds"
    judged.cells = Holds.filledCells({ share = cellsShare(pieces) }) - Holds.filledCells({ share = cellsShare(M.cheeseOccupied(barrel)) })
    if #judged.take > 0 then
        table.insert(judged.lines, say(KEY .. "BarrelDropPack", #judged.take))
        judged.pattern = PATTERN
    end
    if refusal then
        local words = { FreshCheese = KEY .. "BarrelDropFreshCheese", NotCurd = KEY .. "BarrelDropNotCurd", Rotten = KEY .. "BarrelDropRotten" }
        judged.refused = words[refusal] and getText(words[refusal]) or refusalText(refusal, barrel)
        if #judged.take == 0 then judged.lines = { judged.refused } end
    end
    return judged
end

-- Brined Cheese dragged onto a ready barrel or one of brine: fresh pieces back under it, as many as it covers.
local function judgePutBack(barrel, items)
    local judged = { take = {}, lines = {} }
    local room, refusal = BrineBarrel.putBackRoom(barrel), nil
    local pieces = {}
    for _, item in ipairs(items) do
        if item:getFullType() ~= M.BRINED_CHEESE then
            refusal = refusal or "NotCheese"
        elseif not M.isFreshBrinedCheese(item) then
            refusal = refusal or "Stale"
        else
            table.insert(pieces, item)
        end
    end
    table.sort(pieces, function(a, b) return a:getAge() > b:getAge() end)
    for _, item in ipairs(pieces) do
        if #judged.take >= room then refusal = refusal or "Covered" break end
        table.insert(judged.take, item)
    end
    if barrel.brineSpoiled then judged.take, refusal = {}, "Mouldy" end
    if #judged.take > 0 then table.insert(judged.lines, say(KEY .. "BarrelDropPutBack", #judged.take, room)) end
    if refusal then
        judged.refused = refusal == "NotCheese" and getText(KEY .. "BarrelDropNotCheese") or refusalText(refusal, barrel)
        if #judged.take == 0 then judged.lines = { judged.refused } end
    end
    return judged
end

-- The cells: the pieces' share of a full barrel, in the cheese's pattern; what is dragged on packs while packing.
local function holding(barrel, drop)
    local stage = BrineBarrel.stage(barrel)
    local pieces = piecesIn(barrel)
    local cells = { kind = "cells", name = getText("IGUI_TraditionalPreservationCore_BarrelInfoContents"), share = cellsShare(pieces),
        colour = LOAD_COLOUR, parts = { { pattern = PATTERN, weight = 1 } },
        drop = (stage == BrineBarrel.EMPTY or stage == BrineBarrel.PACKING or stage == BrineBarrel.READY or stage == BrineBarrel.BRINE) and drop or nil }
    if stage == BrineBarrel.BRINE then
        cells.amount, cells.state, cells.parts = getText(KEY .. "BarrelNothing"), getText(KEY .. "BarrelHoldsBrineOnly"), nil
        return cells
    end
    if stage == BrineBarrel.EMPTY or stage == BrineBarrel.PACKING then
        cells.amount, cells.state = say(KEY .. "BarrelHoldsCurdOf", pieces, M.CHEESE_MOST), getText(KEY .. "BarrelHoldsFirmCurd")
    elseif stage == BrineBarrel.SPOILED then
        cells.amount = say(KEY .. "BarrelHoldsPieces", pieces)
        cells.state, cells.stateColour = getText(KEY .. "BarrelHoldsSpoiled"), WRONG_COLOUR
        cells.parts, cells.colour = nil, SPOILED_COLOUR
    else
        cells.amount = say(KEY .. "BarrelHoldsPieces", pieces)
        cells.state = getText(KEY .. ((stage == BrineBarrel.READY and M.cheeseLeft(barrel) > 0) and "BarrelHoldsBrined" or "BarrelHoldsRipening"))
        if stage == BrineBarrel.READY and M.cheeseLeft(barrel) > 0 and (M.cheeseRipening(barrel) > 0 or M.cheesePieces(barrel) > 0) then
            cells.state = say(KEY .. "BarrelHoldsMixed", M.cheeseLeft(barrel), M.cheeseRipening(barrel) + M.cheesePieces(barrel))
        end
        if barrel.band == "Strong" then cells.under, cells.underColour = getText(KEY .. "BarrelHoldsSalty"), WRONG_COLOUR end
    end
    return cells
end

-- The Working bar while it ripens: slow when too warm or stalled, at risk when the brine is too weak.
local function bar(barrel, status)
    local text = (barrel.speed or 1) > 1 and say(KEY .. "BarrelBarTextOld", UI.percent(status.progress), UI.percent(status.rate), UI.percent(barrel.speed - 1))
        or say(KEY .. "BarrelBarText", UI.percent(status.progress), UI.percent(status.rate))
    return KEY .. "BarrelInfoRipening", text,
        status.temperature > M.CHEESE_HOT_C or not status.hoursLeft or barrel.band == "Weak"
end

BrineBarrelUI.kind(M.CHEESE_KIND.id, {
    packs = packs,
    products = function() return PRODUCTS end,
    contents = contentsText,
    band = band,
    rows = rows,
    holding = holding,
    judgeDrop = judgeDrop,
    judgePutBack = judgePutBack,
    bar = bar,
    strength = strength,
    -- Cheese Brine's Beige and its mould's DarkOliveGreen (the fluids' colours).
    brineColour = { 0.96, 0.96, 0.86 },
    mouldyColour = { 0.33, 0.42, 0.18 },
})

-- Out of the brine: Brined Cheese keeps by place.
PlaceKeepingUI.watch(M.BRINED_KEEPER, M.BRINED_DAYS)
KeepingTooltip.add(M.BRINED_DAYS, function(item) return KeepingTooltip.keeperLines(M.BRINED_KEEPER, item) end)
