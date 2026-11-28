-- Checks the churn (butter balance): the Butters a churning gives, its states, churning one Butter's cream into
-- buttermilk, a smaller last Butter, and its fluid rules. Run from the mod folder: luajit tests/test_churn.lua
local H = dofile((os.getenv("TPCORE") or "../TraditionalPreservationCore") .. "/tests/harness.lua")
local check, near = H.check, H.near
H.useModPaths()
H.installClock(100)
H.installModData()
H.installEvents()

dofile("42/media/lua/shared/TraditionalPreservationDairy.lua")
local M = TraditionalPreservationDairy
local FluidAgeing = require "TraditionalPreservationCore/FluidAgeing"

-- Per litre and a Butter, from the fluid scripts and vanilla.
local KCAL = { Cream = 2330, Buttermilk = 300 }
local BUTTER = 3200

-- The plan
local plan = M.churnPlan(4.5, false)
check("4.5 L of cream: 3 whole Butters", #plan == 3 and plan[1] == 1 and plan[3] == 1)
plan = M.churnPlan(5, false)
check("5 L: 3 Butters and a third of one", #plan == 4 and near(plan[4], 1 / 3))
plan = M.churnPlan(6, false)
check("a full churn, 6 L: 4 Butters", #plan == 4 and near(plan[4], 1))
check("1.5 L, the least it starts at: 1 Butter", #M.churnPlan(1.5, false) == 1)
local none, why = M.churnPlan(1, false)
check("1 L won't start", none == nil and why == "TooLittle")
plan = M.churnPlan(0.5, true)
check("once begun, half a litre left churns: a third of a Butter", plan and #plan == 1 and near(plan[1], 1 / 3))
none, why = M.churnPlan(0, true)
check("no cream: nothing", none == nil and why == "NoCream")
plan = M.churnPlan(3.01, false)
check("a last crumb goes with the Butter before", #plan == 2)
check("calories kept: 1.5 L of cream is a Butter and a litre of buttermilk",
    near(M.CHURN_CREAM_LITRES * KCAL.Cream, BUTTER + M.BUTTERMILK_LITRES * KCAL.Buttermilk, 6))

-- A churn's container: fluids by name, a whitelist and a lock.
Fluid = { Get = function(name) return { name = name } end }
local function churnContainer(fluids)
    local c = { fluids = fluids, locked = false }
    function c:isEmpty() return self:getAmount() <= 0 end
    function c:getAmount() local t = 0 for _, l in pairs(self.fluids) do t = t + l end return t end
    function c:getSpecificFluidAmount(f) return self.fluids[f.name] or 0 end
    function c:adjustSpecificFluidAmount(f, l) self.fluids[f.name] = l > 0.0001 and l or nil end
    function c:addFluid(name, l) if not self.locked then self.fluids[name] = (self.fluids[name] or 0) + l end end
    function c:getCapacity() return M.CHURN_CAPACITY end
    function c:isInputLocked() return self.locked end
    function c:setInputLocked(b) self.locked = b end
    function c:getWhitelist() return self.whitelist end
    function c:setWhitelist(filter) self.whitelist = filter end
    return c
end
FluidFilter = { FilterType = { Whitelist = "Whitelist" },
    new = function()
        local filter = { names = {} }
        function filter:setFilterType(t) self.type = t end
        function filter:add(fluid) self.names[fluid.name] = true end
        return filter
    end }

-- States
local function stateOf(fluids) return M.churnState((M.churnContents(churnContainer(fluids)))) end
check("empty", stateOf({}) == "Empty")
check("cream", stateOf({ Cream = 3 }) == "Cream" and stateOf({ SourCream = 3 }) == "Cream")
check("fresh and soured cream together churn", stateOf({ Cream = 2, SourCream = 1 }) == "Cream")
check("cream and buttermilk: begun", stateOf({ Cream = 1.5, Buttermilk = 2 }) == "Begun")
check("buttermilk alone", stateOf({ SourButtermilk = 3 }) == "Buttermilk")
check("cream gone off", stateOf({ RottenCream = 2 }) == "Rotten")
check("buttermilk gone off", stateOf({ RottenButtermilk = 3 }) == "Rotten")
check("all gone off: empty it, not pour it", M.allRotten(churnContainer({ RottenButtermilk = 3 }))
    and M.allRotten(churnContainer({ RottenCream = 1, RottenButtermilk = 2 })) and not M.allRotten(churnContainer({ SourButtermilk = 3 }))
    and not M.allRotten(churnContainer({})))
check("something else", stateOf({ Cream = 2, Water = 1 }) == "Mixed")
local refused
none, refused = M.churnRefusal(M.churnContents(churnContainer({ Buttermilk = 3 })))
check("buttermilk alone won't churn: pour it off", none == nil and refused == "Buttermilk")
none, refused = M.churnRefusal(M.churnContents(churnContainer({ RottenCream = 3 })))
check("rotten cream won't churn", none == nil and refused == "Rotten")

-- Fluid rules
local c = churnContainer({ Cream = 3 })
M.fitChurn(c)
check("the whitelist: the creams and buttermilks, each gone off too", c.whitelist and c.whitelist.names.Cream
    and c.whitelist.names.SourCream and c.whitelist.names.RottenCream and c.whitelist.names.Buttermilk
    and c.whitelist.names.SourButtermilk and c.whitelist.names.RottenButtermilk and not c.whitelist.names.CowMilk)
check("cream in it: open", not c.locked)
c.fluids.Buttermilk = 1
M.fitChurn(c)
check("buttermilk in it: locked", c.locked)
c.fluids = { RottenButtermilk = 2 }
M.fitChurn(c)
check("gone off: still shut to cream", c.locked)
c.fluids = {}
M.fitChurn(c)
check("poured off: open again", not c.locked)

-- Churning: one Butter at a time, the buttermilk left in the churn.
local saved = FluidAgeing.sourceFluidAge
FluidAgeing.sourceFluidAge = function() return nil end
local box = churnContainer({ Cream = 5 })
local station = { getFluidContainer = function() return box end }
local share, buttermilk = M.churnOne(station, 1)
check("one Butter: 1.5 L of cream gone, a litre of buttermilk in", share == 1 and near(box.fluids.Cream, 3.5)
    and near(box.fluids.Buttermilk, 1) and buttermilk == "Buttermilk")
check("and the churn locks", box.locked)
M.churnOne(station, 1)
M.churnOne(station, 1)
share = M.churnOne(station, 1 / 3)
check("the last third: the cream gone, 3.33 L of buttermilk", near(share, 1 / 3) and box.fluids.Cream == nil
    and near(box.fluids.Buttermilk, 5 / 1.5))
check("no cream left: nothing more", M.churnOne(station, 1) == nil)
box = churnContainer({ Cream = 1, SourCream = 2 })
station = { getFluidContainer = function() return box end }
M.churnOne(station, 1)
check("mixed creams churn in their measure", near(box.fluids.Cream, 0.5) and near(box.fluids.SourCream, 1))
box = churnContainer({ SourCream = 3 })
station = { getFluidContainer = function() return box end }
share, buttermilk = M.churnOne(station, 1)
check("soured cream gives soured buttermilk", buttermilk == "SourButtermilk" and near(box.fluids.SourButtermilk, 1))
FluidAgeing.sourceFluidAge = saved

-- A smaller Butter keeps its share of the food and weight.
local function butter()
    local b = { hunger = -40, calories = 3200, carbohydrates = 0, lipids = 360, proteins = 4, weight = 0.5, actual = 0.5 }
    for _, name in ipairs({ "HungChange", "Calories", "Carbohydrates", "Lipids", "Proteins" }) do
        local field = name == "HungChange" and "hunger" or name:lower()
        b["get" .. name] = function(self) return self[field] end
        b["set" .. name] = function(self, v) self[field] = v end
    end
    function b:setBaseHunger(v) self.base = v end
    function b:getActualWeight() return self.actual end
    function b:setActualWeight(v) self.actual = v end
    function b:getWeight() return self.weight end
    function b:setWeight(v) self.weight = v end
    function b:setCustomWeight(v) self.custom = v end
    return b
end
local small = M.butterOfShare(butter(), 1 / 3)
check("a third of a Butter: a third of its calories, fat and weight", near(small.calories, 3200 / 3) and near(small.lipids, 120)
    and near(small.hunger, -40 / 3) and near(small.weight, 0.5 / 3) and near(small.actual, 0.5 / 3))
local whole = butter()
check("a whole one is left as it is", M.butterOfShare(whole, 1) == whole and whole.calories == 3200)

-- A butter's share by its uses (hunger): what Put Butter In and Salt Butter count it as.
instanceItem = function(fullType) return { getHungChange = function() return -0.24 end } end
local function part(hunger) return { getFullType = function() return "Base.Butter" end, getHungChange = function() return hunger end } end
check("a whole Butter is a whole one", near(M.butterShare(part(-0.24)), 1))
check("a third of a Butter, churned small or used in baking", near(M.butterShare(part(-0.08)), 1 / 3))
check("never over a whole one", M.butterShare(part(-0.3)) == 1)

H.done()
