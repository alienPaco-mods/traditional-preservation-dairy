-- Traditional Preservation (Dairy): the pressed hard cheese in the UI (TraditionalPreservationDairyHardCheese; mock
-- art/cheese_press_mock.png, user's go session 91). The Cheese Press's right-click menu: the status, Cheese Press
-- Info, Put In (a row a carried bundle), Take Done, Take All and Drain Whey; vanilla's fluid rows fill containers from
-- its bucket too. Its window: a band (pressing, pressed), the Station block, Holds (the two hoops as cells, an arrow
-- into the bucket's tank) with the lore beside, the bundles as a piece list, Take Done / Take All / Drain Whey buttons,
-- the notes; a bundle dragged onto the cells goes in, an empty container dragged onto the tank fills from it. The items: Cheese (Pressing)'s tooltip, the wheel's
-- (ripening, keeping, too warm) and Salt the Wheel, Cut a Piece and Cut All on its right-click; Hard Cheese and a cut
-- wheel keep by place (HARD_KEEPER), a whole wheel on its own clocks (M.keepWheel). Dairy's menu
-- (TraditionalPreservationDairyUI) calls addMenu for each press the click took in.
require "TimedActions/TPCheesePress"
require "TimedActions/TPCheeseWheel"
local UI = require "TraditionalPreservationCore/UI"
local InfoWindow = require "TraditionalPreservationCore/InfoWindow"
local StationReport = require "TraditionalPreservationCore/StationReport"
local ItemTooltip = require "TraditionalPreservationCore/ItemTooltip"
local FluidAgeing = require "TraditionalPreservationCore/FluidAgeing"
local PlaceKeepingUI = require "TraditionalPreservationCore/PlaceKeepingUI"
local KeepingTooltip = require "TraditionalPreservationCore/KeepingTooltip"
local Action = require "TraditionalPreservationCore/Action"
local Uses = require "TraditionalPreservationCore/Uses"
local Pour = require "TraditionalPreservationCore/Pour"
local Container = require "TraditionalPreservationCore/Container"
local Weather = require "TraditionalPreservationCore/Weather"

local M = TraditionalPreservationDairy
local say = UI.say
local KEY = "IGUI_TraditionalPreservationDairy_"
local MENU = "ContextMenu_TraditionalPreservationDairy_"
local PRESS_ICON = "media/textures/Item_CheesePress.png"
local PRESS_STATION_ICON = "media/textures/TPStation_CheesePress.png"
local PRESSING_ICON = "media/textures/Item_CheesePressing.png"
local GREEN_ICON = "media/textures/Item_GreenCheeseWheel.png"
local WHEEL_ICON = "media/textures/Item_CheeseWheel.png"
local PIECE_ICON = "media/textures/Item_HardCheese.png"
local SALT_ICON = "Item_Salt"
local TAKE_DONE_ICON = "media/ui/Entity/Icon_Crafted_48x48.png"
local TAKE_ALL_ICON = "media/ui/Entity/Icon_Returned_48x48.png"
local POUR_ICON = "Item_MetalBucket"
local CLOTH_COLOUR, WHEY_COLOUR = { 0.89, 0.85, 0.78 }, { 0.81, 0.82, 0.59 }
local GOOD, DONE = { 0.35, 0.6, 0.3 }, { 0.4, 0.75, 0.35 }

TraditionalPreservationDairyPressUI = TraditionalPreservationDairyPressUI or {}
local PressUI = TraditionalPreservationDairyPressUI
local PressWindow -- below the menu

local function now()
    return getGameTime():getWorldAgeHours()
end

-- "45 min", "2 h 40 min".
local function minutesText(hours)
    local minutes = math.max(math.ceil(hours * 60 - 1e-6), 1)
    if minutes < 60 then return say(KEY .. "VatMinutes", tostring(minutes)) end
    return say("IGUI_TraditionalPreservationCore_InfoFuelValue", tostring(math.floor(minutes / 60)), tostring(minutes % 60))
end

-- The milk a cheese came from: "cow's", "sheep's skim".
local function milkText(milk)
    milk = milk or "Cow"
    local skim = milk:sub(-4) == "Skim"
    local text = getText(KEY .. "HardMilk" .. (skim and milk:sub(1, -5) or milk))
    return skim and say(KEY .. "HardMilkSkim", text) or text
end
PressUI.milkText = milkText

local function look(station)
    if TraditionalPreservationDairyWorld then TraditionalPreservationDairyWorld.refresh(station) end
    return M.pressOf(station)
end

local function onPress(playerObj, station, mode, item, record)
    if item then ISInventoryPaneContextMenu.transferIfNeeded(playerObj, item) end
    if not UI.walkTo(playerObj, station) then return end
    ISTimedActionQueue.add(TPCheesePress:new(playerObj, station, mode, item, record))
end

local function wheyMl(station)
    local container = station:getFluidContainer()
    return container and container:getAmount() * 1000 or 0
end

local function wheyName(station)
    local container = station:getFluidContainer()
    local fluid = container and container:getPrimaryFluid()
    return fluid and fluid:getTranslatedName() or getText("Fluid_Name_SweetWhey")
end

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

-- Drain Whey: a row a carried empty container, as the Draining Board's.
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
            UI.litres(item:getFluidContainer():getCapacity() * 1000)), playerObj, onFillFrom, station, item)
        row.itemForTexture = item
    end
