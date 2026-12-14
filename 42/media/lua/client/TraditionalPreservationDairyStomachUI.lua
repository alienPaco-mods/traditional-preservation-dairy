-- Traditional Preservation (Dairy): the stomach's words on TP Core's Salting Tub (its menu and window are Core's
-- SaltingTubUI), and its rennet strength in the tooltip (TraditionalPreservationDairyStomach.lua). The words are
-- the stomach kind's and its start row's own, so they hold beside Fish & Meat's.
local SaltingTubUI = require "TraditionalPreservationCore/SaltingTubUI"
local CoreRackUI = require "TraditionalPreservationCore/RackUI"
local Rack = require "TraditionalPreservationCore/Rack"
local InfoWindow = require "TraditionalPreservationCore/InfoWindow"
local Weather = require "TraditionalPreservationCore/Weather"
local Fireside = require "TraditionalPreservationCore/Fireside"
local ItemTooltip = require "TraditionalPreservationCore/ItemTooltip"
local KeepingTooltip = require "TraditionalPreservationCore/KeepingTooltip"
local FluidAgeing = require "TraditionalPreservationCore/FluidAgeing"
local UI = require "TraditionalPreservationCore/UI"
local M = TraditionalPreservationDairy

local KEY = "IGUI_TraditionalPreservationDairy_"
local MENU = "ContextMenu_TraditionalPreservationDairy_"

SaltingTubUI.kindWords(M.STOMACH_KIND, {
    holdsName = KEY .. "TubHoldsName_stomach", holdsCount = KEY .. "TubHoldsCount_stomach",
    contents = KEY .. "TubContents_stomach", lore = KEY .. "TubLore_stomach",
})
SaltingTubUI.kindWords(M.SALT_STOMACH, {
    start = MENU .. "TubStart_saltStomach", button = KEY .. "TubButtonStart_saltStomach",
    startHelp = KEY .. "TubStartHelp_saltStomach", bar = KEY .. "InfoSaltStomach",
})
SaltingTubUI.refusalWords({ StomachSpoilt = KEY .. "TubStomachSpoilt", StomachCornOnly = KEY .. "TubStomachCornOnly",
    NoCure = KEY .. "TubStomachNoCure" })
-- With Fish & Meat on, Corn the Meat's hover names the stomach among what takes it only.
SaltingTubUI.kindWords("corn", { startHelp = KEY .. "TubStartHelp_cornWithStomach" })

-- Any stomach's rennet strength (raw, salted or dried), by the age of the animal it came from; how far a salted or
-- dried one has dried (days at full speed), so a half-dry one tells from a fully dry one off the frame; and how long
-- it keeps at vanilla's pace (Core's sandbox Keeping in item tooltips hides that line).
local function wholeDays(hours)
    return tostring(math.floor(hours / 24 + 1e-6))
end

local function dryingLine(item)
    local dried = M.driedHours(item)
    if M.isSaltedStomach(item) then
        if dried <= 0 then return nil end
        return UI.say(KEY .. "StomachDriedToUsable", wholeDays(dried), wholeDays(M.USABLE_HOURS))
    end
    if dried >= M.FULL_HOURS then return getText(KEY .. "StomachFullyDry") end
    return UI.say(KEY .. "StomachDriedToFull", wholeDays(dried), wholeDays(M.FULL_HOURS))
end

local function keepingLine(item)
    if not KeepingTooltip.shown() or item:isRotten() then return nil end
    local speed = math.max(FluidAgeing.foodRotSpeed(), 1e-6)
    local age = item:getAge()
    if age < item:getOffAge() then
        return UI.say(KEY .. "StomachKeepsFresh", KeepingTooltip.days((item:getOffAge() - age) / speed),
            KeepingTooltip.days((item:getOffAgeMax() - age) / speed))
    end
    return UI.say(KEY .. "StomachKeepsStale", KeepingTooltip.days((item:getOffAgeMax() - age) / speed))
end

