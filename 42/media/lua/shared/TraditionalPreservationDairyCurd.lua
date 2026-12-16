-- Traditional Preservation (Dairy): rennet in the copper vat and the set (ROADMAP section 4, "After the churn"; rules
-- agreed with the user 2026-12-03, mock art/vat_rennet_slot_mock.png). Liquid rennet goes into the vat's milk any time
-- through its slot, a Full Dose or a Double Dose for the milk in it, its strength counted; the rennet is kept as
-- full-strength ml (RENNET_KEY), the milk's dose its share of what that much milk needs (20 ml a 60 L vat at full
-- strength). It sets SET_HOURS at 32 C or warmer with a full dose, half as fast at 28 C, not at all at 20 C or cooler
-- (SET_POINTS); time in proportion to the dose, nothing under MIN_DOSE, twice as fast at most (MAX_DOSE). Above
-- RUIN_C before it has set the rennet is destroyed and the slot clears (RUINED_KEY): the milk stays milk. Once set the
-- curd stays in the vat (CauldronFluid's locked hook): no pouring in or out until it is cut (the fresh cheese's
-- piece), and heat no longer undoes it. Milk poured in after the rennet thins its dose; milk taken out takes its share.
-- Only raw milk sets, whole or skim (RENNET_MILKS, a blend of them too).
-- Then the fresh cheese (numbers agreed session 83 and 86): Cut the Curd with a sharp knife turns the set curd into
-- curd under Sweet Whey (CURD_YIELD per 10 L by milk, skim about half), which settles SETTLE_HOURS; Take the Curd
-- ladles all of it into a carried cloth as Fresh Cheese (Draining), which drains DRAIN_HOURS; Unwrap the Cheese gives
-- Fresh Cheese pieces of PIECE_KG (the last at its share) and the cloth back, dirty where the game has a dirty one.
-- The curd is locked in the vat until it is taken.
-- The brined cheese's firm curd (user, session 89, mock art/brined_cheese_mock.png): a fresh cheese bundle left on
-- past its draining goes on souring and losing whey (feta's curd drains about 20 h, to pH 4.6-4.7, slower in winter):
-- FIRM_HOURS at 20 C, sooner with a culture in the milk (TraditionalPreservationDairyCulture), by the place's warmth on
-- milk's souring curve. Once firm, Unwrap gives Firm Curd, FIRM_SHARE of the curd's weight with all its food, for TP
-- Core's Brine Barrel; unwrapped before, the cheese is Fresh Cheese at the weight it has come down to.
-- Required by TraditionalPreservationDairy.lua, whose M it adds to.
TraditionalPreservationDairy = TraditionalPreservationDairy or {}
local M = TraditionalPreservationDairy
local Weather = require "TraditionalPreservationCore/Weather"
local CauldronFluid = require "TraditionalPreservationCore/CauldronFluid"
local FluidAgeing = require "TraditionalPreservationCore/FluidAgeing"
local PlaceKeeping = require "TraditionalPreservationCore/PlaceKeeping"
local Portions = require "TraditionalPreservationCore/Portions"

M.SET_HOURS = 0.75
-- Whole or skim, raw: rennet sets the casein, which stays in skim milk (user, session 86; skim's lower yield comes with
-- the curd). Scalded milk stays refused (user, session 86): milk held near 85 C sets poorly.
M.RENNET_MILKS = { CowMilk = true, SheepMilk = true, AnimalMilk = true, SkimCowMilk = true, SkimSheepMilk = true }
M.SET_POINTS = { { 20, 0 }, { 28, 0.5 }, { 32, 1 } }
M.MIN_DOSE = 0.25
M.MAX_DOSE = 2
M.RUIN_C = 50
-- Save keys on the vat's state: rennet in (full-strength ml), the milk's ml it was last counted against, the set's
-- share done, the curd set, the rennet ruined by heat. Never rename them.
M.RENNET_KEY = "tpdRennet"
M.RENNET_ML_KEY = "tpdRennetMl"
M.SET_KEY = "tpdSet"
M.CURD_KEY = "tpdCurd"
M.RUINED_KEY = "tpdRennetRuined"
-- The fresh cheese. Per 10 L of milk: kg of drained curd and litres of whey (FAO farm cheese, about 1 kg per 10 L;
-- a soft fresh curd holds more water; sheep's milk richer; skim about half, by the Van Slyke yield formula: fat is
-- about half a whole-milk cheese's solids). The cheese's food per kg: whole milk's about 300 kcal per 100 g (queso
-- fresco), skim's what the milk has left after its whey.
M.CURD_YIELD = {
    CowMilk = { kg = 1.2, wheyL = 8.8, skim = false }, AnimalMilk = { kg = 1.2, wheyL = 8.8, skim = false },
    SheepMilk = { kg = 2.0, wheyL = 8.0, skim = false },
    SkimCowMilk = { kg = 0.6, wheyL = 9.4, skim = true }, SkimSheepMilk = { kg = 1.0, wheyL = 9.0, skim = true },
}
M.CHEESE_FOOD = {
    whole = { calories = 3000, carbohydrates = 30, lipids = 240, proteins = 180 },
    skim = { calories = 1330, carbohydrates = 30, lipids = 10, proteins = 280 },
}
M.SWEET_WHEY = "SweetWhey"
-- Of the whey, this much a litre of milk leaves the vat in the curd and drips out of it while it drains (user, session
-- 86: a Draining Board collects it; about 1 L per 10 L, our estimate): front-loaded, most in the first hours.
M.DRIP_ML_PER_L = 100
M.SETTLE_HOURS = 0.25
M.DRAIN_HOURS = 6
M.PIECE_KG = 0.25
M.PIECE_HUNGER = -0.2          -- a piece's hunger as the engine keeps it (the script's -20)
M.CUT_TAG = "SHARP_KNIFE"
M.FRESH_CHEESE = "TraditionalPreservationDairy.FreshCheese"
M.FIRM_CURD = "TraditionalPreservationDairy.FirmCurd"
-- Hours at 20 C to firm, from the curd going into its cloth: cultured 20 (feta's curd drained 20 h), the raw milk's
-- own bacteria alone 30 (our estimate); a part dose between. FIRM_SHARE of the curd is left once firm: about 1.0 kg
-- per 10 L of cow's milk against the fresh cheese's 1.2 (our estimate; user, session 89).
M.FIRM_HOURS = { cultured = 20, raw = 30 }
M.FIRM_SHARE = 5 / 6
M.DRAINING_CHEESE = "TraditionalPreservationDairy.FreshCheeseDraining"
M.RICOTTA = "TraditionalPreservationDairy.Ricotta"
M.DRAINING_RICOTTA = "TraditionalPreservationDairy.RicottaDraining"
-- What drains in a cloth, by the record's kind (none is the fresh cheese): its bundle, its pieces, its hours, and a
-- piece's hunger as the engine keeps it. Ricotta (TraditionalPreservationDairyRicotta) drains longer (Roman ricotta
-- baskets 8-24 h) and is lighter food.
M.CHEESE_KINDS = {
    cheese = { bundle = M.DRAINING_CHEESE, piece = M.FRESH_CHEESE, drainHours = M.DRAIN_HOURS, pieceHunger = -0.2,
        unwrap = "ContextMenu_TraditionalPreservationDairy_UnwrapCheese" },
    ricotta = { bundle = M.DRAINING_RICOTTA, piece = M.RICOTTA, drainHours = 8, pieceHunger = -0.15,
        unwrap = "ContextMenu_TraditionalPreservationDairy_UnwrapRicotta" },
    -- The acid curd (TraditionalPreservationDairyAcidCurd): tvorog drained 8 hours, paneer 1; the dry tvorog a
    -- little unhappy.
    tvorog = { bundle = "TraditionalPreservationDairy.TvorogDraining", piece = "TraditionalPreservationDairy.Tvorog",
        drainHours = 8, pieceHunger = -0.2, unwrap = "ContextMenu_TraditionalPreservationDairy_UnwrapTvorog" },
    tvorogDry = { bundle = "TraditionalPreservationDairy.TvorogDraining", piece = "TraditionalPreservationDairy.TvorogDry",
        drainHours = 8, pieceHunger = -0.2, unwrap = "ContextMenu_TraditionalPreservationDairy_UnwrapTvorog" },
    paneer = { bundle = "TraditionalPreservationDairy.PaneerDraining", piece = "TraditionalPreservationDairy.Paneer",
        drainHours = 1, pieceHunger = -0.2, unwrap = "ContextMenu_TraditionalPreservationDairy_UnwrapPaneer" },
}
-- Every draining bundle's full type.
M.DRAINING_BUNDLES = {}
for _, kind in pairs(M.CHEESE_KINDS) do M.DRAINING_BUNDLES[kind.bundle] = true end
-- A cloth back from the curd: whey-soaked, the game's dirty or wet one where it has one.
M.CLOTH_AFTER = { ["Base.RippedSheets"] = "Base.RippedSheetsDirty", ["Base.DishCloth"] = "Base.DishClothWet" }
-- Save keys: the hour it was cut, the curd's kg in the vat and its food per kg; a draining cheese's record.
M.CUT_KEY = "tpdCutAt"
M.CURD_KG_KEY = "tpdCurdKg"
M.CURD_FOOD_KEY = "tpdCurdFood"
M.CURD_DRIP_KEY = "tpdCurdDrip"
M.CURD_CULTURE_KEY = "tpdCurdCulture"
M.DRAIN_KEY = "tpdDrain"
-- The longest step the set is reckoned in while the vat warms or cools: the heat is read at each step's middle.
M.SET_STEP_HOURS = 0.1
M.SET_MOST_STEPS = 240

