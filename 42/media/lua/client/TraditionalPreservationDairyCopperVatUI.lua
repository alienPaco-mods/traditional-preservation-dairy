-- Traditional Preservation (Dairy): the copper cheese vat's menu rows and its Stone Hearth window, through TP Core's
-- CauldronUI.kettle as the cauldron's are: Pour into the Vat, Fill from the Vat, Empty the Vat, the vat as a tank with
-- its heat bar, dragging containers onto it to pour them in. Bank / Stoke say what the fire does to the vat. Rennet
-- has its slot left of the tank (mock art/vat_rennet_slot_mock.png): a Full or Double Dose from a carried container
-- by a click, a right click or a drag (a Full Dose), and Add Rennet on the right-click menu; the tank says how the set
-- goes. Cutting the curd and ricotta come with their pieces.
require "TimedActions/TPAddRennet"
local CauldronUI = require "TraditionalPreservationCore/CauldronUI"
local InfoWindow = require "TraditionalPreservationCore/InfoWindow"
local UI = require "TraditionalPreservationCore/UI"
local CopperVat = require "TraditionalPreservationDairy/CopperVat"
local M = TraditionalPreservationDairy

local say = UI.say
local KEY = "IGUI_TraditionalPreservationDairy_"
local MENU = "ContextMenu_TraditionalPreservationDairy_"
local RENNET_ICON = "Item_Jar_Full"   -- vanilla's full jar: liquid rennet has no item of its own
local DIM, NOTE_AMBER, NOTE_RED = { 0.47, 0.47, 0.47 }, InfoWindow.BAND_WAITING[1], { 0.86, 0.35, 0.27 }
local DOSES = { { dose = 1, label = MENU .. "RennetFullDose", bare = MENU .. "RennetFullDoseBare" },
    { dose = 2, label = MENU .. "RennetDoubleDose", bare = MENU .. "RennetDoubleDoseBare" } }

local function now()
    return getGameTime():getWorldAgeHours()
end

-- "45 min", "2 h 40 min".
local function minutesText(hours)
    local minutes = math.max(math.ceil(hours * 60 - 1e-6), 1)
    if minutes < 60 then return say(KEY .. "VatMinutes", tostring(minutes)) end
    return say("IGUI_TraditionalPreservationCore_InfoFuelValue", tostring(math.floor(minutes / 60)), tostring(minutes % 60))
end

-- A dose as words: "full dose", "double dose", else "dose 50%".
local function doseText(dose)
    if math.abs(dose - 1) < 0.02 then return getText(KEY .. "VatFullDose") end
    if math.abs(dose - 2) < 0.02 then return getText(KEY .. "VatDoubleDose") end
    return say(KEY .. "VatDoseShare", UI.percent(dose))
end

local function mlText(ml)
    return say(KEY .. "VatRennetMl", string.format("%.0f", math.max(ml, 1)))
end

local function onAddRennet(playerObj, fire, item, dose)
    ISInventoryPaneContextMenu.transferIfNeeded(playerObj, item)
    if not luautils.walkAdj(playerObj, fire:getSquare(), true) then return end
    ISTimedActionQueue.add(TPAddRennet:new(playerObj, fire, item, dose))
end

local function rennetItems(playerObj)
    return UI.findItems(playerObj, function(item)
        local container = item.getFluidContainer and item:getFluidContainer()
        return container ~= nil and not container:isEmpty()
            and (M.rennetLitresIn(container) > 0 or item:getModData()[M.STEEP_KEY] ~= nil)
    end)
end

-- A container's row: its name and strength, with Full Dose and Double Dose under it; greyed with the reason when its
-- rennet can't go in (steeping, spent).
local function addContainerRow(menu, playerObj, fire, vat, item)
    local refusal, strength = M.rennetItemRefusal(item, now())
    local name = UI.itemName(item)
    local option = menu:addOption(strength and say(MENU .. "RennetFrom", name, UI.percent(strength)) or name)
    option.itemForTexture = item
    if refusal then return UI.disable(option, getText(KEY .. "VatRennet" .. refusal)) end
    local sub = menu:getNew(menu)
    menu:addSubMenu(option, sub)
    for _, row in ipairs(DOSES) do
        local plan, why = M.doseFrom(vat, item, row.dose, now())
        local dose = sub:addOption(plan and say(row.label, mlText(plan.ml)) or getText(row.bare), playerObj, onAddRennet, fire, item,
            row.dose)
        dose.iconTexture = getTexture(RENNET_ICON)
        if not plan then
            UI.disable(dose, getText(KEY .. "VatRennet" .. why))
        elseif plan.short then
            UI.tooltip(dose, say(KEY .. "VatRennetShort", mlText(plan.ml), doseText(plan.dose)))
        else
            UI.tooltip(dose, say(KEY .. "VatRennetDoseHelp", doseText(plan.dose)))
        end
    end