ItemTooltip.add(function(item)
    if not item.getFullType then return nil end
    if not (M.isStomach(item) or M.isSaltedStomach(item) or M.isDriedStomach(item)) then return nil end
    local lines = { UI.say(KEY .. "StomachStrength", UI.percent(M.strengthOf(item))) }
    local drying = not M.isStomach(item) and dryingLine(item) or nil
    if drying then table.insert(lines, drying) end
    if M.isDriedStomach(item) then
        table.insert(lines, UI.say(KEY .. "StomachSlices", tostring(M.slicesLeft(item)), tostring(M.slicesOf(item))))
    end
    local keeping = keepingLine(item)
    if keeping then table.insert(lines, keeping) end
    return table.concat(lines, "\n")
end)

-- Drying on TP Core's Drying Frame: the stomachs' part of its menu and window (Core's RackUI).

local DONE_COLOUR, ROTTEN_COLOUR = { 0.35, 0.7, 0.35 }, { 0.6, 0.3, 0.25 }
local GOOD_COLOUR, SLOW_COLOUR = { 0.35, 0.6, 0.3 }, { 0.75, 0.55, 0.2 }
local LOAD_COLOUR = { 0.59, 0.51, 0.39 }
local REFUSALS = { StomachSaltFirst = KEY .. "DrySaltFirst", StomachSpoilt = KEY .. "DrySpoilt",
    StomachFrameOnly = KEY .. "DryFrameOnly", StomachFullyDry = KEY .. "DryFullyDry" }

local function ledgerNow()
    return M.fillStomachLedger(M.getLedger())
end

-- What holds a hanging stomach back now, a word each, at its place: rotting flies or rain while fresh, a muggy
-- season, heat on its rennet, or nothing drying it.
local function warningOf(piece, ledger)
    local function rate(process) return M.stomachRate(piece, ledger, process) end
    if M.stomachFresh(piece) and rate("stomachFlies") > 0 then return getText(KEY .. "DryWarnFlies"), true end
    if rate("stomachMuggy") > 0 then return getText(KEY .. "DryWarnMuggy"), true end
    if M.stomachFresh(piece) and rate("stomachWet") > 0 then return getText(KEY .. "DryWarnWet"), true end
    if rate("stomachHeat") > 0 then return getText(KEY .. "DryWarnHeat"), true end
    if rate("stomachDry") <= 0 then return getText(KEY .. "DryWarnStopped"), false, true end
    return nil
end

-- Hours until it is usable, then until it is fully dry, at its place's speed now; nil when nothing dries it.
local function hoursLeft(piece, ledger)
    local speed = M.stomachRate(piece, ledger, "stomachDry")
    if speed <= 0 then return nil end
    local target = piece.dried < M.USABLE_HOURS and M.USABLE_HOURS or M.FULL_HOURS
    return math.max(target - piece.dried, 0) / speed
end

local function iconOfType(fullType)
    local script = getScriptManager():FindItem(fullType)
    return script and script:getNormalTexture()
end

-- One list row for a hanging stomach (TP Core's PieceList row), under its own tab: its share of fully dry (the bar's)
-- with the time left, as the rack's rows.
local function stomachRow(piece, ledger)
    local share, rotten = M.stomachProgress(piece)
    local row = { name = piece.name, tab = getText(KEY .. "DryTab"), tabOrder = 50, share = share,
        colour = GOOD_COLOUR, icon = iconOfType(M.stomachOutputType(piece)) }
    row.warning, row.spoiling, row.stopped = warningOf(piece, ledger)
    local left = hoursLeft(piece, ledger)
    if rotten then
        row.text, row.colour, row.spoiling, row.warning = getText(KEY .. "DryRotten"), ROTTEN_COLOUR, true, nil
    elseif piece.dried >= M.FULL_HOURS then
        row.text, row.colour, row.warning = getText(KEY .. "DryFull"), DONE_COLOUR, nil
    elseif piece.dried >= M.USABLE_HOURS then
        row.name = getItemNameFromFullType(M.stomachOutputType(piece))
        row.text = left and UI.say(KEY .. "DryFullIn", UI.percent(share), UI.shortDuration(left))
            or UI.say(KEY .. "DryUsable", UI.percent(share))
        row.colour = DONE_COLOUR
    else
        row.text = left and UI.say(KEY .. "DryUsableIn", UI.percent(share), UI.shortDuration(left)) or UI.percent(share)
        if row.stopped then row.colour = SLOW_COLOUR end
    end
    return row
end

-- The band, the worst first: empty, a stomach spoiling or rotted, all fully dry, all stopped, else drying.
local function band(rows)
    local count, spoiling, done, stopped = #rows, 0, 0, 0
    for _, row in ipairs(rows) do
        if row.spoiling then spoiling = spoiling + 1 end
        if row.colour == DONE_COLOUR then done = done + 1 end
        if row.stopped then stopped = stopped + 1 end
    end
    if count == 0 then return { KEY .. "DryBandEmpty", getText(KEY .. "DryBandEmptyText"), InfoWindow.BAND_IDLE } end
    if spoiling > 0 then
        return { KEY .. "DryBandSpoiling", UI.say(KEY .. "DryBandSpoilingText", tostring(spoiling), tostring(count)), InfoWindow.BAND_AT_RISK }
    end
    if stopped == count then return { KEY .. "DryBandStopped", getText(KEY .. "DryBandStoppedText"), InfoWindow.BAND_WAITING } end
    return { KEY .. "DryBandDrying", UI.say(KEY .. "DryBandDryingText", tostring(done), tostring(count)), InfoWindow.BAND_WORKING }
end

-- The load as cells, the whole rack's (its other kinds counted in on Core's own rack).
local function holding(rack, hanger)
    local limits = Rack.LIMITS[hanger.name]
    local count, weight = Rack.count(rack), Rack.weight(rack)
    return { kind = "cells", name = getText(KEY .. "DryLoad"),
        amount = UI.say(KEY .. "DryLoadWeight", string.format("%.1f", weight), tostring(limits.total)),
        state = UI.say(KEY .. "DryLoadPieces", tostring(count), tostring(limits.pieces)),
        share = math.max(count / limits.pieces, weight / limits.total), colour = LOAD_COLOUR }
