-- Checks the brined cheese in TP Core's Brine Barrel (TraditionalPreservationDairyBrinedCheese.lua) outside the game:
-- the agreed numbers, packing Firm Curd, the poured brine and its strength, Salt and Seal under a lid, the ripening by
-- temperature, too warm, too weak and too strong a brine, keeping, the pieces out and back, the brine left (user,
-- session 89). Run from the mod folder: luajit tests/test_brined_cheese.lua
local H = dofile((os.getenv("TPCORE") or "../TraditionalPreservationCore") .. "/tests/harness.lua")
local check, near = H.check, H.near
H.useModPaths()
H.installClock(0)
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

require "TraditionalPreservationDairy"
local M = TraditionalPreservationDairy
local BrineBarrel = require "TraditionalPreservationCore/BrineBarrel"

-- A food item, as the barrel reads and writes them.
local function food(fullType, extra)
    local made = { fullType = fullType, age = 0, offAge = 21, food = {}, weight = 0.25 }
    function made:getFullType() return self.fullType end
    function made:getAge() return self.age end
    function made:setAge(days) self.age = days end
    function made:getOffAge() return self.offAge end
    function made:setOffAge(days) self.offAge = days end
    function made:setOffAgeMax(days) self.offAgeMax = days end
    function made:getActualWeight() return self.weight end
    function made:setActualWeight(w) self.weight = w end
    function made:setCustomWeight() end
    function made:isRotten() return false end
    function made:isCooked() return false end
    function made:isBurnt() return false end
    local data = {}
    function made:getModData() return data end
    for key, get in pairs({ HungChange = "hunger", Calories = "calories", Carbohydrates = "carbs", Proteins = "proteins", Lipids = "lipids" }) do
        made["get" .. key] = function(self) return self.food[get] or 0 end
        made["set" .. key] = function(self, v) self.food[get] = v end
    end
    function made:setBaseHunger() end
    function made:setUnhappyChange(v) self.unhappy = v end
    for key, value in pairs(extra or {}) do made[key] = value end
    return made
end
function instanceItem(fullType) return food(fullType) end
local CURD = { hunger = -0.2, calories = 900, carbs = 9, proteins = 54, lipids = 72 }

-- The agreed numbers
check("ripens 60 days at 12 C, 50 at 15, 30 at 20, slow at 4", near(M.CHEESE_RIPEN_HOURS / 24 / M.cheeseRipenRate(12), 60)
    and near(M.CHEESE_RIPEN_HOURS / 24 / M.cheeseRipenRate(15), 50) and near(M.CHEESE_RIPEN_HOURS / 24 / M.cheeseRipenRate(20), 30)
    and M.CHEESE_RIPEN_HOURS / 24 / M.cheeseRipenRate(4) > 200 and M.cheeseRipenRate(0) == 0)
check("too warm counts above 25 C", M.cheeseHotRate(25) == 0 and M.cheeseHotRate(26) == 1)
check("strength: under 2 in 10 weak, 2 to 4 right, 5 and up strong", M.brineBand(1.9) == "Weak" and M.brineBand(2) == "Right"
    and M.brineBand(4.9) == "Right" and M.brineBand(5) == "Strong")
check("out of the brine: about 2 weeks at 20 C, 5 at 5 C", near(21 / M.BRINED_KEEPER.ageRate(20), 14, 0.1)
    and near(21 / M.BRINED_KEEPER.ageRate(5), 35, 2))

-- Packing
local barrel = {}
BrineBarrel.claim(barrel, M.CHEESE_KIND)
check("Firm Curd only", M.CHEESE_KIND.takes(food(M.FIRM_CURD)) and not M.CHEESE_KIND.takes(food(M.FRESH_CHEESE)))
for _ = 1, 7 do M.CHEESE_KIND.pack(barrel, food(M.FIRM_CURD, { food = CURD }), 0) end
local have = { salt = 100, cloth = true, board = true }
check("7 pieces are too few", BrineBarrel.sealRefusal(barrel, have) == "TooFew")
M.CHEESE_KIND.pack(barrel, food(M.FIRM_CURD, { food = CURD }), 0)
check("8: brine first, 2 L to cover them", BrineBarrel.sealRefusal(barrel, have) == "NoBrine" and near(BrineBarrel.brineNeeded(barrel), 2))
BrineBarrel.pourMix(barrel, M.CHEESE_KIND, 1.4, 0.6)
check("2 L at 3 in 10: right, about 8% salt", near(BrineBarrel.strength(barrel), 3) and M.brineBand(BrineBarrel.strength(barrel)) == "Right")
check("a use of salt a 4 pieces, under a lid: no stone", BrineBarrel.saltNeeded(barrel) == 2
    and BrineBarrel.sealRefusal(barrel, { salt = 1, cloth = true, board = true }) == "NoSalt" and BrineBarrel.sealRefusal(barrel, have) == nil)
