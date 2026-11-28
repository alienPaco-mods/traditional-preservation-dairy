-- Checks the milk lines Dairy gives vanilla baking. Run from the mod folder: luajit tests/test_baking.lua
local H = dofile((os.getenv("TPCORE") or "../TraditionalPreservationCore") .. "/tests/harness.lua")
local check = H.check
H.useModPaths()
H.installClock(100)
H.installModData()
H.installEvents()

dofile("42/media/lua/shared/TraditionalPreservationDairy.lua")
local M = TraditionalPreservationDairy
local Recipes = require "TraditionalPreservationCore/Recipes"

local ALL = "AnimalMilk;CowMilk;SheepMilk;ScaldedAnimalMilk;ScaldedCowMilk;ScaldedSheepMilk;SourAnimalMilk;SourCowMilk;SourSheepMilk;SeparatedCowKefir;SeparatedSheepKefir;SeparatedSkimCowKefir;SeparatedSkimSheepKefir;SkimCowMilk;SkimSheepMilk;ScaldedSkimCowMilk;ScaldedSkimSheepMilk;SourSkimCowMilk;SourSkimSheepMilk;Buttermilk;SourButtermilk"
local extra = M.bakingMilks()
check("cake batter: cow's milk only becomes every milk, fresh, scalded or soured, separated kefir, skim and buttermilk",
    Recipes.widenLine("fluid 1.0 [CowMilk]", extra) == "fluid 1.0 [CowMilk;AnimalMilk;SheepMilk;ScaldedAnimalMilk;ScaldedCowMilk;ScaldedSheepMilk;SourAnimalMilk;SourCowMilk;SourSheepMilk;SeparatedCowKefir;SeparatedSheepKefir;SeparatedSkimCowKefir;SeparatedSkimSheepKefir;SkimCowMilk;SkimSheepMilk;ScaldedSkimCowMilk;ScaldedSkimSheepMilk;SourSkimCowMilk;SourSkimSheepMilk;Buttermilk;SourButtermilk]")
check("cereal: cow's and sheep's gain the rest",
    Recipes.widenLine("fluid 0.3 [CowMilk;SheepMilk]", extra) == "fluid 0.3 [CowMilk;SheepMilk;AnimalMilk;ScaldedAnimalMilk;ScaldedCowMilk;ScaldedSheepMilk;SourAnimalMilk;SourCowMilk;SourSheepMilk;SeparatedCowKefir;SeparatedSheepKefir;SeparatedSkimCowKefir;SeparatedSkimSheepKefir;SkimCowMilk;SkimSheepMilk;ScaldedSkimCowMilk;ScaldedSkimSheepMilk;SourSkimCowMilk;SourSkimSheepMilk;Buttermilk;SourButtermilk]")
check("fresh and rotten kefir don't bake: only separated", not Recipes.widenLine("fluid 1.0 [CowMilk]", extra):find("[;%[]CowKefir")
    and not Recipes.widenLine("fluid 1.0 [CowMilk]", extra):find("[;%[]SkimCowKefir")
    and not Recipes.widenLine("fluid 1.0 [CowMilk]", extra):find("Rotten"))
check("a widened line is left alone", Recipes.widenLine("fluid 1.0 [" .. ALL .. "]", extra) == nil)
check("no rotten milk anywhere", not Recipes.widenLine("fluid 1.0 [CowMilk]", extra):find("Rotten"))
check("water is no milk", Recipes.widenLine("fluid 1.0 [Water]", extra) == nil)

local scalded = M.scaldedMilks()
check("each milk takes its scalded twin, and no other",
    Recipes.widenLine("fluid 5.0 [CowMilk;SheepMilk] mode:mixture", scalded) == "fluid 5.0 [CowMilk;SheepMilk;ScaldedCowMilk;ScaldedSheepMilk] mode:mixture")
check("mildew cure: all three scalded, never soured",
    Recipes.widenLine("fluid 1.0 [CowMilk;SheepMilk;AnimalMilk]", scalded) == "fluid 1.0 [CowMilk;SheepMilk;AnimalMilk;ScaldedCowMilk;ScaldedSheepMilk;ScaldedAnimalMilk]")
check("scalded milk is milk to the cauldron and the pot", M.MILKS.ScaldedSheepMilk and M.MILK_FOOD.ScaldedSheepMilk == M.MILK_FOOD.SheepMilk)

check("cream doesn't bake", not Recipes.widenLine("fluid 1.0 [CowMilk]", extra):find("Cream", 1, true))
check("the churn no longer takes milk scalded", M.SCALDED_ONLY[1] == "Base.MakeMildewCure" and #M.SCALDED_ONLY == 1)

-- The churn's buttermilk (TraditionalPreservationDairyChurn), by the cream's age.
local FluidAgeing = require "TraditionalPreservationCore/FluidAgeing"
local milkKind = FluidAgeing.fluidKind(M.MILK_PROCESS)
check("buttermilk: fresh cream gives fresh buttermilk", M.buttermilkFor({ age = 10 }, milkKind) == "Buttermilk")
check("buttermilk: soured cream gives soured buttermilk", M.buttermilkFor({ age = 40 }, milkKind) == "SourButtermilk")
check("buttermilk: scalded cream never soured", M.buttermilkFor({ age = 40, treated = { Scalded = true } }, milkKind) == "Buttermilk")
check("buttermilk: no age, fresh", M.buttermilkFor(nil, milkKind) == "Buttermilk")

-- The milk clock knows the butter balance's fluids.
check("cream sours and rots", milkKind.fresh.Cream == "SourCream" and milkKind.spoiledOf.Cream == "RottenCream"
    and milkKind.spoiledOf.SourCream == "RottenCream")
check("skim sours and rots as its milk", milkKind.fresh.SkimCowMilk == "SourSkimCowMilk"
    and milkKind.spoiledOf.SkimSheepMilk == "RottenSheepMilk")
check("skim scalds", milkKind.heatState.fluids.SkimCowMilk == "ScaldedSkimCowMilk"
    and milkKind.plainOf.ScaldedSkimSheepMilk == "SkimSheepMilk")
check("buttermilk sours and rots", milkKind.fresh.Buttermilk == "SourButtermilk" and milkKind.spoiledOf.Buttermilk == "RottenButtermilk")
check("whole milk unchanged", milkKind.fresh.CowMilk == "SourCowMilk" and milkKind.heatState.fluids.CowMilk == "ScaldedCowMilk")
check("skim is milk to the cauldron with whole milk", require("TraditionalPreservationCore/CauldronFluid").blends("CowMilk", "SkimCowMilk"))

H.done()
