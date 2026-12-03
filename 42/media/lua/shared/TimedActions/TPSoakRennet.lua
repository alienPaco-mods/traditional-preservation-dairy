-- Traditional Preservation (Dairy): Soak Slices for Rennet. Cuts slices off a carried dried stomach with a sharp knife
-- and puts them in a carried container of brine, which steeps into liquid rennet (TraditionalPreservationDairyRennet).
require "TimedActions/ISBaseTimedAction"
require "TraditionalPreservationDairy"

TPSoakRennet = ISBaseTimedAction:derive("TPSoakRennet")

local M = TraditionalPreservationDairy
local Action = require "TraditionalPreservationCore/Action"
local DURATION_BASE = 60
local DURATION_PER_SLICE = 40

function TPSoakRennet:isValid()
    local inventory = self.character:getInventory()
    return inventory:containsRecursive(self.stomach) and inventory:containsRecursive(self.vessel)
        and Action.hasTool(self.character, M.SLICE_TAG) and M.sliceRefusal(self.stomach) == nil
end

function TPSoakRennet:start()
    self:setActionAnim("Loot")
end

function TPSoakRennet:complete()
    return M.soakSlices(self.stomach, self.vessel, self.count) ~= nil
end

function TPSoakRennet:perform()
    ISBaseTimedAction.perform(self)
end

function TPSoakRennet:getDuration()
    return Action.duration(self.character, DURATION_BASE + DURATION_PER_SLICE * self.count)
end

function TPSoakRennet:new(character, stomach, vessel, count)
    local o = ISBaseTimedAction.new(self, character)
    o.stomach = stomach
    o.vessel = vessel
    o.count = count
    o.maxTime = o:getDuration()
    return o
end
