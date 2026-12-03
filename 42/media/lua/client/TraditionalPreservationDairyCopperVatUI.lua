-- Traditional Preservation (Dairy): the copper cheese vat's menu rows and its Stone Hearth window, through TP Core's
-- CauldronUI.kettle as the cauldron's are: Pour into the Vat, Fill from the Vat, Empty the Vat, the vat as a tank with
-- its heat bar, dragging containers onto it to pour them in. Bank / Stoke say what the fire does to the vat. Rennet
-- has its slot left of the tank (mock art/vat_rennet_slot_mock.png): a Full or Double Dose from a carried container
-- by a click, a right click or a drag (a Full Dose), and Add Rennet on the right-click menu; the tank says how the set
-- goes. Then Cut the Curd and Take the Curd, as window buttons and right-click rows; a draining cheese's tooltip and
-- Unwrap the Cheese. Ricotta comes with its piece.
require "TimedActions/TPAddRennet"
require "TimedActions/TPVatCurd"
require "TimedActions/TPUnwrapCheese"
local Action = require "TraditionalPreservationCore/Action"
local ItemTooltip = require "TraditionalPreservationCore/ItemTooltip"
local CauldronUI = require "TraditionalPreservationCore/CauldronUI"
local InfoWindow = require "TraditionalPreservationCore/InfoWindow"
local UI = require "TraditionalPreservationCore/UI"
local CopperVat = require "TraditionalPreservationDairy/CopperVat"
local M = TraditionalPreservationDairy

local say = UI.say
local KEY = "IGUI_TraditionalPreservationDairy_"
local MENU = "ContextMenu_TraditionalPreservationDairy_"
local RENNET_ICON = "Item_Jar_Full"   -- vanilla's full jar: liquid rennet has no item of its own
local KNIFE_ICON = "Item_KitchenKnife"
local DRAINING_ICON = "media/textures/Item_FreshCheeseDraining.png"
local CHEESE_ICON = "media/textures/Item_FreshCheese.png"
local CURD_COLOUR = { 0.93, 0.9, 0.75 }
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
    if stage == "Set" or stage == "Cut" then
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
    if stage == "Cut" then
        local kg = vat[M.CURD_KG_KEY]
        tank.settled = { share = math.min(kg / (CopperVat.KETTLE.ml / 1000), 1), colour = CURD_COLOUR }
        if M.curdState(vat, now()) == "Settling" then
            tank.state = say(KEY .. "VatCurdSettling", minutesText(M.settleHoursLeft(vat, now())))
        else
            tank.state = getText(KEY .. "VatCurdSettled")
        end
        tank.under = say(KEY .. "VatCurdKg", string.format("%.1f", kg))
    elseif stage == "Set" then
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

-- Cutting and taking the curd

local function onCurd(playerObj, fire, mode, cloth)
    if cloth then ISInventoryPaneContextMenu.transferIfNeeded(playerObj, cloth) end
    if not luautils.walkAdj(playerObj, fire:getSquare(), true) then return end
    ISTimedActionQueue.add(TPVatCurd:new(playerObj, fire, mode, cloth))
end

-- The action the curd is ready for: { mode, title, icon, enabled, tooltip, cloth }, or nil when there is no curd.
local function curdAction(playerObj, vat)
    local stage = M.rennetStage(vat)
    if stage == "Set" then
        local knife = Action.hasTool(playerObj, M.CUT_TAG)
        return { mode = "cut", title = getText(MENU .. "CutCurd"), icon = KNIFE_ICON, enabled = knife,
            tooltip = getText(KEY .. (knife and "VatCutHelp" or "VatCutNoKnife")) }
    end
    if stage == "Cut" then
        local action = { mode = "take", title = getText(MENU .. "TakeCurd"), icon = DRAINING_ICON }
        if M.curdState(vat, now()) == "Settling" then
            action.enabled, action.tooltip = false, say(KEY .. "VatCurdSettling", minutesText(M.settleHoursLeft(vat, now())))
            return action
        end
        action.cloth = M.curdCloth(playerObj:getInventory())
        action.enabled = action.cloth ~= nil
        action.tooltip = action.cloth and say(KEY .. "VatTakeHelp", UI.itemName(action.cloth), string.format("%.1f", vat[M.CURD_KG_KEY]))
            or getText(KEY .. "VatTakeNoCloth")
        return action
    end
    if stage == "Waiting" or stage == "Setting" or stage == "TooLittle" then
        return { mode = "cut", title = getText(MENU .. "CutCurd"), icon = KNIFE_ICON, enabled = false,
            tooltip = getText(KEY .. "VatCutNotSet") }
    end
    return nil