local EPSILON = 1e-6

-- How fast the milk sets at celsius, 1 at full speed.
function M.setSpeed(celsius)
    return Weather.curve(M.SET_POINTS, celsius)
end

-- Full-strength ml of rennet that set ml of milk.
function M.fullDoseMl(milkMl)
    return milkMl / M.FULL_DOSE_RATIO
end

-- True when what the vat holds is raw whole milk (one kind or a blend of them).
function M.settable(vat)
    if (vat.ml or 0) <= 0 then return false end
    for name in pairs(CauldronFluid.partsOf(vat)) do
        if not M.RENNET_MILKS[name] then return false end
    end
    return true
end

function M.curdSet(vat)
    return vat[M.CURD_KEY] == true and (vat.ml or 0) > 0
end

-- The milk's dose: its rennet over what it needs (1 a full dose), 0 with none.
function M.doseOf(vat)
    local need = M.fullDoseMl(vat.ml or 0)
    if need <= 0 then return 0 end
    return (vat[M.RENNET_KEY] or 0) / need
end

-- Hours to set from here at celsius held, or nil when it never will (too little rennet, too cool, none in).
function M.setHoursLeft(vat, celsius)
    if M.curdSet(vat) or (vat[M.RENNET_KEY] or 0) <= 0 then return nil end
    local dose = M.doseOf(vat)
    local speed = M.setSpeed(celsius or vat.tempC or 0)
    if dose < M.MIN_DOSE - EPSILON or speed <= 0 then return nil end
    return (1 - (vat[M.SET_KEY] or 0)) * M.SET_HOURS / (math.min(dose, M.MAX_DOSE) * speed)
