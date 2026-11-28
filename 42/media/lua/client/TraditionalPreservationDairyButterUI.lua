-- Traditional Preservation (Dairy): the butter balance's stations in the UI: the churn's right-click menu and Churn
-- Info (TraditionalPreservationDairyChurn; art/churn_info_mock.png, user 2026-11-28), and Setting Pan Info
-- (TraditionalPreservationDairyCream; art/setting_pan_info_mock.png, user 2026-11-28; the pan's menu is Dairy's UI file's). The menu: the churn's state, Churn
-- Butter (all its cream, one Butter a timed action), Pour Off (into an empty container carried) and Churn Info. The
-- window: a band with the state, the Station block, the tank (cream, then buttermilk) with lore beside it, Churn Butter
-- and Pour Off as buttons, the notes. Cream dragged onto the tank pours in with vanilla's pour. Pouring in and out is
-- vanilla's too (the churn is a fluid container). Dairy's menu (TraditionalPreservationDairyUI) calls addMenu for a
-- churn, and PanWindow.open and addPourOffOption for a Setting Pan.
require "TimedActions/TPChurnButter"
local UI = require "TraditionalPreservationCore/UI"
local InfoWindow = require "TraditionalPreservationCore/InfoWindow"
local StationReport = require "TraditionalPreservationCore/StationReport"
local FluidAgeing = require "TraditionalPreservationCore/FluidAgeing"
local Pour = require "TraditionalPreservationCore/Pour"
local Wrap = require "TraditionalPreservationCore/Wrap"

local M = TraditionalPreservationDairy
local say = UI.say
local KEY = "IGUI_TraditionalPreservationDairy_"
local CHURN_ICON = "media/textures/Item_Churn.png"
local CHURN_STATION_ICON = "media/textures/TPStation_Churn.png"
local BUTTER_ICON = "Item_Butter"
local POUR_ICON = "Item_MetalBucket"
local CREAM_COLOUR, BUTTERMILK_COLOUR = { 0.94, 0.87, 0.66 }, { 0.81, 0.86, 0.91 }
local ROTTEN_COLOUR = { 0.76, 0.72, 0.5 }
local DIM = { 0.47, 0.47, 0.47 }
local REFUSALS = { NoCream = KEY .. "ChurnNoCream", TooLittle = KEY .. "ChurnTooLittle", Rotten = KEY .. "ChurnRotten",
    Mixed = KEY .. "ChurnMixed", Buttermilk = KEY .. "ChurnPourOffFirst" }

-- Vanilla's churn bucket out of the Build menu: hidden (needs learning, nothing teaches it), the menu still lists it
-- with a book under the sandbox's See not learnt recipes, and debug's know-all builds it. The one wrap of
-- ISBuildPanel:refreshList (TP Core's Wrap), the only place the menu's list is filled: while vanilla's runs, the
-- panel's logic is a stand-in passing every call on, its getAllBuildableRecipes without that recipe.
Wrap.method("ISBuildPanel", "refreshList", function(vanilla, self, ...)
    local logic, hidden = self.logic, M.vanillaChurnBuild
    if not logic or not hidden then return vanilla(self, ...) end
    self.logic = setmetatable({}, { __index = function(_, key)
        if key == "getAllBuildableRecipes" then
            return function()
                local list = logic:getAllBuildableRecipes()
                list:remove(hidden)
                return list
            end
        end
        -- A Java object gives only methods (whatever type Kahlua reports them as): each called on the real logic.
        local method = logic[key]
        if method == nil then return nil end
        return function(_, ...) return method(logic, ...) end
    end })
    local ok, result = pcall(vanilla, self, ...)
    self.logic = logic
    if not ok then error(result) end
    return result
end)

TraditionalPreservationDairyButterUI = TraditionalPreservationDairyButterUI or {}
local ButterUI = TraditionalPreservationDairyButterUI
local ChurnWindow, PanWindow -- below the menus

local function now()
    return getGameTime():getWorldAgeHours()
end

local litresText = UI.litres

-- The churn brought up to now: what it holds and its state.
local function look(station)
    if TraditionalPreservationDairyWorld and TraditionalPreservationDairyWorld.updateChurn then
        TraditionalPreservationDairyWorld.updateChurn(station)
    else
        M.fitChurn(station:getFluidContainer())
    end
    local held = M.churnContents(station:getFluidContainer())
    return held, M.churnState(held)
end

-- The churning the player is at on this churn, from their queue: { done, count } or nil.
local function churning(playerObj, station)
    local queue = ISTimedActionQueue.getTimedActionQueue(playerObj)
    for _, action in ipairs(queue and queue.queue or {}) do
        if action.Type == "TPChurnButter" and action.station == station then
            return { done = action.index - 1, count = action.count }
        end
    end
    return nil
end

-- The state's line ("Cream: 4.5 L, 3 Butters").
local function statusText(held, state)
    if state == "Cream" then
        local plan = M.churnPlan(held.cream, false)
        if not plan then return say(KEY .. "ChurnStatusLittle", litresText(held.cream * 1000)) end
        return say(KEY .. "ChurnStatusCream", litresText(held.cream * 1000), tostring(#plan))
    end
    if state == "Begun" then return say(KEY .. "ChurnStatusBegun", litresText(held.cream * 1000)) end
    if state == "Buttermilk" then return say(KEY .. "ChurnStatusButtermilk", litresText(held.buttermilk * 1000)) end
    return getText(KEY .. "ChurnStatus" .. state)
end

-- Churn Butter: every Butter of the plan queued after a walk to the churn.
local function onChurn(playerObj, station)
    local plan = M.churnRefusal(M.churnContents(station:getFluidContainer()))
    if not plan or not UI.walkTo(playerObj, station) then return end
    for index, share in ipairs(plan) do
        ISTimedActionQueue.add(TPChurnButter:new(playerObj, station, share, index, #plan))
    end
end

-- Pour Off into an empty container carried: as much as it holds (a churn's or a Setting Pan's fluid).
local function onPourOff(playerObj, station, item)
    ISInventoryPaneContextMenu.transferIfNeeded(playerObj, item)
    if not UI.walkTo(playerObj, station) then return end
    local source = station:getFluidContainer()
    Pour.queue(playerObj, source, item:getFluidContainer(), math.min(source:getAmount(), item:getFluidContainer():getCapacity()))
end

-- Empty a churn or a Setting Pan of what has gone off: vanilla's emptying, after a walk to it.
local function onEmpty(playerObj, station)
    if not UI.walkTo(playerObj, station) then return end
    ISTimedActionQueue.add(ISFluidEmptyAction:new(playerObj, station:getFluidContainer()))
end

-- The Empty row, for what has gone off: in place of Pour Off.
local function addEmptyOption(menu, playerObj, station)
    local option = menu:addOption(getText("Fluid_Empty"), playerObj, onEmpty, station)
    option.iconTexture = getTexture(POUR_ICON)
    return option
end

-- The empty containers carried, biggest first.
local function emptyContainers(playerObj)
    local items = UI.findItems(playerObj, function(item) return M.isEmptyContainer(item) and item:getFluidContainer():canPlayerEmpty() end)
    table.sort(items, function(a, b) return a:getFluidContainer():getCapacity() > b:getFluidContainer():getCapacity() end)
    return items
end

-- The Churn Butter row: its count, greyed with the reason.
local function addChurnOption(menu, playerObj, station, held)
    local plan, why = M.churnRefusal(held)
    local option = menu:addOption(plan and say("ContextMenu_TraditionalPreservationDairy_ChurnButterCount", tostring(#plan))
        or getText("ContextMenu_TraditionalPreservationDairy_ChurnButter"), playerObj, onChurn, station)
    option.iconTexture = getTexture(BUTTER_ICON)
    if not plan then UI.disable(option, getText(REFUSALS[why])) end
    return option
end

-- The Pour Off row of a churn or a Setting Pan: a submenu of the empty containers carried.
local function addPourOffOption(menu, playerObj, station)
    if M.allRotten(station:getFluidContainer()) then return addEmptyOption(menu, playerObj, station) end
    local option = menu:addOption(getText("ContextMenu_TraditionalPreservationDairy_PourOff"))
    option.iconTexture = getTexture(POUR_ICON)
    local total = station:getFluidContainer() and station:getFluidContainer():getAmount() or 0
    if total <= 0.001 then return UI.disable(option, getText(KEY .. "PourOffEmpty")) end
    local targets = emptyContainers(playerObj)
    if #targets == 0 then return UI.disable(option, getText(KEY .. "ChurnNoContainer")) end
    local sub = menu:getNew(menu)
    menu:addSubMenu(option, sub)
    for _, item in ipairs(targets) do
        local litres = math.min(total, item:getFluidContainer():getCapacity())
        local row = sub:addOption(say("ContextMenu_TraditionalPreservationDairy_PourOffInto", UI.itemName(item), litresText(litres * 1000)),
            playerObj, onPourOff, station, item)
        row.itemForTexture = item
    end
    return option
end
ButterUI.addPourOffOption = addPourOffOption

-- Called by Dairy's menu for each churn the click took in.
function ButterUI.addMenu(context, playerObj, station)
    local held, state = look(station)
    local option = context:addOption(getText("IGUI_CraftingWindow_Churn"))
    option.iconTexture = getTexture(CHURN_ICON)
    local menu = context:getNew(context)
    context:addSubMenu(option, menu)
    local status = menu:addOption(statusText(held, state))
    status.isDisabled = true
    UI.tooltip(status, getText(KEY .. "ChurnHelp"))
    local infoOption = menu:addOption(getText("ContextMenu_TraditionalPreservationDairy_ChurnInfo"), playerObj, ChurnWindow.open, station)
    infoOption.iconTexture = getTexture(CHURN_ICON)
    UI.topInfo(context, getText("ContextMenu_TraditionalPreservationDairy_ChurnInfo"), getTexture(CHURN_ICON), playerObj, ChurnWindow.open, station)
    addChurnOption(menu, playerObj, station, held)
    addPourOffOption(menu, playerObj, station)
end

-- Churn Info (art/churn_info_mock.png).
ChurnWindow = InfoWindow:derive("TraditionalPreservationDairyChurnWindow")
ButterUI.ChurnWindow = ChurnWindow

function ChurnWindow:new(playerObj, station)
    local o = InfoWindow.new(self, playerObj, station)
    o.title = getText("IGUI_CraftingWindow_Churn")
    return o
end

function ChurnWindow.open(playerObj, station)
    InfoWindow.open(ChurnWindow, playerObj, station)
end
StationReport.add(ChurnWindow, function(isoObject) return M.isChurn(isoObject) and isoObject or nil end)

function ChurnWindow:refresh()
    local station, window = self.station, self
    local held, state = look(station)
    local place = M.placeOf(station)
    self.churnView = { held = held, state = state, place = place, container = station:getFluidContainer(), placeC = M.placeTemperature(M.getLedger(), place),
        churning = churning(self.playerObj, station), forecast = FluidAgeing.forecast(station, now()),
        targets = #emptyContainers(self.playerObj) }
    self.creamDrop = self.creamDrop or { judge = function(items) return window:judgeCream(items) end,
        drop = function(take) window:dropCream(take) end }
end

-- Cream dragged onto the tank: each container all of cream, as much as there is room for; nothing while buttermilk is
-- in the churn.
function ChurnWindow:judgeCream(items)
    local held = self.churnView.held
    if held.buttermilk > 0.001 then return { take = {}, lines = { getText(KEY .. "ChurnPourOffFirst") } } end
    local room = M.CHURN_CAPACITY - held.total
    local take, poured, refused = {}, 0, nil
    for _, item in ipairs(items) do
        local container = item.getFluidContainer and item:getFluidContainer()
        local cream = container and M.churnContents(container)
        local why
        if not cream or cream.cream <= 0.001 or math.abs(cream.cream - cream.total) > 0.001 then
            why = getText(KEY .. "ChurnTakesCream")
        elseif poured >= room - 0.001 then
            why = getText(KEY .. "ChurnFull")
        else
            poured = poured + math.min(cream.cream, room - poured)
            table.insert(take, item)
        end
        if why then refused = refused or why end
    end
    local lines = { #take > 0 and say(KEY .. "ChurnPourIn", litresText(poured * 1000), tostring(#take)) or refused
        or getText(KEY .. "ChurnTakesCream") }
    return { take = take, lines = lines, refused = #take < #items and refused or nil, adds = poured / M.CHURN_CAPACITY }
end

function ChurnWindow:dropCream(take)
    local playerObj, station = self.playerObj, self.station
    for _, item in ipairs(take) do ISInventoryPaneContextMenu.transferIfNeeded(playerObj, item) end
    if not UI.walkTo(playerObj, station) then return end
    local target = station:getFluidContainer()
    local room = M.CHURN_CAPACITY - target:getAmount()
    for _, item in ipairs(take) do
        local litres = math.min(item:getFluidContainer():getAmount(), room)
        if litres <= 0.001 then break end
        Pour.queue(playerObj, item:getFluidContainer(), target, litres)
        room = room - litres
    end
end

-- A menu at the mouse filled by fill(context), under a button.
function ChurnWindow:menuAt(fill, x, y)
    local context = ISContextMenu.get(self.playerObj:getPlayerNum(), x or getMouseX(), y or getMouseY())
    fill(context)
    if #context.options == 0 then context:setVisible(false) end
end

-- The band: the churn's state at a glance.
local function churnBand(churnView)
    local held, state, B = churnView.held, churnView.state, InfoWindow
    if churnView.churning then
        return "ChurnBandChurning", say(KEY .. "ChurnBandChurningText", tostring(churnView.churning.done + 1),
            tostring(churnView.churning.count)), B.BAND_WORKING
    end
    if state == "Empty" then return "ChurnBandEmpty", getText(KEY .. "ChurnBandEmptyText"), B.BAND_IDLE end
    if state == "Cream" then
        local plan = M.churnPlan(held.cream, false)
        if not plan then return "ChurnBandWaiting", say(KEY .. "ChurnBandLittleText", litresText(held.cream * 1000)), B.BAND_WAITING end
        return "ChurnBandReady", say(KEY .. "ChurnBandReadyText", litresText(held.cream * 1000), tostring(#plan)), B.BAND_WORKING
    end
    if state == "Begun" then return "ChurnBandReady", say(KEY .. "ChurnBandBegunText", litresText(held.cream * 1000)), B.BAND_WAITING end
    if state == "Buttermilk" then
        return "ChurnBandPourOff", say(KEY .. "ChurnBandPourOffText", litresText(held.buttermilk * 1000)), B.BAND_WAITING
    end
    return "ChurnBandPourOut", getText(KEY .. "ChurnBand" .. state .. "Text"), B.BAND_AT_RISK
end

-- The state line under the tank: how long it keeps where it stands (the milk clock).
local function keepingText(forecast)
    if not forecast or not forecast.spoil then return nil end
    if forecast.turn then return say(KEY .. "ChurnSoursIn", UI.shortDuration(forecast.turn * 24)) end
    if forecast.spoil == math.huge then return nil end
    return say(KEY .. "ChurnOffIn", UI.shortDuration(forecast.spoil * 24))
end

-- The tank: cream, then buttermilk, named by what is most of it.
function ChurnWindow:churnTank()
    local churnView = self.churnView
    local held, state = churnView.held, churnView.state
    local tank = { kind = "tank", share = held.total / M.CHURN_CAPACITY, drop = self.creamDrop,
        amount = say(KEY .. "TankAmount", litresText(held.total * 1000), litresText(M.CHURN_CAPACITY * 1000)) }
    if state == "Empty" then
        tank.name, tank.colour, tank.state = getText(KEY .. "ChurnTankContents"), CREAM_COLOUR, getText(KEY .. "ChurnDragHere")
        return tank
    end
    if state == "Rotten" or state == "Mixed" then
        local primary = churnView.container and churnView.container:getPrimaryFluid()
        tank.name, tank.colour = primary and primary:getDisplayName() or getText(KEY .. "ChurnTankContents"), ROTTEN_COLOUR
        return tank
    end
    -- Named by what is most of it, as the game names that fluid ("Buttermilk (Soured)").
    local primary = churnView.container and churnView.container:getPrimaryFluid()
    local named = primary and primary:getDisplayName()
    if held.cream >= held.buttermilk then
        tank.name, tank.colour = named or getText(KEY .. "ChurnTankCream"), CREAM_COLOUR
    else
        tank.name, tank.colour = named or getText(KEY .. "ChurnTankButtermilk"), BUTTERMILK_COLOUR
    end
    if churnView.churning then
        tank.state = getText(KEY .. "ChurnTankChurning")
        tank.working = { speed = 1, foam = 0 }
    else
        tank.state = keepingText(churnView.forecast)
    end
    return tank
end

function ChurnWindow:holdings()
    return { self:churnTank() }
end

-- Churn Butter and Pour Off, greyed with their reasons.
function ChurnWindow:churnButtons(y)
    local churnView, window = self.churnView, self
    local playerObj, station = self.playerObj, self.station
    local held = churnView.held
    local plan, why = M.churnRefusal(held)
    local busy = churnView.churning ~= nil
    local buttons = {}
    table.insert(buttons, { title = plan and say(KEY .. "ButtonChurnButter", tostring(#plan)) or getText("ContextMenu_TraditionalPreservationDairy_ChurnButter"),
        icon = BUTTER_ICON, enabled = plan ~= nil and not busy,
        tooltip = (not plan and getText(REFUSALS[why])) or nil,
        onClick = function() if plan and not busy then onChurn(playerObj, station) end end })
    if M.allRotten(churnView.container) then
        table.insert(buttons, { title = getText("Fluid_Empty"), icon = POUR_ICON, enabled = not busy,
            onClick = function() if not busy then onEmpty(playerObj, station) end end })
        return self:buttonRow(y, buttons)
    end
    local canPour = held.total > 0.001 and churnView.targets > 0 and not busy
    table.insert(buttons, { title = getText("ContextMenu_TraditionalPreservationDairy_PourOff"), icon = POUR_ICON, enabled = canPour,
        tooltip = (held.total > 0.001 and churnView.targets == 0) and getText(KEY .. "ChurnNoContainer") or nil,
        onClick = function(button)
            if not canPour then return end
            window:menuAt(function(c) addPourOffOption(c, playerObj, station) end, window:getAbsoluteX() + button.x,
                window:getAbsoluteY() + button.y + button.height)
        end })
    return self:buttonRow(y, buttons)
end

local function churnNotes(churnView)
    local state = churnView.state
    if churnView.churning then return { getText(KEY .. "ChurnNoteChurning") } end
    return { getText(KEY .. "ChurnNote" .. state) }
end

-- The Station block's own row: what the churn takes now.
local function churnRows(churnView)
    local takes = churnView.held.buttermilk > 0.001 and getText(KEY .. "ChurnTakesNothing")
        or say(KEY .. "ChurnTakesValue", litresText(M.CHURN_CREAM_LITRES * 1000), litresText(M.CHURN_CAPACITY * 1000))
    return { { KEY .. "ChurnTakes", takes } }
end

function ChurnWindow:render()
    ISCollapsableWindow.render(self)
    if self.isCollapsed or not self.churnView then return end
    local churnView = self.churnView
    local word, text, look = churnBand(churnView)
    local y = self:band(getText(KEY .. word), text, look[1], look[2])
    y = self:stationBlock(y, CHURN_STATION_ICON, churnView.place, churnView.placeC, churnRows(churnView))
    y = self:section(y, "IGUI_TraditionalPreservationCore_SectionHolds")
    y = self:holds(y, self:holdings(), getText(KEY .. "ChurnLore"))
    y = self:churnButtons(y)
    self:drawNotes(y, churnNotes(churnView))
end

-- Setting Pan Info (art/setting_pan_info_mock.png, user 2026-11-28): a band with the pan's state (empty, setting with
-- the hours to go, risen with the cream to skim, skimmed), the Station block with the cream share, the milk as a tank
-- (the cream a band of layers on top once risen) with the lore beside it, Skim the Cream and Pour Off as buttons.
-- Raw milk dragged onto the tank pours in with vanilla's pour.
local PAN_STATION_ICON = "media/textures/TPStation_SettingPan.png"
local SKIM_ICON = "media/textures/Item_SettingPan.png"
local MILK_COLOUR, SKIM_COLOUR = { 0.93, 0.92, 0.87 }, { 0.84, 0.87, 0.89 }
local CREAM_LAYERS = 5

PanWindow = InfoWindow:derive("TraditionalPreservationDairyPanWindow")
ButterUI.PanWindow = PanWindow

function PanWindow:new(playerObj, station)
    local o = InfoWindow.new(self, playerObj, station)
    o.title = getText("IGUI_CraftingWindow_SettingPan")
    return o
end

function PanWindow.open(playerObj, station)
    InfoWindow.open(PanWindow, playerObj, station)
end
StationReport.add(PanWindow, function(isoObject) return M.isSettingPan(isoObject) and isoObject or nil end)

-- True if a container holds skim milk (the pan after skimming).
local function holdsSkim(container)
    for _, skim in pairs(M.SKIM_OF) do
        local fluid = Fluid.Get(skim)
        if fluid and container:getSpecificFluidAmount(fluid) > 0 then return true end
    end
    return false
end

function PanWindow:refresh()
    local station, window = self.station, self
    if TraditionalPreservationDairyWorld and TraditionalPreservationDairyWorld.updatePan then
        TraditionalPreservationDairyWorld.updatePan(station)
    end
    local container = station:getFluidContainer()
    local place = M.placeOf(station)
    local view = { container = container, litres = container and container:getAmount() or 0,
        capacity = container and container:getCapacity() or 5, place = place,
        placeC = M.placeTemperature(M.getLedger(), place), keeping = FluidAgeing.forecast(station, now()) }
    local DairyUI = TraditionalPreservationDairyUI
    if DairyUI and DairyUI.skimCheck then
        view.cream, view.skimReason, view.targets = DairyUI.skimCheck(self.playerObj, station)
    end
    if view.litres <= 0.001 then
        view.state = "Empty"
    elseif M.allRotten(container) then
        view.state = "Rotten"
    elseif view.cream then
        view.state = view.cream.risen and "Risen" or "Setting"
    elseif holdsSkim(container) then
        view.state = "Skimmed"
    else
        view.state = "NoCream"
    end
    self.panView = view
    self.milkDrop = self.milkDrop or { judge = function(items) return window:judgeMilk(items) end,
        drop = function(take) window:dropMilk(take) end }
end

-- Raw milk dragged onto the tank: each container all of raw whole milk, as much as there is room for; only into an
-- empty pan or one setting raw milk (a pour starts its 24 hours again).
function PanWindow:judgeMilk(items)
    local view = self.panView
    if view.state ~= "Empty" and view.state ~= "Setting" and view.state ~= "Risen" then
        return { take = {}, lines = { getText(KEY .. "PanPourOffFirst") } }
    end
    local room = view.capacity - view.litres
    local take, poured, refused = {}, 0, nil
    for _, item in ipairs(items) do
        local container = item.getFluidContainer and item:getFluidContainer()
        local why
        if not container or not M.wholeMilkIn(container) then
            why = getText(KEY .. "PanTakesMilk")
        elseif poured >= room - 0.001 then
            why = getText(KEY .. "PanFull")
        else
            poured = poured + math.min(container:getAmount(), room - poured)
            table.insert(take, item)
        end
        if why then refused = refused or why end
    end
    local lines = { #take > 0 and say(KEY .. "PanPourIn", litresText(poured * 1000), tostring(#take)) or refused
        or getText(KEY .. "PanTakesMilk") }
    if #take > 0 and view.litres > 0.001 then table.insert(lines, getText(KEY .. "PanStartsAgain")) end
    return { take = take, lines = lines, refused = #take < #items and refused or nil, adds = poured / view.capacity }
end

function PanWindow:dropMilk(take)
    local playerObj, station = self.playerObj, self.station
    for _, item in ipairs(take) do ISInventoryPaneContextMenu.transferIfNeeded(playerObj, item) end
    if not UI.walkTo(playerObj, station) then return end
    local target = station:getFluidContainer()
    local room = target:getCapacity() - target:getAmount()
    for _, item in ipairs(take) do
        local litres = math.min(item:getFluidContainer():getAmount(), room)
        if litres <= 0.001 then break end
        Pour.queue(playerObj, item:getFluidContainer(), target, litres)
        room = room - litres
    end
end

function PanWindow:menuAt(fill, x, y)
    local context = ISContextMenu.get(self.playerObj:getPlayerNum(), x or getMouseX(), y or getMouseY())
    fill(context)
    if #context.options == 0 then context:setVisible(false) end
end

local function panBand(view)
    local B = InfoWindow
    if view.state == "Empty" then return "PanBandEmpty", getText(KEY .. "PanBandEmptyText"), B.BAND_IDLE end
    if view.state == "Setting" then
        if view.cream.frozen then return "PanBandSetting", getText(KEY .. "PanBandFrozenText"), B.BAND_WAITING end
        return "PanBandSetting", say(KEY .. "PanBandSettingText", UI.shortDuration(view.cream.hoursLeft)), B.BAND_WORKING
    end
    if view.state == "Risen" then
        return "PanBandRisen", say(KEY .. "PanBandRisenText", litresText(view.cream.litres * 1000)), B.BAND_WORKING
    end
    if view.state == "Skimmed" then
        return "PanBandSkimmed", say(KEY .. "PanBandSkimmedText", litresText(view.litres * 1000)), B.BAND_WAITING
    end
    if view.state == "Rotten" then return "PanBandRotten", getText(KEY .. "PanBandRottenText"), B.BAND_AT_RISK end
    return "PanBandNoCream", getText(KEY .. "PanBandNoCreamText"), B.BAND_WAITING
end

-- The tank: the milk while it sets (the cream a band on top once risen), the skim or whatever else after.
function PanWindow:panTank()
    local view = self.panView
    local tank = { kind = "tank", share = view.litres / view.capacity, drop = self.milkDrop,
        amount = say(KEY .. "TankAmount", litresText(view.litres * 1000), litresText(view.capacity * 1000)) }
    if view.state == "Empty" then
        tank.name, tank.colour, tank.state = getText(KEY .. "ChurnTankContents"), MILK_COLOUR, getText(KEY .. "PanDragHere")
    elseif view.state == "Setting" then
        tank.name, tank.colour = getText(KEY .. "TankMilk"), MILK_COLOUR
        tank.state = say(KEY .. "PanTankRising", UI.percent(1 - view.cream.hoursLeft / M.CREAM_HOURS))
    elseif view.state == "Risen" then
        tank.name, tank.colour, tank.layers = getText(KEY .. "TankMilk"), MILK_COLOUR, CREAM_LAYERS
        tank.state = say(KEY .. "PanTankRisen", litresText(view.cream.litres * 1000))
    else
        local fluid = view.container:getPrimaryFluid()
        tank.name = fluid and fluid:getDisplayName() or getText(KEY .. "ChurnTankContents")
        tank.colour = view.state == "Skimmed" and SKIM_COLOUR or MILK_COLOUR
        tank.state = keepingText(view.keeping)
    end
    return tank
end

function PanWindow:panButtons(y)
    local view, window = self.panView, self
    local playerObj, station = self.playerObj, self.station
    local function under(fill)
        return function(button)
            window:menuAt(fill, window:getAbsoluteX() + button.x, window:getAbsoluteY() + button.y + button.height)
        end
    end
    local canSkim = view.cream ~= nil and view.skimReason == nil
    local skimReason = view.skimReason or (not view.cream and getText(KEY .. "PanNoCreamToSkim")) or nil
    local buttons = {
        { title = getText("ContextMenu_TraditionalPreservationDairy_SkimCream"), icon = SKIM_ICON, enabled = canSkim,
          tooltip = skimReason,
          onClick = under(function(c)
              if canSkim then TraditionalPreservationDairyUI.addSkimTargets(c, playerObj, station, view.cream, view.targets) end
          end) },
        view.state == "Rotten" and { title = getText("Fluid_Empty"), icon = POUR_ICON, enabled = true,
            onClick = function() onEmpty(playerObj, station) end }
        or { title = getText("ContextMenu_TraditionalPreservationDairy_PourOff"), icon = POUR_ICON,
          enabled = view.litres > 0.001 and #emptyContainers(playerObj) > 0,
          tooltip = view.litres > 0.001 and #emptyContainers(playerObj) == 0 and getText(KEY .. "ChurnNoContainer") or nil,
          onClick = under(function(c) addPourOffOption(c, playerObj, station) end) },
    }
    return self:buttonRow(y, buttons)
end

function PanWindow:render()
    ISCollapsableWindow.render(self)
    if self.isCollapsed or not self.panView then return end
    local view = self.panView
    local word, text, look = panBand(view)
    local y = self:band(getText(KEY .. word), text, look[1], look[2])
    y = self:stationBlock(y, PAN_STATION_ICON, view.place, view.placeC, { { KEY .. "PanRisesIn", getText(KEY .. "PanRisesInValue") } })
    y = self:section(y, "IGUI_TraditionalPreservationCore_SectionHolds")
    y = self:holds(y, { self:panTank() }, getText(KEY .. "PanLore"))
    y = self:panButtons(y)
    self:drawNotes(y, { getText(KEY .. "PanNote" .. view.state) })
end

