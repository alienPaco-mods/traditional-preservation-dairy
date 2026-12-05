-- Traditional Preservation (Dairy): a carried cheese wheel (TraditionalPreservationDairyHardCheese). "salt" rubs it
-- with salt from what is in reach, a use a kg: its ripening starts. "cut" cuts one Hard Cheese piece off a ripe wheel
-- with a sharp knife, "cutAll" the whole wheel into pieces.
require "TimedActions/ISBaseTimedAction"
require "TraditionalPreservationDairy"

TPCheeseWheel = ISBaseTimedAction:derive("TPCheeseWheel")

local M = TraditionalPreservationDairy
local Action = require "TraditionalPreservationCore/Action"
local Uses = require "TraditionalPreservationCore/Uses"
local DURATION = { salt = 120, cut = 60, cutAll = 200 }

local function now()
    return getGameTime():getWorldAgeHours()
end

function TPCheeseWheel:isValid()
    if not self.character:getInventory():containsRecursive(self.item) then return false end
    if self.mode == "salt" then
        return M.saltRefusal(self.item, Uses.count(self.character, ItemTag.SALT)) == nil
    end
    return M.cutRefusal(self.item, Action.hasTool(self.character, M.CUT_TAG)) == nil
end

function TPCheeseWheel:start()
    self:setActionAnim("Loot")
end

function TPCheeseWheel:complete()
    if self.mode == "salt" then
        local wheel = self.item:getModData()[M.WHEEL_KEY]
        local uses = M.saltUses(wheel)
        if M.saltWheel(self.item, now()) then Uses.take(self.character, ItemTag.SALT, uses) end
    else
        M.cutWheel(self.item, self.character:getInventory(), self.mode == "cutAll", now())
    end
    return true
end

function TPCheeseWheel:perform()
    ISBaseTimedAction.perform(self)
end

function TPCheeseWheel:getDuration()
    return Action.duration(self.character, DURATION[self.mode])
end

-- mode "salt", "cut" or "cutAll"; item the wheel (whole or cut).
function TPCheeseWheel:new(character, item, mode)
    local o = ISBaseTimedAction.new(self, character)
    o.item = item
    o.mode = mode
    o.maxTime = o:getDuration()
    return o
end