end

local function carriedBundles(playerObj)
    return UI.findItems(playerObj, function(item) return M.isPressing(item) end)
end

local function bundleLabel(record)
    return say(MENU .. "PressBundle", getItemNameFromFullType(M.PRESSING), string.format("%.1f", record.kg), milkText(record.milk))
end

-- Put In: a row a carried bundle, greyed with the reason when the press is full or the bundle too big.
local function addPutInMenu(menu, playerObj, station, press)
    local bundles = carriedBundles(playerObj)
    if #bundles == 0 then return end
    local option = menu:addOption(getText(MENU .. "PressPutIn"))
    option.iconTexture = getTexture(PRESSING_ICON)
    if #press.wheels >= M.PRESS_MOST then return UI.disable(option, getText(KEY .. "PressFull")) end
    local sub = menu:getNew(menu)
    menu:addSubMenu(option, sub)
    for _, item in ipairs(bundles) do
        local record = item:getModData()[M.PRESSING_KEY]
        local row = sub:addOption(bundleLabel(record), playerObj, onPress, station, "put", item)
        row.itemForTexture = item
        if M.pressRefusal(press, record) == "TooBig" then
            UI.disable(row, say(KEY .. "PressTooBig", string.format("%.0f", M.HOOP_MOST_KG)))
        end
    end
end

