-- Traditional Preservation (Dairy): Churn Butter, one Butter at the churn (TraditionalPreservationDairyChurn). A
-- churning is one of these a Butter, queued together, so cancelling keeps the Butters made and the cream not yet
-- churned. share is the Butter's of a whole one (the last of a churning may be smaller).
require "TimedActions/ISBaseTimedAction"
require "TraditionalPreservationDairy"

TPChurnButter = ISBaseTimedAction:derive("TPChurnButter")

local M = TraditionalPreservationDairy
local Action = require "TraditionalPreservationCore/Action"

-- The churn still stands and still holds cream.
function TPChurnButter:isValid()
    if not self.station:getSquare() then return false end
    local held = M.churnContents(self.station:getFluidContainer())
    return held.cream > 0.001 and held.rotten <= 0.001 and held.other <= 0.001
end

function TPChurnButter:waitToStart()
    self.character:faceThisObject(self.station)
    return self.character:shouldBeTurning()
end

function TPChurnButter:update()
    self.character:faceThisObject(self.station)
end

function TPChurnButter:start()
    self:setActionAnim("Loot")
    self.character:SetVariable("LootPosition", "Mid")
end

function TPChurnButter:complete()
    local share = M.churnOne(self.station, self.share)
    if not share then return false end
    local butter = self.character:getInventory():AddItem(M.BUTTER)
    if butter then
        M.butterOfShare(butter, share)
        M.keepButter(butter)
        sendAddItemToContainer(self.character:getInventory(), butter)
    end
    self.character:getXp():AddXP(Perks.Cooking, M.CHURN_XP * share)
    if M.afterChurnChange then M.afterChurnChange(self.station) end
    return true
end

function TPChurnButter:perform()
    ISBaseTimedAction.perform(self)
end

function TPChurnButter:getDuration()
    return Action.duration(self.character, math.max(math.floor(M.CHURN_TIME * self.share), 50))
end

function TPChurnButter:new(character, station, share, index, count)
    local o = ISBaseTimedAction.new(self, character)
    o.station = station
    o.share = share
    o.index, o.count = index, count
    o.maxTime = o:getDuration()
    return o
end
