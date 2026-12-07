-- Traditional Preservation (Dairy): every vanilla Yogurt leaves an Empty Yogurt Container, and a Jar of Yogurt
-- is eaten from in portions. ReplaceOnUse covers eating and the evolved Oatmeal (both go through Use()); no vanilla
-- craft takes a Yogurt, so Salt's ISHandcraftAction wrap isn't needed here.
-- A jar's portions are its food values (a portion each of its milk's, kept in modData `tpdPortion`; vanilla
-- Yogurt's for a jar never filled at a pot), so vanilla's own Eat, Eat Half and
-- Eat Quarter work on it too; the eat action is hooked only to relabel the jar and give the empty one back (TP
-- Core's Portions, which Fish & Meat's crock uses too).
-- Frost (TP Core's Frost, at Dairy's 0 C): a Yogurt or a Jar of Yogurt frozen through is Thawed, once: unhappiness +10
-- and named so; an Active Yogurt Starter loses 1/48 of the way to rotten a frozen hour. Cooked or burnt, they keep
-- vanilla's timers and never freeze.
require "TraditionalPreservationDairy"
local Portions = require "TraditionalPreservationCore/Portions"
local Frost = require "TraditionalPreservationCore/Frost"
local FluidAgeing = require "TraditionalPreservationCore/FluidAgeing"
local Weather = require "TraditionalPreservationCore/Weather"
local PlaceKeeping = require "TraditionalPreservationCore/PlaceKeeping"
local M = TraditionalPreservationDairy

-- Keeping by place (user, 2026-11-26): a yogurt, a Jar of Yogurt and an Active Yogurt Starter keep by where they are on
-- TP Core's PlaceKeeping, as butter does: their days (yogurt 10 fresh, 15 to rotten, vanilla's own; a starter 5 / 10)
-- are a 15 C cellar's, a fridge's 4 C counts 0.4 of a day (about 25 / 37), a 20 C room 1.5 (about 7 / 10), 25 C and up
-- 2 (5 / 7), frozen nothing. Real yogurt keeps a few days warm, a week or so cool and two to three weeks cold: it is
-- sour. Sandbox "Yogurt keeps by place" (on); off, vanilla's clock.
M.YOGHURT_AGE_CURVE = { { -2, 0 }, { 4, 0.4 }, { 15, 1 }, { 20, 1.5 }, { 25, 2 } }
M.YOGHURT_DAYS = {
    [M.YOGHURT] = { 10, 15 },
    [M.YOGHURT_JAR] = { 10, 15 },
    [M.STARTER] = { 5, 10 },
}
M.YOGHURT_LEDGER_KEY = "TraditionalPreservationDairyYoghurt"

function M.yoghurtByPlace()
    local options = SandboxVars and SandboxVars.TraditionalPreservationDairy
    return not options or options.YoghurtByPlace ~= false
end

M.YOGHURT_KEEPER = PlaceKeeping.new({
    process = "yoghurt", curve = M.YOGHURT_AGE_CURVE, ledgerKey = M.YOGHURT_LEDGER_KEY, modDataKey = "tpdYogKeep",
    enabled = M.yoghurtByPlace, days = M.YOGHURT_DAYS,
})

function M.keepYoghurt(item, now, place, ledger)
    return M.YOGHURT_KEEPER.keep(item, now, place, ledger)
end

-- Shop yogurt is cow's milk yogurt too (C23): new Yoghurts get a cow's milk portion's food, as script units
-- (hunger x100). Ones already in a save keep what they were made with; the engine saves each item's values.
function M.applyYoghurtReplacement()
    local yogurt = ScriptManager.instance:getItem(M.YOGHURT)
    if not yogurt then return end
    yogurt:DoParam("ReplaceOnUse = " .. M.EMPTY_CUP)
    local cow = M.portionFood({ fluid = "CowMilk", ml = M.CUP_ML })
    yogurt:DoParam("HungerChange = " .. cow.hunger * 100)
    yogurt:DoParam("Calories = " .. cow.calories)
    yogurt:DoParam("Carbohydrates = " .. cow.carbohydrates)
    yogurt:DoParam("Lipids = " .. cow.lipids)
    yogurt:DoParam("Proteins = " .. cow.proteins)