end

local function addCurdMenu(menu, playerObj, fire, vat)
    local action = curdAction(playerObj, vat)
    if not action then return end
    local option = menu:addOption(action.title, playerObj, onCurd, fire, action.mode, action.cloth)
    option.iconTexture = getTexture(action.icon)
    if action.enabled then UI.tooltip(option, action.tooltip) else UI.disable(option, action.tooltip) end
end

-- The window's button under Holds: Cut the Curd, then Take the Curd.
local function curdRows(window, y, fireView)
    local vat = fireView.part
    local action = vat and curdAction(fireView.playerObj, vat)
    if not action then return window:buttonRow(y, {}) end
    return window:buttonRow(y, { { title = action.title, icon = action.icon, enabled = action.enabled, tooltip = action.tooltip,
        onClick = function() onCurd(fireView.playerObj, fireView.fire, action.mode, action.cloth) end } })
end

-- Info notes: how rennet goes in and sets, by the stage.
local function rennetNotes(fireView, notes)
    local vat = fireView.part
    if not vat or (vat.ml or 0) <= 0 then return end
    local stage = M.rennetStage(vat)
    if stage == "Cut" then return table.insert(notes, getText(KEY .. "VatHelpCut")) end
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
    menus = { addRennetMenu, addCurdMenu },
    slot = rennetSlot,
    tank = rennetTank,
    rows = curdRows,
})
CauldronUI.addNotes(rennetNotes, CopperVat.ID)

-- The draining cheese: its tooltip (the curd's weight, hours to go or drained) and Unwrap the Cheese.

ItemTooltip.add(function(item)
    if item:getFullType() ~= M.DRAINING_CHEESE then return nil end
    local record = item:getModData()[M.DRAIN_KEY]
    if not record then return nil end
    -- Its whey drips away as it drains, in the inventory lost: it weighs less as it goes.
    M.weighDraining(item, record, now())
    local left = M.drainHoursLeft(record, now())
    local lines = { say(KEY .. "CheeseCurdKg", string.format("%.1f", record.kg), tostring(#M.pieceShares(record.kg))) }
    table.insert(lines, left > 0 and say(KEY .. "CheeseDrainLeft", minutesText(left)) or getText(KEY .. "CheeseDrained"))
    return table.concat(lines, "\n")
end)

Events.OnFillInventoryObjectContextMenu.Add(function(playerNum, context, items)
    local bundle = UI.firstSelected(items, function(item) return item:getFullType() == M.DRAINING_CHEESE end)
    if not bundle then return end
    local playerObj = getSpecificPlayer(playerNum)
    local option = context:addOption(getText(MENU .. "UnwrapCheese"), playerObj, function(player, item)
        ISInventoryPaneContextMenu.transferIfNeeded(player, item)
        ISTimedActionQueue.add(TPUnwrapCheese:new(player, item))
    end, bundle)
    option.iconTexture = getTexture(CHEESE_ICON)
    local refusal = M.unwrapRefusal(bundle, now())
    if refusal == "Draining" then
        UI.disable(option, say(KEY .. "CheeseDrainLeft", minutesText(M.drainHoursLeft(bundle:getModData()[M.DRAIN_KEY], now()))))
    elseif refusal then
        UI.disable(option, getText(KEY .. "CheeseNoRecord"))
    end
end)