local copy = {}
for key, value in pairs(barrel) do copy[key] = value end
copy.curds = { barrel.curds[1] }
local back = BrineBarrel.unpack(copy, 0)
check("unpack: the curd and the brine back", #back == 2 and back[1].fullType == M.FIRM_CURD and near(back[2].poured, 2))

-- Sealed and ripening at 20 C
local ledger = M.cheeseLedger()
ledger.seasonTemperature, ledger.groundTemperature = 20, 20
BrineBarrel.seal(barrel, ledger, 0)
check("salted: Ready at once, 8 pieces at 0.225 kg ripening, none ripe yet, nothing laid on it",
    BrineBarrel.stage(barrel) == "Ready" and M.cheeseRipening(barrel) == 8 and M.cheeseLeft(barrel) == 0
    and near(barrel.pieces[1].weight, 0.225) and barrel.band == "Right" and not BrineBarrel.pressed(barrel))
check("salt only: no cloth, plank or stone", BrineBarrel.sealRefusal({ stage = "Packing", kind = "cheese", curds = { {}, {}, {}, {}, {}, {}, {}, {} },
    brine = 2 }, { salt = 2 }) == nil)

local function weather(days, celsius)
    for _ = 1, days * 24 do
        H.setHours(H.hours + 1)
        M.recordWeather(ledger, M.getHistory(), H.hours, celsius)
    end
end
-- A sheltered room in a 20 C spell reads about 21 C (Core's place): ripe in about 28 days.
weather(25, 20)
BrineBarrel.update(barrel, ledger, "Sheltered")
local roomC = require("TraditionalPreservationCore/Weather").placeTemperature(ledger, "Sheltered")
check("25 days in a warm room: still ripening, at the room's rate", M.cheeseRipening(barrel) == 8
    and near(barrel.pieces[1].ripen, 25 * 24 * M.cheeseRipenRate(roomC), 24))
check("nothing comes out unripe", M.takeCheese(barrel) == nil)
weather(6, 20)
BrineBarrel.update(barrel, ledger, "Sheltered")
check("31 days: all ripe", M.cheeseRipening(barrel) == 0 and M.cheeseLeft(barrel) == 8)
local keptBefore = barrel.pieces[1].keep
weather(10, 20)
BrineBarrel.update(barrel, ledger, "Sheltered")
check("10 days in a warm room count as many days of a cellar's keeping as its rate", near(barrel.pieces[1].keep - keptBefore,
    10 * M.cheeseKeepRate(roomC), 2))

-- Out a piece at a time
local taken = M.takeCheese(barrel)
local cheese = M.brinedCheeseOf(taken)
check("a piece: Brined Cheese, 0.225 kg, all its food, as far into its days as the barrel into its keeping",
    cheese.fullType == M.BRINED_CHEESE and near(cheese.weight, 0.225) and near(cheese.food.calories, 900)
    and near(cheese.age, 21 * taken.ageShare) and cheese.unhappy == nil)
for _ = 1, 7 do M.takeCheese(barrel) end
check("the last out: Cheese Brine left, still the cheese's barrel", BrineBarrel.stage(barrel) == "Brine" and near(barrel.brine, 2)
    and BrineBarrel.batchKind(barrel) == M.CHEESE_KIND and BrineBarrel.brineFluid(barrel) == M.CHEESE_BRINE)
check("a fresh piece goes back under it", M.putCheeseBack(barrel, cheese, ledger) and BrineBarrel.stage(barrel) == "Ready"
    and M.cheeseLeft(barrel) == 1 and BrineBarrel.batchKind(barrel) == M.CHEESE_KIND)

-- Too weak, too strong, too warm
local function sealed(water, brine)
    local made = {}
    BrineBarrel.claim(made, M.CHEESE_KIND)
    for _ = 1, 8 do M.CHEESE_KIND.pack(made, food(M.FIRM_CURD, { food = CURD }), H.hours) end
    BrineBarrel.pourMix(made, M.CHEESE_KIND, water, brine)
    BrineBarrel.seal(made, ledger, H.hours)
    return made
end
local weak = sealed(1.8, 0.2)
local strong = sealed(0.8, 1.2)
check("1 in 10 weak, 6 in 10 strong", weak.band == "Weak" and strong.band == "Strong")
weather(16, 20)
BrineBarrel.update(weak, ledger, "Sheltered")
BrineBarrel.update(strong, ledger, "Sheltered")
check("too weak: spoiled halfway (soft, slimy)", BrineBarrel.stage(weak) == "Spoiled" and weak.spoiledBy == "Weak")
weather(15, 20)
BrineBarrel.update(strong, ledger, "Sheltered")
local strongAt = BrineBarrel.strength(strong)
check("ripened: the brine went halfway to 2.5 in 10 (a strong one weaker)", near(strongAt, 6 + (2.5 - 6) / 2, 0.01))
local salty = M.brinedCheeseOf(M.takeCheese(strong))
check("too strong: ripe, the cheese hard and salty", salty.unhappy == M.SALTY_UNHAPPY)
local salt = strong.brineSalt
while M.cheeseLeft(strong) > 0 do M.takeCheese(strong) end
check("the last piece out: the brine keeps its strength", BrineBarrel.stage(strong) == "Brine" and near(strong.brineSalt, salt))

-- Brine reuse: old brine's strength by its note, a head start
local jar = food("Base.EmptyJar")
check("old brine with no note reads right, 2.5 in 10; noted, its own", M.reusedStrength(jar) == M.REUSED_DEFAULT
    and (M.noteReused(jar, 4) or M.reusedStrength(jar) == 4))
local reused = {}
BrineBarrel.claim(reused, M.CHEESE_KIND)
for _ = 1, 8 do M.CHEESE_KIND.pack(reused, food(M.FIRM_CURD, { food = CURD }), H.hours) end
BrineBarrel.pourMix(reused, M.CHEESE_KIND, 1.6, 0.2)
BrineBarrel.pourMix(reused, M.CHEESE_KIND, 0.15, 0.05, 0.2)
check("0.2 L of old brine in 2 L: a tenth, the whole 25% head start", near(reused.oldBrine, 0.2) and near(M.oldBrineSpeed(reused), 1.25))
check("half that, half the head start", near(M.oldBrineSpeed({ brine = 2, oldBrine = 0.1 }), 1.125) and M.oldBrineSpeed({ brine = 2 }) == 1)
BrineBarrel.seal(reused, ledger, H.hours)
check("salted on old brine: its pieces ripen 25% faster", near(reused.pieces[1].speed, 1.25))
local plain = sealed(1.4, 0.6)
check("on fresh brine, no head start", plain.pieces[1].speed == 1)
weather(10, 20)
BrineBarrel.update(reused, ledger, "Sheltered")
BrineBarrel.update(plain, ledger, "Sheltered")
check("a quarter faster than a batch on fresh brine", near(reused.pieces[1].ripen, plain.pieces[1].ripen * 1.25, 1))

-- More curd any time: its own ripening on the barrel's old brine, only ripe pieces out
local mixed = sealed(1.4, 0.6)
weather(31, 20)
BrineBarrel.update(mixed, ledger, "Sheltered")
check("just ripe: still Brine and water, drains plain, no head start yet", not M.brineAged(mixed) and BrineBarrel.drainsPlain(mixed))
weather(3, 20)
BrineBarrel.update(mixed, ledger, "Sheltered")
check("ripe cheese 3 days in it: Brine (Cheese)", M.brineAged(mixed) and not BrineBarrel.drainsPlain(mixed))
check("a ripe barrel takes more curd, nothing to lift", M.cheeseLeft(mixed) == 8 and M.cheesePackRefusal(mixed) == nil
    and BrineBarrel.topUp(mixed))
for _ = 1, 4 do M.CHEESE_KIND.pack(mixed, food(M.FIRM_CURD, { food = CURD }), H.hours) end
check("12 pieces need 3 L; 2 L in: brine first", near(BrineBarrel.brineNeeded(mixed), 3)
    and BrineBarrel.sealRefusal(mixed, have) == "NoBrine" and BrineBarrel.mixRefusal(mixed, M.CHEESE_KIND) == nil)
BrineBarrel.pourMix(mixed, M.CHEESE_KIND, 0.7, 0.3)
check("covered: salt for the 4", BrineBarrel.sealRefusal(mixed, have) == nil and BrineBarrel.saltNeeded(mixed) == 1)
BrineBarrel.seal(mixed, ledger, H.hours)
check("salted: still ready, 8 ripe and 4 ripening on old brine", BrineBarrel.stage(mixed) == "Ready" and M.cheeseLeft(mixed) == 8
    and M.cheeseRipening(mixed) == 4 and M.cheeseOccupied(mixed) == 12 and near(mixed.pieces[12].speed, 1.25))
for _ = 1, 8 do M.takeCheese(mixed) end
check("only the ripe come out; the new stay, the barrel ready", M.takeCheese(mixed) == nil and BrineBarrel.stage(mixed) == "Ready"
    and M.cheeseOccupied(mixed) == 4)
weather(25, 20)
BrineBarrel.update(mixed, ledger, "Sheltered")
check("on its old brine, ripe in under 25 days at 20 C", M.cheeseRipening(mixed) == 0 and M.cheeseLeft(mixed) == 4)
local spoilMix = sealed(1.4, 0.6)
weather(31, 20)
BrineBarrel.update(spoilMix, ledger, "Sheltered")
M.CHEESE_KIND.pack(spoilMix, food(M.FIRM_CURD, { food = CURD }), H.hours)
BrineBarrel.pourMix(spoilMix, M.CHEESE_KIND, 0.25, 0)
BrineBarrel.seal(spoilMix, ledger, H.hours)
weather(3.2, 30)
BrineBarrel.update(spoilMix, ledger, "Open")
check("too warm while the new ripens: the whole barrel spoils", BrineBarrel.stage(spoilMix) == "Spoiled")

-- Fresh Brine and water with a piece put back: Brine (Cheese) only after 3 days
local fresh = {}
BrineBarrel.claim(fresh, M.CHEESE_KIND)
BrineBarrel.pourMix(fresh, M.CHEESE_KIND, 1.5, 0.5)
M.putCheeseBack(fresh, food(M.BRINED_CHEESE), ledger)
BrineBarrel.update(fresh, ledger, "Sheltered")
check("a piece back into fresh brine: not yet Brine (Cheese)", not M.brineAged(fresh))
weather(3, 20)
BrineBarrel.update(fresh, ledger, "Sheltered")
check("3 days on: Brine (Cheese)", M.brineAged(fresh))

-- Old brine poured into an empty barrel: Brined Cheese goes back under it, as kraut does
local poured = {}
BrineBarrel.claim(poured, M.CHEESE_KIND)
BrineBarrel.pourMix(poured, M.CHEESE_KIND, 1.5, 0.5, 2)
check("old brine in an empty barrel: packing, brine only, takes cheese back", BrineBarrel.stage(poured) == "Packing"
    and BrineBarrel.brineOnlyPacking(poured) and BrineBarrel.putBackRefusal(poured, true) == nil and BrineBarrel.putBackRoom(poured) == 8)
check("a piece back: ready, one ripe piece, the brine's strength kept", M.putCheeseBack(poured, food(M.BRINED_CHEESE), ledger)
    and BrineBarrel.stage(poured) == "Ready" and M.cheeseLeft(poured) == 1 and near(BrineBarrel.strength(poured), 2.5))

local hot = sealed(1.4, 0.6)
weather(3.2, 30)
BrineBarrel.update(hot, ledger, "Open")
check("72 h above 25 C: spoiled", BrineBarrel.stage(hot) == "Spoiled" and hot.spoiledBy == "Hot")

H.done()
