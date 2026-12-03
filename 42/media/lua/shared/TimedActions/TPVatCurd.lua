-- Traditional Preservation (Dairy): the curd at the copper vat (TraditionalPreservationDairyCurd). "cut" cuts the
-- set curd with a carried sharp knife: the vat holds whey with the curd settling under it. "take" ladles the settled
-- curd into a carried cloth: Fresh Cheese (Draining) in the inventory, the whey left in the vat.
require "TimedActions/ISBaseTimedAction"
require "TraditionalPreservationDairy"

TPVatCurd = ISBaseTimedAction:derive("TPVatCurd")

local M = TraditionalPreservationDairy
local Fire = require "TraditionalPreservationCore/Fire"
local Action = require "TraditionalPreservationCore/Action"
local DURATION = { cut = 150, take = 200 }

local function now()
    return getGameTime():getWorldAgeHours()
end

function TPVatCurd:isValid()
    if not self.fire:getSquare() then return false end
    local vat = Fire.kettleOf(self.fire)
    if not vat then return false end
    if self.mode == "cut" then return M.curdSet(vat) and Action.hasTool(self.character, M.CUT_TAG) end
    return M.curdState(vat, now()) == "Settled" and self.character:getInventory():containsRecursive(self.cloth)
end

function TPVatCurd:waitToStart()
    self.character:faceThisObject(self.fire)
    return self.character:shouldBeTurning()
end

function TPVatCurd:start()
    self:setActionAnim("Loot")
end

function TPVatCurd:complete()
    local vat, kettle = Fire.kettleNow(self.fire)
    if not vat then return true end
    if self.mode == "cut" then
        M.cutCurd(vat, now(), kettle)
    else
        M.curdIntoCloth(vat, self.cloth, self.character:getInventory(), now())
    end
    Fire.redraw(self.fire)
    return true
end

function TPVatCurd:perform()
    ISBaseTimedAction.perform(self)
end

function TPVatCurd:getDuration()
    return Action.duration(self.character, DURATION[self.mode])
end

-- mode "cut" or "take"; cloth for "take".
function TPVatCurd:new(character, fire, mode, cloth)
    local o = ISBaseTimedAction.new(self, character)
    o.fire = fire
    o.mode = mode
    o.cloth = cloth
    o.maxTime = o:getDuration()
    return o
end
