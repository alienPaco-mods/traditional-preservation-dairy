-- Traditional Preservation (Dairy): ricotta from the vat's whey (ROADMAP section 4, "Whey and the vat"; numbers agreed
-- with the user sessions 82-83 and 88). Once the curd is out, the whey left in the copper vat, stoked to RICOTTA_C,
-- gives up its last protein as a fine curd that floats: RICOTTA_YIELD of the whey's weight (6% typical review, 5.33%
-- measured), Whey (Souring) half of it (RICOTTA_WHEYS), Soured Whey none. An acid helps, it is not needed (hot sweet
-- whey curdles alone, less: RICOTTA_NO_ACID, our estimate): vanilla Vinegar, a use for VINEGAR_WHEY_ML of whey (about
-- 16 ml a litre, Asher), or Soured Whey from a carried container, a tenth of the whey's volume (agra, acid whey, as
-- Parma's ricotta sheet lists beside vinegar; the dose our estimate). The acid is counted on the vat, not poured in as
-- fluid (Soured Whey poured onto sweet would sour the lot, FluidAgeing's one age), as the whey ml it doses; its litres
-- join the scotta. Poured in any time before the ricotta forms (more whey thins it, whey taken out takes its share) or
-- while it rises at heat: then it tops the ricotta up to what the dose gives and its rise starts over (the agreed order
-- is acid at 90 C; Parma's sheet: before or after the heat is reached). At RICOTTA_C the ricotta forms (the vat then holds Scotta, ricotta's whey, the acid in it, less the ricotta's weight),
-- rises for RICOTTA_HOLD_HOURS (held above 90 C about 10 minutes, the Guelph cheesemaking text), then Skim the Ricotta
-- ladles it into a carried cloth while the vat is SKIM_C or hotter: Ricotta (Draining), drained as the fresh cheese
-- (TraditionalPreservationDairyCurd's "ricotta" kind, 8 hours), unwrapped into Ricotta pieces. The ricotta locks the
-- vat until it is skimmed. Required by TraditionalPreservationDairy.lua, whose M it adds to.
TraditionalPreservationDairy = TraditionalPreservationDairy or {}
local M = TraditionalPreservationDairy
local CauldronFluid = require "TraditionalPreservationCore/CauldronFluid"
local FluidAgeing = require "TraditionalPreservationCore/FluidAgeing"

M.SCOTTA = "Scotta"
M.RICOTTA_YIELD = 0.055        -- kg a litre of whey, a litre weighed as a kilo: 0.48 kg from 8.8 L
M.RICOTTA_NO_ACID = 2 / 3
M.RICOTTA_WHEYS = { [M.SWEET_WHEY] = 1, [M.SOURING_WHEY] = 0.5 }
M.RICOTTA_C = 90
M.SKIM_C = 85
M.RICOTTA_HOLD_HOURS = 1 / 6
M.VINEGAR_WHEY_ML = 6000
M.VINEGAR_USE_ML = 100         -- a use of vanilla Vinegar, as TP Vinegar counts it
M.SOURED_ACID_SHARE = 0.1
-- Per kg: about 150 kcal per 100 g, whey ricotta's (part-skim ricotta's shares: protein 11%, fat 8-9%, sugar 5%).
M.RICOTTA_FOOD = { calories = 1500, carbohydrates = 50, lipids = 90, proteins = 115 }
-- Save keys on the vat's state: the whey ml the acid in it doses, the acid's own ml, the whey ml it was last counted
-- against, the ricotta's kg risen in the vat and the hour it formed. Never rename them.
M.ACID_KEY = "tpdAcid"
M.ACID_ML_KEY = "tpdAcidMl"
M.ACID_WHEY_KEY = "tpdAcidWheyMl"
-- What went in, for the slot: vinegar uses and Soured Whey ml.
M.ACID_USES_KEY = "tpdAcidUses"
M.ACID_SOURED_KEY = "tpdAcidSouredMl"
M.RICOTTA_KG_KEY = "tpdRicottaKg"
M.RICOTTA_AT_KEY = "tpdRicottaAt"
-- The whey it formed from: its ml and how much ricotta it gives against sweet whey's (for acid while it rises).
M.RICOTTA_WHEY_KEY = "tpdRicottaWheyMl"
M.RICOTTA_FACTOR_KEY = "tpdRicottaFactor"

local EPSILON = 1e-6

local function clearAcid(vat)
    vat[M.ACID_KEY], vat[M.ACID_ML_KEY], vat[M.ACID_WHEY_KEY] = nil, nil, nil
    vat[M.ACID_USES_KEY], vat[M.ACID_SOURED_KEY] = nil, nil
end

local function clearRicotta(vat)
    vat[M.RICOTTA_KG_KEY], vat[M.RICOTTA_AT_KEY], vat[M.RICOTTA_WHEY_KEY], vat[M.RICOTTA_FACTOR_KEY] = nil, nil, nil, nil
end

-- How much ricotta the vat's whey gives against sweet whey's (1 sweet, 0.5 souring, a blend by shares), or nil and
-- why: "NoWhey" (empty), "Soured" (Soured Whey makes none), "NotWhey".
function M.ricottaWhey(vat)
    if (vat.ml or 0) <= 0 then return nil, "NoWhey" end
    local share, total = 0, 0
    for name, ml in pairs(CauldronFluid.partsOf(vat)) do
        local factor = M.RICOTTA_WHEYS[name]
        if not factor then return nil, name == M.SOURED_WHEY and "Soured" or "NotWhey" end
        share, total = share + factor * ml, total + ml
    end
    return share / total
end

function M.ricottaIn(vat)
    return (vat[M.RICOTTA_KG_KEY] or 0) > 0 and (vat.ml or 0) > 0
end

-- The whey ml the acid doses: what the vat holds, or once the ricotta has formed the whey it formed from.
local function wheyMlOf(vat)
    if M.ricottaIn(vat) then return vat[M.RICOTTA_WHEY_KEY] or vat.ml end
    return vat.ml or 0
end

-- The acid's dose for the whey: 1 a full one, 0 none.
function M.acidDose(vat)
    local ml = wheyMlOf(vat)
    if ml <= 0 then return 0 end
    return (vat[M.ACID_KEY] or 0) / ml
end

-- Why no acid can go in now (a reason word), or nil: whey, or ricotta still rising at heat.
function M.acidRefusal(vat, now)
    if (vat[M.CURD_KG_KEY] or 0) > 0 or M.curdSet(vat) then return "CurdUnder" end
    if M.ricottaIn(vat) then
        if M.ricottaState(vat, now) ~= "Rising" then return "Formed" end
    else
        local _, why = M.ricottaWhey(vat)
        if why then return why end
    end
    if M.acidDose(vat) >= 1 - EPSILON then return "HasAcid" end
    return nil
end

-- Brings the acid's count in line with the vat now: emptied, everything goes; no longer whey, the acid goes; whey taken
-- out took its share.
function M.reconcileRicotta(vat)
    local ml = vat.ml or 0
    if ml <= 0 then
        clearAcid(vat)
        clearRicotta(vat)
        return
    end
    if M.ricottaIn(vat) or not vat[M.ACID_KEY] then return end
    if not M.ricottaWhey(vat) then return clearAcid(vat) end
    local was = vat[M.ACID_WHEY_KEY] or ml
    if ml < was then
        vat[M.ACID_KEY] = vat[M.ACID_KEY] * ml / was
        vat[M.ACID_ML_KEY] = (vat[M.ACID_ML_KEY] or 0) * ml / was
    end
    vat[M.ACID_WHEY_KEY] = ml
end

-- What the whey gives, kg: its ml, its factor against sweet whey, and the acid's dose.
local function ricottaKg(wheyMl, factor, dose)
    return wheyMl / 1000 * M.RICOTTA_YIELD * factor * (M.RICOTTA_NO_ACID + (1 - M.RICOTTA_NO_ACID) * math.min(dose, 1))
end

-- Notes acid going in: wheyMl the whey it doses, acidMl its own volume. Into rising ricotta it tops the ricotta up to
-- the new dose's (the scotta gives it, the acid joins the scotta) and the rise starts over at now.
function M.addAcid(vat, wheyMl, acidMl, now)
    M.reconcileRicotta(vat)
    vat[M.ACID_KEY] = (vat[M.ACID_KEY] or 0) + wheyMl
    if not M.ricottaIn(vat) then
        vat[M.ACID_ML_KEY] = (vat[M.ACID_ML_KEY] or 0) + acidMl
        vat[M.ACID_WHEY_KEY] = vat.ml
        return
    end
    local kg = ricottaKg(vat[M.RICOTTA_WHEY_KEY], vat[M.RICOTTA_FACTOR_KEY] or 1, M.acidDose(vat))
    local more = math.max(kg - vat[M.RICOTTA_KG_KEY], 0)
    vat.ml = math.max(vat.ml + acidMl - more * 1000, 1)
    vat[M.RICOTTA_KG_KEY] = vat[M.RICOTTA_KG_KEY] + more
    vat[M.RICOTTA_AT_KEY] = now or vat[M.RICOTTA_AT_KEY]
end

-- Whey ml still without acid.
local function undosedMl(vat)
    return math.max(wheyMlOf(vat) - (vat[M.ACID_KEY] or 0), 0)
end

-- Vinegar uses a full dose still needs.
function M.vinegarUsesFor(vat)
    return math.ceil(undosedMl(vat) / M.VINEGAR_WHEY_ML - EPSILON)
end

-- The vinegar carried (bags too), part-used first: vanilla's Vinegar and Vinegar Jug (ItemTag.VINEGAR).
local function vinegarItems(character)
    local found = character:getInventory():getAllTagRecurse(ItemTag.VINEGAR, ArrayList.new())
    local items = {}
    for index = 0, found:size() - 1 do
        local item = found:get(index)
        if item:getCurrentUses() > 0 then table.insert(items, item) end
    end
    table.sort(items, function(a, b) return a:getCurrentUses() < b:getCurrentUses() end)
    return items
end

-- Uses of vinegar carried.
function M.vinegarCarried(character)
    local uses = 0
    for _, item in ipairs(vinegarItems(character)) do uses = uses + item:getCurrentUses() end
    return uses
end

-- Takes uses of carried vinegar a use at a time through the item's own Use(): an emptied Vinegar becomes vanilla's
-- empty bottle (its ReplaceOnDeplete), as anything else that uses it up.
local function takeVinegar(character, uses)
    for _, item in ipairs(vinegarItems(character)) do
        while uses > 0 and item:getCurrentUses() > 0 do
            item:Use()
            uses = uses - 1
        end
        if uses <= 0 then return end
    end
end

-- Vinegar from what is in reach up to a full dose (all there is when short). Returns the uses taken, or 0 and why.
function M.vinegarInto(vat, character, now)
    local refusal = M.acidRefusal(vat, now)
    if refusal then return 0, refusal end
    local uses = math.min(M.vinegarUsesFor(vat), math.floor(M.vinegarCarried(character) + EPSILON))
    if uses <= 0 then return 0, "NoVinegar" end
    takeVinegar(character, uses)
    vat[M.ACID_USES_KEY] = (vat[M.ACID_USES_KEY] or 0) + uses
    M.addAcid(vat, math.min(uses * M.VINEGAR_WHEY_ML, undosedMl(vat)), uses * M.VINEGAR_USE_ML, now)
    return uses
end

-- The Soured Whey ml a carried container holds, when it holds nothing else; else 0.
function M.souredWheyIn(item)
    local container = item.getFluidContainer and item:getFluidContainer()
    local parts, name = CauldronFluid.partsIn(container)
    if not parts or name ~= M.SOURED_WHEY then return 0 end
    return parts[M.SOURED_WHEY] or 0
end

-- What a full dose of item's Soured Whey would take: { ml, short }, or nil and a reason word.
function M.souredDoseFrom(vat, item, now)
    local refusal = M.acidRefusal(vat, now)
    if refusal then return nil, refusal end
    local have = M.souredWheyIn(item)
    if have <= 0 then return nil, "NoSoured" end
    local need = undosedMl(vat) * M.SOURED_ACID_SHARE
    return { ml = math.min(need, have), short = have < need - EPSILON }
end

-- Pours a dose of item's Soured Whey into the vat as acid. Returns the ml taken (0 with a reason word).
function M.souredInto(vat, item, now)
    local plan, why = M.souredDoseFrom(vat, item, now)
    if not plan then return 0, why end
    item:getFluidContainer():removeFluid(plan.ml / 1000)
    FluidAgeing.clearIfEmpty(item)
    M.addAcid(vat, plan.ml / M.SOURED_ACID_SHARE, plan.ml, now)
    vat[M.ACID_SOURED_KEY] = (vat[M.ACID_SOURED_KEY] or 0) + plan.ml
    return plan.ml
end

-- The ricotta the vat's whey would give now, kg (0 when it gives none).
function M.ricottaOf(vat)
    if M.ricottaIn(vat) then return vat[M.RICOTTA_KG_KEY] end
    local factor = M.ricottaWhey(vat)
    if not factor then return 0 end
    return ricottaKg(vat.ml or 0, factor, M.acidDose(vat))
end

-- At RICOTTA_C the ricotta forms: the vat holds Scotta (its whey and the acid, less the ricotta) with the ricotta on it.
-- Returns the kg formed, or 0.
function M.formRicotta(vat, now, kettle)
    if M.ricottaIn(vat) or (vat[M.CURD_KG_KEY] or 0) > 0 or (vat.tempC or 0) < M.RICOTTA_C - EPSILON then return 0 end
    local factor = M.ricottaWhey(vat)
    local kg = M.ricottaOf(vat)
    if kg <= 0 then return 0 end
    local tempC, wheyMl, dosed = vat.tempC, vat.ml, vat[M.ACID_KEY]
    local uses, souredMl = vat[M.ACID_USES_KEY], vat[M.ACID_SOURED_KEY]
    local scottaMl = math.max(math.floor(wheyMl + (vat[M.ACID_ML_KEY] or 0) - kg * 1000 + 0.5), 1)
    CauldronFluid.take(vat)
    vat[FluidAgeing.KEY] = nil
    clearAcid(vat)
    CauldronFluid.pourInto(vat, M.SCOTTA, scottaMl, tempC, now, kettle)
    vat[M.RICOTTA_KG_KEY], vat[M.RICOTTA_AT_KEY] = kg, now
    vat[M.RICOTTA_WHEY_KEY], vat[M.RICOTTA_FACTOR_KEY], vat[M.ACID_KEY] = wheyMl, factor, dosed
    vat[M.ACID_USES_KEY], vat[M.ACID_SOURED_KEY] = uses, souredMl
    return kg
end

-- "Rising" for RICOTTA_HOLD_HOURS after it forms, then "Ready", or "TooCool" under SKIM_C; nil with none.
function M.ricottaState(vat, now)
    if not M.ricottaIn(vat) then return nil end
    if now < (vat[M.RICOTTA_AT_KEY] or now) + M.RICOTTA_HOLD_HOURS - EPSILON then return "Rising" end
    if (vat.tempC or 0) < M.SKIM_C - EPSILON then return "TooCool" end
    return "Ready"
end

function M.riseHoursLeft(vat, now)
    return math.max((vat[M.RICOTTA_AT_KEY] or now) + M.RICOTTA_HOLD_HOURS - now, 0)
end

-- Takes the ricotta off: its draining record's makings { kg, food, cutAt, kind }, or nil and why.
function M.skimRicotta(vat, now)
    local state = M.ricottaState(vat, now)
    if state ~= "Ready" then return nil, state or "NoRicotta" end
    local food = {}
    for key, value in pairs(M.RICOTTA_FOOD) do food[key] = value end
    local curd = { kg = vat[M.RICOTTA_KG_KEY], food = food, cutAt = vat[M.RICOTTA_AT_KEY], dripMl = 0, kind = "ricotta" }
    clearRicotta(vat)
    clearAcid(vat)
    return curd
end

-- Ladles the ricotta into the cloth: the cloth goes, Ricotta (Draining) comes. Returns the item, or nil and why.
function M.ricottaIntoCloth(vat, cloth, inventory, now)
    local curd, why = M.skimRicotta(vat, now)
    if not curd then return nil, why end
    local record = M.drainRecord(curd, cloth:getFullType(), now)
    local container = cloth:getContainer()
    if container then container:DoRemoveItem(cloth) end
    return M.bundleOf(record, inventory, now)
end

-- The ricotta stays on its scotta until it is skimmed.
CauldronFluid.hook("locked", function(vat)
    if M.ricottaIn(vat) then return "IGUI_TraditionalPreservationDairy_VatRicottaIn" end
    return nil
end)