end

Events.OnInitGlobalModData.Add(M.applyYoghurtReplacement)

-- Sets a food item's values to the given number of portions of p (vanilla Yogurt's if not given); full is the
-- whole item's, for vanilla's eat shares.
function M.setPortions(food, portions, full, p)
    Portions.set(food, p or M.PORTION, portions, full)
end

-- One portion of a Jar of Yogurt's food.
function M.jarPortion(jar)
    return jar:getModData().tpdPortion or M.PORTION
end

-- Portions left in a Jar of Yogurt. A jar never filled at a pot (a debug spawn: its script holds no food) gets a
-- glass jar's worth (SPAWNED_JAR_ML) once.
function M.jarPortions(jar)
    local jarModData = jar:getModData()
    if not jarModData.tpdFood then
        local portions = M.SPAWNED_JAR_ML / M.CUP_ML
        M.setPortions(jar, portions, portions)
        jarModData.tpdFood = true
    end
    return M.portionsIn(jar:getHungChange(), M.jarPortion(jar))
end

-- Portions in a full jar.
function M.jarFull(jar)
    return M.portionsIn(jar:getBaseHunger(), M.jarPortion(jar))
end

-- Save key on a yogurt or a jar of it: true when it set from mostly skim milk. Never rename it once the mod is out.
M.SKIM_KEY = "tpdSkim"

-- A yogurt's name: its own, (Skim) when it set from mostly skim milk, and (Thawed) once frost got through it.
function M.yoghurtName(item)
    -- The same item in a Ceramic Pot is named for the pot (a name says what the thing is).
    local name = item:getModData().tpdJar == "Base.ClayPot" and getText("IGUI_TraditionalPreservationDairy_PotOfYoghurt")
        or getItemNameFromFullType(item:getFullType())
    if item:getModData()[M.SKIM_KEY] then name = getText("IGUI_TraditionalPreservationDairy_Skim", name) end
    if not item:getModData()[M.THAWED_KEY] then return name end
    return getText("IGUI_TraditionalPreservationDairy_Thawed", name)
end

-- Marks a yogurt or a jar of it as set from mostly skim milk, and names it so (a jar is labelled by labelJar).
function M.markSkim(item, skim)
    if not skim then return end
    item:getModData()[M.SKIM_KEY] = true
    item:setName(M.yoghurtName(item))
    item:setCustomName(true)
end

-- A Jar of Yogurt says how many portions are left and weighs the empty jar plus what's still in it.
function M.labelJar(jar)
    Portions.label(jar, M.yoghurtName(jar), M.jarPortions(jar), jar:getModData().tpdJar or "Base.ClayJar", M.CUP_KG)
end

-- A freshly collected jar: ml of yogurt in an empty jar of jarType, aged in days, portion being one portion's food.
function M.fillJar(jar, jarType, ml, age, portion)
    jar:setAge(age)
    local jarModData = jar:getModData()
    jarModData.tpdJar = jarType
    jarModData.tpdFood = true
    jarModData.tpdPortion = portion
    jarModData.customInventoryIcon = M.JAR_ICONS[jarType]
    -- The last jar from a pot may be part-full: it is a full jar for eating shares, short of portions.
    M.setPortions(jar, ml / M.CUP_ML, M.JAR_ML[jarType] / M.CUP_ML, portion)
    M.labelJar(jar)
end

-- Whether an item can start a batch: a starter that hasn't gone off, and a Jar of Yogurt only with a whole portion
-- left (the engine keeps hunger as a 32-bit float, so a portion may read a hair under 1).
function M.isStarter(item)
    local fullType = item:getFullType()
    if not M.STARTERS[fullType] or item:isRotten() then return false end
    return fullType ~= M.YOGHURT_JAR or M.jarPortions(item) >= 1 - 1e-3
end

-- Takes one portion out of a Jar of Yogurt for a starter. Returns the empty jar when that was the last.
function M.takeJarPortion(jar)
    local container = jar:getContainer()
    local left = M.jarPortions(jar)
    jar:multiplyFoodValues(math.max(left - 1, 0) / left)
    return M.afterJarUse(jar, container)
end

