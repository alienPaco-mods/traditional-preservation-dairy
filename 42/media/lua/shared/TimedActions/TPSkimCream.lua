-- Traditional Preservation (Dairy): Skim the Cream. Takes the cream risen on a container of raw milk off into an empty
-- container the player carries, as much as it holds; the milk left is Skim Milk (with whole milk where a deep vessel
-- left fat down). Both keep the milk's age (TraditionalPreservationDairyCream).
require "TimedActions/ISBaseTimedAction"
require "TraditionalPreservationDairy"

TPSkimCream = ISBaseTimedAction:derive("TPSkimCream")

local M = TraditionalPreservationDairy
local Action = require "TraditionalPreservationCore/Action"
local DURATION = 120

-- The source is a carried container, or a Setting Pan the player stands by (still in the world).
function TPSkimCream:isValid()
    local inventory = self.character:getInventory()
    local target = self.target:getFluidContainer()
    local source = instanceof(self.source, "InventoryItem") and inventory:containsRecursive(self.source)
        or (not instanceof(self.source, "InventoryItem") and self.source:getSquare() ~= nil)
    return source and inventory:containsRecursive(self.target) and target ~= nil and target:isEmpty()
end

function TPSkimCream:start()
    self:setActionAnim("Loot")
end

function TPSkimCream:complete()
    local litres = M.skimCream(self.source, self.target)
    if litres then self.character:getXp():AddXP(Perks.Cooking, M.SKIM_XP) end
    -- A Setting Pan in the world redraws; a carried container has nothing to redraw.
    if litres and M.afterPanChange and not instanceof(self.source, "InventoryItem") then M.afterPanChange(self.source) end
    return litres ~= nil
end

function TPSkimCream:perform()
    ISBaseTimedAction.perform(self)
end

function TPSkimCream:getDuration()
    return Action.duration(self.character, DURATION)
end

function TPSkimCream:new(character, source, target)
    local o = ISBaseTimedAction.new(self, character)
    o.source = source
    o.target = target
    o.maxTime = o:getDuration()
    return o
end
