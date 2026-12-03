-- Traditional Preservation (Dairy): the hand jobs at a Draining Board (TraditionalPreservationDairyBoard). "put" lays a
-- carried Fresh Cheese (Draining) on it; "unwrap" unwraps every drained bundle on it into the inventory (the cheese and
-- the cloths); "take" takes every bundle back as it is.
require "TimedActions/ISBaseTimedAction"
require "TraditionalPreservationDairy"

TPDrainingBoard = ISBaseTimedAction:derive("TPDrainingBoard")

local M = TraditionalPreservationDairy
local Action = require "TraditionalPreservationCore/Action"
local DURATION = { put = 50, unwrap = 80, take = 50 }

local function now()
    return getGameTime():getWorldAgeHours()
end

function TPDrainingBoard:isValid()
    if not self.station:getSquare() then return false end
    local board = M.boardOf(self.station)
    if self.mode == "put" then
        return self.character:getInventory():containsRecursive(self.item)
            and M.putOnRefusal(board, self.item:getModData()[M.DRAIN_KEY]) == nil
    end
    if self.mode == "unwrap" then return (M.boardCounts(board, now())) > 0 end
    return #board.bundles > 0
end

function TPDrainingBoard:waitToStart()
    self.character:faceThisObject(self.station)
    return self.character:shouldBeTurning()
end

function TPDrainingBoard:start()
    self:setActionAnim("Loot")
end

function TPDrainingBoard:complete()
    local inventory = self.character:getInventory()
    if self.mode == "put" then
        M.bundleOntoBoard(self.station, self.item, now())
    else
        M.bundlesOffBoard(self.station, inventory, now(), self.mode == "unwrap")
    end
    if TraditionalPreservationDairyWorld then TraditionalPreservationDairyWorld.refresh(self.station) end
    return true
end

function TPDrainingBoard:perform()
    ISBaseTimedAction.perform(self)
end

function TPDrainingBoard:getDuration()
    return Action.duration(self.character, DURATION[self.mode])
end

-- mode "put" (item: the bundle), "unwrap" or "take".
function TPDrainingBoard:new(character, station, mode, item)
    local o = ISBaseTimedAction.new(self, character)
    o.station = station
    o.mode = mode
    o.item = item
    o.maxTime = o:getDuration()
    return o
end
