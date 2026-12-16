-- Traditional Preservation (Dairy): the copper cheese vat's menu rows and its Stone Hearth window, through TP Core's
-- CauldronUI.kettle as the cauldron's are: Pour into the Vat, Fill from the Vat, Empty the Vat, the vat as a tank with
-- its heat bar, dragging containers onto it to pour them in. Bank / Stoke say what the fire does to the vat. Rennet
-- has its slot left of the tank (mock art/vat_rennet_slot_mock.png): a Full or Double Dose from a carried container
-- by a click, a right click or a drag (a Full Dose), and Add Rennet on the right-click menu; the tank says how the set
-- goes. Then Cut the Curd and Take the Curd, as window buttons and right-click rows; a draining cheese's tooltip and
-- Unwrap the Cheese. Then ricotta from the whey left: rennet and acid are either / or, so once the vat holds whey (the
-- curd out), ricotta or scotta, the same slot is the acid's (mock art/vat_acid_slot_mock.png): vinegar, or Soured
-- Whey from a carried container, by a click, a right click or a drag, and Add Acid on the right-click menu; Skim the
-- Ricotta as a window button and right-click row, the tank saying how the ricotta goes; Unwrap the Ricotta. Add Culture
-- (TraditionalPreservationDairyCulture; mock art/brined_cheese_mock.png): a window button and right-click row while the
-- raw milk has no rennet yet, the carried cultures listed; the tank says whether it is cultured. The bundle's tooltip
-- counts down to the firm curd.
require "TimedActions/TPAddRennet"
require "TimedActions/TPAddCulture"
require "TimedActions/TPVatCurd"
require "TimedActions/TPVatRicotta"
require "TimedActions/TPUnwrapCheese"
require "TraditionalPreservationDairyAcidCurdUI"   -- the acid curd in the vat: M.takeAcidCurdAction, M.acidCurdTank, M.acidCurdNotes
local Action = require "TraditionalPreservationCore/Action"
local ItemTooltip = require "TraditionalPreservationCore/ItemTooltip"
local CauldronUI = require "TraditionalPreservationCore/CauldronUI"
local InfoWindow = require "TraditionalPreservationCore/InfoWindow"
local UI = require "TraditionalPreservationCore/UI"
local FluidAgeing = require "TraditionalPreservationCore/FluidAgeing"
local CopperVat = require "TraditionalPreservationDairy/CopperVat"
local M = TraditionalPreservationDairy

local say = UI.say
local KEY = "IGUI_TraditionalPreservationDairy_"
local MENU = "ContextMenu_TraditionalPreservationDairy_"
local RENNET_ICON = "Item_Jar_Full"   -- vanilla's full jar: liquid rennet has no item of its own
local KNIFE_ICON = "Item_KitchenKnife"
local DRAINING_ICON = "media/textures/Item_FreshCheeseDraining.png"
local CHEESE_ICON = "media/textures/Item_FreshCheese.png"
local RICOTTA_ICON = "media/textures/Item_Ricotta.png"
local VINEGAR_ICON = "Item_Vinegar"
local CULTURE_ICON = "Item_Yoghurt"
local FIRM_CURD_ICON = "media/textures/Item_FirmCurd.png"
-- Unwrap's icon, by the piece it gives (the fresh cheese's otherwise).
local UNWRAP_ICONS = { [M.RICOTTA] = RICOTTA_ICON, [M.TVOROG] = "media/textures/Item_Tvorog.png",
    [M.TVOROG_DRY] = "media/textures/Item_TvorogDry.png", [M.PANEER] = "media/textures/Item_Paneer.png" }
local PRESSING_ICON = "media/textures/Item_CheesePressing.png"
local CURD_COLOUR = { 0.93, 0.9, 0.75 }
local RICOTTA_COLOUR = { 0.98, 0.98, 0.95 }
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

-- Add Culture

local function onAddCulture(playerObj, fire, item)
    ISInventoryPaneContextMenu.transferIfNeeded(playerObj, item)
    if not luautils.walkAdj(playerObj, fire:getSquare(), true) then return end
    ISTimedActionQueue.add(TPAddCulture:new(playerObj, fire, item))
end

-- The carried cultures: each kind of yogurt once (its first), then each container of Whey (Souring) or kefir.
local function cultureItems(playerObj)
    local seen, items = {}, {}
    for _, item in ipairs(UI.findItems(playerObj, function(item) return M.isCulture(item) end)) do
        local fullType = item:getFullType()
        if not M.isStarter(item) or not seen[fullType] then
            seen[fullType] = true
            table.insert(items, item)
        end
    end
    return items