end

local function clearRennet(vat)
    vat[M.RENNET_KEY], vat[M.RENNET_ML_KEY], vat[M.SET_KEY] = nil, nil, nil
end

-- What the vat's state says of the rennet now: "Set", "Ruined", "TooLittle", "Waiting" (too cool), "Setting", "None".
function M.rennetStage(vat)
    if (vat[M.CURD_KG_KEY] or 0) > 0 and (vat.ml or 0) > 0 then return "Cut" end
    if M.curdSet(vat) then return "Set" end
    if (vat[M.RENNET_KEY] or 0) <= 0 then return vat[M.RUINED_KEY] and "Ruined" or "None" end
    if M.doseOf(vat) < M.MIN_DOSE - EPSILON then return "TooLittle" end
    if M.setSpeed(vat.tempC or 0) <= 0 then return "Waiting" end
    return "Setting"
end

-- Why rennet can't go in now (a reason word), or nil.
function M.rennetRefusal(vat)
    if (vat.ml or 0) <= 0 then return "NoMilk" end
    if M.curdSet(vat) or (vat[M.CURD_KG_KEY] or 0) > 0 then return "CurdSet" end
    if not M.settable(vat) then return "NotMilk" end
    if (vat.tempC or 0) > M.RUIN_C then return "TooHot" end
    return nil
end

-- Full-strength ml that bring the milk up to dose (1 Full, 2 Double); 0 when it already has that much.
function M.toppingMl(vat, dose)
    return math.max(M.fullDoseMl(vat.ml or 0) * dose - (vat[M.RENNET_KEY] or 0), 0)
end

-- Puts ml of rennet at strength into the vat's milk. Returns the full-strength ml added (0 with a reason).
function M.addRennet(vat, ml, strength)
    local refusal = M.rennetRefusal(vat)
    if refusal then return 0, refusal end
    local units = ml * strength
    if units <= 0 then return 0, "NoRennet" end
    M.reconcileRennet(vat)
    vat[M.RENNET_KEY] = (vat[M.RENNET_KEY] or 0) + units
    vat[M.RENNET_ML_KEY] = vat.ml
    vat[M.RUINED_KEY] = nil
    return units