local function statusText(press, station)
    local pressed = M.pressCounts(press, now())
    return say(KEY .. "PressStatus", tostring(#press.wheels), tostring(M.PRESS_MOST), tostring(pressed),
        UI.litres(wheyMl(station)))
end

-- Called by Dairy's menu for each press the click took in.
function PressUI.addMenu(context, playerObj, station)
    local press = look(station)
    local option = context:addOption(getText("IGUI_CraftingWindow_CheesePress"))
    option.iconTexture = getTexture(PRESS_ICON)
    local menu = context:getNew(context)
    context:addSubMenu(option, menu)
    local status = menu:addOption(statusText(press, station))
    status.isDisabled = true
    UI.tooltip(status, getText(KEY .. "PressHelp"))
    local info = menu:addOption(getText(MENU .. "PressInfo"), playerObj, PressWindow.open, station)
    info.iconTexture = getTexture(PRESS_ICON)
    UI.topInfo(context, getText(MENU .. "PressInfo"), getTexture(PRESS_ICON), playerObj, PressWindow.open, station)
    addPutInMenu(menu, playerObj, station, press)
    local pressed = M.pressCounts(press, now())
    if pressed > 0 then
        local done = menu:addOption(say(MENU .. "PressTakeDone", tostring(pressed)), playerObj, onPress, station, "done")
        done.iconTexture = getTexture(GREEN_ICON)
    end
    if #press.wheels > 0 then
        local take = menu:addOption(say(MENU .. "PressTakeAll", tostring(#press.wheels)), playerObj, onPress, station, "take")
        take.iconTexture = getTexture(PRESSING_ICON)
    end
    addFillMenu(menu, playerObj, station)
end

-- Cheese Press Info

PressWindow = InfoWindow:derive("TraditionalPreservationDairyPressWindow")
PressUI.PressWindow = PressWindow

function PressWindow:new(playerObj, station)
    local o = InfoWindow.new(self, playerObj, station)
    o.title = getText("IGUI_CraftingWindow_CheesePress")
    return o
end

function PressWindow.open(playerObj, station)
    InfoWindow.open(PressWindow, playerObj, station)
end
StationReport.add(PressWindow, function(isoObject) return M.isPress(isoObject) and isoObject or nil end)

function PressWindow:refresh()
    local window = self
    local press = look(self.station)
    local place = M.placeOf(self.station)
    self.pressView = { press = press, place = place, placeC = M.placeTemperature(M.getLedger(), place),
        pressed = (M.pressCounts(press, now())), wheyMl = wheyMl(self.station), wheyName = wheyName(self.station),
        targets = #emptyContainers(self.playerObj) }
    self.bundleDrop = self.bundleDrop or { judge = function(items) return window:judgeBundles(items) end,
        drop = function(take) for _, item in ipairs(take) do onPress(window.playerObj, window.station, "put", item) end end }
    self.fillDrop = self.fillDrop or { judge = function(items) return window:judgeFill(items) end,
        drop = function(take) for _, item in ipairs(take) do onFillFrom(window.playerObj, window.station, item) end end }
    self.rows = self:bundleRows()
end

-- Bundles dragged onto the hoops: as many as there is room for, none too big.
function PressWindow:judgeBundles(items)
    local press = self.pressView.press
    local room = M.PRESS_MOST - #press.wheels
    local take, refused = {}, nil
    for _, item in ipairs(items) do
        local record = M.isPressing(item) and item:getModData()[M.PRESSING_KEY] or nil
        if not record then
            refused = refused or getText(KEY .. "PressTakesBundles")
        elseif #take >= room then
            refused = refused or getText(KEY .. "PressFull")
        elseif record.kg > M.HOOP_MOST_KG then
            refused = refused or say(KEY .. "PressTooBig", string.format("%.0f", M.HOOP_MOST_KG))
        else
            table.insert(take, item)
        end
    end
    local lines = { #take > 0 and say(KEY .. "PressDropPut", tostring(#take)) or refused or getText(KEY .. "PressTakesBundles") }
    return { take = take, lines = lines, refused = #take < #items and refused or nil }
end

-- Empty containers dragged onto the bucket fill from it.
function PressWindow:judgeFill(items)
    if self.pressView.wheyMl <= 0.5 then return { take = {}, lines = { getText(KEY .. "BoardNoWhey") } } end
    local take = {}
    for _, item in ipairs(items) do
        local container = item.getFluidContainer and item:getFluidContainer()
        if container and Container.isEmptyVessel(item) then table.insert(take, item) end
    end
    local lines = { #take > 0 and say(KEY .. "BoardDropFill", tostring(#take)) or getText(KEY .. "BoardNoContainer") }
    return { take = take, lines = lines, refused = #take < #items and getText(KEY .. "BoardNoContainer") or nil }
end

-- A row a bundle: its pressing as a bar, pressed in green; hover the bundle's tooltip, right click this one only.
function PressWindow:bundleRows()
    local rows, at, playerObj, station = {}, now(), self.playerObj, self.station
    for _, record in ipairs(self.pressView.press.wheels) do
        local left = M.pressHoursLeft(record, at)
        local share = M.pressedHours(record, at) / M.PRESS_HOURS
        local name = bundleLabel(record)
        if record.tough then name = say(KEY .. "PressRowTough", name) end
        local spoiled = M.pressingSpoiled(record)
        table.insert(rows, {
            icon = getTexture(PRESSING_ICON), name = name, share = math.min(share, 1),
            colour = left <= 0 and DONE or GOOD,
            text = left <= 0 and getText(KEY .. "PressPressed") or say(KEY .. "PressRow", UI.percent(share), minutesText(left)),
            warning = spoiled and getText(KEY .. "PressRowSpoiled") or nil,
            itemKey = record,
            item = function()
                local bundle = instanceItem(M.PRESSING)
                bundle:getModData()[M.PRESSING_KEY] = record
                return bundle
            end,
            menu = function(context)
                local take = context:addOption(getText(MENU .. "PressTakeOut"), playerObj, onPress, station, "takeOne", nil, record)
                take.iconTexture = getTexture(PRESSING_ICON)
                local done = context:addOption(getText(MENU .. "PressTakeWheel"), playerObj, onPress, station, "doneOne", nil, record)
                done.iconTexture = getTexture(GREEN_ICON)
                local pressLeft = M.pressHoursLeft(record, now())
                if pressLeft > 0 then UI.disable(done, say(KEY .. "PressingLeft", minutesText(pressLeft))) end
            end,
        })
    end
    return rows
end

local function pressBand(view)
    local B, count = InfoWindow, #view.press.wheels
    if count == 0 then return "PressBandEmpty", getText(KEY .. "PressBandEmptyText"), B.BAND_IDLE end
    if view.pressed == count then return "PressBandPressed", say(KEY .. "PressBandPressedText", tostring(count)), B.BAND_WAITING end
    return "PressBandPressing", say(KEY .. "PressBandPressingText", tostring(count), tostring(view.pressed)), B.BAND_WORKING
end

function PressWindow:holdings()
    local view = self.pressView
    local count = #view.press.wheels
    return {
        { kind = "cells", name = getText(KEY .. "PressCells"), cells = M.PRESS_MOST, filled = count, share = count / M.PRESS_MOST,
            colour = CLOTH_COLOUR, amount = say(KEY .. "PressCount", tostring(count), tostring(M.PRESS_MOST)), arrow = "",
            drop = self.bundleDrop },
        { kind = "tank", name = getText(KEY .. "BoardBucket"), share = view.wheyMl / M.PRESS_ML, colour = WHEY_COLOUR,
            amount = say(KEY .. "TankAmount", UI.litres(view.wheyMl), UI.litres(M.PRESS_ML)),
            state = view.wheyMl > 0.5 and view.wheyName or getText("IGUI_TraditionalPreservationCore_InfoNothing"),
            drop = self.fillDrop },
    }
end

function PressWindow:menuAt(fill, x, y)
    local context = ISContextMenu.get(self.playerObj:getPlayerNum(), x or getMouseX(), y or getMouseY())
    fill(context)
    if #context.options == 0 then context:setVisible(false) end
end

function PressWindow:pressButtons(y)
    local view, window, playerObj, station = self.pressView, self, self.playerObj, self.station
    local count = #view.press.wheels
    local canFill = view.wheyMl > 0.5 and view.targets > 0
    return self:buttonRow(y, {
        { title = say(MENU .. "PressTakeDone", tostring(view.pressed)), icon = TAKE_DONE_ICON, enabled = view.pressed > 0,
            tooltip = view.pressed == 0 and getText(KEY .. "PressNoneDone") or nil,
            onClick = function() if view.pressed > 0 then onPress(playerObj, station, "done") end end },
        { title = say(MENU .. "PressTakeAll", tostring(count)), icon = TAKE_ALL_ICON, enabled = count > 0,
            onClick = function() if count > 0 then onPress(playerObj, station, "take") end end },
        { title = getText(MENU .. "BoardDrainWhey"), icon = POUR_ICON, enabled = canFill,
            tooltip = view.wheyMl <= 0.5 and getText(KEY .. "BoardNoWhey") or (view.targets == 0 and getText(KEY .. "BoardNoContainer")) or nil,
            onClick = function(button)
                if not canFill then return end
                window:menuAt(function(c) addFillMenu(c, playerObj, station) end, window:getAbsoluteX() + button.x,
                    window:getAbsoluteY() + button.y + button.height)
            end },
    })
end

function PressWindow:render()
    ISCollapsableWindow.render(self)
    if self.isCollapsed or not self.pressView then return end
    local view = self.pressView
    local word, text, look = pressBand(view)
    local y = self:band(getText(KEY .. word), text, look[1], look[2])
    y = self:stationBlock(y, PRESS_STATION_ICON, view.place, view.placeC)
    y = self:section(y, "IGUI_TraditionalPreservationCore_SectionHolds")
    y = self:holds(y, self:holdings(), getText(KEY .. "PressLore"))
    if #self.rows > 0 then
        y = self:pieceListNamed(y, say(KEY .. "PressWheels", tostring(#self.rows)), self.rows)
    end
    y = self:pressButtons(y)
    self:drawNotes(y, { getText(KEY .. "PressNote") })
end

-- A press with wheels in it or whey in its bucket stays where it is (no station moved mid-process).
UI.keepInPlace(function(isoObject)
    if not M.isPress(isoObject) then return nil end
    local container = isoObject:getFluidContainer()
    if container and not container:isEmpty() then return true end
    local movableData = isoObject:hasModData() and isoObject:getModData().movableData
    local press = movableData and movableData[M.PRESS_KEY]
    return (press ~= nil and press.wheels ~= nil and #press.wheels > 0) or nil
end)

-- The items

ItemTooltip.add(function(item)
    if not M.isPressing(item) then return nil end
    local record = M.lookPressing(item, now())
    local lines = { say(KEY .. "PressingKg", string.format("%.1f", record.kg), milkText(record.milk)) }
    local left = M.pressHoursLeft(record, now())
    table.insert(lines, left > 0 and say(KEY .. "PressingLeft", minutesText(left)) or getText(KEY .. "PressingDone"))
    table.insert(lines, getText(KEY .. (M.pressingSpoiled(record) and "PressingSpoiled" or "PressingUnsalted")))
    if record.tough then table.insert(lines, say(KEY .. "WheelTough", tostring(M.TOUGH_UNHAPPY))) end
    return table.concat(lines, "\n")
end)

-- A whole wheel: unsalted, ripening (young in, then mature in), too warm; its keeping as KeepingTooltip's lines.
ItemTooltip.add(function(item)
    if not M.isWheel(item) then return nil end
    local wheel = M.keepWheel(item)
    local place = FluidAgeing.placeOfItem(item)
    local lines = { say(KEY .. "WheelKg", string.format("%.1f", M.wheelKg(wheel)), milkText(wheel.milk)) }
    if not wheel.salted then
        table.insert(lines, say(KEY .. "WheelUnsalted", tostring(M.saltUses(wheel))))
    elseif M.isSpoiled(wheel) then
        table.insert(lines, getText(KEY .. "WheelSpoiled"))
    else
        local young, mature = M.ripenHoursLeft(wheel, place)
        if not young then
            table.insert(lines, getText(KEY .. "WheelStalled"))
        elseif young > 0 then
            table.insert(lines, say(KEY .. "WheelYoungIn", UI.durationText(young)))
            table.insert(lines, getText(KEY .. "WheelTooGreen"))
        elseif mature > 0 then
            table.insert(lines, say(KEY .. "WheelMatureIn", UI.durationText(mature)))
        else
            table.insert(lines, getText(KEY .. "WheelMature"))
        end
        if young and young <= 0 then
            table.insert(lines, say(KEY .. "WheelPieces", tostring(#M.pieceShares(M.wheelKg(wheel)))))
        end
        table.insert(lines, say(KEY .. "WheelHot", UI.degrees(M.WHEEL_HOT_C), string.format("%.0f", wheel.hot and wheel.hot.age or 0),
            tostring(M.WHEEL_HOT_HOURS)))
    end
    if wheel.tough then table.insert(lines, say(KEY .. "WheelTough", tostring(M.TOUGH_UNHAPPY))) end
    return table.concat(lines, "\n")
end)

-- A cut wheel and a piece: what they are, mature or tough.
ItemTooltip.add(function(item)
    local fullType = item:getFullType()
    if fullType == M.CHEESE_WHEEL_CUT then
        local wheel = item:getModData()[M.WHEEL_KEY]
        if not wheel then return nil end
        local lines = { say(KEY .. "WheelCutLeft", string.format("%.2f", wheel.left or 0), milkText(wheel.milk),
            tostring(#M.pieceShares(wheel.left or 0))) }
        table.insert(lines, getText(KEY .. (wheel.mature and "WheelMature" or "WheelYoung")))
        if wheel.tough then table.insert(lines, say(KEY .. "WheelTough", tostring(M.TOUGH_UNHAPPY))) end
        return table.concat(lines, "\n")
    end
    if fullType ~= M.HARD_CHEESE then return nil end
    local hard = item:getModData()[M.HARD_KEY]
    if not hard then return nil end
    local lines = { say(KEY .. "HardPiece", milkText(hard.milk), getText(KEY .. (hard.mature and "HardMature" or "HardYoung"))) }
    if hard.tough then table.insert(lines, say(KEY .. "WheelTough", tostring(M.TOUGH_UNHAPPY))) end
    return table.concat(lines, "\n")
end)

-- The whole wheel's keeping, in KeepingTooltip's words from its own clock.
KeepingTooltip.add({ [M.CHEESE_WHEEL] = true }, function(item)
    local wheel = item:getModData()[M.WHEEL_KEY]
    if not wheel or M.isSpoiled(wheel) then return nil end
    local place = FluidAgeing.placeOfItem(item) or Weather.DEFAULT_PLACE
    local kind = wheel.salted and M.WHEEL_KEEP or M.WHEEL_UNSALTED
    local celsius = place == FluidAgeing.FRIDGE and FluidAgeing.FRIDGE_C
        or (place ~= FluidAgeing.FREEZER and M.placeTemperature(M.HARD_KEEPER.ledger(), place) or nil)
    local rate = celsius and kind.rate(celsius) * (kind.speed and kind.speed() or 1) or 0
    local age, fresh, rotten = item:getAge(), item:getOffAge(), item:getOffAgeMax()
    local function days(d) return rate > 0 and d / rate or math.huge end
    local forecast = { place = place, celsius = celsius, rate = rate }
    if age < fresh then
        forecast.stale, forecast.rotten = days(fresh - age), days(rotten - age)
    elseif age < rotten then
        forecast.rotten = days(rotten - age)
    end
    return KeepingTooltip.forecastLines(forecast)
end)
KeepingTooltip.add(M.HARD_DAYS, function(item) return KeepingTooltip.keeperLines(M.HARD_KEEPER, item) end)
PlaceKeepingUI.watch(M.HARD_KEEPER, M.HARD_DAYS)
PlaceKeepingUI.watch({ keep = function(item) return M.keepWheel(item) end }, { [M.CHEESE_WHEEL] = true })
PlaceKeepingUI.watch({ keep = function(item) return M.lookPressing(item) end }, { [M.PRESSING] = true })

local function onWheel(playerObj, item, mode)
    ISInventoryPaneContextMenu.transferIfNeeded(playerObj, item)
    ISTimedActionQueue.add(TPCheeseWheel:new(playerObj, item, mode))
end

local CUT_REFUSALS = { NoKnife = "WheelCutNoKnife", Unsalted = "WheelCutUnsalted", Rotten = "WheelCutRotten",
    NoRecord = "WheelNoRecord" }

-- Salt the Wheel on an unsalted wheel; Cut a Piece and Cut All on a ripe one (greyed with the reason before).
Events.OnFillInventoryObjectContextMenu.Add(function(playerNum, context, items)
    local item = UI.firstSelected(items, function(it) return M.isWheel(it) or M.isCutWheel(it) end)
    if not item then return end
    local playerObj = getSpecificPlayer(playerNum)
    local wheel = M.isWheel(item) and M.keepWheel(item) or item:getModData()[M.WHEEL_KEY]
    if M.isWheel(item) and not wheel.salted then
        local uses = M.saltUses(wheel)
        local salt = context:addOption(say(MENU .. "SaltWheel", tostring(uses)), playerObj, onWheel, item, "salt")
        salt.iconTexture = getTexture(SALT_ICON)
        local refusal = M.saltRefusal(item, Uses.count(playerObj, ItemTag.SALT))
        if refusal == "NoSalt" then
            UI.disable(salt, say(KEY .. "WheelNoSalt", tostring(uses)))
        elseif refusal then
            UI.disable(salt, getText(KEY .. "WheelCutRotten"))
        else
            UI.tooltip(salt, getText(KEY .. "WheelSaltHelp"))
        end
        return
    end
    local refusal = M.cutRefusal(item, Action.hasTool(playerObj, M.CUT_TAG))
    local pieces = #M.pieceShares(M.cheeseKgOf(item))
    local one = context:addOption(getText(MENU .. "CutPiece"), playerObj, onWheel, item, "cut")
    one.iconTexture = getTexture(PIECE_ICON)
    local all = context:addOption(say(MENU .. "CutAll", tostring(pieces)), playerObj, onWheel, item, "cutAll")
    all.iconTexture = getTexture(PIECE_ICON)
    if refusal then
        local why
        if refusal == "Green" then
            local young = M.ripenHoursLeft(wheel, (FluidAgeing.placeOfItem(item)))
            why = young and say(KEY .. "WheelCutGreen", UI.durationText(young)) or getText(KEY .. "WheelTooGreen")
        else
            why = getText(KEY .. (CUT_REFUSALS[refusal] or "WheelNoRecord"))
        end
        UI.disable(one, why)
        UI.disable(all, why)
    end
end)