end

-- The rows: one a carried rennet container, or one greyed row saying why none can go in.
local function addRennetRows(menu, playerObj, fire, vat)
    local refusal = M.rennetRefusal(vat)
    if refusal then
        local option = menu:addOption(getText(MENU .. "AddRennet"))
        option.iconTexture = getTexture(RENNET_ICON)
        return UI.disable(option, getText(KEY .. "VatRennet" .. refusal))
    end
    local items = rennetItems(playerObj)
    if #items == 0 then
        local option = menu:addOption(getText(MENU .. "AddRennet"))
        option.iconTexture = getTexture(RENNET_ICON)
        return UI.disable(option, getText(KEY .. "VatRennetNoneCarried"))
    end
    for _, item in ipairs(items) do addContainerRow(menu, playerObj, fire, vat, item) end
end

-- The right-click menu's Add Rennet, the containers under it; only while the vat holds milk that is not yet set.
local function addRennetMenu(menu, playerObj, fire, vat)
    if (vat.ml or 0) <= 0 or M.curdSet(vat) then return end
    local refusal = M.rennetRefusal(vat)
    local option = menu:addOption(getText(MENU .. "AddRennet"))
    option.iconTexture = getTexture(RENNET_ICON)
    if refusal then return UI.disable(option, getText(KEY .. "VatRennet" .. refusal)) end
    local items = rennetItems(playerObj)
    if #items == 0 then return UI.disable(option, getText(KEY .. "VatRennetNoneCarried")) end
    local sub = menu:getNew(menu)
    menu:addSubMenu(option, sub)
    for _, item in ipairs(items) do addContainerRow(sub, playerObj, fire, vat, item) end
end