end

-- Add Culture's rows under menu: one a carried culture, or one greyed row saying why none can go in.
local function addCultureRows(menu, playerObj, fire, vat)
    local refusal = M.cultureRefusal(vat)
    local items = refusal and {} or cultureItems(playerObj)
    if refusal or #items == 0 then
        local option = menu:addOption(getText(MENU .. "AddCulture"))
        option.iconTexture = getTexture(CULTURE_ICON)
        return UI.disable(option, getText(KEY .. "VatCulture" .. (refusal or "NoneCarried")))
    end
    for _, item in ipairs(items) do
        local plan, why = M.cultureFrom(vat, item)
        local option = menu:addOption(say(MENU .. "CultureFrom", UI.itemName(item), string.format("%.2f", (plan and plan.ml or 0) / 1000)),
            playerObj, onAddCulture, fire, item)
        option.itemForTexture = item
        if not plan then
            UI.disable(option, getText(KEY .. "VatCulture" .. why))
        elseif plan.short then
            UI.tooltip(option, say(KEY .. "VatCultureShort", UI.percent(math.min(M.cultureDose(vat) + plan.ml / M.CULTURE_SHARE / vat.ml, 1))))
        else
            UI.tooltip(option, getText(KEY .. "VatCultureHelp"))
        end
    end
end

-- Whether Add Culture shows: raw milk with no rennet in and not yet set.
local function wantsCulture(vat)
    return (vat.ml or 0) > 0 and M.settable(vat) and not M.curdSet(vat) and (vat[M.CURD_KG_KEY] or 0) <= 0
        and (vat[M.RENNET_KEY] or 0) <= 0
end

local function addCultureMenu(menu, playerObj, fire, vat)
    if not wantsCulture(vat) then return end
    local refusal = M.cultureRefusal(vat)
    local option = menu:addOption(getText(MENU .. "AddCulture"))
    option.iconTexture = getTexture(CULTURE_ICON)
    if refusal then return UI.disable(option, getText(KEY .. "VatCulture" .. refusal)) end
    local sub = menu:getNew(menu)
    menu:addSubMenu(option, sub)
    addCultureRows(sub, playerObj, fire, vat)
end

-- The tank's words on the culture: "Cultured" (with its share when short) or "No culture".
local function cultureText(vat)
    local dose = M.cultureDose(vat)
    if dose <= 0 then return getText(KEY .. "VatNoCulture") end
    if dose >= 1 - 0.02 then return getText(KEY .. "VatCultured") end
    return say(KEY .. "VatCulturedShare", UI.percent(dose))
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
local function ricottaTank(vat, tank)
    local state = M.ricottaState(vat, now())
    if state then
        local kg = vat[M.RICOTTA_KG_KEY]
        tank.settled = { share = math.min(kg / (CopperVat.KETTLE.ml / 1000), 1), colour = RICOTTA_COLOUR }
        if state == "Rising" then
            tank.state = say(KEY .. "VatRicottaRising", minutesText(M.riseHoursLeft(vat, now())))
        elseif state == "TooCool" then
            tank.state, tank.stateColour = say(KEY .. "VatRicottaTooCool", UI.degrees(M.SKIM_C)), NOTE_AMBER
        else
            tank.state = getText(KEY .. "VatRicottaReady")
        end
        tank.under = say(KEY .. "VatRicottaKg", string.format("%.2f", kg))
        return true
    end
    if not M.ricottaWhey(vat) or (vat[M.CURD_KG_KEY] or 0) > 0 then return false end
    tank.state = say(KEY .. "VatRicottaForms", UI.degrees(M.RICOTTA_C))
    tank.under = say(KEY .. "VatAcidDose", UI.percent(math.min(M.acidDose(vat), 1)))
    return true
end

