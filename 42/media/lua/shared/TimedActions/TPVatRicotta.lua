-- Traditional Preservation (Dairy): ricotta at the copper vat (TraditionalPreservationDairyRicotta). "vinegar" puts in
-- vinegar from what is in reach up to a full dose for the whey (or the ricotta rising); "soured" a dose of a carried
-- container's Soured Whey; "skim" ladles the risen ricotta into a carried cloth: Ricotta (Draining) in the inventory, the scotta left in the vat.
require "TimedActions/ISBaseTimedAction"
require "TraditionalPreservationDairy"

TPVatRicotta = ISBaseTimedAction:derive("TPVatRicotta")

local M = TraditionalPreservationDairy
local Fire = require "TraditionalPreservationCore/Fire"
local Action = require "TraditionalPreservationCore/Action"
local DURATION = { vinegar = 60, soured = 60, skim = 200 }

local function now()
    return getGameTime():getWorldAgeHours()
end

function TPVatRicotta:isValid()
    if not self.fire:getSquare() then return false end
    local vat = Fire.kettleOf(self.fire)
    if not vat then return false end
    if self.mode == "vinegar" then return M.acidRefusal(vat, now()) == nil and M.vinegarCarried(self.character) >= 1 end
    if not self.character:getInventory():containsRecursive(self.item) then return false end
    if self.mode == "soured" then return M.souredDoseFrom(vat, self.item, now()) ~= nil end
    return M.ricottaState(vat, now()) == "Ready"
end

function TPVatRicotta:waitToStart()
    self.character:faceThisObject(self.fire)
    return self.character:shouldBeTurning()
end

function TPVatRicotta:start()
    self:setActionAnim("Loot")
end

function TPVatRicotta:complete()
    local vat = Fire.kettleNow(self.fire)
    if not vat then return true end
    if self.mode == "vinegar" then
        M.vinegarInto(vat, self.character, now())
    elseif self.mode == "soured" then
        M.souredInto(vat, self.item, now())
    else
        M.ricottaIntoCloth(vat, self.item, self.character:getInventory(), now())
    end
    Fire.redraw(self.fire)
    return true
end

function TPVatRicotta:perform()
    ISBaseTimedAction.perform(self)
end

function TPVatRicotta:getDuration()
    return Action.duration(self.character, DURATION[self.mode])
end

-- mode "vinegar", "soured" (item the container) or "skim" (item the cloth).
function TPVatRicotta:new(character, fire, mode, item)
    local o = ISBaseTimedAction.new(self, character)
    o.fire = fire
    o.mode = mode
    o.item = item
    o.maxTime = o:getDuration()
    return o
end
