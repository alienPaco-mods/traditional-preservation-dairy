-- Traditional Preservation (Dairy): rennet in the copper vat and the set (ROADMAP section 4, "After the churn"; rules
-- agreed with the user 2026-12-03, mock art/vat_rennet_slot_mock.png). Liquid rennet goes into the vat's milk any time
-- through its slot, a Full Dose or a Double Dose for the milk in it, its strength counted; the rennet is kept as
-- full-strength ml (RENNET_KEY), the milk's dose its share of what that much milk needs (20 ml a 60 L vat at full
-- strength). It sets SET_HOURS at 32 C or warmer with a full dose, half as fast at 28 C, not at all at 20 C or cooler
-- (SET_POINTS); time in proportion to the dose, nothing under MIN_DOSE, twice as fast at most (MAX_DOSE). Above
-- RUIN_C before it has set the rennet is destroyed and the slot clears (RUINED_KEY): the milk stays milk. Once set the
-- curd stays in the vat (CauldronFluid's locked hook): no pouring in or out until it is cut (the fresh cheese's
-- piece), and heat no longer undoes it. Milk poured in after the rennet thins its dose; milk taken out takes its share.
-- Only raw milk sets, whole or skim (RENNET_MILKS, a blend of them too). Required by TraditionalPreservationDairy.lua, whose M it adds to.
TraditionalPreservationDairy = TraditionalPreservationDairy or {}
local M = TraditionalPreservationDairy
local Weather = require "TraditionalPreservationCore/Weather"
local CauldronFluid = require "TraditionalPreservationCore/CauldronFluid"
local FluidAgeing = require "TraditionalPreservationCore/FluidAgeing"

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
    if M.curdSet(vat) then return "Set" end
    if (vat[M.RENNET_KEY] or 0) <= 0 then return vat[M.RUINED_KEY] and "Ruined" or "None" end
    if M.doseOf(vat) < M.MIN_DOSE - EPSILON then return "TooLittle" end
    if M.setSpeed(vat.tempC or 0) <= 0 then return "Waiting" end
    return "Setting"
end

-- Why rennet can't go in now (a reason word), or nil.
function M.rennetRefusal(vat)
    if (vat.ml or 0) <= 0 then return "NoMilk" end
    if M.curdSet(vat) then return "CurdSet" end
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
        return
    end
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
function M.advanceVat(vat, now, roomC, fire, kettle)
    M.reconcileRennet(vat)
    local from = vat.lastHour or now
    if (vat[M.RENNET_KEY] or 0) <= 0 or now <= from or (vat.ml or 0) <= 0 then
        CauldronFluid.advance(vat, now, roomC, fire, kettle)
        return
    end
    local steps = math.min(math.max(math.ceil((now - from) / M.SET_STEP_HOURS), 1), M.SET_MOST_STEPS)
    local span = (now - from) / steps
    for index = 1, steps do
        local beforeC = vat.tempC or roomC
        CauldronFluid.advance(vat, from + span * index, roomC, fire, kettle)
        local afterC = vat.tempC or beforeC
        M.stepSet(vat, span, (beforeC + afterC) / 2, math.max(beforeC, afterC))
    end
end

-- Milk a kettle may give the pot, the kefir pot or the crock: not a set curd.
function M.kettleMilk(kettle)
    return M.MILKS[kettle.fluid] == true and not CauldronFluid.lockedBy(kettle)
end

-- The set curd stays in the vat until it is cut.
CauldronFluid.hook("locked", function(vat)
    if M.curdSet(vat) then return "IGUI_TraditionalPreservationDairy_VatCurdLocked" end
    return nil
end)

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