local function rennetTank(fireView, tank)
    local vat = fireView.part
    if not vat or (vat.ml or 0) <= 0 then return end
    if M.acidCurdTank(vat, tank, CopperVat.KETTLE.ml) or ricottaTank(vat, tank) then return end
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
        -- Cooking it for the press (TraditionalPreservationDairyHardCheese): the minutes at heat, then cooked; tough
        -- once it has gone past TOUGH_C.
        local cook = M.cookState(vat)
        local hardKg = string.format("%.1f", vat[M.HARD_KG_KEY] or 0)
        if cook == "Cooked" then
            tank.state = say(KEY .. "VatCurdCooked", hardKg)
        elseif cook == "Cooking" then
            tank.state = say(KEY .. "VatCurdCooking", tostring(math.floor((vat[M.COOK_KEY] or 0) * 60)),
                tostring(math.floor(M.COOK_HOURS * 60)))
            tank.under = say(KEY .. "VatCookUnder", UI.degrees(M.TOUGH_C))
        elseif M.curdState(vat, now()) == "Settled" then
            tank.under = say(KEY .. "VatCookOrTake", tostring(M.COOK_C), UI.degrees(M.TOUGH_C))
        end
        if vat[M.TOUGH_KEY] then
            tank.under, tank.stateColour = getText(KEY .. "VatCurdTough"), NOTE_RED
        end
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
    elseif stage == "None" and M.settable(vat) then
        tank.under = cultureText(vat)
    end
    if (stage == "Setting" or stage == "Waiting" or stage == "TooLittle") and M.cultureDose(vat) > 0 then
        tank.under = (tank.under and tank.under .. ", " or "") .. cultureText(vat)
    end
end

-- Cutting and taking the curd

local function onCurd(playerObj, fire, mode, cloths)
    for _, cloth in ipairs(cloths or {}) do ISInventoryPaneContextMenu.transferIfNeeded(playerObj, cloth) end
    if not luautils.walkAdj(playerObj, fire:getSquare(), true) then return end
    ISTimedActionQueue.add(TPVatCurd:new(playerObj, fire, mode, cloths))
end

-- The action the curd is ready for: { mode, title, icon, enabled, tooltip, cloth }, or nil when there is no curd.
local function curdAction(playerObj, vat)
    local stage = M.rennetStage(vat)
    if stage == "Set" then
        local knife = Action.hasTool(playerObj, M.CUT_TAG)
        return { mode = "cut", title = getText(MENU .. "CutCurd"), icon = KNIFE_ICON, enabled = knife,
            tooltip = getText(KEY .. (knife and "VatCutHelp" or "VatCutNoKnife")) }
    end
    if stage == "Cut" and M.acidCurdIn(vat) then return M.takeAcidCurdAction(playerObj, vat) end
    if stage == "Cut" then
        local action = { mode = "take", title = getText(MENU .. "TakeCurd"), icon = DRAINING_ICON }
        if M.curdState(vat, now()) == "Settling" then
            action.enabled, action.tooltip = false, say(KEY .. "VatCurdSettling", minutesText(M.settleHoursLeft(vat, now())))
            return action
        end
        local cloths, need = M.curdClothsFor(vat, playerObj:getInventory())
        action.cloth = cloths
        action.enabled = #cloths >= need
        if M.curdCooked(vat) then
            -- Cooked: Cheese (Pressing) for the press, in two cloths past SPLIT_KG.
            local kg = vat[M.HARD_KG_KEY] or 0
            action.icon = PRESSING_ICON
            if not action.enabled then
                action.tooltip = need > 1 and say(KEY .. "VatTakeTwoCloths", string.format("%.1f", kg)) or getText(KEY .. "VatTakeNoCloth")
            elseif need > 1 then
                action.tooltip = say(KEY .. "VatTakePressTwo", string.format("%.1f", kg / 2))
            else
                action.tooltip = say(KEY .. "VatTakePress", UI.itemName(cloths[1]), string.format("%.1f", kg))
            end
            return action
        end
        action.tooltip = action.enabled and say(KEY .. "VatTakeHelp", UI.itemName(cloths[1]), string.format("%.1f", vat[M.CURD_KG_KEY]))
            or getText(KEY .. "VatTakeNoCloth")
        return action
    end
    if stage == "Waiting" or stage == "Setting" or stage == "TooLittle" then
        return { mode = "cut", title = getText(MENU .. "CutCurd"), icon = KNIFE_ICON, enabled = false,
            tooltip = getText(KEY .. "VatCutNotSet") }
    end
    return nil
end

-- Ricotta: the acid and the skimming

local function onRicotta(playerObj, fire, mode, item)
    if item then ISInventoryPaneContextMenu.transferIfNeeded(playerObj, item) end
    if not luautils.walkAdj(playerObj, fire:getSquare(), true) then return end
    ISTimedActionQueue.add(TPVatRicotta:new(playerObj, fire, mode, item))
