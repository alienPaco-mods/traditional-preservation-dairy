-- Traditional Preservation (Dairy): the acid curd, cheese with no rennet (ROADMAP, "Acid curd, decided", user
-- 2026-12-16; mock art/acid_curd_mock.png, Tvorog B, Paneer A). Two routes:
--   Tvorog, cultured: soured milk (whole or skim, a blend of them too) held warm separates into curd and sour whey.
--   TVOROG_HOURS at TVOROG_FULL_C or warmer (the cauldron's banked 50 C), slower cooler (the copper vat's banked 35 C
--   about 3 h), nothing under TVOROG_POINTS' first; steamed (HOT_C) while it forms or after, the curd comes out dry
--   and crumbly (Tvorog (Dry): the same yield, a little unhappiness). A pot only steams: Strain the Curd from a pot of
--   hot soured milk gives the dry curd at once.
--   Paneer, direct: fresh or scalded milk, steaming, curdles at once with vinegar, a use for PANEER_ML_PER_USE of milk;
--   a short dose curdles its share. In the cauldron (Add Vinegar) or a pot (Curdle with Vinegar), not the copper vat.
-- Once formed, the kettle holds Soured Whey with the curd under it, as a cut rennet curd (TraditionalPreservationDairyCurd's
-- keys, ACID_CURD_KEY naming its kind), so Take the Curd, the cloth, the Draining Board and Unwrap are the fresh
-- cheese's. Yields per 10 L (ACID_YIELD); the curd's food is what the milk had less what its whey keeps (Soured Whey's
-- food a litre), so curd and whey never hold more than the milk did.
-- Required by TraditionalPreservationDairy.lua, whose M it adds to.
TraditionalPreservationDairy = TraditionalPreservationDairy or {}
local M = TraditionalPreservationDairy
local Weather = require "TraditionalPreservationCore/Weather"
local CauldronFluid = require "TraditionalPreservationCore/CauldronFluid"
local FluidAgeing = require "TraditionalPreservationCore/FluidAgeing"

M.TVOROG = "TraditionalPreservationDairy.Tvorog"
M.TVOROG_DRY = "TraditionalPreservationDairy.TvorogDry"
M.PANEER = "TraditionalPreservationDairy.Paneer"
M.DRAINING_TVOROG = "TraditionalPreservationDairy.TvorogDraining"
M.DRAINING_PANEER = "TraditionalPreservationDairy.PaneerDraining"
-- Hours at TVOROG_FULL_C or warmer; a speed by heat (Weather.curve): a third at 35 C, the vat's banked heat.
M.TVOROG_HOURS = 1
M.TVOROG_FULL_C = 40
M.TVOROG_POINTS = { { 30, 0 }, { 35, 1 / 3 }, { M.TVOROG_FULL_C, 1 } }
M.PANEER_ML_PER_USE = 3000
-- kg of drained curd per 10 L of milk, by kind and whole or skim (our estimates from tvorog and paneer recipes: an
-- acid curd keeps more water and whey protein than a rennet one; skim paneer lean and crumbly).
M.ACID_YIELD = { tvorog = { whole = 1.8, skim = 1.6 }, paneer = { whole = 2.0, skim = 1.2 } }
-- Soured Whey's food a litre, as its fluid script has it.
M.SOURED_WHEY_FOOD = { calories = 245, carbohydrates = 48, lipids = 3, proteins = 8 }
-- Save keys on the kettle: the curd's kind once formed (tvorog, tvorogDry, paneer), the tvorog's share formed, and
-- whether it has steamed. Never rename them.
M.ACID_CURD_KEY = "tpdAcidCurd"
M.TVOROG_KEY = "tpdTvorog"
M.TVOROG_DRY_KEY = "tpdTvorogDry"

-- The milk a soured milk was (its food and whether it is skim).
M.SOUR_MILK_OF = {}
for milk, sour in pairs(M.SOUR_MILKS) do M.SOUR_MILK_OF[sour] = milk end
for _, skim in pairs(M.SKIM_MILKS) do M.SOUR_MILK_OF[M.SOUR_PRODUCTS[skim]] = skim end

local EPSILON = 1e-6

-- Parts all of one table's names, or nil.
local function allIn(parts, names)
    local any = false
    for name in pairs(parts or {}) do
        if not names[name] then return false end
        any = true
    end
    return any
end

-- True for parts that are all soured milk (tvorog's), or all fresh or scalded milk (paneer's).
function M.souredMilkParts(parts) return allIn(parts, M.SOUR_MILK_OF) end
function M.freshMilkParts(parts) return allIn(parts, M.MILKS) end

-- The milk name whose food and skim a part has.
local function milkOf(name)
    return M.SOUR_MILK_OF[name] or name
end