-- A drag onto the slot: the first container whose rennet can go in gives a Full Dose.
local function slotJudge(vat, items)
    local refusal = M.rennetRefusal(vat)
    if refusal then return { take = {}, lines = { getText(KEY .. "VatRennet" .. refusal) } } end
    local why
    for _, item in ipairs(items) do
        local plan, reason = item.getFluidContainer and M.doseFrom(vat, item, 1, now())
        if plan then
            return { take = { item }, lines = { say(KEY .. "VatRennetDrop", mlText(plan.ml), doseText(plan.dose)) },
                refused = #items > 1 and getText(KEY .. "VatRennetDropOne") or nil }
        end
        why = why or reason
    end
    return { take = {}, lines = { getText(KEY .. "VatRennet" .. (why or "NoRennet")) } }
end

local function menuAt(playerObj, fill)
    return function()
        local context = ISContextMenu.get(playerObj:getPlayerNum(), getMouseX(), getMouseY())
        fill(context)
        if #context.options == 0 then context:setVisible(false) end
    end
end

-- The slot: rennet in (its ml at full strength and the dose), ruined by heat, used once the curd has set, or empty.
local function rennetSlot(fireView)
    local vat, fire, playerObj = fireView.part, fireView.fire, fireView.playerObj
    if not vat then return nil end
    local function fill(context) addRennetRows(context, playerObj, fire, vat) end
    local slot = { kind = "slot", icons = { RENNET_ICON }, click = menuAt(playerObj, fill), menu = fill,
        drop = { judge = function(items) return slotJudge(vat, items) end,
            drop = function(take) onAddRennet(playerObj, fire, take[1], 1) end } }
    local stage = M.rennetStage(vat)
    if stage == "Set" then
        slot.look, slot.name, slot.nameColour, slot.arrowColour = "empty", getText(KEY .. "SlotUsed"), InfoWindow.NOTE_COLOUR, DIM
        slot.click, slot.menu, slot.drop = nil, nil, nil
    elseif stage == "Ruined" then
        slot.look, slot.name, slot.nameColour, slot.arrowColour = "empty", getText(KEY .. "VatSlotRuined"), NOTE_RED, DIM
        slot.state, slot.stateColour = say(KEY .. "VatSlotOver", UI.degrees(M.RUIN_C)), NOTE_RED
    elseif stage == "None" then
        slot.look, slot.name, slot.nameColour, slot.arrowColour = "empty", getText(KEY .. "VatSlotAdd"), DIM, DIM
        slot.state, slot.stateColour = getText(KEY .. "VatSlotRennet"), DIM
    else
        local dose = M.doseOf(vat)
        slot.look, slot.name = "in", mlText(vat[M.RENNET_KEY])
        slot.state = stage == "TooLittle" and getText(KEY .. "VatSlotAddMore") or doseText(dose)
        if stage == "TooLittle" or dose < 1 - 0.02 then slot.stateColour = NOTE_AMBER end
    end
    return slot
end

-- The tank's words while rennet works in it, ruined, or once the curd has set.
local function rennetTank(fireView, tank)
    local vat = fireView.part
    if not vat or (vat.ml or 0) <= 0 then return end
    local stage = M.rennetStage(vat)
    if stage == "Set" then
        tank.state, tank.under = getText(KEY .. "VatCurdSet"), getText(KEY .. "VatCurdBreak")
    elseif stage == "Ruined" then
        tank.state, tank.stateColour = getText(KEY .. "VatRennetRuined"), NOTE_RED
        tank.under = say(KEY .. "VatAddUnder", UI.degrees(M.RUIN_C))
    elseif stage == "TooLittle" then
        tank.state, tank.stateColour = say(KEY .. "VatNoSet", UI.percent(M.doseOf(vat))), NOTE_AMBER
        tank.under = getText(KEY .. "VatUnderQuarter")
    elseif stage == "Waiting" then
        tank.state = getText(KEY .. "VatRennetWaits")
        tank.under = say(KEY .. "VatSetsFrom", UI.degrees(M.SET_POINTS[1][1]))
    elseif stage == "Setting" then
        local hours = M.setHoursLeft(vat)
        tank.state = say(KEY .. "VatSetting", minutesText(hours or 0))
        tank.under = say(KEY .. "VatSettingAt", doseText(M.doseOf(vat)), UI.degrees(vat.tempC or 0))
        tank.working = { speed = M.setSpeed(vat.tempC or 0), foam = 0 }
    end
end

-- Info notes: how rennet goes in and sets, by the stage.
local function rennetNotes(fireView, notes)
    local vat = fireView.part
    if not vat or (vat.ml or 0) <= 0 then return end
    local stage = M.rennetStage(vat)
    if stage == "Set" then return table.insert(notes, getText(KEY .. "VatHelpSet")) end
    if stage == "Ruined" then return table.insert(notes, say(KEY .. "VatHelpRuined", UI.degrees(M.RUIN_C))) end
    if stage == "TooLittle" then return table.insert(notes, getText(KEY .. "VatHelpTooLittle")) end
    if stage == "None" and M.settable(vat) then return table.insert(notes, getText(KEY .. "VatHelpRennet")) end
    if stage == "Waiting" or stage == "Setting" then table.insert(notes, getText(KEY .. "VatHelpSetting")) end
end

CauldronUI.kettle({
    id = CopperVat.ID,
    kettle = CopperVat.KETTLE,
    icon = "media/textures/Item_TPCopperVat.png",
    fullIcon = "media/textures/Item_TPCopperVatFull.png",
    colour = { 0.69, 0.38, 0.23 },   -- the bar with nothing to colour it: the vat's copper
    fitIcon = "media/textures/Item_TPCopperVat.png",
    display = { icon = "media/textures/Item_TPStoneHearthCopperVat.png", title = "IGUI_CraftingWindow_TPStoneHearthCopperVat",
        infoText = "ContextMenu_TraditionalPreservationCore_StoneHearthCauldronInfo",
        fire = { bank = "media/textures/Item_TPStoneHearthCopperVatBanked.png", stoke = "media/textures/Item_TPStoneHearthCopperVatLit.png" },
        help = { bank = "IGUI_TraditionalPreservationDairy_VatBankHelp", stoke = "IGUI_TraditionalPreservationDairy_VatStokeHelp" } },
    words = { status = "IGUI_TraditionalPreservationDairy_VatStatus", empty = "IGUI_TraditionalPreservationDairy_VatEmpty",
        pourInto = "ContextMenu_TraditionalPreservationDairy_PourIntoVat", fillFrom = "ContextMenu_TraditionalPreservationDairy_FillFromVat",
        emptyIt = "ContextMenu_TraditionalPreservationDairy_EmptyVat", full = "IGUI_TraditionalPreservationDairy_VatFull",
        mixed = "IGUI_TraditionalPreservationDairy_VatMixed", notOneFluid = "IGUI_TraditionalPreservationDairy_VatNotOneFluid",
        taints = "IGUI_TraditionalPreservationDairy_VatTaints", dropTakes = "IGUI_TraditionalPreservationDairy_VatDropTakes",
        dragHint = "IGUI_TraditionalPreservationDairy_VatDragHint", tank = "IGUI_TraditionalPreservationDairy_InfoCopperVat",
        helpEmpty = "IGUI_TraditionalPreservationDairy_VatHelpEmpty", helpOut = "IGUI_TraditionalPreservationDairy_VatHelpOut",
        helpBanked = "IGUI_TraditionalPreservationDairy_VatHelpBanked" },
    menus = { addRennetMenu },
    slot = rennetSlot,
    tank = rennetTank,
})
CauldronUI.addNotes(rennetNotes, CopperVat.ID)
