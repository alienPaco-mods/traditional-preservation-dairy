-- Traditional Preservation (Dairy): the copper cheese vat's menu rows and its Stone Hearth window, through TP Core's
-- CauldronUI.kettle as the cauldron's are: Pour into the Vat, Fill from the Vat, Empty the Vat, the vat as a tank with
-- its heat bar, dragging containers onto it to pour them in. Bank / Stoke say what the fire does to the vat. The
-- cheese steps (rennet, cutting the curd, ricotta) come with their pieces.
local CauldronUI = require "TraditionalPreservationCore/CauldronUI"
local CopperVat = require "TraditionalPreservationDairy/CopperVat"

CauldronUI.kettle({
    id = CopperVat.ID,
    kettle = CopperVat.KETTLE,
    icon = "media/textures/Item_TPCopperVat.png",
    fullIcon = "media/textures/Item_TPCopperVatFull.png",
    colour = { 0.69, 0.38, 0.23 },   -- the bar with nothing to colour it: the vat's copper
    fitIcon = "media/textures/Item_TPCopperVat.png",
    display = { icon = "media/textures/Item_TPStoneHearthCopperVat.png", title = "IGUI_CraftingWindow_TPStoneHearthCopperVat",
        infoText = "ContextMenu_TraditionalPreservationCore_StoneHearthCauldronInfo",
        fire = { bank = "media/textures/Item_TPStoneHearthCopperVatBanked.png", stoke = "media/textures/Item_TPStoneHearthCopperVatLit.png" },
        help = { bank = "IGUI_TraditionalPreservationDairy_VatBankHelp", stoke = "IGUI_TraditionalPreservationDairy_VatStokeHelp" } },
    words = { status = "IGUI_TraditionalPreservationDairy_VatStatus", empty = "IGUI_TraditionalPreservationDairy_VatEmpty",
        pourInto = "ContextMenu_TraditionalPreservationDairy_PourIntoVat", fillFrom = "ContextMenu_TraditionalPreservationDairy_FillFromVat",
        emptyIt = "ContextMenu_TraditionalPreservationDairy_EmptyVat", full = "IGUI_TraditionalPreservationDairy_VatFull",
        mixed = "IGUI_TraditionalPreservationDairy_VatMixed", notOneFluid = "IGUI_TraditionalPreservationDairy_VatNotOneFluid",
        taints = "IGUI_TraditionalPreservationDairy_VatTaints", dropTakes = "IGUI_TraditionalPreservationDairy_VatDropTakes",
        dragHint = "IGUI_TraditionalPreservationDairy_VatDragHint", tank = "IGUI_TraditionalPreservationDairy_InfoCopperVat",
        helpEmpty = "IGUI_TraditionalPreservationDairy_VatHelpEmpty", helpOut = "IGUI_TraditionalPreservationDairy_VatHelpOut",
        helpBanked = "IGUI_TraditionalPreservationDairy_VatHelpBanked" },
})
