-- Traditional Preservation (Dairy): liquid rennet's menu and tooltips (TraditionalPreservationDairyRennet.lua). A dried
-- stomach's right click offers Soak Slices for Rennet: a row a carried container of brine, one slice or all that fit.
-- A container's tooltip tells its steeping (slices, hours left) or its rennet's strength and the dose a full vat needs.
require "TimedActions/TPSoakRennet"
local ItemTooltip = require "TraditionalPreservationCore/ItemTooltip"
local Container = require "TraditionalPreservationCore/Container"
local KeepingTooltip = require "TraditionalPreservationCore/KeepingTooltip"
local Transfer = require "TraditionalPreservationCore/Transfer"
local Action = require "TraditionalPreservationCore/Action"
local UI = require "TraditionalPreservationCore/UI"
local M = TraditionalPreservationDairy

local KEY = "IGUI_TraditionalPreservationDairy_"
local MENU = "ContextMenu_TraditionalPreservationDairy_"

local function onSoak(playerObj, stomach, vessel, count)
    ISTimedActionQueue.add(TPSoakRennet:new(playerObj, stomach, vessel, count))
end

-- One container's rows: a slice, and all that fit when that is more.
local function addVesselRows(sub, playerObj, stomach, vessel, room, icon)
    local most = math.min(room, M.slicesLeft(stomach))
    local name = vessel.item:getDisplayName()
    local one = sub:addOption(UI.say(MENU .. "SoakOneSlice", name), playerObj, onSoak, stomach, vessel.item, 1)
    one.iconTexture = icon
    if most > 1 then
        local all = sub:addOption(UI.say(MENU .. "SoakAllSlices", name, tostring(most)), playerObj, onSoak, stomach, vessel.item, most)
        all.iconTexture = icon
    end
end

local function addSoakMenu(context, playerObj, stomach)
    local option = context:addOption(getText(MENU .. "SoakSlices"))
    local icon = stomach:getTex()
    option.iconTexture = icon
    local refusal = M.sliceRefusal(stomach)
    if refusal then return UI.disable(option, getText(KEY .. refusal)) end
    if not Action.hasTool(playerObj, M.SLICE_TAG) then return UI.disable(option, getText(KEY .. "RennetNoKnife")) end
    local vessels = M.soakVessels(playerObj, stomach)
    if #vessels == 0 then return UI.disable(option, UI.say(KEY .. "RennetNoBrineHelp", tostring(M.STEEP_ML))) end
    local sub = context:getNew(context)
    context:addSubMenu(option, sub)
    for _, vessel in ipairs(vessels) do addVesselRows(sub, playerObj, stomach, vessel, vessel.room, icon) end
    UI.tooltip(option, UI.say(KEY .. "RennetSoakHelp", tostring(M.slicesLeft(stomach)), tostring(M.STEEP_ML)))
end

Events.OnFillInventoryObjectContextMenu.Add(function(playerNum, context, items)
    local stomach = UI.firstSelected(items, function(item) return M.isDriedStomach(item) end)
    if not stomach then return end
    addSoakMenu(context, getSpecificPlayer(playerNum), stomach)
end)

-- A container's tooltip: steeping, or the rennet's strength, its dose and how fast it fades where it is.
ItemTooltip.add(function(item)
    if not item.getFluidContainer or not Container.of(item) then return nil end
    local forecast = M.rennetForecast(item)
    if not forecast then return nil end
    if forecast.steeping then
        local lines = { UI.say(KEY .. "RennetSteeping", tostring(forecast.slices), UI.percent(forecast.strength)) }
        table.insert(lines, forecast.frozen and getText(KEY .. "RennetSteepFrozen")
            or UI.say(KEY .. "RennetSteepLeft", UI.hoursText(forecast.hoursLeft)))
        return table.concat(lines, "\n")
    end
    local lines = { UI.say(KEY .. "RennetStrength", UI.percent(forecast.strength)),
        UI.say(KEY .. "RennetDose", string.format("%.0f", forecast.doseMl), tostring(M.VAT_LITRES)) }
    if KeepingTooltip.shown() then
        table.insert(lines, forecast.halfDays and UI.say(KEY .. "RennetHalfLife", KeepingTooltip.days(forecast.halfDays))
            or getText(KEY .. "RennetNotFading"))
    end
    return table.concat(lines, "\n")
end)

-- Steeping catches up when a loot window shows it or as it is moved (what a player carries: the World, every ten
-- minutes).
Events.OnRefreshInventoryWindowContainers.Add(function(page, reason)
    if reason ~= "end" or page.onCharacter then return end
    local now = getGameTime():getWorldAgeHours()
    for _, button in ipairs(page.backpacks or {}) do M.steepLookIn(button.inventory, now) end
end)

Transfer.before(function(_, item)
    if item:getFluidContainer() then M.steepLook(item, getGameTime():getWorldAgeHours()) end
end)
