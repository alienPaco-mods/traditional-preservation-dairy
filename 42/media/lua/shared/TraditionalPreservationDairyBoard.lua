-- Traditional Preservation (Dairy): the Draining Board (user, session 86; mock art/draining_board_mock.png). A grooved
-- plank sloping to a bucket: up to BOARD_MOST Fresh Cheese (Draining) or Ricotta (Draining) bundles lie on it, each its draining record
-- (TraditionalPreservationDairyCurd) kept in the board's movableData, and the whey they drop (M.takeDrip) runs into the
-- bucket, the board's 10 L fluid container, as Whey (Fresh); past full it runs to the floor. A bundle drains the same
-- 6 hours anywhere; in the inventory its whey is lost, so the board adds the whey, not the draining (no station
-- gating). Put On takes a carried bundle (its whey dropped so far stays lost); Take All gives the bundles back as they
-- are, Unwrap Done unwraps the drained ones into the inventory. Required by TraditionalPreservationDairy.lua, whose M it
-- adds to.
TraditionalPreservationDairy = TraditionalPreservationDairy or {}
local M = TraditionalPreservationDairy
local Station = require "TraditionalPreservationCore/Station"
local FluidAgeing = require "TraditionalPreservationCore/FluidAgeing"
local Fire = require "TraditionalPreservationCore/Fire"
local Tiles = require "TraditionalPreservationDairy/Tiles"

M.BOARD_SPRITE = Tiles.BOARD
M.BOARD_BUNDLE_OVERLAYS = Tiles.BOARD_BUNDLES
M.BOARD_WHEY_OVERLAY = Tiles.BOARD_WHEY
M.BOARD_MOST = Tiles.BOARD_MOST or 4
M.BOARD_ML = 10000             -- the bucket, as the entity script's FluidContainer
M.BOARD_KEY = "tpdBoard"       -- the board's record in its movableData: { bundles = { draining records } }. Never rename.
M.BOARD_FLUIDS = { M.SWEET_WHEY, M.SOURING_WHEY, M.SOURED_WHEY }

-- The board's record as saved.
function M.boardOf(station)
    local board = M.stationModData(Station.movableData(station), M.BOARD_KEY)
    board.bundles = board.bundles or {}
    return board
end

function M.boardRoom(board)
    return M.BOARD_MOST - #board.bundles
end

-- Why a bundle can't go on the board ("Full", "NotDraining"), or nil.
function M.putOnRefusal(board, record)
    if not record then return "NotDraining" end
    if M.boardRoom(board) <= 0 then return "Full" end
    return nil
end

-- Lays a bundle's record on the board; the whey it dropped before is lost. Returns true when it went on.
function M.putOnBoard(board, record, now)
    if M.putOnRefusal(board, record) then return false end
    M.takeDrip(record, now)
    table.insert(board.bundles, record)
    return true
end

-- The whey every bundle has dropped since the last look, ml: what runs into the bucket.
function M.boardDrip(board, now)
    local ml = 0
    for _, record in ipairs(board.bundles) do ml = ml + M.takeDrip(record, now) end
    return ml
end

-- Bundles drained by now, and the rest.
function M.boardCounts(board, now)
    local drained = 0
    for _, record in ipairs(board.bundles) do
        if M.drainHoursLeft(record, now) <= 0 then drained = drained + 1 end
    end
    return drained, #board.bundles - drained
end

-- Takes the bundles off: all, or only the drained ones (drained true). Returns their records, the board keeping the
-- others in order.
function M.takeOffBoard(board, now, drained)
    local taken, kept = {}, {}
    for _, record in ipairs(board.bundles) do
        if not drained or M.drainHoursLeft(record, now) <= 0 then table.insert(taken, record) else table.insert(kept, record) end
    end
    board.bundles = kept
    return taken
end

-- The engine

local fluidObjects = {}
local function fluidOf(name)
    local fluid = fluidObjects[name]
    if fluid == nil then
        fluid = Fluid.Get(name) or false
        fluidObjects[name] = fluid
    end
    return fluid or nil
end

-- The bucket's rules, set whenever it is looked at (a board picked up and put down gets a fresh container from its
-- script): whey only, and shut to the player's pouring in (the board fills it).
function M.fitBoard(container)
    if not container then return end
    if not container:getWhitelist() then
        local filter = FluidFilter.new()
        filter:setFilterType(FluidFilter.FilterType.Whitelist)
        for _, name in ipairs(M.BOARD_FLUIDS) do
            local fluid = fluidOf(name)
            if fluid then filter:add(fluid) end
        end
        container:setWhitelist(filter)
    end
    if not container:isInputLocked() then container:setInputLocked(true) end
end

-- Brings the board up to now: the bundles firm at the board's place, the whey in the bucket ages (TP Core's FluidAgeing,
-- the whey kind), then the whey dropped since runs in, as much as it holds, and takes the bucket's age. Returns the board.
function M.updateBoard(station, now)
    now = now or getGameTime():getWorldAgeHours()
    local board = M.boardOf(station)
    M.fitBoard(station:getFluidContainer())
    local place, fire = Fire.placeOf(station)
    for _, record in ipairs(board.bundles) do M.updateFirm(record, now, place, fire, station) end
    FluidAgeing.look(station, now)
    M.wheyIntoBucket(station, M.boardDrip(board, now), now)
    return board
end

-- ml of whey dropped into a station's whey bucket (the Draining Board's, the Cheese Press's), as much as it holds
-- (the rest to the floor), taking the bucket's age. The bucket's rules are set first (M.fitBoard).
function M.wheyIntoBucket(station, ml, now)
    local container = station:getFluidContainer()
    if not container or ml <= 0 then return end
    local room = (container:getCapacity() - container:getAmount()) * 1000
    local poured = math.min(ml, math.max(room, 0))
    if poured > 0.5 then
        container:setInputLocked(false)
        container:addFluid(M.SWEET_WHEY, poured / 1000)
        container:setInputLocked(true)
        FluidAgeing.look(station, now)
    end
end

-- A carried bundle onto the board: its record moves over and the item goes. Returns true when it went on.
function M.bundleOntoBoard(station, item, now)
    local board = M.updateBoard(station, now)
    local record = M.lookBundle(item, now)
    if not M.putOnBoard(board, record, now) then return false end
    local container = item:getContainer()
    if container then container:DoRemoveItem(item) end
    return true
end

-- One bundle off the board by its record (a piece list row's): back as it is, or unwrapped if it has drained. Returns
-- true when it came off.
function M.bundleOffBoard(station, inventory, now, record, unwrap)
    local board = M.updateBoard(station, now)
    for index, onBoard in ipairs(board.bundles) do
        if onBoard == record then
            if unwrap and M.drainHoursLeft(record, now) > 0 then return false end
            table.remove(board.bundles, index)
            local bundle = M.bundleOf(record, inventory, now)
            if unwrap then M.unwrapCheese(bundle, inventory, now) end
            return true
        end
    end
    return false
end

-- The board's bundles back into the inventory as they are (drained only: unwrapped, their cheese and cloths instead).
-- Returns how many came off.
function M.bundlesOffBoard(station, inventory, now, unwrap)
    local board = M.updateBoard(station, now)
    local taken = M.takeOffBoard(board, now, unwrap)
    for _, record in ipairs(taken) do
        local bundle = M.bundleOf(record, inventory, now)
        if unwrap then M.unwrapCheese(bundle, inventory, now) end
    end
    return #taken
end
