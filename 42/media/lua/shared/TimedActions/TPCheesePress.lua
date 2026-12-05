-- Traditional Preservation (Dairy): the hand jobs at a Cheese Press (TraditionalPreservationDairyHardCheese). "put"
-- sets a carried Cheese (Pressing) in a hoop under its board and stone; "done" takes every pressed wheel out (unsalted
-- Green Cheese Wheels and their cloths); "take" takes every bundle back as it is; "takeOne" and "doneOne" do it for one
-- (record: its pressing record in the press, a piece list row's).
require "TimedActions/ISBaseTimedAction"
require "TraditionalPreservationDairy"

TPCheesePress = ISBaseTimedAction:derive("TPCheesePress")

local M = TraditionalPreservationDairy
local Action = require "TraditionalPreservationCore/Action"
local DURATION = { put = 80, done = 80, take = 50, takeOne = 40, doneOne = 60 }

local function now()
    return getGameTime():getWorldAgeHours()
end

function TPCheesePress:isValid()
    if not self.station:getSquare() then return false end
    local press = M.pressOf(self.station)
    if self.mode == "put" then
        return self.character:getInventory():containsRecursive(self.item)
            and M.pressRefusal(press, self.item:getModData()[M.PRESSING_KEY]) == nil
    end
    if self.mode == "done" then return (M.pressCounts(press, now())) > 0 end
    if self.mode == "takeOne" or self.mode == "doneOne" then
        for _, record in ipairs(press.wheels) do
            if record == self.record then return self.mode == "takeOne" or M.isPressed(record, now()) end
        end
        return false
    end
    return #press.wheels > 0
end

function TPCheesePress:waitToStart()
    self.character:faceThisObject(self.station)
    return self.character:shouldBeTurning()
end

function TPCheesePress:start()
    self:setActionAnim("Loot")
end

function TPCheesePress:complete()
    local inventory = self.character:getInventory()
    if self.mode == "put" then
        M.bundleIntoPress(self.station, self.item, now())
    else
        local done = self.mode == "done" or self.mode == "doneOne"
        M.takeFromPress(self.station, inventory, now(), done, self.record)
    end
    if TraditionalPreservationDairyWorld then TraditionalPreservationDairyWorld.refresh(self.station) end
    return true
end

function TPCheesePress:perform()
    ISBaseTimedAction.perform(self)
end

function TPCheesePress:getDuration()
    return Action.duration(self.character, DURATION[self.mode])
end

-- mode "put" (item: the bundle), "done" or "take"; "takeOne" or "doneOne" (record: the bundle's in the press).
function TPCheesePress:new(character, station, mode, item, record)
    local o = ISBaseTimedAction.new(self, character)
    o.station = station
    o.mode = mode
    o.item = item
    o.record = record
    o.maxTime = o:getDuration()
    return o
end
