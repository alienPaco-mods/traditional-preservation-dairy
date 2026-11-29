-- Traditional Preservation (Dairy): the stomach's words on TP Core's Salting Tub (its menu and window are Core's
-- SaltingTubUI), and its rennet strength in the tooltip (TraditionalPreservationDairyStomach.lua). The words are
-- the stomach kind's and its start row's own, so they hold beside Fish & Meat's.
local SaltingTubUI = require "TraditionalPreservationCore/SaltingTubUI"
local ItemTooltip = require "TraditionalPreservationCore/ItemTooltip"
local UI = require "TraditionalPreservationCore/UI"
local M = TraditionalPreservationDairy

local KEY = "IGUI_TraditionalPreservationDairy_"
local MENU = "ContextMenu_TraditionalPreservationDairy_"

SaltingTubUI.kindWords(M.STOMACH_KIND, {
    holdsName = KEY .. "TubHoldsName_stomach", holdsCount = KEY .. "TubHoldsCount_stomach",
    contents = KEY .. "TubContents_stomach", lore = KEY .. "TubLore_stomach",
})
SaltingTubUI.kindWords(M.SALT_STOMACH, {
    start = MENU .. "TubStart_saltStomach", button = KEY .. "TubButtonStart_saltStomach",
    startHelp = KEY .. "TubStartHelp_saltStomach", bar = KEY .. "InfoSaltStomach",
})
SaltingTubUI.refusalWords({ StomachSpoilt = KEY .. "TubStomachSpoilt", StomachCornOnly = KEY .. "TubStomachCornOnly",
    NoCure = KEY .. "TubStomachNoCure" })
-- With Fish & Meat on, Corn the Meat's hover names the stomach among what takes it only.
SaltingTubUI.kindWords("corn", { startHelp = KEY .. "TubStartHelp_cornWithStomach" })

-- A stomach's rennet strength, by the age of the animal it came from.
ItemTooltip.add(function(item)
    if not item.getFullType or not M.isStomach(item) then return nil end
    return UI.say(KEY .. "StomachStrength", UI.percent(M.strengthOf(item)))
end)
