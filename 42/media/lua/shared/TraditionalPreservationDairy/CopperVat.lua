-- Traditional Preservation (Dairy): the copper cheese vat, TP Core's Stone Hearth attachment (Fire.attach) for cheese
-- (ROADMAP section 4, "After the churn"). It holds a fluid as the Forged Cauldron does (CauldronFluid, TPCauldronWork,
-- CauldronUI.kettle) with its own kettle: 60 L, the cauldron's size, and copper's heat. Banked it holds the milk near
-- rennet's heat; stoked it brings milk or whey up to 95 C (water boils), as the cauldron. Its four legs are forged on
-- (4 quarter bars of any kind in Forge Copper Vat), so Fit Copper Vat only stands it over the hole: no tool, nothing
-- else; Remove lifts it off. Its tiles are whole-hearth tiles in Dairy's tileset; its menu and Info rows are CopperVatUI's. The forge
-- recipe is taught by the same smithing magazine as the Forged Cauldron, or researched from the vat.
local Fire = require "TraditionalPreservationCore/Fire"
local StoneHearth = require "TraditionalPreservationCore/StoneHearth"
local Station = require "TraditionalPreservationCore/Station"
local CauldronFluid = require "TraditionalPreservationCore/CauldronFluid"
local FluidAgeing = require "TraditionalPreservationCore/FluidAgeing"
local Recipes = require "TraditionalPreservationCore/Recipes"
local Tiles = require "TraditionalPreservationDairy/Tiles"

local CopperVat = {}

-- Its attachment id: the vat's state is under it in the fire's (Fire.partModData), CauldronFluid's fields.
CopperVat.ID = "copperVat"
CopperVat.ITEM = "TraditionalPreservationDairy.CopperVat"
CopperVat.RECIPE = "TraditionalPreservationDairy.Forge_TPCopperVat"

-- The vat's kettle (session 82 numbers, agreed session 83; WIP/TPCore/vat_heat.py). Thin copper heats a little faster
-- than the forged iron (0.6 against 0.75 h for 10 L) and, with no stone round it, cools faster (1.5 against 2.0).
-- Banked embers bring it to 35 C, rennet's heat, quickly (0.5, where the cauldron settles at its slow cooling rate): 60 L of milk from 10 to 33 C in about 2 h 20, 20 L in about 1 h 35,
-- then about 34.5 C through a 45 minute set. A stoked fire overshoots that in minutes, so it is the banked fire that
-- sets the curd, and the stoked one that heats the whey for ricotta.
CopperVat.KETTLE = { ml = 60000, litTau = 0.6, outTau = 1.5, bankedC = 35, bankedTau = 0.5 }

local _, VAT_TILES = Station.kinds(Tiles.PREFIX, Tiles.FACE_COUNT, Tiles.VAT_LOOKS)
StoneHearth.fittedTiles(CopperVat.ID, Tiles.VAT_SPRITES, VAT_TILES.face)

-- The tile for the vat's look (CauldronFluid.look: Empty, Full, Hot) and the fire, lit or banked; out if neither is
-- given. What it holds shows under the overlay, so the tile's vat is empty; hot, it steams.
function CopperVat.sprite(look, face, burning, banked)
    local fire = burning and (banked and "Banked" or "Lit") or ""
    return Tiles.PREFIX .. (Tiles.VAT_LOOKS[(look == "Hot" and "Steam" or "Empty") .. fire] + face)
end

-- The overlay: what the vat holds, tinted its colour; nil when it is empty.
function CopperVat.overlay(vat, face)
    if (vat.ml or 0) <= 0 then return nil end
    return Tiles.PREFIX .. (Tiles.VAT_SURFACE + face), CauldronFluid.liquidColour(vat)
end

CopperVat.attachment = Fire.attach({
    id = CopperVat.ID,
    name = "IGUI_TraditionalPreservationDairy_InfoCopperVat",
    fitHelp = "IGUI_TraditionalPreservationDairy_FitCopperVatHelp",
    -- A few minutes: the vat lifted onto the slab, its legs round the hole. Nothing else.
    fit = {
        items = { { CopperVat.ITEM, 1 } },
        ticks = 150,
        removeTicks = 150,
    },
    -- Off only empty: its fluid would be lost.
    canRemove = function(vat)
        if (vat.ml or 0) > 0 then return false, "Full" end
        return true
    end,
    kettle = CopperVat.KETTLE,
    look = CauldronFluid.look,
    sprite = CopperVat.sprite,
    overlay = CopperVat.overlay,
    -- Heated as the fire was until now, cooled to the air after; its fluid aged where the Stone Hearth stands.
    heats = function(vat, fire, now, fireModData, airC, place)
        -- Rennet in the milk sets it on the way (TraditionalPreservationDairyCurd).
        TraditionalPreservationDairy.advanceVat(vat, now, airC, fireModData, CopperVat.KETTLE)
        FluidAgeing.updateCauldron(vat, now, place, CauldronFluid.heldHours(vat))
    end,
})

-- The vat's state, brought up to now where the World runs (Fire.fireModDataNow).
function CopperVat.of(fire)
    Fire.fireModDataNow(fire)
    return Fire.partModData(fire:getModData(), CopperVat.ID)
end

Events.OnInitGlobalModData.Add(function()
    Recipes.teach("Base.SmithingMag2", CopperVat.RECIPE, "TPD")
    Recipes.researchable(CopperVat.ITEM, CopperVat.RECIPE, "TPD")
end)

return CopperVat
