-- Checks the copper cheese vat as TP Core's Stone Hearth attachment outside the game: its tiles are Stone Hearth tiles,
-- the tile and overlay for each look and fire, Fit's kit, and its kettle's heat (the session 82 numbers: banked holds
-- rennet's heat, stoked brings whey to ricotta's).
-- Run from the mod folder: luajit tests/test_copper_vat.lua
local H = dofile((os.getenv("TPCORE") or "../TraditionalPreservationCore") .. "/tests/harness.lua")
local check = H.check
H.useModPaths()
H.installClock(100)
H.installModData()
H.installEvents()
function getDebug() return false end
function instanceof(object, name) return type(object) == "table" and object.class == name end

local function colour(r, g, b) return { getRedFloat = function() return r end, getGreenFloat = function() return g end, getBlueFloat = function() return b end } end
Fluid = { Get = function(name)
    return { name = name, getFluidTypeString = function() return name end, getColor = function() return colour(0.9, 0.9, 0.85) end }
end }

local Fire = require "TraditionalPreservationCore/Fire"
local StoneHearth = require "TraditionalPreservationCore/StoneHearth"
local CauldronFluid = require "TraditionalPreservationCore/CauldronFluid"
local Doors = require "TraditionalPreservationCore/Doors"
local CopperVat = require "TraditionalPreservationDairy/CopperVat"
local Tiles = require "TraditionalPreservationDairy/Tiles"
H.checkTiles(Tiles)
local P = Tiles.PREFIX

-- Tiles
check("12 vat tiles, two facings of six looks", #Tiles.VAT_SPRITES == 12)
local tracked = {}
for _, name in ipairs(Fire.sprites()) do tracked[name] = true end
local allKnown = true
for _, name in ipairs(Tiles.VAT_SPRITES) do
    allKnown = allKnown and tracked[name] and StoneHearth.fittedByTile(name) == CopperVat.ID and Doors.facingOf(name) ~= nil
end
check("every vat tile is a Stone Hearth tile: tracked, the vat fitted by tile, its door known", allKnown)
check("the overlay isn't a hearth tile", StoneHearth.face(P .. Tiles.VAT_SURFACE) == nil)

-- Sprite by look and fire
local sprite = CopperVat.sprite
check("empty and full show the empty vat (what it holds is the overlay)", sprite("Empty", 0) == P .. Tiles.VAT_LOOKS.Empty
    and sprite("Full", 1) == P .. (Tiles.VAT_LOOKS.Empty + 1))
check("hot steams, by fire", sprite("Hot", 0, true) == P .. Tiles.VAT_LOOKS.SteamLit
    and sprite("Hot", 1, true, true) == P .. (Tiles.VAT_LOOKS.SteamBanked + 1) and sprite("Hot", 0) == P .. Tiles.VAT_LOOKS.Steam)
check("banked milk, not hot", sprite("Full", 0, true, true) == P .. Tiles.VAT_LOOKS.EmptyBanked)

-- Overlay
check("no overlay when empty", CopperVat.overlay({}, 0) == nil)
local surface, tint = CopperVat.overlay({ ml = 20000, fluid = "CowMilk", tempC = 30 }, 1)
check("milk shows as the surface, tinted", surface == P .. (Tiles.VAT_SURFACE + 1) and type(tint) == "table")

-- The attachment and its fit
local attachment = Fire.attachment(CopperVat.ID)
check("registered with its kettle", attachment.kettle == CopperVat.KETTLE and attachment.kettle.ml == 60000)
local items = attachment.fit.items
check("Fit takes the vat alone, no tool (its legs are forged on)", #items == 1 and items[1][1] == CopperVat.ITEM
    and items[1][2] == 1 and attachment.fit.tool == nil)
check("off only empty", attachment.canRemove({}) == true and attachment.canRemove({ ml = 10 }) == false)

-- The kettle: pours by its own size, heats by its own numbers
local kettle = CopperVat.KETTLE
local vat = {}
check("60 L fills it", CauldronFluid.pourInto(vat, "CowMilk", 70000, 10, 0, kettle) == 60000
    and select(2, CauldronFluid.pourInto(vat, "CowMilk", 100, 10, 0, kettle)) == "Full")

-- Minutes, a minute at a time over a fire burning to hour 100, until tempC reaches celsius.
local function minutesTo(litres, fromC, celsius, banked)
    local held = {}
    CauldronFluid.pourInto(held, "CowMilk", litres * 1000, fromC, 0, kettle)
    local fire = { fireUntil = 100, banked = banked }
    for minute = 1, 600 do
        CauldronFluid.advance(held, minute / 60, 20, fire, kettle)
        if held.tempC >= celsius then return minute, held end
    end
end
local m60 = minutesTo(60, 10, 33, true)
local m20 = minutesTo(20, 10, 33, true)
check("banked, 60 L of milk from 10 to 33 C in about 2 h 18 (" .. m60 .. " min)", m60 >= 130 and m60 <= 145)
check("banked, 20 L in about 1 h 35 (" .. m20 .. " min)", m20 >= 88 and m20 <= 100)
local _, holding = minutesTo(60, 10, 33, true)
CauldronFluid.advance(holding, 30, 20, { fireUntil = 100, banked = true }, kettle)
check("banked embers hold it near 35 C and never steam it", math.abs(holding.tempC - 35) < 0.5
    and CauldronFluid.hoursToHot(holding, true, kettle) == nil)
local whey = minutesTo(60, 33, 90, false)
check("stoked, 60 L of whey from 33 to 90 C in about 2 h 45 (" .. whey .. " min)", whey >= 155 and whey <= 175)
check("faster than the cauldron, which takes longer to the same heat",
    CauldronFluid.cauldronTau(60000, true, kettle) < CauldronFluid.cauldronTau(60000, true)
    and CauldronFluid.cauldronTau(60000, false, kettle) < CauldronFluid.cauldronTau(60000, false))

H.done()