-- After any eat or spoonful: an emptied jar goes back to the container it was in as its own empty jar; one with
-- yogurt left is relabelled. Returns the empty jar, if any.
function M.afterJarUse(jar, container)
    return Portions.used(jar, container, function() return M.jarPortions(jar) >= M.EMPTY_PORTIONS end,
        jar:getModData().tpdJar or "Base.ClayJar", M.labelJar)
end

-- Eaten through vanilla's eat action (TP Core's Portions, the one wrap of it): the jar's portions are read first,
-- as a spawned jar gets its food values then, and afterwards it is relabelled or gives its empty jar back.
Portions.onEat(M.YOGHURT_JAR, function(jar) M.jarPortions(jar) end, function(jar, container) M.afterJarUse(jar, container) end)

-- Frost
-- Save key on a yogurt: true once it is Thawed. Never rename it once the mod is out.
M.THAWED_KEY = "tpdThawed"
M.THAWED_UNHAPPINESS = 10
-- What frost reaches out of a station, by what it does: "thaw" (once, frozen through) or "bite" (each frozen hour).
M.FROST_FOODS = { [M.YOGHURT] = "thaw", [M.YOGHURT_JAR] = "thaw", [M.STARTER] = "bite" }

-- A yogurt frozen through: unhappiness +10 and named (Thawed), once. Its calories stay. Returns true if it changed.
function M.thawYoghurt(item)
    local itemModData = item:getModData()
    if itemModData[M.THAWED_KEY] then return false end
    itemModData[M.THAWED_KEY] = true
    item:setUnhappyChange(item:getUnhappyChangeUnmodified() + M.THAWED_UNHAPPINESS)
    if item:getFullType() == M.YOGHURT_JAR then
        M.labelJar(item)
    else
        item:setName(M.yoghurtName(item))
        item:setCustomName(true)
    end
    return true
end

-- What hours of frost do to a food of M.FROST_FOODS, its record just brought on by them: a starter moves that much
-- nearer rotten (its keeping clock with it, kept by place), a yogurt frozen through thaws.
function M.frostFood(item, record, hours)
    if M.FROST_FOODS[item:getFullType()] == "bite" then
        local clock = M.yoghurtByPlace() and item:getModData()[M.YOGHURT_KEEPER.keepingRules.modDataKey] or nil
        Frost.bite(item, hours, Frost.STARTER_RUIN_HOURS, clock)
    elseif Frost.frozenThrough(record, hours) then
        M.thawYoghurt(item)
    end
end

-- True for a food frost never reaches: not one of M.FROST_FOODS, or cooked or burnt (vanilla's timers).
local function frostProof(item)
    return not M.FROST_FOODS[item:getFullType()] or item:isCooked() or item:isBurnt()
end

-- Brings a yogurt's or a starter's frost up to now at the place it was seen in last, and counts from where it is now
-- (place, or where the item is). Its keeping is M.YOGHURT_KEEPER's. Returns its frost record, or nil when frost never
-- reaches it.
function M.keepFrost(item, now, place)
    if frostProof(item) then return nil end
    now = now or getGameTime():getWorldAgeHours()
    local fire, holder
    if not place then place, fire, holder = FluidAgeing.placeOfItem(item) end
    local itemModData = item:getModData()
    local record = itemModData[M.FROST_KEY]
    place = place or (record and record.place) or Weather.DEFAULT_PLACE
    if not record then
        record = Frost.newRecord(M.FROST, now, place)
        itemModData[M.FROST_KEY] = record
    else
        local hours = Frost.catchUp(record, M.FROST, now, place, record)
        if hours > 0 and M.frostDamage() then M.frostFood(item, record, hours) end
    end
    if holder then FluidAgeing.noteFire(record, fire, holder, now) end
    return record
end

-- A cup spooned from a jar is the jar's yogurt: it goes on from the jar's frost, and is Thawed if the jar was.
function M.carryFrost(jar, cup)
    local record = jar:getModData()[M.FROST_KEY]
    if record then cup:getModData()[M.FROST_KEY] = FluidAgeing.copy(record) end
    M.markSkim(cup, jar:getModData()[M.SKIM_KEY])
    if jar:getModData()[M.THAWED_KEY] then M.thawYoghurt(cup) end
end