end

local function souredItems(playerObj)
    return UI.findItems(playerObj, function(item) return M.souredWheyIn(item) > 0 end)
end

-- Add Acid's rows: { title, icon, enabled, tooltip, onClick }: vinegar, then each carried container of Soured
-- Whey; one greyed row when none can go in.
local function acidRows(playerObj, fire, vat)
    local refusal = M.acidRefusal(vat, now())
    if refusal then
        return { { title = getText(MENU .. "AddAcid"), icon = VINEGAR_ICON, enabled = false, tooltip = getText(KEY .. "VatAcid" .. refusal) } }
    end
    local rows = {}
    local uses = math.floor(M.vinegarCarried(playerObj) + 1e-6)
    if uses > 0 then
        local need = M.vinegarUsesFor(vat)
        table.insert(rows, { title = say(MENU .. "AcidVinegar", tostring(math.min(need, uses))), icon = VINEGAR_ICON, enabled = true,
            tooltip = uses < need and say(KEY .. "VatAcidVinegarShort", tostring(uses))
                or say(KEY .. "VatAcidVinegarHelp", string.format("%g", M.VINEGAR_WHEY_ML / 1000)),
            onClick = function() onRicotta(playerObj, fire, "vinegar") end })
    end
    for _, item in ipairs(souredItems(playerObj)) do
        local plan, why = M.souredDoseFrom(vat, item, now())
        local row = { title = say(MENU .. "AcidSoured", UI.itemName(item), string.format("%.1f", (plan and plan.ml or 0) / 1000)),
            icon = item:getTex(), enabled = plan ~= nil, onClick = function() onRicotta(playerObj, fire, "soured", item) end }
        row.tooltip = not plan and getText(KEY .. "VatAcid" .. why)
            or getText(KEY .. (plan.short and "VatAcidSouredShort" or "VatAcidSouredHelp"))
        table.insert(rows, row)
    end
    if #rows == 0 then
        return { { title = getText(MENU .. "AddAcid"), icon = VINEGAR_ICON, enabled = false, tooltip = getText(KEY .. "VatAcidNoneCarried") } }
    end
    return rows
end

-- Skim the Ricotta: { title, icon, enabled, tooltip, cloth }, or nil when there is no ricotta.
local function skimAction(playerObj, vat)
    local state = M.ricottaState(vat, now())
    if not state then return nil end
    local action = { title = getText(MENU .. "SkimRicotta"), icon = RICOTTA_ICON }
    if state == "Rising" then
        action.enabled, action.tooltip = false, say(KEY .. "VatRicottaRising", minutesText(M.riseHoursLeft(vat, now())))
    elseif state == "TooCool" then
        action.enabled, action.tooltip = false, say(KEY .. "VatRicottaTooCool", UI.degrees(M.SKIM_C))
    else
        action.cloth = M.curdCloth(playerObj:getInventory())
        action.enabled = action.cloth ~= nil
        action.tooltip = action.cloth and say(KEY .. "VatSkimHelp", UI.itemName(action.cloth), string.format("%.2f", vat[M.RICOTTA_KG_KEY]))
            or getText(KEY .. "VatSkimNoCloth")
    end
    return action
end

