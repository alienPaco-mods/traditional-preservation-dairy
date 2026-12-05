-- Traditional Preservation (Dairy): a culture in the vat's milk before the rennet, for the brined cheese's firm curd
-- (ROADMAP section 4, "Brined cheese, agreed"; user, session 89: optional, mock art/brined_cheese_mock.png). Feta and
-- its kin sour their curd while it drains; traditional feta did it with the raw milk's own bacteria, modern feta with
-- a yogurt culture. Here a culture is optional and makes the curd sour surer and sooner (TraditionalPreservationDairyCurd:
-- FIRM_HOURS). Add Culture stirs about CULTURE_SHARE of the milk in from what is carried: a live yogurt (vanilla's cup,
-- a Jar of Yogurt's portion, the crock's Starter Culture: a cup's CUP_ML each, used whole), or Whey (Souring) or kefir
-- from a container holding only that. It is counted on the vat as the milk ml it cultures (as the ricotta's acid), not
-- poured in, so the milk stays milk for the rennet. Only into raw milk before the rennet goes in; milk poured in after
-- thins it, milk taken out takes its share, and above RUIN_C the heat kills it as it kills the rennet. Cutting the
-- curd carries the dose into the curd's record. Required by TraditionalPreservationDairy.lua, whose M it adds to.
TraditionalPreservationDairy = TraditionalPreservationDairy or {}
local M = TraditionalPreservationDairy
local CauldronFluid = require "TraditionalPreservationCore/CauldronFluid"
local FluidAgeing = require "TraditionalPreservationCore/FluidAgeing"

M.CULTURE_SHARE = 0.01         -- about 1% of the milk (our estimate; user, session 89)
-- The live cultures a container may give, by fluid: Whey (Souring) and the fresh kefirs.
M.CULTURE_FLUIDS = { [M.SOURING_WHEY] = true, CowKefir = true, SheepKefir = true, SkimCowKefir = true, SkimSheepKefir = true }
-- Save keys on the vat's state: the milk ml the culture in it cultures, the milk ml it was last counted against.
-- Never rename them.
M.CULTURE_KEY = "tpdCulture"
M.CULTURE_ML_KEY = "tpdCultureMl"

local EPSILON = 1e-6

local function clearCulture(vat)
    vat[M.CULTURE_KEY], vat[M.CULTURE_ML_KEY] = nil, nil
end

-- The milk's culture: 1 fully cultured, 0 none.
function M.cultureDose(vat)
    local ml = vat.ml or 0
    if ml <= 0 then return 0 end
    return math.min((vat[M.CULTURE_KEY] or 0) / ml, 1)
end

-- Why no culture can go in now (a reason word), or nil: raw milk, no rennet in yet, not too hot, not yet full.
function M.cultureRefusal(vat)
    if (vat.ml or 0) <= 0 then return "NoMilk" end
    if M.curdSet(vat) or (vat[M.CURD_KG_KEY] or 0) > 0 then return "CurdSet" end
    if not M.settable(vat) then return "NotMilk" end
    if (vat[M.RENNET_KEY] or 0) > 0 then return "RennetIn" end
    if (vat.tempC or 0) > M.RUIN_C then return "TooHot" end
    if M.cultureDose(vat) >= 1 - EPSILON then return "HasCulture" end
    return nil
end

-- Brings the culture's count in line with the vat: emptied or no longer raw milk it goes, too hot it dies, milk taken
-- out took its share. The cut keeps its own copy (M.CURD_CULTURE_KEY).
function M.reconcileCulture(vat)
    if not vat[M.CULTURE_KEY] then return end
    local ml = vat.ml or 0
    if ml <= 0 or (vat[M.CURD_KG_KEY] or 0) > 0 then return clearCulture(vat) end
    if M.curdSet(vat) then return end
    if not M.settable(vat) or (vat.tempC or 0) > M.RUIN_C then return clearCulture(vat) end
    local was = vat[M.CULTURE_ML_KEY] or ml
    if ml < was then vat[M.CULTURE_KEY] = vat[M.CULTURE_KEY] * ml / was end
    vat[M.CULTURE_ML_KEY] = ml
end

-- Milk ml still without culture.
local function uncultured(vat)
    return math.max((vat.ml or 0) - (vat[M.CULTURE_KEY] or 0), 0)
end

-- The ml of culture a full dose still needs.
function M.cultureNeedMl(vat)
    return uncultured(vat) * M.CULTURE_SHARE
end

local function addCulture(vat, cultureMl)
    M.reconcileCulture(vat)
    vat[M.CULTURE_KEY] = math.min((vat[M.CULTURE_KEY] or 0) + cultureMl / M.CULTURE_SHARE, vat.ml)
    vat[M.CULTURE_ML_KEY] = vat.ml
end

-- The culture ml a carried container holds, when it holds only one live culture; else 0.
function M.cultureFluidIn(item)
    local container = item.getFluidContainer and item:getFluidContainer()
    local parts, name = CauldronFluid.partsIn(container)
    if not parts or not M.CULTURE_FLUIDS[name] then return 0 end
    return parts[name] or 0
end

-- True for a carried item that can culture the milk: a live yogurt (M.isStarter) or a container of one culture.
function M.isCulture(item)
    return M.isStarter(item) or M.cultureFluidIn(item) > 0
end

-- What item gives the vat: { ml, short, whole (a yogurt, used whole) }, or nil and a reason word.
function M.cultureFrom(vat, item)
    local refusal = M.cultureRefusal(vat)
    if refusal then return nil, refusal end
    local need = M.cultureNeedMl(vat)
    if M.isStarter(item) then return { ml = M.CUP_ML, short = M.CUP_ML < need - EPSILON, whole = true } end
    local have = M.cultureFluidIn(item)
    if have <= 0 then return nil, "NoCulture" end
    return { ml = math.min(need, have), short = have < need - EPSILON }
end

-- Stirs item's culture into the vat: a yogurt whole (the cup back empty, a jar a portion less), a container's fluid up
-- to a full dose. Returns the ml taken (0 with a reason word); an emptied jar comes back as the second value.
function M.cultureInto(vat, item, character)
    local plan, why = M.cultureFrom(vat, item)
    if not plan then return 0, why end
    local emptied
    if plan.whole then
        local fullType = item:getFullType()
        if fullType == M.YOGHURT_JAR then
            emptied = M.takeJarPortion(item)
        else
            local container = item:getContainer()
            if container then container:DoRemoveItem(item) end
            if fullType == M.YOGHURT and character then character:getInventory():AddItem(M.EMPTY_CUP) end
        end
    else
        item:getFluidContainer():removeFluid(plan.ml / 1000)
        FluidAgeing.clearIfEmpty(item)
    end
    addCulture(vat, plan.ml)
    return plan.ml, emptied
end
