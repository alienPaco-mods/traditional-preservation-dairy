-- Traditional Preservation (Dairy): the acid curd's menu rows and window (TraditionalPreservationDairyAcidCurd; mock
-- art/acid_curd_mock.png). The Stone Hearth's cauldron, through TP Core's CauldronUI.addMenu, addRows, addTank and
-- addNotes: Add Vinegar into steaming fresh milk (paneer), Take the Curd once the tvorog or paneer is under its whey,
-- as menu rows and window buttons; the tank says how the tvorog forms. The copper vat's own rows (CopperVatUI) take
-- the curd, tank words and notes from here (M.takeAcidCurdAction, M.acidCurdTank, M.acidCurdNotes). A carried pot of
-- steaming milk: Curdle with Vinegar (fresh or scalded) or Strain the Curd (soured) into a carried cloth.
require "TimedActions/TPAcidCurd"
require "TimedActions/TPVatCurd"
local UI = require "TraditionalPreservationCore/UI"
local CauldronUI = require "TraditionalPreservationCore/CauldronUI"
local CauldronFluid = require "TraditionalPreservationCore/CauldronFluid"
local InfoWindow = require "TraditionalPreservationCore/InfoWindow"
local M = TraditionalPreservationDairy

local say = UI.say
local KEY = "IGUI_TraditionalPreservationDairy_"
local MENU = "ContextMenu_TraditionalPreservationDairy_"
local VINEGAR_ICON = "Item_Vinegar"
local DRAINING_ICON = "media/textures/Item_FreshCheeseDraining.png"
local CURD_COLOUR = { 0.96, 0.95, 0.9 }
local DRY_COLOUR = { 0.94, 0.89, 0.75 }
local NOTE_AMBER = InfoWindow.BAND_WAITING[1]
local FORMED = { tvorog = "TvorogFormed", tvorogDry = "TvorogDryFormed", paneer = "PaneerFormed" }

local function now()
    return getGameTime():getWorldAgeHours()
end

local function onTake(playerObj, fire, cloths)
    for _, cloth in ipairs(cloths or {}) do ISInventoryPaneContextMenu.transferIfNeeded(playerObj, cloth) end
    if not luautils.walkAdj(playerObj, fire:getSquare(), true) then return end
    ISTimedActionQueue.add(TPVatCurd:new(playerObj, fire, "take", cloths))
end

local function onPaneer(playerObj, fire)
    if not luautils.walkAdj(playerObj, fire:getSquare(), true) then return end
    ISTimedActionQueue.add(TPAcidCurd:new(playerObj, "paneer", fire))
end

-- Take the Curd for an acid curd: { mode, title, icon, enabled, tooltip, cloth }, or nil with none in the kettle.
function M.takeAcidCurdAction(playerObj, kettle)
    local kind = M.acidCurdIn(kettle)
    if not kind then return nil end
    local action = { mode = "take", title = getText(MENU .. "TakeCurd"), icon = DRAINING_ICON }
    if M.curdState(kettle, now()) == "Settling" then
        action.enabled, action.tooltip = false, say(KEY .. "VatCurdSettling", UI.shortDuration(M.settleHoursLeft(kettle, now())))
        return action
    end
    action.cloth = M.curdClothsFor(kettle, playerObj:getInventory())
    action.enabled = #action.cloth >= 1
    action.tooltip = action.enabled and say(KEY .. "AcidTakeHelp", UI.itemName(action.cloth[1]),
        string.format("%.1f", kettle[M.CURD_KG_KEY]), UI.shortDuration(M.CHEESE_KINDS[kind].drainHours))
        or getText(KEY .. "VatTakeNoCloth")
    return action
end

-- Add Vinegar into the kettle's milk: { title, icon, enabled, tooltip }, or nil when it holds no fresh milk.
local function paneerAction(playerObj, kettle)
    if (kettle.ml or 0) <= 0 or not M.freshMilkParts(CauldronFluid.partsOf(kettle)) then return nil end
    local need = M.paneerUsesFor(kettle.ml)
    local uses = math.floor(M.vinegarCarried(playerObj) + 1e-6)
    local action = { title = say(MENU .. "AddVinegarPaneer", tostring(need)), icon = VINEGAR_ICON }
    local refusal = M.paneerRefusal(kettle) or (uses <= 0 and "NoVinegar") or nil
    if refusal then
        action.enabled, action.tooltip = false, say(KEY .. "Paneer" .. refusal, UI.degrees(CauldronFluid.HOT_C))
        return action
    end
    action.enabled = true
    action.tooltip = uses < need and say(KEY .. "PaneerShort", tostring(uses), tostring(need))
        or say(KEY .. "PaneerHelp", tostring(need), string.format("%.0f", kettle.ml / 1000))
    return action
end

