-- Traditional Preservation (Dairy): whey sours (ROADMAP section 4, "After the churn"; numbers agreed with the user
-- 2026-12-03 from the session 82 sources). Whey (Fresh), the sweet whey the curd leaves, never spoils: it turns to Whey
-- (Souring) at WHEY_TURN_HOURS, and is Soured Whey at WHEY_SOURED_HOURS, kept for good after (Iceland's sýra, food kept
-- in it a year or more in an unheated room; growing sourer is flavour only). It ages on TP Core's FluidAgeing ("whey"
-- kind) by place, on its own curve (WHEY_POINTS, rate 1 at 20 C): sweet about 6 hours at 20 C and 2 to 3 days in a
-- fridge (no acidity rise in 24 h at 4 C, study of Cheddar and mozzarella whey); soured in a week at 20 C, about two
-- months in a cool larder (8 C), longer in a fridge; quicker warm (by the vat's fire), as the starter left in it works;
-- frozen it stops. One age for the whole lot: sweet whey poured onto souring whey sours with it. It always sours (user,
-- session 87), whatever Dairy's milk settings say; vanilla's Food Spoilage sets its speed.
-- Required by TraditionalPreservationDairy.lua, whose M it adds to.
TraditionalPreservationDairy = TraditionalPreservationDairy or {}
local M = TraditionalPreservationDairy
local Weather = require "TraditionalPreservationCore/Weather"
local FluidAgeing = require "TraditionalPreservationCore/FluidAgeing"

M.SWEET_WHEY = M.SWEET_WHEY or "SweetWhey"
M.SOURING_WHEY = "SouringWhey"
M.SOURED_WHEY = "SouredWhey"
M.WHEY_PROCESS = "whey"
-- Hours at 20 C.
M.WHEY_TURN_HOURS = 6
M.WHEY_SOURED_HOURS = 168
M.WHEY_POINTS = { { 0, 0 }, { 4, 0.1 }, { 8, 0.13 }, { 12, 0.25 }, { 16, 0.5 }, { 20, 1 }, { 30, 1.5 }, { 40, 2 } }

function M.wheyRate(celsius)
    return Weather.curve(M.WHEY_POINTS, celsius)
end

M.WHEY_KIND = FluidAgeing.register({
    process = M.WHEY_PROCESS,
    rate = M.wheyRate,
    turnHours = M.WHEY_TURN_HOURS,
    spoilHours = M.WHEY_SOURED_HOURS,
    fresh = { [M.SWEET_WHEY] = M.SOURING_WHEY },
    spoiled = { [M.SWEET_WHEY] = M.SOURED_WHEY },
    -- Its tooltip says it sours, not that it rots.
    keepWords = { fresh = "IGUI_TraditionalPreservationDairy_KeepWheySweet",
        turned = "IGUI_TraditionalPreservationDairy_KeepWheySouring" },
    getLedger = function() return M.getLedger() end,
    speed = FluidAgeing.foodRotSpeed,
})
