-- Traditional Preservation (Dairy): Add Culture at the copper vat (TraditionalPreservationDairyCulture): stirs a carried
-- yogurt, or a container's Whey (Souring) or kefir, into the vat's raw milk before the rennet.
require "TimedActions/ISBaseTimedAction"
require "TraditionalPreservationDairy"

TPAddCulture = ISBaseTimedAction:derive("TPAddCulture")

local M = TraditionalPreservationDairy
local Fire = require "TraditionalPreservationCore/Fire"
local Action = require "TraditionalPreservationCore/Action"
local DURATION = 60

function TPAddCulture:isValid()
    if not self.fire:getSquare() then return false end
    local vat = Fire.kettleOf(self.fire)
    if not vat or not self.character:getInventory():containsRecursive(self.item) then return false end
    return M.cultureFrom(vat, self.item) ~= nil
end

function TPAddCulture:waitToStart()
    self.character:faceThisObject(self.fire)
    return self.character:shouldBeTurning()
end

function TPAddCulture:start()
    self:setActionAnim("Loot")
end

function TPAddCulture:complete()
    local vat = Fire.kettleNow(self.fire)
    if not vat then return true end
    M.cultureInto(vat, self.item, self.character)
    Fire.redraw(self.fire)
    return true
end

function TPAddCulture:perform()
    ISBaseTimedAction.perform(self)
end

function TPAddCulture:getDuration()
    return Action.duration(self.character, DURATION)
end

function TPAddCulture:new(character, fire, item)
    local o = ISBaseTimedAction.new(self, character)
    o.fire = fire
    o.item = item
    o.maxTime = o:getDuration()
    return o
end