-- What parts of milk ({ name = ml }) make as kind's curd, share of a full dose curdled: the curd's kg, its food per kg,
-- the whey ml left with it and the ml it carries out to drip (the fresh cheese's DRIP_ML_PER_L).
function M.acidCurdOf(parts, kind, share)
    local yield = M.ACID_YIELD[kind == "paneer" and "paneer" or "tvorog"]
    local kg, milkMl = 0, 0
    local food = { calories = 0, carbohydrates = 0, lipids = 0, proteins = 0 }
    for name, ml in pairs(parts) do
        local milk = milkOf(name)
        local litres = ml / 1000
        local partKg = litres / 10 * (M.SKIMS[milk] and yield.skim or yield.whole)
        kg, milkMl = kg + partKg, milkMl + ml
        local milkFood = M.MILK_FOOD[milk] or M.MILK_FOOD.CowMilk
        for key, value in pairs(food) do
            food[key] = value + math.max(milkFood[key] * litres - M.SOURED_WHEY_FOOD[key] * (litres - partKg), 0)
        end
    end
    if kg <= 0 then return 0, food, 0, 0 end
    for key in pairs(food) do food[key] = food[key] / kg end
    kg = kg * (share or 1)
    local dripMl = milkMl / 1000 * M.DRIP_ML_PER_L
    return kg, food, math.max(milkMl - kg * 1000 - dripMl, 0), dripMl
end

-- The kettle

function M.tvorogSpeed(celsius)
    return Weather.curve(M.TVOROG_POINTS, celsius)
end

function M.acidCurdIn(kettle)
    return (kettle[M.CURD_KG_KEY] or 0) > 0 and kettle[M.ACID_CURD_KEY] or nil
end

-- True while the kettle's soured milk can turn to tvorog: soured milk only, no curd yet.
function M.tvorogWorks(kettle)
    return (kettle.ml or 0) > 0 and (kettle[M.CURD_KG_KEY] or 0) <= 0 and M.souredMilkParts(CauldronFluid.partsOf(kettle))
end

-- The kettle's milk becomes kind's curd under Soured Whey, at now (settling as a cut curd does). Returns the kg.
function M.formAcidCurd(kettle, kind, share, now, kettleSize)
    local kg, food, wheyMl, dripMl = M.acidCurdOf(CauldronFluid.partsOf(kettle), kind, share)
    if kg <= 0 then return 0 end
    local tempC = kettle.tempC
    CauldronFluid.take(kettle)
    kettle[FluidAgeing.KEY] = nil
    kettle[M.TVOROG_KEY], kettle[M.TVOROG_DRY_KEY] = nil, nil
    CauldronFluid.pourInto(kettle, M.SOURED_WHEY, math.floor(wheyMl + 0.5), tempC, now, kettleSize)
    kettle[M.CURD_KG_KEY], kettle[M.CURD_FOOD_KEY], kettle[M.CUT_KEY], kettle[M.CURD_DRIP_KEY] = kg, food, now, dripMl
    kettle[M.ACID_CURD_KEY] = kind
    return kg
end

-- Emptied, the kettle forgets its curd (the cauldron has no rennet to do it, as reconcileRennet does the vat's) and its
-- tvorog; what is no longer soured milk forgets the tvorog's start.
function M.reconcileAcidCurd(kettle)
    if (kettle.ml or 0) <= 0 then
        kettle[M.ACID_CURD_KEY], kettle[M.TVOROG_KEY], kettle[M.TVOROG_DRY_KEY] = nil, nil, nil
        kettle[M.CURD_KG_KEY], kettle[M.CURD_FOOD_KEY], kettle[M.CUT_KEY], kettle[M.CURD_DRIP_KEY] = nil, nil, nil, nil
        return
    end
    if kettle[M.TVOROG_KEY] and not M.tvorogWorks(kettle) then kettle[M.TVOROG_KEY], kettle[M.TVOROG_DRY_KEY] = nil, nil end
end

-- hours of the kettle at celsius (hottestC the highest): soured milk forms its tvorog, steaming dries it; a tvorog
-- curd already under its whey dries if it steams.
function M.stepTvorog(kettle, hours, celsius, hottestC, now, kettleSize)
    local dry = hottestC >= CauldronFluid.HOT_C
    if M.acidCurdIn(kettle) == "tvorog" then
        if dry then kettle[M.ACID_CURD_KEY] = "tvorogDry" end
        return
    end
    if not M.tvorogWorks(kettle) then return end
    if dry then kettle[M.TVOROG_DRY_KEY] = true end
    local done = (kettle[M.TVOROG_KEY] or 0) + hours * M.tvorogSpeed(celsius) / M.TVOROG_HOURS
    if done < 1 - EPSILON then
        kettle[M.TVOROG_KEY] = done > 0 and done or nil
        return
    end
    M.formAcidCurd(kettle, kettle[M.TVOROG_DRY_KEY] and "tvorogDry" or "tvorog", 1, now, kettleSize)
end

-- Hours until the tvorog forms at celsius held; nil when it won't (too cool, no soured milk).
function M.tvorogHoursLeft(kettle, celsius)
    if not M.tvorogWorks(kettle) then return nil end
    local speed = M.tvorogSpeed(celsius or kettle.tempC or 0)
    if speed <= 0 then return nil end
    return (1 - (kettle[M.TVOROG_KEY] or 0)) * M.TVOROG_HOURS / speed
end

-- What the kettle's acid curd is at: "Forming" (soured milk warm enough), "TooCool" (soured milk, not), the curd's
-- kind once formed; nil otherwise.
function M.tvorogStage(kettle)
    local kind = M.acidCurdIn(kettle)
    if kind then return kind end
    if not M.tvorogWorks(kettle) then return nil end
    return M.tvorogSpeed(kettle.tempC or 0) > 0 and "Forming" or "TooCool"
end

-- The cauldron's and the vat's watch (TP Core's CauldronFluid.watch).
CauldronFluid.watch({
    reconcile = M.reconcileAcidCurd,
    working = function(kettle) return M.tvorogWorks(kettle) or M.acidCurdIn(kettle) == "tvorog" end,
    step = M.stepTvorog,
})

-- Paneer in the cauldron

-- Vinegar uses a full dose takes for ml of milk.
function M.paneerUsesFor(ml)
    return math.ceil(ml / M.PANEER_ML_PER_USE - EPSILON)
end

-- Why the kettle's milk can't take vinegar now ("NoMilk", "CurdIn", "NotMilk", "NotHot"), or nil.
function M.paneerRefusal(kettle)
    if (kettle.ml or 0) <= 0 then return "NoMilk" end
    if (kettle[M.CURD_KG_KEY] or 0) > 0 or M.curdSet(kettle) then return "CurdIn" end
    if not M.freshMilkParts(CauldronFluid.partsOf(kettle)) then return "NotMilk" end
    if (kettle.tempC or 0) < CauldronFluid.HOT_C then return "NotHot" end
    return nil
end

-- Vinegar carried into the kettle's hot milk: paneer at once, its share by the uses (a full dose at most). Returns the
-- uses taken and the curd's kg, or 0 and why.
function M.paneerInto(kettle, character, now, kettleSize)
    local refusal = M.paneerRefusal(kettle)
    if refusal then return 0, refusal end
    local need = M.paneerUsesFor(kettle.ml)
    local uses = math.min(need, math.floor(M.vinegarCarried(character) + EPSILON))
    if uses <= 0 then return 0, "NoVinegar" end
    M.takeVinegar(character, uses)
    return uses, M.formAcidCurd(kettle, "paneer", uses / need, now, kettleSize)
end

-- A pot

-- What a carried pot's milk can become now: "paneer" (fresh or scalded, steaming: with vinegar), "tvorogDry" (soured,
-- steaming), or nil and why ("NoMilk", "NotHot").
function M.potCurdKind(item, now, character)
    local container = item.getFluidContainer and item:getFluidContainer()
    local parts = CauldronFluid.partsIn(container)
    local kind = (M.freshMilkParts(parts) and "paneer") or (M.souredMilkParts(parts) and "tvorogDry") or nil
    if not kind then return nil, "NoMilk" end
    if (CauldronFluid.heatOf(item, now, character) or 0) < CauldronFluid.HOT_C then return nil, "NotHot" end
    return kind
end

-- The pot's curd into the cloth: the pot keeps its whey (Soured Whey), the cloth goes, a draining bundle comes. With
-- vinegar, its share by the uses carried. Returns the bundle, or nil and why ("NoMilk", "NotHot", "NoVinegar").
function M.potCurdIntoCloth(item, cloth, character, now)
    local kind, why = M.potCurdKind(item, now, character)
    if not kind then return nil, why end
    local container = item:getFluidContainer()
    local parts = CauldronFluid.partsIn(container)
    local share = 1
    if kind == "paneer" then
        local ml = 0
        for _, partMl in pairs(parts) do ml = ml + partMl end
        local need = M.paneerUsesFor(ml)
        local uses = math.min(need, math.floor(M.vinegarCarried(character) + EPSILON))
        if uses <= 0 then return nil, "NoVinegar" end
        M.takeVinegar(character, uses)
        share = uses / need
    end
    local kg, food, wheyMl, dripMl = M.acidCurdOf(parts, kind, share)
    container:Empty()
    if wheyMl > 0 then container:addFluid(M.SOURED_WHEY, wheyMl / 1000) end
    local inventory = character:getInventory()
    local record = M.drainRecord({ kg = kg, food = food, cutAt = now, dripMl = dripMl, kind = kind }, cloth:getFullType(), now)
    local held = cloth:getContainer()
    if held then held:DoRemoveItem(cloth) end
    return M.bundleOf(record, inventory, now)
end
