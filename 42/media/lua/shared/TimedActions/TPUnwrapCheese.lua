-- Traditional Preservation (Dairy): Unwrap the Cheese. A drained Fresh Cheese (Draining) gives its Fresh Cheese pieces
-- and the cloth back (TraditionalPreservationDairyCurd).
require "TimedActions/ISBaseTimedAction"
require "TraditionalPreservationDairy"

TPUnwrapCheese = ISBaseTimedAction:derive("TPUnwrapCheese")

local M = TraditionalPreservationDairy
local Action = require "TraditionalPreservationCore/Action"
local DURATION = 80

local function now()
    return getGameTime():getWorldAgeHours()
end

function TPUnwrapCheese:isValid()
    return self.character:getInventory():containsRecursive(self.item) and M.unwrapRefusal(self.item, now()) == nil
end

function TPUnwrapCheese:start()
    self:setActionAnim("Loot")
end

function TPUnwrapCheese:complete()
    M.unwrapCheese(self.item, self.character:getInventory(), now())
    return true
end

function TPUnwrapCheese:perform()
    ISBaseTimedAction.perform(self)
end

function TPUnwrapCheese:getDuration()
    return Action.duration(self.character, DURATION)
end

function TPUnwrapCheese:new(character, item)
    local o = ISBaseTimedAction.new(self, character)
    o.item = item
    o.maxTime = o:getDuration()
    return o
end