-- Whey with no curd under it takes acid (Soured Whey shows why it can't), and the ricotta while it rises; once risen
-- it is skimmed.
local function wantsAcid(vat)
    if M.ricottaIn(vat) then return M.ricottaState(vat, now()) == "Rising" end
    local factor, why = M.ricottaWhey(vat)
    return (factor ~= nil or why == "Soured") and (vat[M.CURD_KG_KEY] or 0) <= 0
end

local function addRicottaMenu(menu, playerObj, fire, vat)
    local skim = skimAction(playerObj, vat)
    if skim then
        local option = menu:addOption(skim.title, playerObj, function() onRicotta(playerObj, fire, "skim", skim.cloth) end)
        option.iconTexture = getTexture(skim.icon)
        if skim.enabled then UI.tooltip(option, skim.tooltip) else UI.disable(option, skim.tooltip) end
    end
    if not wantsAcid(vat) then return end
    local option = menu:addOption(getText(MENU .. "AddAcid"))
    option.iconTexture = getTexture(VINEGAR_ICON)
    local rows = acidRows(playerObj, fire, vat)
    if #rows == 1 and not rows[1].onClick then return UI.disable(option, rows[1].tooltip) end
    local sub = menu:getNew(menu)
    menu:addSubMenu(option, sub)
    for _, row in ipairs(rows) do
        local entry = sub:addOption(row.title, nil, row.onClick)
        entry.iconTexture = type(row.icon) == "string" and getTexture(row.icon) or row.icon
        if row.enabled then UI.tooltip(entry, row.tooltip) else UI.disable(entry, row.tooltip) end
    end
end

local function addCurdMenu(menu, playerObj, fire, vat)
    local action = curdAction(playerObj, vat)
    if not action then return end
    local option = menu:addOption(action.title, playerObj, onCurd, fire, action.mode, action.cloth)
    option.iconTexture = getTexture(action.icon)
    if action.enabled then UI.tooltip(option, action.tooltip) else UI.disable(option, action.tooltip) end
end

-- The window's button under Holds: Cut the Curd, then Take the Curd; for ricotta, Skim the Ricotta (the acid is the slot's).
local function curdRows(window, y, fireView)
    local vat = fireView.part
    if vat and wantsCulture(vat) then
        local refusal = M.cultureRefusal(vat)
        local playerObj, fire = fireView.playerObj, fireView.fire
        local buttons = { { title = getText(MENU .. "AddCulture"), icon = CULTURE_ICON, enabled = refusal == nil,
            tooltip = refusal and getText(KEY .. "VatCulture" .. refusal) or getText(KEY .. "VatCultureButton"),
            onClick = menuAt(playerObj, function(context) addCultureRows(context, playerObj, fire, vat) end) } }
        local action = curdAction(playerObj, vat)
        if action then
            table.insert(buttons, { title = action.title, icon = action.icon, enabled = action.enabled, tooltip = action.tooltip,
                onClick = function() onCurd(playerObj, fire, action.mode, action.cloth) end })
        end
        return window:buttonRow(y, buttons)
    end
    local action = vat and curdAction(fireView.playerObj, vat)
    if vat and not action then
        local buttons = {}
        local skim = skimAction(fireView.playerObj, vat)
        if skim then
            table.insert(buttons, { title = skim.title, icon = skim.icon, enabled = skim.enabled, tooltip = skim.tooltip,
                onClick = function() onRicotta(fireView.playerObj, fireView.fire, "skim", skim.cloth) end })
        end
        return window:buttonRow(y, buttons)
    end
    if not action then return window:buttonRow(y, {}) end
    return window:buttonRow(y, { { title = action.title, icon = action.icon, enabled = action.enabled, tooltip = action.tooltip,
        onClick = function() onCurd(fireView.playerObj, fireView.fire, action.mode, action.cloth) end } })
end

-- Info notes: how rennet goes in and sets, by the stage.
local function rennetNotes(fireView, notes)
    local vat = fireView.part
    if not vat or (vat.ml or 0) <= 0 then return end
    if M.acidCurdNotes(vat, notes, false) then return end
    if M.ricottaIn(vat) then return table.insert(notes, say(KEY .. "VatHelpRicotta", UI.degrees(M.SKIM_C))) end
    if wantsAcid(vat) then return table.insert(notes, say(KEY .. "VatHelpWhey", UI.degrees(M.RICOTTA_C))) end
    local stage = M.rennetStage(vat)
    if stage == "Cut" then return table.insert(notes, getText(KEY .. "VatHelpCut")) end
    if stage == "Set" then return table.insert(notes, getText(KEY .. "VatHelpSet")) end
    if stage == "Ruined" then return table.insert(notes, say(KEY .. "VatHelpRuined", UI.degrees(M.RUIN_C))) end
    if stage == "TooLittle" then return table.insert(notes, getText(KEY .. "VatHelpTooLittle")) end
    if stage == "None" and M.settable(vat) then
        table.insert(notes, getText(KEY .. "VatHelpRennet"))
        return table.insert(notes, getText(KEY .. "VatHelpCulture"))
    end
    if stage == "Waiting" or stage == "Setting" then table.insert(notes, getText(KEY .. "VatHelpSetting")) end
end

-- The acid slot

