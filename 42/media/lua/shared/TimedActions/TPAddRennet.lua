-- Traditional Preservation (Dairy): Add Rennet. Pours a Full or Double Dose of a carried container's liquid rennet into
-- the copper vat's milk (TraditionalPreservationDairyCurd), its strength counted; a container holding less gives all
-- it has.
require "TimedActions/ISBaseTimedAction"
require "TraditionalPreservationDairy"

TPAddRennet = ISBaseTimedAction:derive("TPAddRennet")

local M = TraditionalPreservationDairy
local Fire = require "TraditionalPreservationCore/Fire"
local Action = require "TraditionalPreservationCore/Action"
local DURATION = 60

local function now()
    return getGameTime():getWorldAgeHours()
end

function TPAddRennet:isValid()
    if not self.fire:getSquare() or not self.character:getInventory():containsRecursive(self.item) then return false end
    local vat = Fire.kettleOf(self.fire)
    return vat ~= nil and M.doseFrom(vat, self.item, self.dose, now()) ~= nil
end

function TPAddRennet:waitToStart()
    self.character:faceThisObject(self.fire)
    return self.character:shouldBeTurning()
end

function TPAddRennet:start()
    self:setActionAnim("Loot")
end

function TPAddRennet:complete()
    -- Brought up to the minute first: the dose is for the milk as it is now.
    local vat = Fire.kettleNow(self.fire)
    if vat then M.rennetInto(vat, self.item, self.dose, now()) end
    Fire.redraw(self.fire)
    return true
end

function TPAddRennet:perform()
    ISBaseTimedAction.perform(self)
end

function TPAddRennet:getDuration()
    return Action.duration(self.character, DURATION)
end

-- dose: 1 a Full Dose, 2 a Double Dose.
function TPAddRennet:new(character, fire, item, dose)
    local o = ISBaseTimedAction.new(self, character)
    o.fire = fire
    o.item = item
    o.dose = dose
    o.maxTime = o:getDuration()
    return o
end