end

-- Why Take Done is greyed: nothing hangs, or when the first will be fully dry (or that none dries now).
local function waitText(rack)
    if #(rack.pieces or {}) == 0 then return getText(KEY .. "DryNothing") end
    local ledger, soonest = ledgerNow(), nil
    for _, piece in ipairs(rack.pieces) do
        local speed = M.stomachRate(piece, ledger, "stomachDry")
        local left = speed > 0 and math.max(M.FULL_HOURS - piece.dried, 0) / speed or nil
        if left and (not soonest or left < soonest) then soonest = left end
    end
    return soonest and UI.say(KEY .. "DryNoneFull", UI.durationText(soonest)) or getText(KEY .. "DryNoneFullStopped")
end

local function view(station, rack, place)
    local ledger = ledgerNow()
    local hanger = Rack.hangerOf(station)
    local rows = {}
    for _, piece in ipairs(rack.pieces or {}) do
        local row = stomachRow(piece, ledger)
        row.pieceId = piece.id
        table.insert(rows, row)
    end
    local ledgerPlace = M.stomachLedgerPlace(place)
    local stationRows = {}
    if M.OUTSIDE_AIR[ledgerPlace] then
        table.insert(stationRows, { KEY .. "DryHumidity", UI.percent(ledger.humidity or 0) })
    end
    -- Flies by the fire noted on the rack (TP Core's rack.fireside), else the place's.
    local fireside = rack.fireside
    local flies = fireside and fireside.place
        and M.stomachFireRate("stomachFlies", Fireside.fireC(fireside.place, ledger) or 0, ledgerPlace)
        or ledger["stomachFlies" .. ledgerPlace .. "Rate"] or 0
    table.insert(stationRows, { KEY .. "DryFlies", getText(KEY .. (flies > 0 and "DryFliesAbout" or "DryFliesNone")) })
    local notes = { getText(KEY .. "DryNoteDrag"), getText(KEY .. "DryNoteTake") }
    return { band = band(rows), place = place, temperature = Weather.placeTemperature(ledger, ledgerPlace),
        stationRows = stationRows, holding = holding(rack, hanger), pieces = rows, notes = notes,
        doneIds = Rack.pieceIds(rack, true), allIds = Rack.pieceIds(rack), waitText = waitText(rack),
        doneIcon = CoreRackUI.firstDoneIcon(rack) }
end

-- The carried stomachs, salted or raw (raw ones show, refused: salt them first).
local function carried(item)
    return instanceof(item, "Food") and (M.isSaltedStomach(item) or M.isDriedStomach(item) or M.isStomach(item))
end

local function refusalText(word)
    return getText(REFUSALS[word] or (KEY .. word))
end

-- The Hang Stomachs submenu: a row a kind carried, the lightest first so the most fit.
local function hangGroups(rack, hanger, place, playerObj)
    local items = UI.findItems(playerObj, carried)
    if #items == 0 then return {} end
    local byName, names = {}, {}
    for _, item in ipairs(items) do
        local name = UI.itemName(item)
        if not byName[name] then
            byName[name] = {}
            table.insert(names, name)
        end
        table.insert(byName[name], item)
    end
    table.sort(names)
    local limits = Rack.LIMITS[hanger.name]
    local count, weight = Rack.count(rack), Rack.weight(rack)
    local rows, open, firstRefusal = {}, false, nil
    for _, name in ipairs(names) do
        local takes, refusal = {}, nil
        for _, item in ipairs(byName[name]) do
            local why = M.dryRefusal(item, hanger)
            if why then refusal = refusal or refusalText(why) else table.insert(takes, item) end
        end
        table.sort(takes, function(a, b) return a:getActualWeight() < b:getActualWeight() end)
        local fits, fitWeight = {}, weight
        for _, item in ipairs(takes) do
            if count + #fits >= limits.pieces or fitWeight + item:getActualWeight() > limits.total then break end
            table.insert(fits, item)
            fitWeight = fitWeight + item:getActualWeight()
        end
        local row = { label = name, icon = byName[name][1]:getTexture(), pieces = #fits > 0 and fits or takes,
            room = #fits, refusal = #takes == 0 and refusal or nil, noRoom = getText(KEY .. "DryFull_Rack"),
            help = getText(KEY .. "DryHangHelp") }
        if row.refusal then firstRefusal = firstRefusal or row.refusal else open = true end
        table.insert(rows, row)
    end
    return { { group = M.DRY_KIND, label = getText(MENU .. "RackHang_stomach"), rows = rows,
        refusal = not open and firstRefusal or nil } }
end

-- A drag onto the frame's cells: the salted stomachs it would hang, the lightest first, by the menu's rules.
local function dropJudge(rack, hanger, place, items)
    local limits = Rack.LIMITS[hanger.name]
    local count, weight = Rack.count(rack), Rack.weight(rack)
    local takes, refused = {}, nil
    for _, item in ipairs(items) do
        local why = M.dryRefusal(item, hanger)
        if why then refused = refused or refusalText(why) else table.insert(takes, item) end
    end
    table.sort(takes, function(a, b) return a:getActualWeight() < b:getActualWeight() end)
    local take, takeWeight = {}, weight
    for _, item in ipairs(takes) do
        if count + #take >= limits.pieces or takeWeight + item:getActualWeight() > limits.total then
            refused = refused or getText(KEY .. "DryFull_Rack")
            break
        end
        table.insert(take, item)
        takeWeight = takeWeight + item:getActualWeight()
    end
    if #take == 0 then return { take = take, lines = { refused or getText(KEY .. "DryFull_Rack") }, refused = refused, cells = 0 } end
    local Holds = require "TraditionalPreservationCore/Holds"
    local function share(c, w) return math.max(c / limits.pieces, w / limits.total) end
    return { take = take, lines = { UI.say(KEY .. "DryDropHang", tostring(#take), tostring(#items)) },
        refused = #take < #items and refused or nil,
        cells = Holds.filledCells({ share = share(count + #take, takeWeight) }) - Holds.filledCells({ share = share(count, weight) }) }
end

CoreRackUI.kind(M.DRY_KIND, { view = view, hangGroups = hangGroups, dropJudge = dropJudge, waitText = waitText })

TraditionalPreservationDairyStomachUI = { view = view, hangGroups = hangGroups, dropJudge = dropJudge, waitText = waitText,
    row = stomachRow }