end

-- Brings the rennet's count in line with what the vat holds now: emptied, it goes (the curd too); milk taken out took
-- its share; what is no longer raw milk (soured, mixed) loses an unset rennet.
function M.reconcileRennet(vat)
    local ml = vat.ml or 0
    if ml <= 0 then
        clearRennet(vat)
        vat[M.CURD_KEY], vat[M.RUINED_KEY] = nil, nil
        vat[M.CURD_KG_KEY], vat[M.CURD_FOOD_KEY], vat[M.CUT_KEY], vat[M.CURD_DRIP_KEY] = nil, nil, nil, nil
        vat[M.CURD_CULTURE_KEY], vat[M.ACID_CURD_KEY], vat[M.TVOROG_KEY], vat[M.TVOROG_DRY_KEY] = nil, nil, nil, nil
        M.clearHardCurd(vat)
        return
    end
    if vat[M.CURD_KG_KEY] then return end
    if M.curdSet(vat) or not vat[M.RENNET_KEY] then return end
    if not M.settable(vat) then return clearRennet(vat) end
    local was = vat[M.RENNET_ML_KEY] or ml
    if ml < was then vat[M.RENNET_KEY] = vat[M.RENNET_KEY] * ml / was end
    vat[M.RENNET_ML_KEY] = ml
end

