-- Traditional Preservation (Dairy): the curd at the copper vat (TraditionalPreservationDairyCurd). "cut" cuts the
-- set curd with a carried sharp knife: the vat holds whey with the curd settling under it. "take" ladles the settled
-- curd into a carried cloth: Fresh Cheese (Draining) in the inventory, the whey left in the vat; a cooked curd
-- (TraditionalPreservationDairyHardCheese) goes into one or two cloths as Cheese (Pressing).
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
    if M.curdState(vat, now()) ~= "Settled" then return false end
    local _, need = M.curdClothsFor(vat, self.character:getInventory())
    if #self.cloths < need then return false end
    for _, cloth in ipairs(self.cloths) do
        if not self.character:getInventory():containsRecursive(cloth) then return false end
    end
    return true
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
    elseif M.curdCooked(vat) then
        M.curdIntoPressing(vat, self.cloths, self.character:getInventory(), now())
    else
        M.curdIntoCloth(vat, self.cloths[1], self.character:getInventory(), now())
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

-- mode "cut" or "take"; cloths for "take": a list (M.curdClothsFor), or one cloth.
function TPVatCurd:new(character, fire, mode, cloths)
    local o = ISBaseTimedAction.new(self, character)
    o.fire = fire
    o.mode = mode
    o.cloths = (cloths == nil and {}) or (type(cloths) == "table" and cloths) or { cloths }
    o.maxTime = o:getDuration()
    return o
end
