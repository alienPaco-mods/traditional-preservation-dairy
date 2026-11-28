-- Traditional Preservation (Dairy): the churn (butter balance). A standing dash churn, built of wood as vanilla's churn
-- bucket was (which it replaces: vanilla's build and its Churn Butter are hidden), holding its own fluid as the Setting
-- Pan does. Cream, fresh or soured (ripened cream churns, as it always did), is poured in with vanilla's pour, up to
-- 6 L. Churn Butter churns all of it: a Butter for each 1.5 L, the remainder a smaller Butter by its share, and a litre
-- of Buttermilk for each 1.5 L, left in the churn: 1.5 L of cream (3,495 kcal) is a Butter (3,200) and a litre of
-- buttermilk (300). It starts at 1.5 L; once begun, whatever cream is left churns. Each Butter is its own timed action,
-- so cancelling keeps the Butters made and the cream not yet churned. The churn takes only cream (and the buttermilk it
-- makes) while it holds nothing else, and nothing at all while buttermilk is in it: pour that off first. Its fluid ages
-- on the milk clock as one batch (TP Core's FluidAgeing); soured cream gives soured buttermilk. Required by
-- TraditionalPreservationDairy.lua, whose M it adds to.
TraditionalPreservationDairy = TraditionalPreservationDairy or {}
local M = TraditionalPreservationDairy
local FluidAgeing = require "TraditionalPreservationCore/FluidAgeing"
local log = require "TraditionalPreservationCore/Log"

M.CHURN_CAPACITY = 6           -- litres, as the entity script's FluidContainer
M.CHURN_CREAM_LITRES = 1.5     -- a Butter's cream
M.BUTTERMILK_LITRES = 1        -- and the buttermilk it leaves
M.CHURN_TIME = 500             -- a Butter's churning, vanilla's churn_butter time
M.CHURN_XP = 2                 -- Cooking XP a Butter
-- What the churn holds: the creams it churns, the buttermilk it makes, and each gone off (the milk clock turns them in
-- place, so the whitelist must take them).
M.CHURN_CREAMS = { Cream = true, SourCream = true }
M.CHURN_BUTTERMILKS = { Buttermilk = true, SourButtermilk = true }
M.CHURN_ROTTEN = { RottenCream = true, RottenButtermilk = true }
M.CHURN_FLUIDS = { "Cream", "SourCream", "RottenCream", "Buttermilk", "SourButtermilk", "RottenButtermilk" }
-- Vanilla's churn bucket (an entity's build) and its Churn Butter, hidden.
M.VANILLA_CHURN = "Base.ChurnBucket"
M.VANILLA_CHURN_RECIPE = "Base.churn_butter"

-- The Butters a churning of cream litres gives: a share each, 1 for each 1.5 L and the remainder's share last.
-- begun: the churn already holds buttermilk (a churning cancelled part way), so any cream left churns; otherwise it
-- takes 1.5 L at least. Returns the list, or nil and "TooLittle" / "NoCream".
function M.churnPlan(cream, begun)
    if cream <= 0.001 then return nil, "NoCream" end
    if not begun and cream < M.CHURN_CREAM_LITRES - 0.001 then return nil, "TooLittle" end
    local shares = {}
    local left = cream
    while left > 0.001 do
        local share = math.min(left / M.CHURN_CREAM_LITRES, 1)
        -- A last bit under a fiftieth of a Butter goes with the one before.
        if share < 0.02 and #shares > 0 then break end
        table.insert(shares, share)
        left = left - share * M.CHURN_CREAM_LITRES
    end
    return shares
end

-- Engine parts

local fluidObjects = {}
local function fluidOf(name)
    local fluid = fluidObjects[name]
    if fluid == nil then
        fluid = Fluid.Get(name) or false
        fluidObjects[name] = fluid
    end
    return fluid or nil
end

-- What a churn holds: { cream, buttermilk, rotten (cream or buttermilk gone off), other, total } in litres, and the
-- creams as { name = litres }.
function M.churnContents(container)
    local held = { cream = 0, buttermilk = 0, rotten = 0, other = 0, total = 0 }
    local creams = {}
    if not container or container:isEmpty() then return held, creams end
    held.total = container:getAmount()
    for name in pairs(M.CHURN_CREAMS) do
        local fluid = fluidOf(name)
        local litres = fluid and container:getSpecificFluidAmount(fluid) or 0
        if litres > 0 then
            creams[name] = litres
            held.cream = held.cream + litres
        end
    end
    for name in pairs(M.CHURN_BUTTERMILKS) do
        local fluid = fluidOf(name)
        held.buttermilk = held.buttermilk + (fluid and container:getSpecificFluidAmount(fluid) or 0)
    end
    for name in pairs(M.CHURN_ROTTEN) do
        local fluid = fluidOf(name)
        held.rotten = held.rotten + (fluid and container:getSpecificFluidAmount(fluid) or 0)
    end
    held.other = math.max(held.total - held.cream - held.buttermilk - held.rotten, 0)
    return held, creams
end

-- True when everything a churn or a Setting Pan holds has gone off (the milk clock's rotten fluids): no use but to
-- empty it out.
function M.allRotten(container)
    if not container or container:isEmpty() then return false end
    local rotten = 0
    for name in pairs(M.ROTTEN) do
        local fluid = fluidOf(name)
        rotten = rotten + (fluid and container:getSpecificFluidAmount(fluid) or 0)
    end
    return math.abs(container:getAmount() - rotten) < 0.001
end

-- The churn's state: "Empty", "Cream" (ready), "Churning" is the UI's; "Buttermilk" (cream all churned), "Begun"
-- (cream and buttermilk both: a churning cancelled), "Rotten" (gone off: empty it), "Mixed" (something else in it).
function M.churnState(held)
    if held.total <= 0.001 then return "Empty" end
    if held.other > 0.001 then return "Mixed" end
    if held.rotten > 0.001 then return "Rotten" end
    if held.cream > 0.001 then return held.buttermilk > 0.001 and "Begun" or "Cream" end
    return "Buttermilk"
end

-- Whether Churn Butter can start: the plan, or nil and why ("NoCream", "TooLittle", "Rotten", "Mixed", "Buttermilk").
function M.churnRefusal(held)
    local state = M.churnState(held)
    if state == "Rotten" or state == "Mixed" then return nil, state end
    if state == "Buttermilk" then return nil, "Buttermilk" end
    return M.churnPlan(held.cream, held.buttermilk > 0.001)
end

-- The churn's fluid rules, set on its container whenever it is looked at (a churn picked up and put down gets a fresh
-- container from its script): only the churn's fluids, and nothing poured in while it holds buttermilk. The filter is
-- set from Lua: a script whitelist resolves fluid names as scripts load and a modded one it misses would let anything in.
function M.fitChurn(container)
    if not container then return end
    if not container:getWhitelist() then
        local filter = FluidFilter.new()
        filter:setFilterType(FluidFilter.FilterType.Whitelist)
        for _, name in ipairs(M.CHURN_FLUIDS) do
            local fluid = fluidOf(name)
            if fluid then filter:add(fluid) end
        end
        container:setWhitelist(filter)
    end
    local held = M.churnContents(container)
    -- Shut to cream while it holds anything but cream: buttermilk, or what has gone off.
    local locked = held.total - held.cream > 0.001
    if container:isInputLocked() ~= locked then container:setInputLocked(locked) end
end

-- Churns one Butter's share of the churn's cream: takes it from the creams in their measure, adds the buttermilk
-- (soured if the batch has turned, by FluidAgeing's clock; its age is the batch's, as it stays in the churn) and
-- returns the Butter's share and the buttermilk's fluid, or nil when there is no cream left.
function M.churnOne(station, share, now)
    local container = station:getFluidContainer()
    local held, creams = M.churnContents(container)
    if held.cream <= 0.001 then return nil end
    now = now or getGameTime():getWorldAgeHours()
    local fluidAge, fluidKind = FluidAgeing.sourceFluidAge(station, now)
    local litres = math.min(share * M.CHURN_CREAM_LITRES, held.cream)
    for name, amount in pairs(creams) do
        container:adjustSpecificFluidAmount(fluidOf(name), amount - litres * amount / held.cream)
    end
    local buttermilk = M.buttermilkFor(fluidAge, fluidKind)
    if creams.SourCream and not creams.Cream then buttermilk = M.SOUR_PRODUCTS[M.BUTTERMILK] end
    container:setInputLocked(false)
    container:addFluid(buttermilk, litres / M.CHURN_CREAM_LITRES * M.BUTTERMILK_LITRES)
    M.fitChurn(container)
    return litres / M.CHURN_CREAM_LITRES, buttermilk
end

-- The buttermilk the churn leaves, by the cream's age: soured cream gives soured buttermilk.
function M.buttermilkFor(fluidAge, fluidKind)
    if fluidAge and fluidKind and FluidAgeing.stage(fluidAge, fluidKind) == "Turned" then
        return M.SOUR_PRODUCTS[M.BUTTERMILK]
    end
    return M.BUTTERMILK
end

-- Vanilla's churn bucket and its Churn Butter, hidden: each needs learning, which nothing teaches, and can't be
-- researched. A vanilla script recipe can't be replaced (ENGINE_NOTES), but its fields can be set again.
function M.hideVanillaChurn()
    local hidden = 0
    local entity = ScriptManager.instance:getGameEntityScript(M.VANILLA_CHURN)
    local component = entity and entity:getComponentScriptFor(ComponentType.CraftRecipe)
    local build = component and component:getCraftRecipe()
    -- Kept for the Build menu, which still lists it under the sandbox's See not learnt recipes (and debug's know-all);
    -- TraditionalPreservationDairyButterUI leaves it out of the list.
    M.vanillaChurnBuild = build
    for _, recipe in ipairs({ build or false, ScriptManager.instance:getCraftRecipe(M.VANILLA_CHURN_RECIPE) or false }) do
        if recipe then
            recipe:Load(recipe:getName(), "{ needToBeLearn = true, Tags = CannotBeResearched, }")
            hidden = hidden + 1
        end
    end
    log("TPD", "vanilla churn hidden (%d of 2 recipes)", hidden)
end

Events.OnInitWorld.Add(M.hideVanillaChurn)