-- hours of the set at celsius (the step's middle), hottestC the step's highest: ruined above RUIN_C, else it sets.
function M.stepSet(vat, hours, celsius, hottestC)
    if M.curdSet(vat) or (vat[M.RENNET_KEY] or 0) <= 0 then return end
    if hottestC > M.RUIN_C then
        clearRennet(vat)
        vat[M.RUINED_KEY] = true
        return
    end
    local dose = M.doseOf(vat)
    if dose < M.MIN_DOSE - EPSILON then return end
    local done = (vat[M.SET_KEY] or 0) + hours * math.min(dose, M.MAX_DOSE) * M.setSpeed(celsius) / M.SET_HOURS
    if done >= 1 - EPSILON then
        clearRennet(vat)
        vat[M.CURD_KEY] = true
        return
    end
    vat[M.SET_KEY] = done
end

-- The vat brought up to now by its fire (CauldronFluid.advance's arguments), the set reckoned on the way: in steps of
-- at most SET_STEP_HOURS while rennet works in it, the heat read at each step's middle.
-- Whey stoked to ricotta's heat gives its ricotta (TraditionalPreservationDairyRicotta) at the end. A cut curd still
-- in the vat cooks the same way, step by step (TraditionalPreservationDairyHardCheese).
function M.advanceVat(vat, now, roomC, fire, kettle)
    M.reconcileRennet(vat)
    M.reconcileRicotta(vat)
    M.reconcileCulture(vat)
    local from = vat.lastHour or now
    local working = (vat[M.RENNET_KEY] or 0) > 0 or (vat[M.CURD_KG_KEY] or 0) > 0
    if not working or now <= from or (vat.ml or 0) <= 0 then
        CauldronFluid.advanceWatched(vat, now, roomC, fire, kettle)
        M.reconcileCulture(vat)
        M.formRicotta(vat, now, kettle)
        return
    end
    local steps = math.min(math.max(math.ceil((now - from) / M.SET_STEP_HOURS), 1), M.SET_MOST_STEPS)
    local span = (now - from) / steps
    for index = 1, steps do
        local beforeC = vat.tempC or roomC
        CauldronFluid.advanceWatched(vat, from + span * index, roomC, fire, kettle)
        local afterC = vat.tempC or beforeC
        M.stepSet(vat, span, (beforeC + afterC) / 2, math.max(beforeC, afterC))
        M.stepCook(vat, span, (beforeC + afterC) / 2, math.max(beforeC, afterC))
    end
    M.reconcileCulture(vat)
end

-- Milk a kettle may give the pot, the kefir pot or the crock: not a set curd.
function M.kettleMilk(kettle)
    return M.MILKS[kettle.fluid] == true and not CauldronFluid.lockedBy(kettle)
end

-- The set curd stays in the vat until it is cut, and the cut curd until it is taken.
CauldronFluid.hook("locked", function(vat)
    if M.curdSet(vat) then return "IGUI_TraditionalPreservationDairy_VatCurdLocked" end
    if (vat[M.CURD_KG_KEY] or 0) > 0 then return "IGUI_TraditionalPreservationDairy_VatCurdUnder" end
    return nil
end)

-- Cutting the curd

-- What the set curd in the vat makes: kg of drained curd, ml of whey left in the vat, the cheese's food per kg (by the
-- milks' shares), and the ml of whey the curd carries out to drip.
function M.curdOf(vat)
    local kg, wheyMl, milkMl = 0, 0, 0
    local food = { calories = 0, carbohydrates = 0, lipids = 0, proteins = 0 }
    for name, ml in pairs(CauldronFluid.partsOf(vat)) do
        milkMl = milkMl + ml
        local yield = M.CURD_YIELD[name] or M.CURD_YIELD.CowMilk
        local partKg = ml / 10000 * yield.kg
        kg, wheyMl = kg + partKg, wheyMl + ml / 10 * yield.wheyL
        for key, value in pairs(M.CHEESE_FOOD[yield.skim and "skim" or "whole"]) do food[key] = food[key] + value * partKg end
    end
    if kg > 0 then for key in pairs(food) do food[key] = food[key] / kg end end
    local dripMl = milkMl / 1000 * M.DRIP_ML_PER_L
    return kg, wheyMl - dripMl, food, dripMl
end

-- Cuts the set curd: the vat holds Sweet Whey with the curd under it. Returns the curd's kg (0 and why when it can't).
function M.cutCurd(vat, now, kettle)
    if not M.curdSet(vat) then return 0, "NotSet" end
    local kg, wheyMl, food, dripMl = M.curdOf(vat)
    local tempC, culture = vat.tempC, M.cultureDose(vat)
    M.noteHardCurd(vat)
    CauldronFluid.take(vat)
    vat[M.CURD_KEY] = nil
    vat[FluidAgeing.KEY] = nil
    CauldronFluid.pourInto(vat, M.SWEET_WHEY, math.floor(wheyMl + 0.5), tempC, now, kettle)
    vat[M.CURD_KG_KEY], vat[M.CURD_FOOD_KEY], vat[M.CUT_KEY], vat[M.CURD_DRIP_KEY] = kg, food, now, dripMl
    vat[M.CURD_CULTURE_KEY] = culture > 0 and culture or nil
    M.reconcileCulture(vat)
    return kg
end

-- "Settling" until SETTLE_HOURS after the cut, then "Settled"; nil with no cut curd.
function M.curdState(vat, now)
    if (vat[M.CURD_KG_KEY] or 0) <= 0 or (vat.ml or 0) <= 0 then return nil end
    if now < (vat[M.CUT_KEY] or now) + M.SETTLE_HOURS then return "Settling" end
    return "Settled"
end

-- Hours until the cut curd has settled (0 once it has).
function M.settleHoursLeft(vat, now)
    return math.max((vat[M.CUT_KEY] or now) + M.SETTLE_HOURS - now, 0)
end

-- Takes the settled curd out: { kg, food, cutAt }, or nil and why.
function M.takeCurd(vat, now)
    local state = M.curdState(vat, now)
    if state ~= "Settled" then return nil, state and "Settling" or "NoCurd" end
    local curd = { kg = vat[M.CURD_KG_KEY], food = vat[M.CURD_FOOD_KEY], cutAt = vat[M.CUT_KEY], dripMl = vat[M.CURD_DRIP_KEY] or 0,
        culture = vat[M.CURD_CULTURE_KEY], kind = vat[M.ACID_CURD_KEY] }
    vat[M.CURD_KG_KEY], vat[M.CURD_FOOD_KEY], vat[M.CUT_KEY], vat[M.CURD_DRIP_KEY] = nil, nil, nil, nil
    vat[M.CURD_CULTURE_KEY], vat[M.ACID_CURD_KEY] = nil, nil
    M.clearHardCurd(vat)
    return curd
end

-- Draining and the pieces

function M.cheeseKind(record)
    return M.CHEESE_KINDS[record and record.kind or "cheese"] or M.CHEESE_KINDS.cheese
end

-- True for a draining bundle of any kind with its record.
function M.isDrainingBundle(item)
    return M.DRAINING_BUNDLES[item:getFullType()] == true and item:getModData()[M.DRAIN_KEY] ~= nil
end

function M.drainRecord(curd, cloth, now)
    return { kg = curd.kg, food = curd.food, cutAt = curd.cutAt, start = now, cloth = cloth, dripMl = curd.dripMl or 0,
        collected = 0, kind = curd.kind, culture = curd.culture }
end

function M.drainHoursOf(record)
    return M.cheeseKind(record).drainHours
end

-- The ml of whey a draining cheese has dripped by now: front-loaded, 1 - (1 - t)^2 of it over its drain hours; and as
-- it firms, the whey the curd gives up (M.firmWheyMl).
function M.drippedMl(record, now)
    local t = math.min(math.max((now - record.start) / M.drainHoursOf(record), 0), 1)
    return (record.dripMl or 0) * (1 - (1 - t) ^ 2) + M.firmWheyMl(record)
end

-- Whey still in the cheese, ml (what it carried out of the vat; the firming's comes out of the curd's own weight).
function M.wheyLeftMl(record, now)
    local t = math.min(math.max((now - record.start) / M.drainHoursOf(record), 0), 1)
    return (record.dripMl or 0) * (1 - t) ^ 2
end

-- Firming

-- True for a draining record that firms: the fresh cheese's (ricotta doesn't).
function M.firms(record)
    return record ~= nil and (record.kind == nil or record.kind == "cheese")
