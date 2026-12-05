-- Traditional Preservation (Dairy): the Draining Board in the UI (TraditionalPreservationDairyBoard; mock
-- art/draining_board_mock.png, user's go session 86). Its right-click menu: the status, Draining Board Info, Put On (a
-- row a carried bundle), Unwrap Done and Take All; vanilla's fluid rows fill containers from its bucket. Its window: a
-- band (draining, drained), the Station block, Holds (the board as cells, an arrow into the bucket's tank) with the
-- lore beside, the bundles as a piece list, Unwrap Done / Take All / Drain Whey buttons, the notes. A
-- bundle dragged onto the cells goes on; an empty container dragged onto the tank fills from it. Dairy's menu
-- (TraditionalPreservationDairyUI) calls addMenu for each board the click took in.
require "TimedActions/TPDrainingBoard"
local UI = require "TraditionalPreservationCore/UI"
local InfoWindow = require "TraditionalPreservationCore/InfoWindow"
local StationReport = require "TraditionalPreservationCore/StationReport"
local Pour = require "TraditionalPreservationCore/Pour"
local Container = require "TraditionalPreservationCore/Container"
local Fire = require "TraditionalPreservationCore/Fire"

local M = TraditionalPreservationDairy
local say = UI.say
local KEY = "IGUI_TraditionalPreservationDairy_"
local MENU = "ContextMenu_TraditionalPreservationDairy_"
local BOARD_ICON = "media/textures/Item_DrainingBoard.png"
local BOARD_STATION_ICON = "media/textures/TPStation_DrainingBoard.png"
local DRAINING_ICON = "media/textures/Item_FreshCheeseDraining.png"
local CHEESE_ICON = "media/textures/Item_FreshCheese.png"
local FIRM_CURD_ICON = "media/textures/Item_FirmCurd.png"
local POUR_ICON = "Item_MetalBucket"
local TAKE_DONE_ICON = "media/ui/Entity/Icon_Crafted_48x48.png"
local TAKE_ALL_ICON = "media/ui/Entity/Icon_Returned_48x48.png"
local CLOTH_COLOUR, WHEY_COLOUR = { 0.89, 0.85, 0.78 }, { 0.81, 0.82, 0.59 }
local GOOD, DONE = { 0.35, 0.6, 0.3 }, { 0.4, 0.75, 0.35 }

TraditionalPreservationDairyBoardUI = TraditionalPreservationDairyBoardUI or {}
local BoardUI = TraditionalPreservationDairyBoardUI
local BoardWindow -- below the menu

local function now()
    return getGameTime():getWorldAgeHours()
end

local function litresText(ml)
    return UI.litres(ml)
end

-- "45 min", "2 h 40 min".
local function minutesText(hours)
    local minutes = math.max(math.ceil(hours * 60 - 1e-6), 1)
    if minutes < 60 then return say(KEY .. "VatMinutes", tostring(minutes)) end
    return say("IGUI_TraditionalPreservationCore_InfoFuelValue", tostring(math.floor(minutes / 60)), tostring(minutes % 60))
end

-- The board brought up to now (whey into its bucket) and redrawn.
local function look(station)
    if TraditionalPreservationDairyWorld then TraditionalPreservationDairyWorld.refresh(station) end
    return M.boardOf(station)
end

local function wheyMl(station)
    local container = station:getFluidContainer()
    return container and container:getAmount() * 1000 or 0
end

-- The bucket's whey by its stage (Whey (Fresh), Whey (Souring), Soured Whey).
local function wheyName(station)
    local container = station:getFluidContainer()
    local fluid = container and container:getPrimaryFluid()
    return fluid and fluid:getTranslatedName() or getText("Fluid_Name_SweetWhey")
end

local function onBoard(playerObj, station, mode, item, record)
    if item then ISInventoryPaneContextMenu.transferIfNeeded(playerObj, item) end
    if not UI.walkTo(playerObj, station) then return end
    ISTimedActionQueue.add(TPDrainingBoard:new(playerObj, station, mode, item, record))
end

local function carriedBundles(playerObj)
    return UI.findItems(playerObj, function(item)
        return M.isDrainingBundle(item)
    end)
end

-- Empty containers carried, to fill from the bucket.
local function emptyContainers(playerObj)
    return UI.findItems(playerObj, function(item)
        local container = item.getFluidContainer and item:getFluidContainer()
        return container ~= nil and Container.isEmptyVessel(item)
    end)
end

local function onFillFrom(playerObj, station, item)
    ISInventoryPaneContextMenu.transferIfNeeded(playerObj, item)
    if not UI.walkTo(playerObj, station) then return end
    local from, to = station:getFluidContainer(), item:getFluidContainer()
    local litres = math.min(from:getAmount(), to:getCapacity() - to:getAmount())
    if litres > 0.001 then Pour.queue(playerObj, from, to, litres) end
end

local function bundleLabel(item)
    local record = item:getModData()[M.DRAIN_KEY]
    return say(MENU .. "BoardBundle", UI.itemName(item), string.format("%.1f", record.kg))
end

-- Put On: a row a carried bundle, greyed with the reason when the board is full.
local function addPutOnMenu(menu, playerObj, station, board)
    local bundles = carriedBundles(playerObj)
    if #bundles == 0 then return end
    local option = menu:addOption(getText(MENU .. "BoardPutOn"))
    option.iconTexture = getTexture(DRAINING_ICON)
    if M.boardRoom(board) <= 0 then return UI.disable(option, say(KEY .. "BoardFull", tostring(M.BOARD_MOST))) end
    local sub = menu:getNew(menu)
    menu:addSubMenu(option, sub)
    for _, item in ipairs(bundles) do
        local row = sub:addOption(bundleLabel(item), playerObj, onBoard, station, "put", item)
        row.itemForTexture = item
    end
end
BoardUI.addPutOnMenu = addPutOnMenu

local function addFillMenu(menu, playerObj, station)
    if wheyMl(station) <= 0.5 then return end
    local option = menu:addOption(getText(MENU .. "BoardDrainWhey"))
    option.iconTexture = getTexture(POUR_ICON)
    local items = emptyContainers(playerObj)
    if #items == 0 then return UI.disable(option, getText(KEY .. "BoardNoContainer")) end
    local sub = menu:getNew(menu)
    menu:addSubMenu(option, sub)
    for _, item in ipairs(items) do
        local row = sub:addOption(say("ContextMenu_TraditionalPreservationCore_Holds", UI.itemName(item),
            litresText(item:getFluidContainer():getCapacity() * 1000)), playerObj, onFillFrom, station, item)
        row.itemForTexture = item
    end
end

local function statusText(board, station)
    local drained, draining = M.boardCounts(board, now())
    return say(KEY .. "BoardStatus", tostring(#board.bundles), tostring(M.BOARD_MOST), tostring(drained),
        litresText(wheyMl(station)))
end

-- Called by Dairy's menu for each board the click took in.
function BoardUI.addMenu(context, playerObj, station)
    local board = look(station)
    local option = context:addOption(getText("IGUI_CraftingWindow_DrainingBoard"))
    option.iconTexture = getTexture(BOARD_ICON)
    local menu = context:getNew(context)
    context:addSubMenu(option, menu)
    local status = menu:addOption(statusText(board, station))
    status.isDisabled = true
    UI.tooltip(status, getText(KEY .. "BoardHelp"))
    local info = menu:addOption(getText(MENU .. "BoardInfo"), playerObj, BoardWindow.open, station)
    info.iconTexture = getTexture(BOARD_ICON)
    UI.topInfo(context, getText(MENU .. "BoardInfo"), getTexture(BOARD_ICON), playerObj, BoardWindow.open, station)
    addPutOnMenu(menu, playerObj, station, board)
    local drained = M.boardCounts(board, now())
    if drained > 0 then
        local unwrap = menu:addOption(say(MENU .. "BoardUnwrapDone", tostring(drained)), playerObj, onBoard, station, "unwrap")
        unwrap.iconTexture = getTexture(CHEESE_ICON)
    end
    if #board.bundles > 0 then
        local take = menu:addOption(say(MENU .. "BoardTakeAll", tostring(#board.bundles)), playerObj, onBoard, station, "take")
        take.iconTexture = getTexture(DRAINING_ICON)
    end
    addFillMenu(menu, playerObj, station)
end

-- Draining Board Info

BoardWindow = InfoWindow:derive("TraditionalPreservationDairyBoardWindow")
BoardUI.BoardWindow = BoardWindow

function BoardWindow:new(playerObj, station)
    local o = InfoWindow.new(self, playerObj, station)
    o.title = getText("IGUI_CraftingWindow_DrainingBoard")
    return o
end

function BoardWindow.open(playerObj, station)
    InfoWindow.open(BoardWindow, playerObj, station)
end
StationReport.add(BoardWindow, function(isoObject) return M.isBoard(isoObject) and isoObject or nil end)

function BoardWindow:refresh()
    local station, window = self.station, self
    local board = look(station)
    local place = M.placeOf(station)
    local drained = M.boardCounts(board, now())
    self.boardView = { board = board, place = place, placeC = M.placeTemperature(M.getLedger(), place), drained = drained,
        wheyMl = wheyMl(station), wheyName = wheyName(station), targets = #emptyContainers(self.playerObj) }
    self.bundleDrop = self.bundleDrop or { judge = function(items) return window:judgeBundles(items) end,
        drop = function(take) for _, item in ipairs(take) do onBoard(window.playerObj, window.station, "put", item) end end }
    self.fillDrop = self.fillDrop or { judge = function(items) return window:judgeFill(items) end,
        drop = function(take) for _, item in ipairs(take) do onFillFrom(window.playerObj, window.station, item) end end }
    self.rows = self:bundleRows()
end

-- Bundles dragged onto the board: as many as it has room for.
function BoardWindow:judgeBundles(items)
    local room = M.boardRoom(self.boardView.board)
    local take, refused = {}, nil
    for _, item in ipairs(items) do
        if not M.isDrainingBundle(item) then
            refused = refused or getText(KEY .. "BoardTakesBundles")
        elseif #take >= room then
            refused = refused or say(KEY .. "BoardFull", tostring(M.BOARD_MOST))
        else
            table.insert(take, item)
        end
    end
    local lines = { #take > 0 and say(KEY .. "BoardDropPut", tostring(#take)) or refused or getText(KEY .. "BoardTakesBundles") }
    return { take = take, lines = lines, refused = #take < #items and refused or nil }
end

-- Empty containers dragged onto the bucket fill from it.
function BoardWindow:judgeFill(items)
    if self.boardView.wheyMl <= 0.5 then return { take = {}, lines = { getText(KEY .. "BoardNoWhey") } } end
    local take = {}
    for _, item in ipairs(items) do
        local container = item.getFluidContainer and item:getFluidContainer()
        if container and Container.isEmptyVessel(item) then table.insert(take, item) end
    end
    local lines = { #take > 0 and say(KEY .. "BoardDropFill", tostring(#take)) or getText(KEY .. "BoardNoContainer") }
    return { take = take, lines = lines, refused = #take < #items and getText(KEY .. "BoardNoContainer") or nil }
end

-- A row a bundle: its weight now, its draining as a bar, drained in green; a fresh cheese's then goes on as its
-- firming (TraditionalPreservationDairyCurd: Fresh Cheese now, Firm Curd in so long), Firm Curd in green once firm.
function BoardWindow:bundleRows()
    local rows, at = {}, now()
    local place = Fire.placeOf(self.station)
    for _, record in ipairs(self.boardView.board.bundles) do
        local left = M.drainHoursLeft(record, at)
        local share = 1 - left / M.drainHoursOf(record)
        local row = { icon = getTexture(DRAINING_ICON),
            name = say(MENU .. "BoardBundle", M.isFirm(record) and getText(KEY .. "FirmCurdDraining")
                or getItemNameFromFullType(M.cheeseKind(record).bundle), string.format("%.1f", M.curdKgOf(record))),
            share = share, colour = left <= 0 and DONE or GOOD,
            text = left <= 0 and getText(KEY .. "CheeseDrained") or say(KEY .. "BoardDrainingRow", UI.percent(share), minutesText(left)) }
        if left <= 0 and M.firms(record) then
            if M.isFirm(record) then
                row.icon, row.share, row.colour, row.text = getTexture(FIRM_CURD_ICON), 1, DONE, getText(KEY .. "BoardFirmRow")
            else
                local firmLeft = M.firmHoursLeft(record, place)
                row.share, row.colour = M.firmShare(record), GOOD
                row.text = firmLeft and say(KEY .. "BoardFirmingRow", UI.percent(M.firmShare(record)), minutesText(firmLeft))
                    or say(KEY .. "BoardFirmingStalled", UI.percent(M.firmShare(record)))
            end
        end
        -- Its hover: the bundle as it would come off, the loot window's tooltip; its right click: this bundle only.
        local playerObj, station = self.playerObj, self.station
        row.itemKey = record
        row.item = function()
            local bundle = instanceItem(M.cheeseKind(record).bundle)
            bundle:getModData()[M.DRAIN_KEY] = record
            M.weighDraining(bundle, record, now())
            M.nameBundle(bundle, record)
            return bundle
        end
        row.menu = function(context)
            local take = context:addOption(getText(MENU .. "BoardTakeOff"), playerObj, onBoard, station, "takeOne", nil, record)
            take.iconTexture = getTexture(DRAINING_ICON)
            local kind = M.cheeseKind(record)
            local unwrap = context:addOption(getText(kind.unwrap), playerObj, onBoard, station, "unwrapOne", nil, record)
            unwrap.iconTexture = getTexture(M.isFirm(record) and FIRM_CURD_ICON or CHEESE_ICON)
            local drainLeft = M.drainHoursLeft(record, now())
            if drainLeft > 0 then UI.disable(unwrap, say(KEY .. "CheeseDrainLeft", minutesText(drainLeft))) end
        end
        table.insert(rows, row)
    end
    return rows
end

local function boardBand(view)
    local B, count = InfoWindow, #view.board.bundles
    if count == 0 then return "BoardBandEmpty", getText(KEY .. "BoardBandEmptyText"), B.BAND_IDLE end
    if view.drained == count then
        local firm = 0
        for _, record in ipairs(view.board.bundles) do if M.isFirm(record) then firm = firm + 1 end end
        if firm > 0 then return "BoardBandDrained", say(KEY .. "BoardBandFirmText", tostring(count), tostring(firm)), B.BAND_WAITING end
        return "BoardBandDrained", say(KEY .. "BoardBandDrainedText", tostring(count)), B.BAND_WAITING
    end
    return "BoardBandDraining", say(KEY .. "BoardBandDrainingText", tostring(count), tostring(view.drained)), B.BAND_WORKING
end

function BoardWindow:holdings()
    local view = self.boardView
    local count = #view.board.bundles
    return {
        { kind = "cells", name = getText(KEY .. "BoardCells"), cells = M.BOARD_MOST, filled = count, share = count / M.BOARD_MOST,
            colour = CLOTH_COLOUR, amount = say(KEY .. "BoardCount", tostring(count), tostring(M.BOARD_MOST)), arrow = "",
            drop = self.bundleDrop },
        { kind = "tank", name = getText(KEY .. "BoardBucket"), share = view.wheyMl / M.BOARD_ML, colour = WHEY_COLOUR,
            amount = say(KEY .. "TankAmount", litresText(view.wheyMl), litresText(M.BOARD_ML)),
            state = view.wheyMl > 0.5 and view.wheyName or getText("IGUI_TraditionalPreservationCore_InfoNothing"),
            drop = self.fillDrop },
    }
end

function BoardWindow:menuAt(fill, x, y)
    local context = ISContextMenu.get(self.playerObj:getPlayerNum(), x or getMouseX(), y or getMouseY())
    fill(context)
    if #context.options == 0 then context:setVisible(false) end
end

function BoardWindow:boardButtons(y)
    local view, window, playerObj, station = self.boardView, self, self.playerObj, self.station
    local count = #view.board.bundles
    local buttons = {
        { title = say(MENU .. "BoardUnwrapDone", tostring(view.drained)), icon = TAKE_DONE_ICON, enabled = view.drained > 0,
            tooltip = view.drained == 0 and getText(KEY .. "BoardNoneDrained") or nil,
            onClick = function() if view.drained > 0 then onBoard(playerObj, station, "unwrap") end end },
        { title = say(MENU .. "BoardTakeAll", tostring(count)), icon = TAKE_ALL_ICON, enabled = count > 0,
            onClick = function() if count > 0 then onBoard(playerObj, station, "take") end end },
    }
    local canFill = view.wheyMl > 0.5 and view.targets > 0
    table.insert(buttons, { title = getText(MENU .. "BoardDrainWhey"), icon = POUR_ICON, enabled = canFill,
        tooltip = view.wheyMl <= 0.5 and getText(KEY .. "BoardNoWhey") or (view.targets == 0 and getText(KEY .. "BoardNoContainer")) or nil,
        onClick = function(button)
            if not canFill then return end
            window:menuAt(function(c) addFillMenu(c, playerObj, station) end, window:getAbsoluteX() + button.x,
                window:getAbsoluteY() + button.y + button.height)
        end })
    return self:buttonRow(y, buttons)
end

function BoardWindow:render()
    ISCollapsableWindow.render(self)
    if self.isCollapsed or not self.boardView then return end
    local view = self.boardView
    local word, text, look = boardBand(view)
    local y = self:band(getText(KEY .. word), text, look[1], look[2])
    y = self:stationBlock(y, BOARD_STATION_ICON, view.place, view.placeC)
    y = self:section(y, "IGUI_TraditionalPreservationCore_SectionHolds")
    y = self:holds(y, self:holdings(), getText(KEY .. "BoardLore"))
    if #self.rows > 0 then
        y = self:pieceListNamed(y, say(KEY .. "BoardBundles", tostring(#self.rows)), self.rows)
    end
    y = self:boardButtons(y)
    self:drawNotes(y, { getText(KEY .. "BoardNote") })
end

-- A board with bundles on it or whey in its bucket stays where it is (no station moved mid-process).
UI.keepInPlace(function(isoObject)
    if not M.isBoard(isoObject) then return nil end
    local container = isoObject:getFluidContainer()
    if container and not container:isEmpty() then return true end
    local movableData = isoObject:hasModData() and isoObject:getModData().movableData
    local board = movableData and movableData[M.BOARD_KEY]
    return (board ~= nil and board.bundles ~= nil and #board.bundles > 0) or nil
end)