-- What acid went in, as words: "2 uses", "1.2 L", "1 use, 0.6 L"; nil with none.
local function acidInText(vat)
    local parts = {}
    local uses, souredMl = vat[M.ACID_USES_KEY] or 0, vat[M.ACID_SOURED_KEY] or 0
    if uses == 1 then table.insert(parts, getText(KEY .. "VatAcidOneUse")) end
    if uses > 1 then table.insert(parts, say(KEY .. "VatAcidUses", tostring(uses))) end
    if souredMl > 0 then table.insert(parts, say(KEY .. "VatAcidLitres", string.format("%.1f", souredMl / 1000))) end
    return #parts > 0 and table.concat(parts, ", ") or nil
end

-- The slot's menu: what is in and what a full dose takes, then acidRows'.
local function fillAcidMenu(context, playerObj, fire, vat)
    local undosed = math.max((vat.ml or 0) - (vat[M.ACID_KEY] or 0), 0)
    if not M.ricottaIn(vat) and undosed > 0 then
        local head = context:addOption(say(KEY .. "VatAcidMenuHead", acidInText(vat) or getText(KEY .. "VatAcidNone"),
            string.format("%.0f", undosed / 1000), tostring(M.vinegarUsesFor(vat)),
            string.format("%.1f", undosed * M.SOURED_ACID_SHARE / 1000)))
        head.notAvailable = true
    end
    for _, row in ipairs(acidRows(playerObj, fire, vat)) do
        local option = context:addOption(row.title, nil, row.onClick)
        option.iconTexture = type(row.icon) == "string" and getTexture(row.icon) or row.icon
        if row.enabled then UI.tooltip(option, row.tooltip) else UI.disable(option, row.tooltip) end
    end
end

local function isVinegar(item)
    return item.hasTag and item:hasTag(ItemTag.VINEGAR) and item:getCurrentUses() > 0
end

-- A drag onto the acid slot: the first vinegar or Soured Whey container gives a full dose (all of it when short).
local function acidJudge(vat, playerObj, items)
    local refusal = M.acidRefusal(vat, now())
    if refusal then return { take = {}, lines = { getText(KEY .. "VatAcid" .. refusal) } } end
    for _, item in ipairs(items) do
        if isVinegar(item) then
            local uses = math.min(M.vinegarUsesFor(vat), math.floor(M.vinegarCarried(playerObj) + item:getCurrentUses() + 1e-6))
            return { take = { item }, lines = { say(KEY .. "VatAcidDropVinegar", tostring(uses)) },
                refused = #items > 1 and getText(KEY .. "VatRennetDropOne") or nil }
        end
        local plan = M.souredDoseFrom(vat, item, now())
        if plan then
            return { take = { item }, lines = { say(KEY .. "VatAcidDropSoured", string.format("%.1f", plan.ml / 1000)) },
                refused = #items > 1 and getText(KEY .. "VatRennetDropOne") or nil }
        end
    end
    return { take = {}, lines = { getText(KEY .. "VatAcidDropWhat") } }
end

-- The slot follows what the vat holds: the acid's for whey with the curd out, ricotta and scotta.
local function acidMode(vat)
    if (vat.ml or 0) <= 0 or M.curdSet(vat) or (vat[M.CURD_KG_KEY] or 0) > 0 then return false end
    if M.ricottaIn(vat) or vat.fluid == M.SCOTTA then return true end
    local factor, why = M.ricottaWhey(vat)
    return factor ~= nil or why == "Soured"
end

local function acidSlot(fireView)
    local vat, fire, playerObj = fireView.part, fireView.fire, fireView.playerObj
    local function fill(context) fillAcidMenu(context, playerObj, fire, vat) end
    local slot = { kind = "slot", icons = { VINEGAR_ICON }, click = menuAt(playerObj, fill), menu = fill,
        drop = { judge = function(items) return acidJudge(vat, playerObj, items) end,
            drop = function(take)
                local item = take[1]
                onRicotta(playerObj, fire, isVinegar(item) and "vinegar" or "soured", item)
            end } }
    local refusal = M.acidRefusal(vat, now())
    local dose = M.acidDose(vat)
    if refusal == "Soured" then
        slot.look, slot.name, slot.nameColour, slot.arrowColour = "empty", getText(KEY .. "VatSlotNoRicotta"), NOTE_RED, DIM
    elseif refusal == "Formed" or refusal == "NotWhey" then
        -- Risen (or only scotta left): too late for acid.
        slot.look, slot.name, slot.nameColour, slot.arrowColour = "empty", getText(KEY .. "SlotUsed"), InfoWindow.NOTE_COLOUR, DIM
        slot.click, slot.menu, slot.drop = nil, nil, nil
    elseif dose <= 0 then
        local rising = M.ricottaIn(vat)
        local colour = rising and InfoWindow.NOTE_COLOUR or DIM
        slot.look, slot.name, slot.nameColour, slot.arrowColour = "empty", getText(KEY .. "VatSlotAdd"), colour, DIM
        slot.state, slot.stateColour = getText(KEY .. (rising and "VatSlotWhileRising" or "VatSlotAcid")), colour
    else
        slot.look, slot.name = "in", acidInText(vat) or UI.percent(dose)
        slot.state = doseText(math.min(dose, 1))
        if dose < 1 - 0.02 then slot.nameColour, slot.stateColour = NOTE_AMBER, NOTE_AMBER end
    end
    return slot
end

local function vatSlot(fireView)
    local vat = fireView.part
    if vat and acidMode(vat) then return acidSlot(fireView) end
    return rennetSlot(fireView)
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
    menus = { addCultureMenu, addRennetMenu, addCurdMenu, addRicottaMenu },
    slot = vatSlot,
    tank = rennetTank,
    rows = curdRows,
})
CauldronUI.addNotes(rennetNotes, CopperVat.ID)

