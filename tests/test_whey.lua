-- Checks whey souring (TraditionalPreservationDairyWhey.lua) outside the game: its curve by place, Whey (Fresh) to
-- Whey (Souring) to Soured Whey and never rotten, one age for a mix, and the keeping tooltip's own words.
-- Run from the mod folder: luajit tests/test_whey.lua
local H = dofile((os.getenv("TPCORE") or "../TraditionalPreservationCore") .. "/tests/harness.lua")
local check, near = H.check, H.near
H.useModPaths()
H.installClock(100)
H.installModData()
H.installEvents()
H.installGetText()
SandboxVars = { FoodRotSpeed = 3 }
function isClient() return false end
function getDebug() return false end
function instanceof(object, class) return type(object) == "table" and (object.class == class or class == "InventoryItem") end
ButcheringUtil = { getCarcassName = function() return "" end, getAnimalDef = function() return nil end,
    butcherAnimalFromGround = function() return "" end }
function setAnimalBodyData() end
getScriptManager = function() return { FindItem = function() return { getActualWeight = function() return 0.4 end } end } end
Fluid = { Get = function(name) return { name = name } end }

dofile("42/media/lua/shared/TraditionalPreservationDairy.lua")
local M = TraditionalPreservationDairy
local FluidAgeing = require "TraditionalPreservationCore/FluidAgeing"

-- Numbers agreed (2026-12-03)
local function hoursAt(celsius, hours) return hours / M.wheyRate(celsius) end
check("sweet about 6 hours at 20 C", near(hoursAt(20, M.WHEY_TURN_HOURS), 6))
check("soured in a week at 20 C", near(hoursAt(20, M.WHEY_SOURED_HOURS) / 24, 7))
check("sweet 2 to 3 days in a fridge", hoursAt(4, M.WHEY_TURN_HOURS) / 24 >= 2 and hoursAt(4, M.WHEY_TURN_HOURS) / 24 <= 3)
check("soured in about two months in a cool larder (8 C)", near(hoursAt(8, M.WHEY_SOURED_HOURS) / 24, 54, 2))
check("quicker warm: sweet under 4 hours at 33 C", hoursAt(33, M.WHEY_TURN_HOURS) < 4)
check("frozen it stops", M.wheyRate(0) == 0 and M.wheyRate(-5) == 0)

-- Stages
local kind = FluidAgeing.fluidKind(M.WHEY_PROCESS)
check("the whey kind claims all three", FluidAgeing.fluidKindIn ~= nil and kind == M.WHEY_KIND)
local function bucket(fluids)
    local c = { fluids = fluids }
    local function total() local t = 0 for _, l in pairs(c.fluids) do t = t + l end return t end
    function c:isEmpty() return total() <= 0 end
    function c:getAmount() return total() end
    function c:getSpecificFluidAmount(f) return self.fluids[f.name] or 0 end
    function c:adjustSpecificFluidAmount(f, l) self.fluids[f.name] = l > 0 and l or nil end
    function c:addFluid(name, l) self.fluids[name] = (self.fluids[name] or 0) + l end
    function c:Empty() self.fluids = {} end
    function c:getCapacity() return 10 end
    function c:isInputLocked() return false end
    function c:getPrimaryFluid()
        local best
        for name, l in pairs(self.fluids) do if not best or l > self.fluids[best] then best = name end end
        return best and { getFluidTypeString = function() return best end } or nil
    end
    function c:getPrimaryFluidAmount() local p = self:getPrimaryFluid() return p and self.fluids[p:getFluidTypeString()] or 0 end
    return c
end
local function at(age, fluids)
    local c = bucket(fluids or { [M.SWEET_WHEY] = 5 })
    local fluidAge = FluidAgeing.newFluidAge(kind, M.getLedger(), 100, FluidAgeing.DEFAULT_PLACE)
    fluidAge.age = age
    FluidAgeing.apply(c, fluidAge, kind)
    return c, fluidAge
end
check("fresh before 6 hours", at(5).fluids[M.SWEET_WHEY] == 5)
check("souring from 6 hours", at(6).fluids[M.SOURING_WHEY] == 5)
check("soured from 168 hours", at(168).fluids[M.SOURED_WHEY] == 5)
local _, old = at(24 * 365 * 2)
check("two years on: still Soured Whey, never rotten", at(24 * 365 * 2).fluids[M.SOURED_WHEY] == 5
    and FluidAgeing.stage(old, kind) == "Spoiled" and kind.spoiledOf[M.SOURED_WHEY] == M.SOURED_WHEY)
check("sweet whey run onto souring sours with it", at(10, { [M.SWEET_WHEY] = 1, [M.SOURING_WHEY] = 4 }).fluids[M.SOURING_WHEY] == 5)

check("it always sours: no switch of its own, Dairy's milk settings don't touch it", M.WHEY_KIND.enabled == nil)
local saved = M.MILK_SPEED
M.MILK_SPEED = 3
check("only vanilla's Food Spoilage sets its speed", M.WHEY_KIND.speed() == FluidAgeing.foodRotSpeed())
M.MILK_SPEED = saved

-- The keeping tooltip's words
check("its tooltip words: sweet, then souring", kind.keepWords.fresh == "IGUI_TraditionalPreservationDairy_KeepWheySweet"
    and kind.keepWords.turned == "IGUI_TraditionalPreservationDairy_KeepWheySouring")
local texts = H.loadTranslations("42/media/lua/shared/Translate/EN")
check("the words and the names are translated", texts["IGUI_TraditionalPreservationDairy_KeepWheySweet"] ~= nil
    and texts["IGUI_TraditionalPreservationDairy_KeepWheySouring"] ~= nil and texts["Fluid_Name_SouringWhey"] == "Whey (Souring)"
    and texts["Fluid_Name_SouredWhey"] == "Soured Whey")

H.done()