end

-- Hours at 20 C the record's curd takes to firm, by its culture.
function M.firmHoursOf(record)
    local culture = math.min(record.culture or 0, 1)
    return M.FIRM_HOURS.raw + (M.FIRM_HOURS.cultured - M.FIRM_HOURS.raw) * culture
end

-- How far it has firmed, 0 to 1 (as of its last look).
function M.firmShare(record)
    if not M.firms(record) or not record.firmAge then return 0 end
    return math.min(record.firmAge.age / M.firmHoursOf(record), 1)
end

function M.isFirm(record)
    return M.firmShare(record) >= 1 - 1e-6
end

-- The whey the firming has driven out of the curd, ml.
function M.firmWheyMl(record)
    local share = M.firmShare(record)
    if share <= 0 then return 0 end
    return record.kg * (1 - M.FIRM_SHARE) * share * 1000
end

-- The curd's kg now: what went in, less the whey the firming drove out.
function M.curdKgOf(record)
    return record.kg - M.firmWheyMl(record) / 1000
end

-- Brings a draining record's firming up to now at place (FluidAgeing's place names, a fire's too), counting from now
-- on its first look (TP Core's ledger: milk's souring curve on the cheese keeper's ledger, M.CURD_SOURING). By a fire
-- (fire and holder, as FluidAgeing.placeOfItem gives them, or a board's) the time counts at its heat while its fuel
-- lasts, as the whey does.
function M.updateFirm(record, now, place, fire, holder)
    if not M.firms(record) then return end
    local ledger = M.CHEESE_KEEPER.ledger()
    place = place or (record.firmAge and record.firmAge.place) or Weather.DEFAULT_PLACE
    if not record.firmAge then
        record.firmAge = FluidAgeing.newFluidAge(M.CURD_SOURING, ledger, now, place)
    else
        FluidAgeing.advance(record.firmAge, M.CURD_SOURING, ledger, now, place)
    end
    if holder then FluidAgeing.noteFire(record.firmAge, fire, holder, now) end
end

-- A carried bundle's record brought up to now where the bundle is, and its name by it: Firm Curd (Draining) once firm.
function M.lookBundle(item, now)
    local record = item:getModData()[M.DRAIN_KEY]
    if record then
        M.updateFirm(record, now, FluidAgeing.placeOfItem(item))
        M.nameBundle(item, record)
    end
    return record
end

-- A fresh cheese bundle firm by now reads Firm Curd (Draining); its script name otherwise.
function M.nameBundle(item, record)
    if not M.isFirm(record) then return end
    local name = getText("IGUI_TraditionalPreservationDairy_FirmCurdDraining")
    if item:getName() ~= name then
        item:setName(name)
        item:setCustomName(true)
    end
end

-- Hours until firm at place's warmth now (nil when it never firms there: frozen; 0 once firm).
function M.firmHoursLeft(record, place)
    local left = (1 - M.firmShare(record)) * M.firmHoursOf(record)
    if left <= 1e-6 then return 0 end
    local rate
    if place == FluidAgeing.FREEZER then
        rate = 0
    elseif place == FluidAgeing.FRIDGE then
        rate = M.milkRate(FluidAgeing.FRIDGE_C)
    else
        rate = M.milkRate(Weather.placeTemperature(M.CHEESE_KEEPER.ledger(), place or Weather.DEFAULT_PLACE))
    end
    if rate <= 0 then return nil end
    return left / rate
end

-- What has dripped since the record last gave its whey (collected), noted as given: the ml for a pail, or lost.
function M.takeDrip(record, now)
    local dripped = M.drippedMl(record, now)
    local fresh = math.max(dripped - (record.collected or 0), 0)
    record.collected = dripped
    return fresh
end

function M.drainHoursLeft(record, now)
    return math.max(record.start + M.drainHoursOf(record) - now, 0)
end

-- The pieces kg of cheese makes: whole PIECE_KG pieces, then the last at its share (nothing under a hundredth).
function M.pieceShares(kg)
    local shares, left = {}, kg / M.PIECE_KG
    while left >= 1 - 1e-6 do
        table.insert(shares, 1)
        left = left - 1
    end
    if left > 0.01 then table.insert(shares, left) end
    return shares
end

-- One piece's food (Portions' portion: hunger as the engine keeps it) for food per kg; hunger the kind's, else the
-- fresh cheese's.
function M.pieceFood(food, hunger)
    return { hunger = hunger or M.PIECE_HUNGER, calories = food.calories * M.PIECE_KG, carbohydrates = food.carbohydrates * M.PIECE_KG,
        lipids = food.lipids * M.PIECE_KG, proteins = food.proteins * M.PIECE_KG }
end

-- The engine: rennet from a carried container

-- Why a container's rennet can't go in (a reason word: "NoRennet", "Steeping", "Spent"), or nil; and its strength.
function M.rennetItemRefusal(item, now)
    local container = item:getFluidContainer()
    if not container or container:isEmpty() then return "NoRennet" end
    if item:getModData()[M.STEEP_KEY] and M.rennetLitresIn(container) <= 0 then return "Steeping" end
    local strength = M.rennetStrengthOf(item, now)
    if not strength then return "NoRennet" end
    if strength <= M.SPENT_STRENGTH then return "Spent" end
    return nil, strength
end

-- What a dose (1 Full, 2 Double) of item's rennet into the vat would take: { ml, strength, short (the container
-- holds less than the dose), dose (what the milk's dose would be after) }, or nil and a reason word.
function M.doseFrom(vat, item, dose, now)
    local refusal = M.rennetRefusal(vat)
    if refusal then return nil, refusal end
    local itemRefusal, strength = M.rennetItemRefusal(item, now)
    if itemRefusal then return nil, itemRefusal end
    local need = M.toppingMl(vat, dose)
    if need <= EPSILON then return nil, dose >= M.MAX_DOSE and "HasDouble" or "HasDose" end
    local have = M.rennetLitresIn(item:getFluidContainer()) * 1000
    local ml = math.min(need / strength, have)
    local units = (vat[M.RENNET_KEY] or 0) + ml * strength
    return { ml = ml, strength = strength, short = ml < need / strength - EPSILON,
        dose = units / M.fullDoseMl(vat.ml) }
end

-- Pours a dose of item's rennet into the vat. Returns the ml taken (0 with a reason word).
function M.rennetInto(vat, item, dose, now)
    local plan, reason = M.doseFrom(vat, item, dose, now)
    if not plan then return 0, reason end
    local added, why = M.addRennet(vat, plan.ml, plan.strength)
    if added <= 0 then return 0, why end
    item:getFluidContainer():removeFluid(plan.ml / 1000)
    FluidAgeing.clearIfEmpty(item)
    return plan.ml
end

-- Keeping by place (TP Core's PlaceKeeping, as yogurt): the script's 6 / 9 days are a 15 C cellar's; a 20 C room
-- counts 1.5 a day (about 4 days fresh), 5 C about 0.9 (about 7: FAO and NMSU give 2-4 days warm, 5-7 cold), frozen
-- nothing.
M.CHEESE_AGE_CURVE = { { -2, 0 }, { 4, 0.85 }, { 15, 1.2 }, { 20, 1.5 }, { 25, 2 } }
-- Ricotta a little less: 5 / 7 is about 3.3 days at 20 C and 5.7 at 5 C (agreed session 88: 3 and 6). Firm Curd,
-- unsalted, is for the barrel: 3 / 5 is 2 days at 20 C (our estimate; user, session 89).
M.CHEESE_DAYS = { [M.FRESH_CHEESE] = { 6, 9 }, [M.RICOTTA] = { 5, 7 }, [M.FIRM_CURD] = { 3, 5 } }
-- The acid curds as Firm Curd: about 2 days at 20 C, 3.5 at 5 C (fresh tvorog's 36-72 h cold, paneer's day warm).
for _, kind in ipairs({ "tvorog", "tvorogDry", "paneer" }) do M.CHEESE_DAYS[M.CHEESE_KINDS[kind].piece] = { 3, 5 } end
M.CHEESE_KEEPER = PlaceKeeping.new({
    process = "freshCheese", curve = M.CHEESE_AGE_CURVE, ledgerKey = "TraditionalPreservationDairyCheese",
    modDataKey = "tpdCheeseKeep", days = M.CHEESE_DAYS,
})
-- The curd's souring as it firms: milk's curve, on the same ledger; a process's own clock, not the Food Spoilage
-- setting's.
M.CURD_SOURING = M.CHEESE_KEEPER.addAgeing("curdSouring", M.MILK_CURVE)
M.CURD_SOURING.speed = nil

-- The engine: the curd into a cloth, and the cheese out of it

-- The first carried cloth the curd can go in (Strain cloths, as the kefir grains'), or nil.
function M.curdCloth(inventory)
    for _, fullType in ipairs(M.STRAIN_CLOTHS) do
        local cloth = inventory:getFirstTypeRecurse(fullType)
        if cloth then return cloth end
    end
    return nil
end

-- Weighs a draining cheese as its curd, the whey still in it and its cloth.
function M.weighDraining(item, record, now)
    local cloth = ScriptManager.instance:getItem(record.cloth)
    item:setActualWeight(M.curdKgOf(record) + M.wheyLeftMl(record, now or record.start) / 1000 + (cloth and cloth:getActualWeight() or 0))
    item:setCustomWeight(true)
end

-- Ladles the vat's settled curd into the cloth: the cloth goes, Fresh Cheese (Draining) comes. Returns the item, or
-- nil and why. A cooked curd goes to the press instead (M.curdIntoPressing).
function M.curdIntoCloth(vat, cloth, inventory, now)
    if M.curdCooked(vat) then return nil, "Cooked" end
    local curd, why = M.takeCurd(vat, now)
    if not curd then return nil, why end
    local record = M.drainRecord(curd, cloth:getFullType(), now)
    local container = cloth:getContainer()
    if container then container:DoRemoveItem(cloth) end
    local bundle = M.bundleOf(record, inventory, now)
    M.lookBundle(bundle, now)
    return bundle
end

-- A draining bundle of the record's kind into the inventory, weighed. Returns it.
function M.bundleOf(record, inventory, now)
    local bundle = inventory:AddItem(M.cheeseKind(record).bundle)
    bundle:getModData()[M.DRAIN_KEY] = record
    M.weighDraining(bundle, record, now)
    M.nameBundle(bundle, record)
    return bundle
end

-- Why a draining cheese can't be unwrapped yet ("Draining", "NoRecord"), or nil.
function M.unwrapRefusal(item, now)
    local record = item:getModData()[M.DRAIN_KEY]
    if not record then return "NoRecord" end
    if M.drainHoursLeft(record, now) > 0 then return "Draining" end
    return nil
end

-- Unwraps a drained cheese or ricotta: its pieces (aged from the cut, a day a day) and the cloth back, dirty where the game has
-- a dirty one. Returns the pieces made.
-- A fresh cheese bundle gives Firm Curd once firm, else Fresh Cheese; either at the curd's weight now with all its food.
function M.unwrapCheese(item, inventory, now)
    if M.unwrapRefusal(item, now) then return 0 end
    local record = M.lookBundle(item, now)
    local kind = M.cheeseKind(record)
    local kg = M.curdKgOf(record)
    local food = {}
    for key, value in pairs(record.food) do food[key] = value * record.kg / kg end
    local portion = M.pieceFood(food, kind.pieceHunger)
    local pieceType = M.isFirm(record) and M.FIRM_CURD or kind.piece
    local days = math.max(now - (record.cutAt or record.start), 0) / 24
    local shares = M.pieceShares(kg)
    for _, share in ipairs(shares) do
        local piece = inventory:AddItem(pieceType)
        Portions.set(piece, portion, share, share)
        piece:setAge(days)
        if share < 1 then
            piece:setActualWeight(M.PIECE_KG * share)
            piece:setCustomWeight(true)
        end
    end
    inventory:AddItem(M.CLOTH_AFTER[record.cloth] or record.cloth)
    local container = item:getContainer()
    if container then container:DoRemoveItem(item) end
    return #shares
end
