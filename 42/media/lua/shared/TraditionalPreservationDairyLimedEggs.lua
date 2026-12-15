-- Traditional Preservation (Dairy): eggs kept in limewater in TP Core's Brine Barrel (WIP/TPCore/NewChains_Design.md
-- section 2; user, 2026-12-14). Core's Limewater (Lime.lua) is poured into an empty barrel, LIMEWATER_MAX litres at
-- most; fresh eggs (Egg, Wild Egg, Turkey Egg; LIMED_FRESH_DAYS old at most, never fertilised, cooked or rotten) go
-- straight in under it, LIMEWATER_PER_EGG a litre each, LIMED_MOST at most, and keep from then: no packing, no salt, no
-- seal (Core's put-in kind). Eggs go in all season; more limewater tops a ready barrel up. Each egg keeps on its own
-- clock by place (LIMED_KEEP_DAYS at a cellar's 5-8 C on KEEP_CURVE: 3 months at 15 C, 6 weeks at 22 C); eggs put in
-- from June to August keep two thirds as long (SUMMER_SPEED). The clock starts where the egg's own fresh days were (an
-- egg 3 days old has used 3/14 of them), and an egg comes out as the vanilla egg it was, named "(Limed)", unhappiness
-- LIMED_UNHAPPY, as far into vanilla's fresh days as it was into its keeping: past it, stale, then rotten, one egg at
-- a time (the oldest comes out first). Frozen through (TP Core's Frost at 0 C, Frost.THROUGH_HOURS) the limewater
-- cracks every egg: the barrel spoils. A limed egg goes back in as it is, its clock carried. The last egg out leaves
-- the limewater, which ages as Core's fluid (Lime.FLUID_KIND). Salt is left out (History found it makes no difference).
-- Open to the air the limewater goes flat in LIMEWATER_AIR_HOURS (Core's barrel air clock): Cover with a Plank keeps
-- the air off, at any time (user, 2026-12-14). Under flat limewater the eggs age as any egg, at vanilla's pace by place,
-- from where their keeping had got to; no egg goes in until it is drained and poured fresh.
-- Required by TraditionalPreservationDairy.lua, whose M it adds to.
TraditionalPreservationDairy = TraditionalPreservationDairy or {}
local M = TraditionalPreservationDairy
local Weather = require "TraditionalPreservationCore/Weather"
local Fire = require "TraditionalPreservationCore/Fire"
local Frost = require "TraditionalPreservationCore/Frost"
local BrineBarrel = require "TraditionalPreservationCore/BrineBarrel"
local Lime = require "TraditionalPreservationCore/Lime"
local FluidAgeing = require "TraditionalPreservationCore/FluidAgeing"

-- The eggs it takes, by full type: what each is called in the barrel (a take row each).
M.LIMED_EGGS = { ["Base.Egg"] = "egg", ["Base.WildEggs"] = "wildEgg", ["Base.TurkeyEgg"] = "turkeyEgg" }
M.LIMED_ORDER = { "Base.Egg", "Base.WildEggs", "Base.TurkeyEgg" }
M.LIMED_MOST = 80                          -- 9 eggs a litre (USDA 1920: 15 dozen in a 5-gallon crock)
M.LIMEWATER_PER_EGG = 1 / 9
M.LIMEWATER_MAX = 9
M.LIMED_FRESH_DAYS = 3                     -- the fresher the better
M.LIMED_KEEP_DAYS = 180                    -- at a cellar's 5-8 C
M.SUMMER_SPEED = 1.5                       -- laid June to August: two thirds as long (Child: 10-11 weeks against 18-20)
M.LIMED_UNHAPPY = 5                        -- lime taste, thin white
M.LIMED_PROCESS = "limedKeep"
M.LIMED_KEY = "tpdLimed"                   -- item modData: the egg's keeping speed (summer or not). Never rename.
M.LIMEWATER_AIR_HOURS = 30 * 24            -- open to the air it takes up carbon dioxide and goes flat
M.EGG_FRESH_DAYS = 14                      -- vanilla's eggs (Egg, Wild Eggs, Turkey Egg): DaysFresh

-- Keeping, days a day against a cellar: 180 days from 0 to 8 C, 90 at 15, about 42 at 22.
local KEEP_CURVE = { { 0, 1 }, { 8, 1 }, { 15, 2 }, { 22, 4.3 }, { 30, 8 } }
function M.limedKeepRate(celsius) return Weather.curve(KEEP_CURVE, celsius) end
M.LIMED_PROCESSES = { [M.LIMED_PROCESS] = M.limedKeepRate }

local function ledgerOf(ledger)
    return Weather.fillLedger(ledger or M.getLedger(), M.LIMED_PROCESSES)
end
M.limedLedger = ledgerOf

-- Summer-laid by the month it goes in (game months 0-based: June is 5).
function M.limedSpeed(month)
    return (month >= 5 and month <= 7) and M.SUMMER_SPEED or 1
end

-- An egg's days into its keeping from its age: the same share of the keeping as of its fresh days.
function M.keepFromAge(age, freshDays)
    return math.max(age, 0) / freshDays * M.LIMED_KEEP_DAYS
end

-- An egg's age out of the barrel: as far into its fresh days as into its keeping (past it, on towards rotten).
function M.ageFromKeep(keep, freshDays)
    return keep / M.LIMED_KEEP_DAYS * freshDays
end

-- Eggs in the barrel, of one kind (which) or all.
function M.limedLeft(barrel, which)
    local count = 0
    for _, egg in ipairs(barrel.eggs or {}) do
        if not which or M.LIMED_EGGS[egg.fullType] == which then count = count + 1 end
    end
    return count
end

-- The egg furthest into its keeping, and how far (days).
local function oldest(barrel, which)
    local best
    for index, egg in ipairs(barrel.eggs or {}) do
        if (not which or M.LIMED_EGGS[egg.fullType] == which) and (not best or egg.keep > barrel.eggs[best].keep) then best = index end
    end
    return best
end

function M.isLimed(item)
    return item:getModData()[M.LIMED_KEY] ~= nil
end

-- Whether an egg can go in: not cooked, burnt, rotten or fertilised; a fresh one LIMED_FRESH_DAYS old at most, a limed
-- one not yet stale.
-- Whether none of an egg is eaten: both barrels give back a whole egg of its kind, so a part-eaten one stays out.
function M.isWholeEgg(item)
    return math.abs(item:getHungChange()) >= math.abs(item:getBaseHunger()) - 1e-4
end

function M.isFreshEgg(item)
    if not M.LIMED_EGGS[item:getFullType()] then return false end
    if item:isCooked() or item:isBurnt() or item:isRotten() or not M.isWholeEgg(item) then return false end
    if item.isFertilized and item:isFertilized() then return false end
    if M.isLimed(item) then return item:getAge() < item:getOffAge() end
    return item:getAge() <= M.LIMED_FRESH_DAYS
end

-- The clock: each egg's keeping, by place; frozen through, the barrel spoils.
local function update(barrel, ledger, place)
    if BrineBarrel.stage(barrel) ~= BrineBarrel.READY then return end
    ledger = ledgerOf(ledger)
    local now = getGameTime():getWorldAgeHours()
    local days = Fire.catchUp(barrel, barrel.keepMarks, ledger, M.LIMED_PROCESS, place, M.limedKeepRate) / 24
    -- Since it went flat (flatAt, Core's air clock): as any egg, vanilla's days by place, in the keeping's days; the
    -- limewater's keeping for the share of the stretch before.
    local from = barrel.eggHour or now
    local flatFrom = barrel.brineSpoiled and math.min(math.max(barrel.flatAt or from, from), now) or now
    local share = now > from and (flatFrom - from) / (now - from) or 1
    local vanillaDays = (now - flatFrom) / 24 * FluidAgeing.vanillaRate(place) * M.LIMED_KEEP_DAYS / M.EGG_FRESH_DAYS
    for _, egg in ipairs(barrel.eggs or {}) do egg.keep = egg.keep + days * share * (egg.speed or 1) + vanillaDays end
    barrel.eggHour = now
    barrel.frost = barrel.frost or Frost.newRecord(M.FROST, now, place)
    local hours = Frost.catchUp(barrel.frost, M.FROST, now, place, barrel)
    if Frost.frozenThrough(barrel.frost, hours) and M.frostDamage() then
        barrel.stage, barrel.spoiledBy = BrineBarrel.SPOILED, "Frost"
    end
end

local function placeTemperature(ledger, place)
    if Fire.isFirePlace(place) then return Fire.fireC(place, ledger) end
    return Weather.placeTemperature(ledger, place)
end

-- How the barrel is doing at place, as Core's window reads it: the oldest egg's keeping.
function M.limedStatus(barrel, ledger, place)
    ledger = ledgerOf(ledger)
    local temperature = placeTemperature(ledger, place)
    local stage = BrineBarrel.stage(barrel)
    local status = { place = place, temperature = temperature, stage = stage, brine = BrineBarrel.brineOf(barrel),
        covered = barrel.cover == true, flat = barrel.brineSpoiled == true, airLeft = BrineBarrel.airLeft(barrel, M.LIMED_KIND) }
    local first = stage == BrineBarrel.READY and oldest(barrel)
    if first then
        local egg = barrel.eggs[first]
        status.rate = barrel.brineSpoiled and FluidAgeing.vanillaRate(place) * M.LIMED_KEEP_DAYS / M.EGG_FRESH_DAYS
            or M.limedKeepRate(temperature)
        status.progress = math.min(egg.keep / M.LIMED_KEEP_DAYS, 1)
        -- Flat, it ages as any egg: its laying season's speed counts only under live limewater (as update).
        local perDay = status.rate * (barrel.brineSpoiled and 1 or (egg.speed or 1))
        status.daysLeft = perDay > 0 and math.max(M.LIMED_KEEP_DAYS - egg.keep, 0) / perDay or nil
        local past = 0
        for _, each in ipairs(barrel.eggs) do
            if each.keep >= M.LIMED_KEEP_DAYS then past = past + 1 end
        end
        status.past = past
    end
    return status
end

-- Takes the oldest egg of a kind (which; any when nil) out of a ready barrel: { fullType, keep, speed }, or nil. The
-- last one leaves the limewater.
function M.takeLimed(barrel, which)
    if BrineBarrel.stage(barrel) ~= BrineBarrel.READY or BrineBarrel.shut(barrel) then return nil end
    local index = oldest(barrel, which)
    if not index then return nil end
    local taken = table.remove(barrel.eggs, index)
    if #barrel.eggs == 0 then
        taken.last = true
        local brine, air, airAt, flat = BrineBarrel.brineOf(barrel), barrel.air, barrel.airAt, barrel.brineSpoiled
        BrineBarrel.clear(barrel)
        if brine > 0 then
            BrineBarrel.holdBrine(barrel, brine)
            barrel.air, barrel.airAt, barrel.brineSpoiled = air, airAt, flat
        end
    end
    return taken
end

-- The vanilla egg for a taken one: named (Limed), the lime's unhappiness, as far into its fresh days as its keeping.
function M.limedEggOf(taken)
    local item = instanceItem(taken.fullType)
    item:setAge(M.ageFromKeep(taken.keep, item:getOffAge()))
    item:setUnhappyChange(M.LIMED_UNHAPPY)
    item:setName(getText("IGUI_TraditionalPreservationDairy_LimedName", item:getDisplayName()))
    item:setCustomName(true)
    item:getModData()[M.LIMED_KEY] = taken.speed or 1
    return item
end

-- Puts an egg under the limewater: a fresh one from the share of its fresh days it has used, a limed one as it is.
-- A barrel of limewater only is ready from the first. Returns true if it went in.
function M.putLimed(barrel, item, ledger)
    if not M.isFreshEgg(item) or BrineBarrel.putBackRefusal(barrel, true) then return false end
    if BrineBarrel.stage(barrel) == BrineBarrel.BRINE then
        local brine, air, airAt = barrel.brine, barrel.air, barrel.airAt
        BrineBarrel.clear(barrel)
        BrineBarrel.claim(barrel, M.LIMED_KIND)
        barrel.stage, barrel.brine, barrel.eggs, barrel.press = BrineBarrel.READY, brine, {}, false
        barrel.air, barrel.airAt, barrel.eggHour = air, airAt, getGameTime():getWorldAgeHours()
        barrel.keepMarks = Weather.mark({}, ledgerOf(ledger), M.LIMED_PROCESS)
        barrel.frost = nil
    end
    local speed = item:getModData()[M.LIMED_KEY] or M.limedSpeed(getGameTime():getMonth())
    table.insert(barrel.eggs, { fullType = item:getFullType(), keep = M.keepFromAge(item:getAge(), item:getOffAge()), speed = speed })
    return true
end

-- The barrel's look (tools/egg_art.py): the eggs under their limewater (grey once flat), the limewater alone; nothing
-- while covered (Core draws the board) or empty.
local Tiles = require "TraditionalPreservationDairy/Tiles"
local function look(barrel, face)
    local stage = BrineBarrel.stage(barrel)
    local overlay
    if (stage == BrineBarrel.READY or stage == BrineBarrel.SPOILED) and M.limedLeft(barrel) > 0 then
        overlay = barrel.brineSpoiled and Tiles.BARREL_EGGS_FLAT or Tiles.BARREL_EGGS
    elseif stage == BrineBarrel.BRINE then
        overlay = Tiles.BARREL_LIMEWATER
    end
    return overlay and Tiles.PREFIX .. (overlay + face) or nil
end

M.LIMED_KIND = BrineBarrel.kind({
    id = "limedEggs",
    putIn = true,
    cover = true,
    getLedger = function() return ledgerOf() end,
    capacity = M.LIMED_MOST,
    brine = { fluid = Lime.LIMEWATER, rotten = Lime.FLAT, ageing = Lime.FLUID_KIND, perPiece = M.LIMEWATER_PER_EGG,
        max = M.LIMEWATER_MAX, airHours = M.LIMEWATER_AIR_HOURS },
    occupied = function(barrel) return M.limedLeft(barrel) end,
    update = update,
    status = function(barrel, ledger, place) return M.limedStatus(barrel, ledger, place) end,
    portionsLeft = function(barrel, which) return M.limedLeft(barrel, which) end,
    take = function(barrel, which) return M.takeLimed(barrel, which) end,
    output = function(taken) return M.limedEggOf(taken) end,
    isPortion = function(item) return M.LIMED_EGGS[item:getFullType()] end,
    isFresh = function(item) return M.isFreshEgg(item) end,
    putBack = function(barrel, item, ledger) return M.putLimed(barrel, item, ledger) end,
    look = look,
})
