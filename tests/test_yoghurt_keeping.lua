-- Checks yogurt that keeps by place (TraditionalPreservationDairyYoghurt.lua): a yogurt, a Jar of Yogurt and an
-- Active Yogurt Starter on TP Core's PlaceKeeping, a frozen starter's bite moving its keeping clock, the sandbox off.
-- Run from the mod folder: luajit tests/test_yoghurt_keeping.lua
local H = dofile((os.getenv("TPCORE") or "../TraditionalPreservationCore") .. "/tests/harness.lua")
local check, near = H.check, H.near
H.useModPaths()
H.installClock(0)
H.installModData()
H.installEvents()

require "TraditionalPreservationDairy"
dofile("42/media/lua/shared/TraditionalPreservationDairyYoghurt.lua")
local M = TraditionalPreservationDairy
local keeper = M.YOGHURT_KEEPER

local function food(fullType, offAge, offAgeMax, age)
    local self = { fullType = fullType, offAge = offAge or 1e9, offAgeMax = offAgeMax or 1e9, age = age or 0, modData = {},
        weight = 1.3, condition = 10 }
    function self:getFullType() return self.fullType end
    function self:getOffAge() return self.offAge end
    function self:getOffAgeMax() return self.offAgeMax end
    function self:setOffAge(x) self.offAge = x end
    function self:setOffAgeMax(x) self.offAgeMax = x end
    function self:getAge() return self.age end
    function self:setAge(x) self.age = x end
    function self:getModData() return self.modData end
    function self:getOutermostContainer() return nil end
    function self:getWorldItem() return nil end
    function self:getDisplayName() return self.fullType end
    function self:getScriptItem() return { getActualWeight = function() return 1.3 end } end
    function self:setActualWeight(x) self.weight = x end
    function self:setCustomWeight(x) self.custom = x end
    function self:getCondition() return self.condition end
    function self:setCondition(x) self.condition = x end
    function self:isCooked() return self.cooked == true end
    function self:isBurnt() return self.burnt == true end
    return self
end

local function jlist(items)
    return { size = function() return #items end, get = function(_, i) return items[i + 1] end }
end
local function craft(consumed, created, character)
    return { getAllConsumedItems = function() return jlist(consumed) end,
        getAllCreatedItems = function() return jlist(created) end,
        getCharacter = function() return character end }
end

local ledger = keeper.ledger()
ledger.seasonTemperature, ledger.groundTemperature, ledger.temperature = 25, 23.125, 15
check("yogurt: vanilla's 10 days fresh count as a cellar's", keeper.ageRate(15) == 1)
check("about 25 in a fridge, 7 at 20 C, 5 at 25 C and over", near(10 / keeper.rate("Fridge", ledger), 25)
    and near(10 / keeper.ageRate(20), 6.67, 0.01) and near(10 / keeper.ageRate(30), 5))
check("a powered freezer: nothing", keeper.rate("Freezer", ledger) == 0)

local cup = food(M.YOGHURT, 10, 15, 2)
M.keepYoghurt(cup, 0, "Basement", ledger)
check("a cup keeps its days and its age at the first look", cup.offAge == 10 and cup.offAgeMax == 15 and cup.age == 2)
local jar = food(M.YOGHURT_JAR, 10, 15)
M.keepYoghurt(jar, 0, "Basement", ledger)
check("a jar the same", jar.offAge == 10 and jar.offAgeMax == 15)
local starter = food(M.STARTER, 5, 10)
M.keepYoghurt(starter, 0, "Basement", ledger)
check("a starter half as long", starter.offAge == 5 and starter.offAgeMax == 10)
check("its tooltip forecast in a fridge: 12.5 days fresh", near(keeper.forecast(starter, "Fridge").stale, 12.5))

-- A frozen starter: the bite moves its keeping clock, so the next look keeps it.
local base = starter.modData.tpdYogKeep.base
M.frostFood(starter, {}, 24)
check("a day of frost takes a starter half way to rotten, its clock with it", near(starter.age, 5)
    and near(starter.modData.tpdYogKeep.base, base + 5))

SandboxVars = { TraditionalPreservationDairy = { YoghurtByPlace = false } }
local plain = food(M.YOGHURT, 10, 15, 3)
check("the sandbox off: not kept, vanilla's clock", M.keepYoghurt(plain, 0, "Basement", ledger) == nil and plain.modData.tpdYogKeep == nil)
SandboxVars = nil

H.done()
