-- Every keeper's ledger takes the World's ten-minute weather reading: a keeper the World forgets to record never ages
-- its items (the hard cheese's wheels stood still in the long save, Dairy 0.0.62). Run from the mod folder:
-- luajit tests/test_world_weather.lua
local H = dofile((os.getenv("TPCORE") or "../TraditionalPreservationCore") .. "/tests/harness.lua")
local check = H.check
H.useModPaths()
H.installClock(100)
H.installModData()
H.installEvents()
H.installGetText()

function getClimateManager()
    return { isUpdated = function() return true end, getTemperature = function() return 18 end,
        getHumidity = function() return 50 end, getPrecipitationIntensity = function() return 0 end,
        getPrecipitationIsSnow = function() return false end }
end
SandboxVars = { TraditionalPreservationDairy = {} }
function getCell() return { getGridSquare = function() return nil end } end
local player = H.player({ z = -1 })
function getPlayer() return player end

require "TraditionalPreservationDairy"
-- The yoghurt keeping is the one shared file the main one doesn't require (the game loads every shared file).
require "TraditionalPreservationDairyYoghurt"
local M = TraditionalPreservationDairy
function isClient() return false end
MapObjects = { OnLoadWithSprite = function() end }
dofile("42/media/lua/server/TraditionalPreservationDairyWorld.lua")
-- No player carries anything here: the reading's carried-item looks have nothing to do.
require("TraditionalPreservationCore/Station").eachPlayer = function() end

-- Every PlaceKeeping keeper the mod makes (M.<NAME>_KEEPER with a recordWeather).
local keepers = {}
for name, value in pairs(M) do
    if type(name) == "string" and name:match("_KEEPER$") and type(value) == "table" and value.recordWeather then
        keepers[name] = value
    end
end
check("the keepers are found", keepers.HARD_KEEPER ~= nil and keepers.BRINED_KEEPER ~= nil and keepers.BUTTER_KEEPER ~= nil)

for name, keeper in pairs(keepers) do keeper.ledger() end
H.setHours(110)
H.fire("EveryTenMinutes")
for name, keeper in pairs(keepers) do
    check(name .. "'s ledger is recorded by the World's reading", keeper.ledger().lastHour == 110)
end

H.done()