-- The tank's words for an acid curd, forming or formed; true when it set them. kettleMl the kettle's size.
function M.acidCurdTank(kettle, tank, kettleMl)
    local stage = M.tvorogStage(kettle)
    if not stage then return false end
    if stage == "Forming" then
        tank.state = say(KEY .. "TvorogForming", UI.shortDuration(M.tvorogHoursLeft(kettle) or 0))
        tank.working = { speed = M.tvorogSpeed(kettle.tempC or 0), foam = 0 }
        if kettle[M.TVOROG_DRY_KEY] or (kettle.tempC or 0) >= CauldronFluid.HOT_C then
            tank.under, tank.stateColour = getText(KEY .. "TvorogDryWarning"), NOTE_AMBER
        end
        return true
    end
    if stage == "TooCool" then
        tank.state, tank.stateColour = say(KEY .. "TvorogTooCool", UI.degrees(M.TVOROG_POINTS[1][1])), NOTE_AMBER
        return true
    end
    local kg = kettle[M.CURD_KG_KEY]
    tank.settled = { share = math.min(kg / (kettleMl / 1000), 1), colour = stage == "tvorogDry" and DRY_COLOUR or CURD_COLOUR }
    if M.curdState(kettle, now()) == "Settling" then
        tank.state = say(KEY .. "VatCurdSettling", UI.shortDuration(M.settleHoursLeft(kettle, now())))
    else
        tank.state = getText(KEY .. FORMED[stage])
    end
    tank.under = say(KEY .. "VatCurdKg", string.format("%.1f", kg))
    if stage == "tvorog" and (kettle.tempC or 0) >= CauldronFluid.HOT_C then
        tank.under, tank.stateColour = getText(KEY .. "TvorogDryWarning"), NOTE_AMBER
    end
    return true
end

-- Info notes for an acid curd (paneer the cauldron's only); true when it gave them.
function M.acidCurdNotes(kettle, notes, paneer)
    if (kettle.ml or 0) <= 0 then return false end
    if M.acidCurdIn(kettle) then
        table.insert(notes, getText(KEY .. "HelpAcidCurd"))
        return true
    end
    if M.tvorogWorks(kettle) then
        table.insert(notes, say(KEY .. "HelpTvorog", UI.degrees(M.TVOROG_FULL_C)))
        return true
    end
    if paneer and M.freshMilkParts(CauldronFluid.partsOf(kettle)) then
        table.insert(notes, say(KEY .. "HelpPaneer", string.format("%.0f", M.PANEER_ML_PER_USE / 1000)))
        return true
    end
    return false
end

-- The cauldron

local function addOption(menu, action, fn)
    local option = menu:addOption(action.title, nil, fn)
    option.iconTexture = getTexture(action.icon)
    if action.enabled then UI.tooltip(option, action.tooltip) else UI.disable(option, action.tooltip) end
end

CauldronUI.addMenu(function(menu, playerObj, fire, cauldron)
    local paneer = paneerAction(playerObj, cauldron)
    if paneer then addOption(menu, paneer, function() onPaneer(playerObj, fire) end) end
    local take = M.takeAcidCurdAction(playerObj, cauldron)
    if take then addOption(menu, take, function() onTake(playerObj, fire, take.cloth) end) end
end)

CauldronUI.addRows(function(window, y, fireView)
    local cauldron, playerObj, fire = fireView.part, fireView.playerObj, fireView.fire
    local buttons = {}
    local paneer = cauldron and paneerAction(playerObj, cauldron)
    if paneer then
        table.insert(buttons, { title = paneer.title, icon = paneer.icon, enabled = paneer.enabled, tooltip = paneer.tooltip,
            onClick = function() onPaneer(playerObj, fire) end })
    end
    local take = cauldron and M.takeAcidCurdAction(playerObj, cauldron)
    if take then
        table.insert(buttons, { title = take.title, icon = take.icon, enabled = take.enabled, tooltip = take.tooltip,
            onClick = function() onTake(playerObj, fire, take.cloth) end })
    end
    return window:buttonRow(y, buttons)
end)

CauldronUI.addTank(function(fireView, tank)
    local cauldron = fireView.part
    if cauldron and (cauldron.ml or 0) > 0 then M.acidCurdTank(cauldron, tank, CauldronFluid.CAULDRON.ml) end
end)

CauldronUI.addNotes(function(fireView, notes)
    if fireView.part then M.acidCurdNotes(fireView.part, notes, true) end
end)

-- A pot of steaming milk

Events.OnFillInventoryObjectContextMenu.Add(function(playerNum, context, items)
    local playerObj = getSpecificPlayer(playerNum)
    local pot = UI.firstSelected(items, function(item) return M.potCurdKind(item, now(), playerObj) ~= nil end)
    if not pot then return end
    local kind = M.potCurdKind(pot, now(), playerObj)
    local cloth = M.curdCloth(playerObj:getInventory())
    local parts = CauldronFluid.partsIn(pot:getFluidContainer())
    local option = context:addOption(getText(MENU .. (kind == "paneer" and "CurdleVinegar" or "StrainCurd")), nil, function()
        ISInventoryPaneContextMenu.transferIfNeeded(playerObj, pot)
        ISInventoryPaneContextMenu.transferIfNeeded(playerObj, cloth)
        ISTimedActionQueue.add(TPAcidCurd:new(playerObj, "pot", pot, cloth))
    end)
    option.iconTexture = getTexture(kind == "paneer" and VINEGAR_ICON or DRAINING_ICON)
    if not cloth then return UI.disable(option, getText(KEY .. "PotNoCloth")) end
    local ml = 0
    for _, partMl in pairs(parts) do ml = ml + partMl end
    if kind == "tvorogDry" then
        return UI.tooltip(option, say(KEY .. "PotTvorogHelp", UI.itemName(cloth), string.format("%.2f", M.acidCurdOf(parts, kind))))
    end
    local need = M.paneerUsesFor(ml)
    local uses = math.min(need, math.floor(M.vinegarCarried(playerObj) + 1e-6))
    if uses <= 0 then return UI.disable(option, getText(KEY .. "PaneerNoVinegar")) end
    UI.tooltip(option, say(KEY .. "PotPaneerHelp", tostring(uses), UI.itemName(cloth),
        string.format("%.2f", M.acidCurdOf(parts, kind, uses / need))))
end)