-- The draining cheese: its tooltip (the curd's weight, hours to go or drained) and Unwrap the Cheese.

ItemTooltip.add(function(item)
    if not M.isDrainingBundle(item) then return nil end
    local record = M.lookBundle(item, now())
    -- Its whey drips away as it drains, in the inventory lost: it weighs less as it goes.
    M.weighDraining(item, record, now())
    local left = M.drainHoursLeft(record, now())
    local kg = M.curdKgOf(record)
    local lines = { say(KEY .. (record.kind == "ricotta" and "RicottaKg" or "CheeseCurdKg"), string.format("%.1f", kg),
        tostring(#M.pieceShares(kg))) }
    if not M.firms(record) then
        table.insert(lines, left > 0 and say(KEY .. "CheeseDrainLeft", minutesText(left)) or getText(KEY .. "CheeseDrained"))
        return table.concat(lines, "\n")
    end
    if M.isFirm(record) then
        table.insert(lines, getText(KEY .. "CheeseFirm"))
        return table.concat(lines, "\n")
    end
    table.insert(lines, left > 0 and say(KEY .. "CheeseDrainLeft", minutesText(left)) or getText(KEY .. "CheeseDrainedFresh"))
    local firmLeft = M.firmHoursLeft(record, (FluidAgeing.placeOfItem(item)))
    local culture = (record.culture or 0) > 0 and "Cultured" or "Raw"
    table.insert(lines, firmLeft and say(KEY .. "CheeseFirmIn" .. culture, minutesText(firmLeft)) or getText(KEY .. "CheeseFirmStalled"))
    return table.concat(lines, "\n")
end)

Events.OnFillInventoryObjectContextMenu.Add(function(playerNum, context, items)
    local bundle = UI.firstSelected(items, function(item)
        return M.DRAINING_BUNDLES[item:getFullType()] == true
    end)
    if not bundle then return end
    local playerObj = getSpecificPlayer(playerNum)
    local kind = M.cheeseKind(bundle:getModData()[M.DRAIN_KEY])
    local option = context:addOption(getText(kind.unwrap), playerObj, function(player, item)
        ISInventoryPaneContextMenu.transferIfNeeded(player, item)
        ISTimedActionQueue.add(TPUnwrapCheese:new(player, item))
    end, bundle)
    option.iconTexture = getTexture(UNWRAP_ICONS[kind.piece] or CHEESE_ICON)
    local record = M.lookBundle(bundle, now())
    local refusal = M.unwrapRefusal(bundle, now())
    if not refusal and M.firms(record) then
        option.iconTexture = getTexture(M.isFirm(record) and FIRM_CURD_ICON or CHEESE_ICON)
        UI.tooltip(option, getText(KEY .. (M.isFirm(record) and "UnwrapGivesFirm" or "UnwrapGivesFresh")))
    end
    if refusal == "Draining" then
        UI.disable(option, say(KEY .. "CheeseDrainLeft", minutesText(M.drainHoursLeft(bundle:getModData()[M.DRAIN_KEY], now()))))
    elseif refusal then
        UI.disable(option, getText(KEY .. "CheeseNoRecord"))
    end
end)
