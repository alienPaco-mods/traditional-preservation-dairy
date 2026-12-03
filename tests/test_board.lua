-- Checks the Draining Board (TraditionalPreservationDairyBoard.lua) outside the game: four bundles at most, the whey
-- they drop running into its 10 L bucket (none of what dropped before they went on), drained ones unwrapped and the
-- rest kept, Take All, and the bucket's rules.
-- Run from the mod folder: luajit tests/test_board.lua
local H = dofile((os.getenv("TPCORE") or "../TraditionalPreservationCore") .. "/tests/harness.lua")
local check, near = H.check, H.near
H.useModPaths()
H.installClock(100)
H.installModData()
H.installEvents()
H.installGetText()
SandboxVars = { FoodRotSpeed = 3 }
function isClient() return false end
function getDebug() return false end
function instanceof(object, class) return type(object) == "table" and (object.class == class or class == "InventoryItem") end
ButcheringUtil = { getCarcassName = function() return "" end, getAnimalDef = function() return nil end,
    butcherAnimalFromGround = function() return "" end }
function setAnimalBodyData() end
getScriptManager = function() return { FindItem = function() return { getActualWeight = function() return 0.4 end } end } end
Fluid = { Get = function(name) return { name = name } end }

dofile("42/media/lua/shared/TraditionalPreservationDairy.lua")
local M = TraditionalPreservationDairy
local CauldronFluid = require "TraditionalPreservationCore/CauldronFluid"
local KETTLE = { ml = 60000, litTau = 0.6, outTau = 1.5, bankedC = 35, bankedTau = 0.5 }

local function record(kg, start, dripMl)
    return M.drainRecord({ kg = kg, food = M.CHEESE_FOOD.whole, cutAt = start, dripMl = dripMl }, "Base.RippedSheets", start)
end

-- The board's record and its room
local board = { bundles = {} }
check("an empty board has room for 4", M.boardRoom(board) == 4 and M.BOARD_MOST == 4)
local early = record(2.4, 10, 2000)
check("a bundle put on 3 hours in: its first 1,500 ml stay lost", M.putOnBoard(board, early, 13) and near(early.collected, 1500))
check("the rest drips into the bucket by 6 hours: 500 ml", near(M.boardDrip(board, 16), 500) and M.boardDrip(board, 20) == 0)
for i = 1, 3 do M.putOnBoard(board, record(1.2, 20, 1000), 20) end
check("four on: full, a fifth refused", M.boardRoom(board) == 0 and M.putOnRefusal(board, record(1, 20, 0)) == "Full"
    and not M.putOnBoard(board, record(1, 20, 0), 20))
check("not a draining cheese: refused", M.putOnRefusal({ bundles = {} }, nil) == "NotDraining")
check("three new ones drop 2,250 ml in their first 3 hours", near(M.boardDrip(board, 23), 2250))
local drained, draining = M.boardCounts(board, 23)
check("at hour 23: one drained, three draining", drained == 1 and draining == 3)
local taken = M.takeOffBoard(board, 23, true)
check("Unwrap Done takes only the drained one, the rest stay in order", #taken == 1 and taken[1] == early and #board.bundles == 3)
taken = M.takeOffBoard(board, 23)
check("Take All takes the rest", #taken == 3 and #board.bundles == 0)

-- The bucket in the game: whey only, filled by the board, up to 10 L
Fluid = { Get = function(name) return { name = name } end }
FluidFilter = { FilterType = { Whitelist = 1 }, new = function()
    local f = { names = {} }
    function f:setFilterType() end
    function f:add(fluid) self.names[fluid.name] = true end
    return f
end }
local bucket = { amount = 9.8, locked = false }
function bucket:getWhitelist() return self.whitelist end
function bucket:setWhitelist(w) self.whitelist = w end
function bucket:isInputLocked() return self.locked end
function bucket:setInputLocked(l) self.locked = l end
function bucket:getCapacity() return 10 end
function bucket:getAmount() return self.amount end
function bucket:addFluid(name, litres) assert(not self.locked, "added while locked") self.amount = self.amount + litres self.name = name end
function bucket:isEmpty() return self.amount <= 0 end
local modData = {}
local station = { getFluidContainer = function() return bucket end, getModData = function() return modData end,
    hasModData = function() return true end }
local Station = require "TraditionalPreservationCore/Station"
local realMovable = Station.movableData
Station.movableData = function() modData.movableData = modData.movableData or {} return modData.movableData end
local onBoard = M.boardOf(station)
M.putOnBoard(onBoard, record(2.4, 100, 1000), 100)
M.updateBoard(station, 106)
check("the bucket: whey only, shut to the player, filled up to its 10 L (the rest to the floor)",
    bucket.whitelist.names[M.SWEET_WHEY] and bucket.locked and near(bucket.amount, 10) and bucket.name == M.SWEET_WHEY)
Station.movableData = realMovable

H.done()
