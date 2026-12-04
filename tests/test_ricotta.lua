-- Checks ricotta from the vat's whey (TraditionalPreservationDairyRicotta.lua) outside the game: the yield by whey and
-- acid, the acid's dose thinned and taken out, forming at 90 C, the rise, skimming at 85 C or hotter, acid while it
-- rises, the scotta left, and the ricotta's draining kind (numbers agreed sessions 83 and 88).
-- Run from the mod folder: luajit tests/test_ricotta.lua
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
local CauldronFluid = require "TraditionalPreservationCore/CauldronFluid"
local KETTLE = { ml = 60000, litTau = 0.6, outTau = 1.5, bankedC = 35, bankedTau = 0.5 }

local function vat(litres, celsius, fluid)
    local v = {}
    CauldronFluid.pourInto(v, fluid or M.SWEET_WHEY, litres * 1000, celsius, 0, KETTLE)
    return v
end

-- The yield
check("8.8 L of sweet whey, full acid: 0.48 kg", near(M.ricottaOf((function()
    local v = vat(8.8, 33)
    M.addAcid(v, 8800, 150)
    return v
end)()), 0.484, 0.001))
check("no acid: two thirds", near(M.ricottaOf(vat(8.8, 33)), 0.484 * 2 / 3, 0.001))
check("souring whey: half", near(M.ricottaOf(vat(8.8, 33, M.SOURING_WHEY)), 0.484 / 3, 0.001))
local soured = vat(8.8, 33, M.SOURED_WHEY)
check("soured whey: none, and no acid into it", M.ricottaOf(soured) == 0 and M.acidRefusal(soured, 0) == "Soured")
check("milk: no acid", M.acidRefusal(vat(10, 33, "CowMilk"), 0) == "NotWhey")

-- The acid's dose
local thin = vat(12, 33)
check("vinegar: 2 uses for 12 L", M.vinegarUsesFor(thin) == 2)
M.addAcid(thin, 6000, 100)
check("one use doses half of 12 L", near(M.acidDose(thin), 0.5) and M.vinegarUsesFor(thin) == 1)
CauldronFluid.pourInto(thin, M.SWEET_WHEY, 12000, 33, 0, KETTLE)
M.reconcileRicotta(thin)
check("more whey thins it: a quarter", near(M.acidDose(thin), 0.25))
CauldronFluid.take(thin, 12000)
M.reconcileRicotta(thin)
check("half taken out takes its share", near(M.acidDose(thin), 0.25) and near(thin[M.ACID_KEY], 3000))
local full = vat(10, 33)
M.addAcid(full, 10000, 100)
check("a full dose: no more", M.acidRefusal(full, 0) == "HasAcid")
local emptied = vat(10, 33)
M.addAcid(emptied, 5000, 100)
CauldronFluid.take(emptied)
M.reconcileRicotta(emptied)
check("emptied: the acid goes", emptied[M.ACID_KEY] == nil)

-- Forming, rising, skimming
local hot = vat(20, 80)
M.addAcid(hot, 20000, 340)
check("under 90 C: nothing forms", M.formRicotta(hot, 1, KETTLE) == 0 and not M.ricottaIn(hot))
hot.tempC = 90
local kg = M.formRicotta(hot, 1, KETTLE)
check("at 90 C: 1.1 kg forms from 20 L", near(kg, 1.1, 0.001) and M.ricottaIn(hot))
check("the vat holds scotta: whey and acid less the ricotta", hot.fluid == M.SCOTTA and near(hot.ml, 20000 + 340 - 1100, 1))
check("it locks the vat", CauldronFluid.lockedBy(hot) ~= nil)
check("rising for 10 minutes", M.ricottaState(hot, 1.1) == "Rising" and M.skimRicotta(hot, 1.1) == nil)
check("a full dose: no more acid while it rises", M.acidRefusal(hot, 1.1) == "HasAcid")
check("risen at 90 C: ready", M.ricottaState(hot, 1.2) == "Ready")
hot.tempC = 80
check("under 85 C: too cool to skim", M.ricottaState(hot, 1.2) == "TooCool")
hot.tempC = 88
local curd = M.skimRicotta(hot, 1.2)
check("skimmed: its record, the ricotta kind", curd and near(curd.kg, 1.1, 0.001) and curd.kind == "ricotta" and curd.dripMl == 0)
check("the scotta stays, unlocked", hot.fluid == M.SCOTTA and not M.ricottaIn(hot) and CauldronFluid.lockedBy(hot) == nil)
check("scotta takes no acid", M.acidRefusal(hot, 1.2) == "NotWhey")

-- Acid at 90 C, while it rises
local late = vat(20, 90)
check("no acid: two thirds forms", near(M.formRicotta(late, 5, KETTLE), 1.1 * 2 / 3, 0.001))
check("acid while it rises is taken", M.acidRefusal(late, 5.05) == nil)
local scottaBefore = late.ml
M.addAcid(late, 20000, 340, 5.05)
check("it tops the ricotta up to the full dose's", near(late[M.RICOTTA_KG_KEY], 1.1, 0.001))
check("the scotta gives the rest and takes the acid", near(late.ml, scottaBefore + 340 - 1100 / 3, 1))
check("its rise starts over", M.ricottaState(late, 5.15) == "Rising" and M.ricottaState(late, 5.25) == "Ready")
check("risen: acid comes too late", M.acidRefusal(late, 5.25) == "Formed")

-- The curd first
local cut = vat(10, 33, "CowMilk")
cut[M.CURD_KEY] = true
check("curd set in milk: no acid", M.acidRefusal(cut, 0) == "CurdUnder")
local under = vat(8.8, 95)
under[M.CURD_KG_KEY] = 1.2
check("whey with the curd under it: nothing forms", M.formRicotta(under, 1, KETTLE) == 0 and M.acidRefusal(under, 1) == "CurdUnder")

-- Draining as the ricotta kind
local record = M.drainRecord(curd, "Base.RippedSheets", 2)
check("drains 8 hours", near(M.drainHoursLeft(record, 2), 8) and near(M.drainHoursLeft(record, 9), 1) and M.drainHoursLeft(record, 10) == 0)
check("drips nothing", M.drippedMl(record, 6) == 0)
check("the fresh cheese still drains 6", near(M.drainHoursLeft({ start = 0 }, 0), 6))
check("a piece: 375 kcal, hunger 15", near(M.pieceFood(curd.food, M.cheeseKind(record).pieceHunger).calories, 375)
    and near(M.pieceFood(curd.food, M.cheeseKind(record).pieceHunger).hunger, -0.15))
check("1.1 kg: 4 whole pieces and a part", #M.pieceShares(1.1) == 5)

H.done()
