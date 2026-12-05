-- Traditional Preservation (Dairy): the brined cheese in TP Core's Brine Barrel (ROADMAP section 4, "Brined cheese,
-- agreed"; user, session 89, mock art/brined_cheese_mock.png). The white brined cheeses (feta, sirene, telemea,
-- brynza): a firm, sour curd (Firm Curd, TraditionalPreservationDairyCurd) cut in pieces, dry-salted and ripened under
-- a brine of about 6 to 8% salt for two months. Firm Curd is packed as the kraut is, CHEESE_LEAST to CHEESE_MOST
-- pieces; its brine is poured in, not made: Brine and clean water in any share (Core's tank, BRINE_PER_PIECE a piece),
-- tainted refused. Its strength (Brine litres in 10, Core's BrineBarrel.strength): under WEAK_BELOW too weak, the
-- cheese goes soft and slimy and the batch spoils halfway through its ripening; from STRONG_FROM too strong, it keeps
-- but comes out hard and over-salty (SALTY_UNHAPPY); between, right (feta's 6-8% is 2.5 to 3 in 10). Salt and Seal
-- rubs a use of salt into every PIECES_PER_SALT pieces of new curd; nothing is laid on the barrel (Core's press "none":
-- no lid needed, user session 89), it stays open under its brine. Each piece ripens on its own clock from its seal
-- (piece.ripen, its band the brine's then; one path whether the barrel was empty or held cheese, user session 89), by
-- place (CHEESE_RIPEN_HOURS at 12 C on RIPEN_CURVE: about 50 days at 15 C, 30 at 20, slow at 4); CHEESE_HOT_HOURS above
-- CHEESE_HOT_C while any ripens spoil the barrel, ripe cheese and all (one brine; the user's call). The barrel is Ready
-- from the seal (Core's ripensReady): only ripe pieces come out, and more curd packs in any time (a top-up). Ripe, it
-- keeps under its brine (CHEESE_KEEP_DAYS in an 8 C cellar) and comes out a piece at a time as Brined Cheese, 10%
-- lighter than the curd that went in with all its food (agreed); out of the brine it keeps by place on BRINED_KEEPER
-- (about 2 weeks at 20 C, 5 cold), as far into its fresh days as the barrel was into its keeping; a piece taken out
-- goes back as it is, already salted. The last piece out leaves Brine (Cheese), aging on its own (BRINE_KIND), drained
-- or taking pieces back; it is Brine (Cheese) once ripe cheese has sat in it BRINE_AGED_HOURS (or old brine went in),
-- until then Brine and water, drained as that at its strength, with no head start. Brine reuse (user, session 89): good Brine (Cheese) pours back over the next batch's curd as
-- old brine, with the strength it had in its barrel (a note on the container it was drained into, REUSED_NOTE; none
-- read, REUSED_DEFAULT), mixing with fresh Brine and water by shares; at least OLD_BRINE_FULL of the brine old ripens
-- the batch OLD_BRINE_BONUS faster (back-slopping, as the kraut's starter; our number), less in proportion, and a
-- barrel that has held cheese is all old brine. While it ripens the cheese and its brine trade salt and water (a strong
-- brine salts the cheese, a weak one draws salt out): once the last piece is ripe the brine's strength has gone
-- halfway to EQUILIBRIUM, as a brine drained from it reads.
-- Required by TraditionalPreservationDairy.lua, whose M it adds to.
TraditionalPreservationDairy = TraditionalPreservationDairy or {}
local M = TraditionalPreservationDairy
local Weather = require "TraditionalPreservationCore/Weather"
local Fire = require "TraditionalPreservationCore/Fire"
local FluidAgeing = require "TraditionalPreservationCore/FluidAgeing"
local PlaceKeeping = require "TraditionalPreservationCore/PlaceKeeping"
local BrineBarrel = require "TraditionalPreservationCore/BrineBarrel"
local Recipes = require "TraditionalPreservationCore/Recipes"

M.BRINED_CHEESE = "TraditionalPreservationDairy.BrinedCheese"
M.CHEESE_BRINE = "CheeseBrine"
M.ROTTEN_CHEESE_BRINE = "RottenCheeseBrine"
M.CHEESE_LEAST, M.CHEESE_MOST = 8, 60      -- one 20 L vat's curd at least (user, session 89); more any time after
M.PIECES_PER_SALT = 4                      -- about 5% of their weight (sirene's dry salting)
M.BRINE_PER_PIECE = 0.25                   -- litres: the pieces covered
M.CHEESE_BRINE_MAX = M.CHEESE_MOST * M.BRINE_PER_PIECE
M.WEAK_BELOW, M.STRONG_FROM = 2, 5         -- Brine litres in 10 (10 in 10 saturated, about 26% salt)
M.WEAK_SPOILS_AT = 0.5                     -- a too-weak batch spoils this far into its ripening
M.SALTY_UNHAPPY = 5                        -- a too-strong batch's pieces: hard, over-salty
M.CHEESE_RIPEN_HOURS = 60 * 24             -- at 12 C
M.CHEESE_HOT_C = 25
M.CHEESE_HOT_HOURS = 72                    -- agreed (user, session 89)
M.CHEESE_KEEP_DAYS = 365                   -- ready, under its brine, in an 8 C cellar
M.BRINED_WEIGHT = 0.9                      -- of the curd's weight, its food all kept (agreed)
M.CHEESE_SEAL_XP = 10                      -- Cooking, salting and sealing a barrel
M.CHEESE_PACK_XP = 1                       -- Cooking, a piece, paid at the seal
M.CHEESE_BRINE_PROCESS = "cheeseBrine"
M.CHEESE_BRINE_SPOIL_HOURS = 21 * 24       -- at 20 C, as kraut brine
M.REUSED_NOTE = "tpdBrineStrength"         -- a container's Brine (Cheese): its strength, Brine in 10. Never rename.
M.REUSED_DEFAULT = 2.5                     -- Brine (Cheese) with no note: about 6.5% salt, right
M.OLD_BRINE_BONUS = 0.25                   -- the most a batch ripens faster on old brine (our number)
M.OLD_BRINE_FULL = 0.1                     -- the share of old brine that gives all of it
M.EQUILIBRIUM = 2.5                        -- the strength a ripened brine tends to (feta about 6-7% salt in moisture)
M.BRINE_AGED_HOURS = 72                    -- ripe cheese sat in it this long: the brine is Brine (Cheese) (user, session 89)

-- Ripening, days of work a day against 12 C: 50 days at 15 C, 30 at 20 (feta: about 15 days at 16-18 C then cold;
-- sirene 45-60 days); slow in a fridge, stopped frozen.
local RIPEN_CURVE = { { 0, 0 }, { 4, 0.25 }, { 8, 0.6 }, { 12, 1 }, { 15, 1.2 }, { 20, 2 }, { 25, 2.5 } }
local HOT_CURVE = { { M.CHEESE_HOT_C, 0 }, { M.CHEESE_HOT_C + 0.5, 1 } }
-- Keeping under brine, days a day: the kraut's (a year at 8 C, about half at 15, two months warm).
local KEEP_CURVE = { { -2, 0 }, { 4, 0.75 }, { 8, 1 }, { 15, 2 }, { 22, 6 }, { 28, 9 } }
local BRINE_CURVE = { { 0, 0 }, { 4, 0.2 }, { 8, 0.35 }, { 15, 0.6 }, { 20, 1 }, { 30, 2 } }

function M.cheeseRipenRate(celsius) return Weather.curve(RIPEN_CURVE, celsius) end
function M.cheeseHotRate(celsius) return Weather.curve(HOT_CURVE, celsius) end
function M.cheeseKeepRate(celsius) return Weather.curve(KEEP_CURVE, celsius) end
function M.cheeseBrineRate(celsius) return Weather.curve(BRINE_CURVE, celsius) end

-- The barrel's processes on this mod's ledger (TraditionalPreservationDairy.lua adds them to its PROCESSES).
M.CHEESE_PROCESSES = { cheeseRipen = M.cheeseRipenRate, cheeseHot = M.cheeseHotRate, cheeseKeep = M.cheeseKeepRate,
    [M.CHEESE_BRINE_PROCESS] = M.cheeseBrineRate }

local function ledgerOf(ledger)
    return Weather.fillLedger(ledger or M.getLedger(), M.CHEESE_PROCESSES)
end
M.cheeseLedger = ledgerOf

M.CHEESE_BRINE_KIND = FluidAgeing.register({
    process = M.CHEESE_BRINE_PROCESS,
    rate = M.cheeseBrineRate,
    turnHours = M.CHEESE_BRINE_SPOIL_HOURS,
    spoilHours = M.CHEESE_BRINE_SPOIL_HOURS,
    fresh = { [M.CHEESE_BRINE] = M.ROTTEN_CHEESE_BRINE },
    spoiled = { [M.CHEESE_BRINE] = M.ROTTEN_CHEESE_BRINE },
    getLedger = function() return ledgerOf() end,
    speed = FluidAgeing.foodRotSpeed,
})

-- Out of the brine: by place, these days a 15 C cellar's: about 14 at 20 C, 35 at 5 C (agreed: 2 weeks warm, 5 cold).
M.BRINED_DAYS = { [M.BRINED_CHEESE] = { 21, 30 } }
M.BRINED_KEEPER = PlaceKeeping.new({
    process = "brinedCheese", curve = { { -2, 0 }, { 4, 0.55 }, { 15, 1 }, { 20, 1.5 }, { 25, 2 } },
    ledgerKey = "TraditionalPreservationDairyBrinedCheese", modDataKey = "tpdBrinedKeep", days = M.BRINED_DAYS,
})

-- Old brine: the strength a container's Brine (Cheese) had in its barrel, and noted on it as it is drained.
function M.reusedStrength(item)
    local noted = item:getModData()[M.REUSED_NOTE]
    return noted or M.REUSED_DEFAULT
end

function M.noteReused(item, strength)
    item:getModData()[M.REUSED_NOTE] = strength
end

-- Whether the barrel's brine is Brine (Cheese): ripe cheese has sat in it BRINE_AGED_HOURS, or old brine went into it
-- (poured in as it is, or a full share of it mixed in). Until then it is Brine and water: no head start, and it drains
-- as that, at its strength.
function M.brineAged(barrel)
    return barrel.brineAged == true
end

-- Hours until the barrel's brine turns Brine (Cheese): 0 once it has, nil while no ripe piece sits in it yet.
function M.brineTurnsIn(barrel)
    if barrel.brineAged then return 0 end
    local now, soonest = getGameTime():getWorldAgeHours(), nil
    for _, piece in ipairs(barrel.pieces or {}) do
        if not piece.ripen then
            local left = math.max(M.BRINE_AGED_HOURS - (now - (piece.ripeAt or now)), 0)
            soonest = math.min(soonest or left, left)
        end
    end
    return soonest
end

-- Brings the brine's ageing up to now: aged once a ripe piece has sat in it BRINE_AGED_HOURS (each piece notes the
-- hour it was ripe or went back in, ripeAt).
local function ageBrine(barrel)
    if barrel.brineAged then return end
    local now = getGameTime():getWorldAgeHours()
    for _, piece in ipairs(barrel.pieces or {}) do
        if not piece.ripen then
            piece.ripeAt = piece.ripeAt or now
            if now - piece.ripeAt >= M.BRINE_AGED_HOURS then barrel.brineAged = true end
        end
    end
end
M.ageBrine = ageBrine

-- How much faster a batch ripens on its old brine: OLD_BRINE_BONUS at OLD_BRINE_FULL of the brine or more, less below.
function M.oldBrineSpeed(barrel)
    local brine = barrel.brine or 0
    if brine <= 0 or (barrel.oldBrine or 0) <= 0 then return 1 end
    return 1 + M.OLD_BRINE_BONUS * math.min(barrel.oldBrine / brine / M.OLD_BRINE_FULL, 1)
end

-- The brine's strength in the cheese's words: "Weak", "Right" or "Strong".
function M.brineBand(strength)
    if strength < M.WEAK_BELOW then return "Weak" end
    if strength >= M.STRONG_FROM then return "Strong" end
    return "Right"
end

-- Packing

function M.cheesePieces(barrel)
    return #(barrel.curds or {})
end

-- Every piece in the barrel: the cheese, ripe or not, and curd packed onto it.
function M.cheeseOccupied(barrel)
    return #(barrel.pieces or {}) + M.cheesePieces(barrel)
end

-- Why a piece of Firm Curd can't go in ("Sealed", "Pressed", "Full"), or nil: packing, or a ready barrel's top-up.
function M.cheesePackRefusal(barrel)
    local stage = BrineBarrel.stage(barrel)
    if BrineBarrel.pressed(barrel) and stage ~= BrineBarrel.EMPTY and stage ~= BrineBarrel.PACKING then return "Pressed" end
    if stage ~= BrineBarrel.EMPTY and stage ~= BrineBarrel.PACKING and stage ~= BrineBarrel.READY then return "Sealed" end
    if BrineBarrel.pressed(barrel) then return "Pressed" end
    if M.cheeseOccupied(barrel) >= M.CHEESE_MOST then return "Full" end
    return nil
end

-- Pieces still ripening in a ready barrel (a top-up's).
function M.cheeseRipening(barrel)
    local count = 0
    for _, piece in ipairs(barrel.pieces or {}) do
        if piece.ripen then count = count + 1 end
    end
    return count
end

-- A food's values as the barrel keeps them.
function M.cheeseFoodOf(item)
    return { hunger = item:getHungChange(), calories = item:getCalories(), carbs = item:getCarbohydrates(),
        proteins = item:getProteins(), lipids = item:getLipids() }
end

function M.packCurd(barrel, age, food, weight, hour)
    -- A top-up's curd packs onto the ready cheese: the barrel stays ready.
    if BrineBarrel.stage(barrel) ~= BrineBarrel.READY then barrel.stage = BrineBarrel.PACKING end
    barrel.curds = barrel.curds or {}
    table.insert(barrel.curds, { age = age, hour = hour, food = food, weight = weight })
end

-- A packed piece's age now: what it had, plus the days since at vanilla's pace (unsealed, it is no cold store).
local function packedAge(piece, now)
    if not piece.hour or not now then return piece.age end
    return piece.age + math.max(now - piece.hour, 0) / 24 * FluidAgeing.foodRotSpeed()
end

local function unpacked(barrel, now)
    local back = {}
    for _, piece in ipairs(barrel.curds or {}) do
        table.insert(back, { fullType = M.FIRM_CURD, age = packedAge(piece, now) })
    end
    return back
end

-- The seal: the curd becomes the cheese's pieces, each on its own ripening clock (one path whether the barrel was empty
-- or held cheese; user, session 89), its band the brine's strength now and its speed the old brine's: a barrel that
-- has held cheese is all old brine (OLD_BRINE_BONUS), a new one by its share of old brine poured in. The barrel is
-- Ready from the seal (ripensReady); only ripe pieces come out.
local function seal(barrel, ledger)
    ledger = ledgerOf(ledger)
    local band = M.brineBand(BrineBarrel.strength(barrel))
    -- Its head start: Brine (Cheese) in full, else by the share of old brine mixed in (a full share ages it).
    local speed = M.brineAged(barrel) and (1 + M.OLD_BRINE_BONUS) or M.oldBrineSpeed(barrel)
    if speed >= 1 + M.OLD_BRINE_BONUS - 1e-6 then barrel.brineAged = true end
    barrel.pieces = barrel.pieces or {}
    for _, curd in ipairs(barrel.curds or {}) do
        table.insert(barrel.pieces, { food = curd.food, weight = (curd.weight or M.PIECE_KG) * M.BRINED_WEIGHT, keep = 0,
            ripen = 0, band = band, speed = speed })
    end
    barrel.curds, barrel.oldBrine = nil, nil
    barrel.band, barrel.speed = band, speed
    barrel.hotHours = 0
    barrel.marks = Weather.mark({}, ledger, "cheeseRipen")
    barrel.hotMarks = Weather.mark({}, ledger, "cheeseHot")
    barrel.keepMarks = barrel.keepMarks or Weather.mark({}, ledger, "cheeseKeep")
end

-- The ripe pieces' worst keeping, days (the barrel spoils when it passes CHEESE_KEEP_DAYS).
local function worstKeep(barrel)
    local worst = 0
    for _, piece in ipairs(barrel.pieces or {}) do
        if not piece.ripen then worst = math.max(worst, piece.keep or 0) end
    end
    return worst
end

-- The ripening piece furthest from ripe: its hours to go at full speed (hours of CHEESE_RIPEN_HOURS over its speed),
-- and that speed; nil with none ripening.
local function slowestRipening(barrel)
    local most, speed
    for _, piece in ipairs(barrel.pieces or {}) do
        if piece.ripen then
            local pieceSpeed = piece.speed or barrel.topSpeed or 1
            local left = (M.CHEESE_RIPEN_HOURS - piece.ripen) / pieceSpeed
            if not most or left > most then most, speed = left, pieceSpeed end
        end
    end
    return most, speed
end

-- The cheese's clock at place: each piece's ripening and the hours too warm while any ripens, the ripe ones' keeping.
-- A barrel sealed before ripening went piece by piece (stage Fermenting) ripens as one batch.
local function update(barrel, ledger, place)
    ledger = ledgerOf(ledger)
    local stage = BrineBarrel.stage(barrel)
    if stage == BrineBarrel.FERMENTING then
        barrel.ripen = (barrel.ripen or 0) + Fire.catchUp(barrel, barrel.marks, ledger, "cheeseRipen", place, M.cheeseRipenRate) * (barrel.speed or 1)
        barrel.hotHours = (barrel.hotHours or 0) + Fire.catchUp(barrel, barrel.hotMarks, ledger, "cheeseHot", place, M.cheeseHotRate)
        if barrel.hotHours >= M.CHEESE_HOT_HOURS then
            barrel.stage, barrel.spoiledBy = BrineBarrel.SPOILED, "Hot"
        elseif barrel.band == "Weak" and barrel.ripen >= M.CHEESE_RIPEN_HOURS * M.WEAK_SPOILS_AT then
            barrel.stage, barrel.spoiledBy = BrineBarrel.SPOILED, "Weak"
        elseif barrel.ripen >= M.CHEESE_RIPEN_HOURS then
            barrel.stage = BrineBarrel.READY
            barrel.keepMarks = Weather.mark({}, ledger, "cheeseKeep")
            local strength = BrineBarrel.strength(barrel)
            barrel.brineSalt = (barrel.brine or 0) * (strength + (M.EQUILIBRIUM - strength) / 2) / 10
        end
    elseif stage == BrineBarrel.READY then
        ageBrine(barrel)
        local days = Fire.catchUp(barrel, barrel.keepMarks, ledger, "cheeseKeep", place, M.cheeseKeepRate) / 24
        local ripening = M.cheeseRipening(barrel) > 0
        local hours = 0
        if ripening then
            hours = Fire.catchUp(barrel, barrel.marks, ledger, "cheeseRipen", place, M.cheeseRipenRate)
            barrel.hotHours = (barrel.hotHours or 0) + Fire.catchUp(barrel, barrel.hotMarks, ledger, "cheeseHot", place, M.cheeseHotRate)
        end
        for _, piece in ipairs(barrel.pieces or {}) do
            if piece.ripen then
                piece.ripen = piece.ripen + hours * (piece.speed or barrel.topSpeed or 1)
                if piece.band == "Weak" and piece.ripen >= M.CHEESE_RIPEN_HOURS * M.WEAK_SPOILS_AT then
                    barrel.stage, barrel.spoiledBy = BrineBarrel.SPOILED, "Weak"
                elseif piece.ripen >= M.CHEESE_RIPEN_HOURS then
                    piece.ripen, piece.keep, piece.ripeAt = nil, 0, getGameTime():getWorldAgeHours()
                end
            else
                piece.keep = (piece.keep or 0) + days
            end
        end
        if ripening and (barrel.hotHours or 0) >= M.CHEESE_HOT_HOURS then barrel.stage, barrel.spoiledBy = BrineBarrel.SPOILED, "Hot" end
        if ripening and BrineBarrel.stage(barrel) == BrineBarrel.READY and M.cheeseRipening(barrel) == 0 then
            -- The last of them ripe: the cheese and its brine have traded salt, the brine halfway to EQUILIBRIUM.
            local strength = BrineBarrel.strength(barrel)
            barrel.brineSalt = (barrel.brine or 0) * (strength + (M.EQUILIBRIUM - strength) / 2) / 10
        end
        if BrineBarrel.stage(barrel) == BrineBarrel.READY and worstKeep(barrel) >= M.CHEESE_KEEP_DAYS then
            barrel.stage, barrel.spoiledBy = BrineBarrel.SPOILED, "Old"
        end
    end
end

-- A place's temperature, a fire's places included.
local function placeTemperature(ledger, place)
    if Fire.isFirePlace(place) then return Fire.fireC(place, ledger) end
    return Weather.placeTemperature(ledger, place)
end

-- How the barrel is doing at place, as Core's window reads it.
function M.cheeseStatus(barrel, ledger, place)
    ledger = ledgerOf(ledger)
    local temperature = placeTemperature(ledger, place)
    local stage = BrineBarrel.stage(barrel)
    local status = { place = place, temperature = temperature, stage = stage }
    if stage == BrineBarrel.FERMENTING then
        status.rate = M.cheeseRipenRate(temperature) * (barrel.speed or 1)
        status.progress = math.min(barrel.ripen / M.CHEESE_RIPEN_HOURS, 1)
        status.hoursLeft = status.rate > 0 and (M.CHEESE_RIPEN_HOURS - barrel.ripen) / status.rate or nil
        status.hotHours = barrel.hotHours
    elseif stage == BrineBarrel.READY then
        status.rate = M.cheeseKeepRate(temperature)
        status.progress = math.min(worstKeep(barrel) / M.CHEESE_KEEP_DAYS, 1)
        status.daysLeft = status.rate > 0 and (M.CHEESE_KEEP_DAYS - worstKeep(barrel)) / status.rate or nil
        local left, speed = slowestRipening(barrel)
        if left then
            local rate = M.cheeseRipenRate(temperature)
            status.ripening = M.cheeseRipening(barrel)
            status.ripenHoursLeft = rate > 0 and left / rate or nil
            status.ripenRate = rate * speed
            status.ripenProgress = 1 - left * speed / M.CHEESE_RIPEN_HOURS
            status.hotHours = barrel.hotHours or 0
        end
    elseif stage == BrineBarrel.BRINE and barrel[FluidAgeing.KEY] then
        status.rate = M.cheeseBrineRate(temperature)
        local left = FluidAgeing.hoursLeft(barrel[FluidAgeing.KEY], M.CHEESE_BRINE_KIND)
        status.hoursLeft = status.rate > 0 and left and left / status.rate or nil
    end
    status.brine = BrineBarrel.brineOf(barrel)
    return status
end

-- Taking out and putting back

-- Ripe pieces, the ones that can be taken.
function M.cheeseLeft(barrel)
    return #(barrel.pieces or {}) - M.cheeseRipening(barrel)
end

-- Takes one piece out of a ready barrel, the furthest kept first: { piece, ageShare (of its fresh days), salty }, or
-- nil. The last one leaves the brine.
function M.takeCheese(barrel)
    if BrineBarrel.stage(barrel) ~= BrineBarrel.READY or M.cheeseLeft(barrel) <= 0 or BrineBarrel.pressed(barrel) then return nil end
    local best
    for index, piece in ipairs(barrel.pieces) do
        if not piece.ripen and (not best or (piece.keep or 0) > (barrel.pieces[best].keep or 0)) then best = index end
    end
    local piece = table.remove(barrel.pieces, best)
    local taken = { piece = piece, ageShare = math.min((piece.keep or 0) / M.CHEESE_KEEP_DAYS, 1),
        salty = (piece.band or barrel.band) == "Strong" }
    if #barrel.pieces <= 0 and M.cheesePieces(barrel) <= 0 then
        taken.last = true
        ageBrine(barrel)
        local brine, salt, aged = BrineBarrel.brineOf(barrel), barrel.brineSalt, barrel.brineAged
        BrineBarrel.clear(barrel)
        if brine > 0 then
            BrineBarrel.holdBrine(barrel, brine)
            barrel.brineSalt, barrel.brineAged = salt, aged
        end
    end
    return taken
end

-- A Brined Cheese item for a taken piece.
function M.brinedCheeseOf(taken)
    local item = instanceItem(M.BRINED_CHEESE)
    local food = taken.piece.food
    item:setBaseHunger(food.hunger)
    item:setHungChange(food.hunger)
    item:setCalories(food.calories)
    item:setCarbohydrates(food.carbs)
    item:setProteins(food.proteins)
    item:setLipids(food.lipids)
    item:setActualWeight(taken.piece.weight)
    item:setCustomWeight(true)
    if taken.salty then
        item:setUnhappyChange(M.SALTY_UNHAPPY)
        item:getModData().tpdSalty = true
    end
    local days = M.BRINED_DAYS[M.BRINED_CHEESE]
    item:setOffAge(days[1])
    item:setOffAgeMax(days[2])
    item:setAge(taken.ageShare * days[1])
    return item
end

-- Puts a piece back under brine: its food, weight, and how far into its fresh days it is (kept again from there).
-- Returns true if it went in.
function M.putCheeseBack(barrel, item, ledger)
    if BrineBarrel.putBackRefusal(barrel, true) then return false end
    -- A barrel of brine only (left by the last piece, or old brine poured into an empty one): ready again.
    if BrineBarrel.stage(barrel) == BrineBarrel.BRINE or BrineBarrel.brineOnlyPacking(barrel) then
        local brine, kind, salt = barrel.brine, BrineBarrel.batchKind(barrel), barrel.brineSalt
        local aged = barrel.brineAged or M.oldBrineSpeed(barrel) >= 1 + M.OLD_BRINE_BONUS - 1e-6
        BrineBarrel.clear(barrel)
        BrineBarrel.claim(barrel, kind)
        barrel.stage, barrel.brine, barrel.pieces, barrel.brineSalt = BrineBarrel.READY, brine, {}, salt
        barrel.brineAged = aged or nil
        barrel.band = item:getModData().tpdSalty and "Strong" or "Right"
        barrel.keepMarks = Weather.mark({}, ledgerOf(ledger), "cheeseKeep")
    end
    local days = M.BRINED_DAYS[M.BRINED_CHEESE]
    table.insert(barrel.pieces, { food = M.cheeseFoodOf(item), weight = item:getActualWeight(),
        keep = math.min(item:getAge() / days[1], 1) * M.CHEESE_KEEP_DAYS, ripeAt = getGameTime():getWorldAgeHours() })
    return true
end

function M.isFreshBrinedCheese(item)
    return not item:isCooked() and not item:isBurnt() and not item:isRotten() and item:getAge() < item:getOffAge()
end

-- The barrel's look: the curd at the rim while packing (under its brine once some is poured), the cheese under its
-- brine once unsealed; nothing else (Core draws the lid while sealed).
local Tiles = require "TraditionalPreservationDairy/Tiles"
local function look(barrel, face)
    local stage = BrineBarrel.stage(barrel)
    local overlay
    if stage == BrineBarrel.PACKING and M.cheesePieces(barrel) > 0 then
        overlay = (barrel.brine or 0) > 0 and Tiles.BARREL_CHEESE_BRINE or Tiles.BARREL_CHEESE
    elseif (stage == BrineBarrel.READY or stage == BrineBarrel.SPOILED) and M.cheeseLeft(barrel) > 0 then
        overlay = Tiles.BARREL_CHEESE_BRINE
    end
    return overlay and Tiles.PREFIX .. (overlay + face) or nil
end

M.CHEESE_KIND = BrineBarrel.kind({
    id = "cheese",
    getLedger = function() return ledgerOf() end,
    capacity = M.CHEESE_MOST,
    least = M.CHEESE_LEAST,
    perSalt = M.PIECES_PER_SALT,
    press = "none",
    ripensReady = true,
    packReady = true,
    occupied = function(barrel) return M.cheeseOccupied(barrel) end,
    clearPacked = function(barrel) barrel.curds = nil end,
    brine = { fluid = M.CHEESE_BRINE, rotten = M.ROTTEN_CHEESE_BRINE, ageing = M.CHEESE_BRINE_KIND, perPiece = M.BRINE_PER_PIECE,
        max = M.CHEESE_BRINE_MAX, poured = true, reuse = { strength = M.reusedStrength, note = M.noteReused,
            plain = function(barrel) return not M.brineAged(barrel) end,
            poured = function(barrel) barrel.brineAged = true end } },
    takes = function(item) return item:getFullType() == M.FIRM_CURD end,
    packRefusal = function(barrel) return M.cheesePackRefusal(barrel) end,
    pack = function(barrel, item, now)
        M.packCurd(barrel, item:getAge(), M.cheeseFoodOf(item), item:getActualWeight(), now)
    end,
    count = M.cheesePieces,
    packed = M.cheesePieces,
    unpacked = unpacked,
    sealXp = function(barrel) return M.CHEESE_SEAL_XP + M.CHEESE_PACK_XP * M.cheesePieces(barrel) end,
    seal = seal,
    update = update,
    status = function(barrel, ledger, place) return M.cheeseStatus(barrel, ledger, place) end,
    portionsLeft = function(barrel) return M.cheeseLeft(barrel) end,
    take = function(barrel) return M.takeCheese(barrel) end,
    output = function(taken) return M.brinedCheeseOf(taken) end,
    isPortion = function(item) return item:getFullType() == M.BRINED_CHEESE and "cheese" or nil end,
    isFresh = function(item) return M.isFreshBrinedCheese(item) end,
    putBack = function(barrel, item, ledger) return M.putCheeseBack(barrel, item, ledger) end,
    look = look,
})

-- Vanilla's Make Pizza names Base.Cheese: Brined Cheese goes in it too (user, session 89), and Hard Cheese
-- (TraditionalPreservationDairyHardCheese), its cheese line widened once before the game builds the recipe's item
-- filter (TP Core's Recipes). Returns the lines changed.
M.PIZZA_RECIPE = "Base.MakePizza"
function M.applyPizzaCheese()
    return Recipes.addItems(M.PIZZA_RECIPE, { ["Base.Cheese"] = { M.BRINED_CHEESE, "TraditionalPreservationDairy.HardCheese" } }, "TPD")
end
Events.OnInitWorld.Add(M.applyPizzaCheese)

