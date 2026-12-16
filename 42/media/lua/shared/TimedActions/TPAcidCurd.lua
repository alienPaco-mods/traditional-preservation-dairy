-- Traditional Preservation (Dairy): the acid curd (TraditionalPreservationDairyAcidCurd). "paneer" puts carried
-- vinegar into the cauldron's steaming milk, up to a full dose: paneer at once under its sour whey, taken out with
-- Take the Curd (TPVatCurd). "pot" curdles a carried pot's steaming milk, with vinegar for fresh or scalded milk,
-- without for soured, into a carried cloth: Paneer or Tvorog (Draining), the sour whey left in the pot.
require "TimedActions/ISBaseTimedAction"
require "TraditionalPreservationDairy"

TPAcidCurd = ISBaseTimedAction:derive("TPAcidCurd")

local M = TraditionalPreservationDairy
local Fire = require "TraditionalPreservationCore/Fire"
local Action = require "TraditionalPreservationCore/Action"
local DURATION = { paneer = 60, pot = 150 }

local function now()
    return getGameTime():getWorldAgeHours()
end

function TPAcidCurd:isValid()
    if self.mode == "paneer" then
        if not self.fire:getSquare() then return false end
        local kettle = Fire.kettleOf(self.fire)
        return kettle ~= nil and M.paneerRefusal(kettle) == nil and M.vinegarCarried(self.character) >= 1
    end
    local inventory = self.character:getInventory()
    if not inventory:containsRecursive(self.pot) or not inventory:containsRecursive(self.cloth) then return false end
    local kind = M.potCurdKind(self.pot, now(), self.character)
    return kind ~= nil and (kind ~= "paneer" or M.vinegarCarried(self.character) >= 1)
end

function TPAcidCurd:waitToStart()
    if self.fire then self.character:faceThisObject(self.fire) end
    return self.character:shouldBeTurning()
end

function TPAcidCurd:start()
    self:setActionAnim("Loot")
end

function TPAcidCurd:complete()
    if self.mode == "pot" then
        M.potCurdIntoCloth(self.pot, self.cloth, self.character, now())
        return true
    end
    local kettle, size = Fire.kettleNow(self.fire)
    if not kettle then return true end
    M.paneerInto(kettle, self.character, now(), size)
    Fire.redraw(self.fire)
    return true
end

function TPAcidCurd:perform()
    ISBaseTimedAction.perform(self)
end

function TPAcidCurd:getDuration()
    return Action.duration(self.character, DURATION[self.mode])
end

-- mode "paneer" (target the fire) or "pot" (target the pot, with cloth).
function TPAcidCurd:new(character, mode, target, cloth)
    local o = ISBaseTimedAction.new(self, character)
    o.mode = mode
    if mode == "paneer" then o.fire = target else o.pot, o.cloth = target, cloth end
    o.maxTime = o:getDuration()
    return o
end
