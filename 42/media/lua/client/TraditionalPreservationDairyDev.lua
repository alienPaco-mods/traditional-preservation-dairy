-- Traditional Preservation (Dairy): commands for the debug Lua console, loaded only in debug mode.
-- Type TPD.help() in the console for the list. See DEVHELP.md in the mod folder.
if not isDebugEnabled() then return end

local M = TraditionalPreservationDairy
local FluidAgeing = require "TraditionalPreservationCore/FluidAgeing"
local Station = require "TraditionalPreservationCore/Station"
local PlaceKeepingUI = require "TraditionalPreservationCore/PlaceKeepingUI"
local Frost = require "TraditionalPreservationCore/Frost"
local Weather = require "TraditionalPreservationCore/Weather"
local DryingCloth = require "TraditionalPreservationCore/DryingCloth"
local Fire = require "TraditionalPreservationCore/Fire"
local CauldronFluid = require "TraditionalPreservationCore/CauldronFluid"
local CopperVat = require "TraditionalPreservationDairy/CopperVat"
TPD = {}

local function say(text) print("[TPD] " .. text) end

function TPD.help()
    say("TPD.weather()        the temperature by place, and how fast milk sets there")
    say("TPD.here()           which place you're standing in (open air, an open roof, indoors, a basement or by a fire)")
    say("TPD.pots()           every loaded Culturing Pot: stage, litres, milk temperature, what's next")
    say("TPD.age(hours)       move every loaded Culturing Pot and crock on by this many hours (default 1; a crock's at the best temperature), and age the fluid in every loaded churn and Setting Pan those hours where each stands")
    say("TPD.fast(hours)      setting takes this many hours at the best temperature. TPD.fast() goes back to the sandbox")
    say("TPD.milk(litres, c, fluid) a cooking pot of milk (default 5 L of CowMilk), at c degrees if given; fluid SheepMilk or AnimalMilk for the others, SkimCowMilk, SkimSheepMilk, Cream or Buttermilk, or a kefir (CowKefir, SheepKefir: both read Kefir (Fresh); SkimCowKefir, SkimSheepKefir)")
    say("TPD.give(name, n, option) spawn n of: jar (a full Jar of Yogurt; option \"clay\" or \"glazed\"), starter, cup (an Empty Yogurt Container), butter, salted, clarified, packet (of kefir grains), dried, grains (live kefir grains), cloth (10 grains drying on a Ripped Sheet), pan (a Setting Pan to place), unfired (a Setting Pan to fire), vat (a Copper Vat), calfStomach, lambStomach, saltedCalfStomach, saltedLambStomach, driedCalfStomach, driedLambStomach (option: the animal's age at slaughter in days, which sets the strength; none is full), liquidRennet (a jar of 100 ml; option: its strength, 0 to 1, none is full), whey (a bucket of 5 L; option \"souring\" or \"soured\", none is sweet), firmCurd, brinedCheese (option \"salty\"), pressing (a Cheese (Pressing) of 2.2 kg; option \"tough\" or \"pressed\"), wheel (option \"unsalted\", \"green\", \"young\", \"mature\", \"tough\" or \"cut\"), hardCheese (option \"mature\"), acidCurd (a Tvorog piece; option \"dry\" or \"paneer\"). TPD.give() lists them")
    say("TPD.cream()          the cream rising in each container of raw milk you carry, and every loaded Setting Pan: rising hours, hours to go and speed where it stands, cream litres")
    say("TPD.rise(hours)      their cream rises this many clock hours more at the speed where each stands (a pan 1 an hour, a deep vessel 1 at 10 C to 0.5 at 20 C), and the milk ages those hours there (it may sour); no number: straight to risen, the milk's age left alone")
    say("TPD.kit(kind)        the things a test of kind needs; TPD.kit() for yogurt, TPD.kit(\"?\") lists the kinds")
    say("TPD.dry(days)        the stomachs hanging on Drying Frames dry this many days more at full speed wherever they hang (default 10; usable at 30, fully dry at 60); they update within a few seconds")
    say("TPD.rennet()         each container of steeping or liquid rennet you carry: slices, hours to go, strength, the dose a full vat needs, age")
    say("TPD.soak(hours)      the slices steeping in what you carry soak this many hours more at full speed (default 24: done)")
    say("TPD.fade(days)       the liquid rennet you carry ages this many days at 10 C (default 183: half its strength); spent below 10%")
    say(string.format("TPD.vatInfo()        the nearest Stone Hearth with the Copper Vat within %d tiles: fire (lit, banked or out), fuel, the vat, its heat", Fire.FIRE_RADIUS))
    say(string.format("TPD.vat(l, c, f)     fill its vat: l litres (0 empties it) of fluid f at c degrees (default 20 L CowMilk at 10 C; it holds %g)", CopperVat.KETTLE.ml / 1000))
    say("TPD.vatRennet(dose)  put dose full doses of full-strength rennet into the vat's milk now, no item (default 1; 0.2 is under a quarter: no set)")
    say("TPD.vatSet(minutes)  move the vat's set on this many minutes at full speed (default: straight to set)")
    say("TPD.settle()         the cut curd in the vat has settled now: Take the Curd is ready")
    say("TPD.ricotta()        the vat's whey (curd taken) heats to 92 C now: its ricotta forms and has risen, ready to skim")
    say("TPD.drain()          every Fresh Cheese (Draining) and Ricotta (Draining) you carry or on a loaded Draining Board has drained now (a board's whey runs into its bucket)")
    say("TPD.boards()         every loaded Draining Board: its bundles, how long each has to drain, the whey in its bucket")
    say("TPD.firm()           every Fresh Cheese (Draining) you carry or on a loaded Draining Board has firmed now: Unwrap gives Firm Curd")
    say("TPD.barrel()         the nearest Brine Barrel of cheese: stage, pieces, the brine's litres and strength, place, progress, hours too warm")
    say("TPD.ripen(days)      its ripening moves on days at full speed (none: straight to ready); Lift the Lid, then take the cheese out")
    say("TPD.eggs()           the nearest Brine Barrel of limed eggs: eggs, the oldest's keeping, the limewater, place")
    say("TPD.keepEggs(days)   its eggs move on days of keeping at a cellar's pace (30 when none)")
    say("TPD.airEggs(days)    its limewater stands days more in the open air, uncovered only (29 when none: a day from flat)")
    say("TPD.salted()         the nearest Brine Barrel of salted eggs: its batches (eggs, cure, stage), the brine's litres and strength, place")
    say("TPD.cureSalted(days) its batches cure days more at 20 C (28 when none: a fresh batch ready; 84 more: rotten)")
    say("TPD.cook(option)     the vat's cut curd has cooked now (option \"tough\": it went past 45 C too): Take the Curd gives Cheese (Pressing)")
    say("TPD.press(hours)     every Cheese (Pressing) carried or in a loaded Cheese Press is pressed hours more (default: through, 12 h)")
    say("TPD.presses()        every loaded Cheese Press: its wheels, hours pressed, the unsalted days they have kept")
    say("TPD.wheel(days)      the salted Cheese Wheels you carry ripen days more at 12 C (default: to young, 60); TPD.wheel(0) only lists them")
    say("TPD.fitVat()         fit the Copper Vat on the nearest Stone Hearth now, no items (TPD.fitVat(false) takes off what is fitted, nothing back)")
    say("TPD.crocks()         every loaded crock: stage, progress, place")
    say("TPD.ages()           every container of milk, kefir or whey you carry: fluid, stage, age, hours to the next stage, place")
    say("TPD.sour(hours)      age the milk and kefir you carry by this many hours at 20 C (milk sours at 36, spoils at 72; kefir separates at 72, rots at 240; whey: hours at its own 20 C rate, Souring at 6, Soured at 168)")
    say("TPD.butter()         every butter you carry or within 4 tiles (a fridge, a freezer): place, rate, age, days to stale and rotten there")
    say("TPD.rancid(days)     age that butter by this many days at its place (default 10)")
    say("TPD.grains()         kefir grains and grains drying on a cloth, carried or within 4 tiles: state, hours starved, place, drying left")
    say("TPD.starve(hours)    those grains starve this many hours at 20 C (default 48: Hungry; 168 dead), and old Kefir Grains on a Cloth dry this many hours at full speed; grains on a Drying Cloth: TPC.dryCloth(hours)")
    say("TPD.frost(hours)     freeze the frost-sensitive things near you for hours (default 6: frozen through): grains go Hungry, kefir separates, yogurts thaw, a starter loses 1/48 of its life an hour")
    say("TPD.tiles()          every station within 3 tiles: object class, sprite and square solid flags")
    say("The Stone Hearth's commands (cauldronInfo, stone, cauldron, fuel, hot, its kit) are TP Core's: TPC.help()")
end

function TPD.weather()
    local ledger = M.getLedger()
    say(string.format("Temperature now %.1f C, season (10-day average) %.1f C. Setting takes %.1f hours at its best.",
        ledger.temperature or 0, ledger.seasonTemperature or 0, M.INCUBATE_HOURS))
    for _, place in ipairs(M.PLACES) do
        local celsius = M.placeTemperature(ledger, place)
        say(string.format("%-9s %.1f C: milk at that heat sets at %.0f%%", place, celsius, M.setRate(celsius) * 100))
    end
end

function TPD.here()
    say("You're in: " .. tostring(M.placeOf(getPlayer())))
end

local function pots()
    return TraditionalPreservationDairyWorld.stations()
end

-- A frost record as text: frozen hours in all, and whether it is frozen through.
local function frostText(record)
    if not record then return "no frost yet" end
    return string.format("frozen %.1f h in all%s", record.age, record.age >= Frost.THROUGH_HOURS and " (through)" or "")
end

function TPD.pots()
    local now = getGameTime():getWorldAgeHours()
    local stations = pots()
    if #stations == 0 then return say("No Culturing Pot loaded and tracked. Right-click one to start tracking it.") end
    for _, station in ipairs(stations) do
        local batch = TraditionalPreservationDairyWorld.updateIncubator(station, now)
        local placeC = M.placeTemperature(M.getLedger(), batch.place)
        if batch.culture then
            local left = M.kefirHoursLeft(batch, placeC)
            local count, work = M.grainCount(batch)
            say(string.format("%d,%d,%d %s: %.1f L at %.1f C, %d grains (%.1f at work, %.0f%% speed), fermented %.0f%%, %s at %.1f C; ready in %s h; grains %s, kefir %s",
                station:getX(), station:getY(), station:getZ(), M.stage(batch), (batch.ml or 0) / 1000, batch.tempC or 0, count, work,
                M.kefirRatio(batch) * 100, (batch.progress or 0) * 100, tostring(batch.place), placeC, left and string.format("%.1f", left) or "never",
                frostText(batch.grainFrost), frostText(batch.kefirFrost)))
        else
            local hours, nextStage = M.forecast(batch, placeC)
            say(string.format("%d,%d,%d %s: %.1f L at %.1f C, starter %s, set %.1f/%.0f h, %s at %.1f C; next %s in %s h",
                station:getX(), station:getY(), station:getZ(), M.stage(batch), (batch.ml or 0) / 1000, batch.tempC or 0,
                tostring(batch.starter), batch.workHours or 0, M.INCUBATE_HOURS, tostring(batch.place), placeC,
                tostring(nextStage), hours and string.format("%.1f", hours) or "never"))
        end
    end
end

-- The pot's clock is set back, so the next look runs those hours again from the recorded weather. Hours
-- before the history began count at the place's temperature now.
-- A kefir pot ferments on the ledger, which can't be set back: its work is added straight (M.ageKefir), at its place now.
local function agePots(hours)
    local now = getGameTime():getWorldAgeHours()
    for _, station in ipairs(pots()) do
        local batch = TraditionalPreservationDairyWorld.updateIncubator(station, now)
        if batch.culture then
            M.ageKefir(batch, hours, M.placeTemperature(M.getLedger(), batch.place), now)
        elseif batch.readyHour then
            batch.readyHour = batch.readyHour - hours
        end
        if batch.lastHour then batch.lastHour = batch.lastHour - hours end
        TraditionalPreservationDairyWorld.refresh(station)
    end
    say(string.format("Moved %d Culturing Pot(s) on by %.1f hours.", #pots(), hours))
end

function TPD.fast(hours)
    if not hours then
        M.applySandbox()
        return say(string.format("Back to the sandbox time: %.1f hours to set.", M.INCUBATE_HOURS))
    end
    M.INCUBATE_HOURS = hours
    say(string.format("Test timer on: milk sets in %s hours at the best temperature.", tostring(hours)))
end

function TPD.milk(litres, celsius, fluid)
    if fluid and not M.MILKS[fluid] and not M.SEPARATED_KEFIRS[fluid] and fluid ~= M.CREAM and fluid ~= M.BUTTERMILK then
        return say("Milks: CowMilk, SheepMilk, AnimalMilk, SkimCowMilk, SkimSheepMilk; Cream, Buttermilk; kefirs: CowKefir, SheepKefir, SkimCowKefir, SkimSheepKefir")
    end
    local pot = getPlayer():getInventory():AddItem("Base.Pot")
    local container = pot:getFluidContainer()
    container:Empty()
    container:addFluid(fluid or "CowMilk", math.min(litres or 5, container:getCapacity()))
    if celsius then pot:setItemHeat(M.itemHeat(celsius)) end
    -- A pot given at the steam counts as having had its hold, so it scalds at the next look.
    if celsius and celsius >= M.HOT_C then pot:getModData()[FluidAgeing.HELD_KEY] = { hours = M.SCALD_HOLD_HOURS } end
    say(string.format("Gave a pot of %.1f L of %s%s.", container:getAmount(), fluid or "CowMilk", celsius and string.format(" at %.0f C", celsius) or ""))
end

-- The other things a test wants, by name. A jar is full, new, of cow's milk yogurt, in glass unless option says
-- "clay" or "glazed".
local JAR_TYPES = { clay = "Base.ClayJar", glazed = "Base.ClayJarGlazed" }
local GIVES = {
    jar = function(inventory, option)
        local jarType = JAR_TYPES[option] or "Base.EmptyJar"
        M.fillJar(inventory:AddItem(M.YOGHURT_JAR), jarType, M.JAR_ML[jarType], 0,
            M.portionFood({ fluid = "CowMilk", ml = M.CUP_ML }))
    end,
    starter = function(inventory) inventory:AddItem(M.STARTER) end,
    cup = function(inventory) inventory:AddItem(M.EMPTY_CUP) end,
    butter = function(inventory) inventory:AddItem(M.BUTTER) end,
    salted = function(inventory) inventory:AddItem(M.SALTED_BUTTER) end,
    clarified = function(inventory) inventory:AddItem(M.CLARIFIED_BUTTER) end,
    packet = function(inventory) inventory:AddItem(M.GRAIN_PACKET) end,
    dried = function(inventory) inventory:AddItem(M.DRIED_GRAIN) end,
    grains = function(inventory) M.keepGrain(inventory:AddItem(M.GRAIN), getGameTime():getWorldAgeHours()) end,
    -- A Ripped Sheet of 10 grains, set drying now.
    cloth = function(inventory)
        local item, now = inventory:AddItem(M.GRAIN_DRYING), getGameTime():getWorldAgeHours()
        item:getModData()[M.DRYING_KEY] = M.newDrying(10, "Base.RippedSheets", M.getLedger(), now,
            FluidAgeing.placeOfItem(item) or FluidAgeing.DEFAULT_PLACE)
        M.keepDrying(item, now)
    end,
    pan = function(inventory) inventory:AddItem("TraditionalPreservationDairy.SettingPan") end,
    unfired = function(inventory) inventory:AddItem("TraditionalPreservationDairy.SettingPanUnfired") end,
    vat = function(inventory) inventory:AddItem(CopperVat.ITEM) end,
    -- A jar of 100 ml of liquid rennet, at strength option (0 to 1; none is full).
    liquidRennet = function(inventory, strength)
        local jar = inventory:AddItem("Base.EmptyJar")
        local container = jar:getFluidContainer()
        container:Empty()
        container:addFluid(M.LIQUID_RENNET, M.STEEP_ML / 1000)
        local now = getGameTime():getWorldAgeHours()
        local fluidAge = FluidAgeing.newFluidAge(FluidAgeing.fluidKind(M.RENNET_PROCESS), M.getLedger(), now,
            FluidAgeing.placeOfItem(jar) or FluidAgeing.DEFAULT_PLACE)
        fluidAge.age = M.rennetAgeFor(tonumber(strength) or 1)
        jar:getModData()[FluidAgeing.KEY] = fluidAge
        FluidAgeing.look(jar, now)
    end,
    -- A Bucket of 5 L of whey, aged to option: "sweet" (none), "souring" or "soured".
    whey = function(inventory, stage)
        local bucket = inventory:AddItem("Base.BucketEmpty")
        local container = bucket:getFluidContainer()
        container:Empty()
        container:addFluid(M.SWEET_WHEY, 5)
        local now = getGameTime():getWorldAgeHours()
        local fluidAge = FluidAgeing.newFluidAge(M.WHEY_KIND, M.getLedger(), now,
            FluidAgeing.placeOfItem(bucket) or FluidAgeing.DEFAULT_PLACE)
        fluidAge.age = (stage == "souring" and M.WHEY_TURN_HOURS) or (stage == "soured" and M.WHEY_SOURED_HOURS) or 0
        bucket:getModData()[FluidAgeing.KEY] = fluidAge
        FluidAgeing.look(bucket, now)
    end,
}
-- The stomachs, raw and salted: option is the animal's age at slaughter (days), which sets the strength.
for name, fullType in pairs({ calfStomach = M.STOMACHS.cowcalf, lambStomach = M.STOMACHS.lamb,
        saltedCalfStomach = M.SALTED_STOMACHS[M.STOMACHS.cowcalf], saltedLambStomach = M.SALTED_STOMACHS[M.STOMACHS.lamb],
        driedCalfStomach = M.DRIED_STOMACHS[M.STOMACHS.cowcalf], driedLambStomach = M.DRIED_STOMACHS[M.STOMACHS.lamb] }) do
    GIVES[name] = function(inventory, ageDays)
        inventory:AddItem(fullType):getModData()[M.STRENGTH_KEY] = M.stomachStrength(tonumber(ageDays))
    end
end

function TPD.give(name, count, option)
    if not GIVES[name] then return say("Things: jar (option \"clay\" or \"glazed\"), starter, cup, butter, salted, clarified, packet, dried, grains, cloth, pan, unfired, vat, calfStomach, lambStomach, saltedCalfStomach, saltedLambStomach, driedCalfStomach, driedLambStomach (option: age at slaughter, days), liquidRennet (option: strength 0 to 1), whey (option \"sweet\", \"souring\" or \"soured\"), firmCurd, brinedCheese (option \"salty\"), pressing (option \"tough\" or \"pressed\"), wheel (option \"unsalted\", \"green\", \"young\", \"mature\", \"tough\" or \"cut\"), hardCheese (option \"mature\"), acidCurd (option \"dry\" or \"paneer\", none tvorog)") end
    local inventory = getPlayer():getInventory()
    for _ = 1, count or 1 do GIVES[name](inventory, option) end
    say(string.format("Gave %d %s%s.", count or 1, name, option and (" (" .. option .. ")") or ""))
end

-- A pot of litres of fluid at celsius (a milk, soured too), for the acid curd's pot rows.
local function hotPot(inventory, fluid, litres, celsius)
    local pot = inventory:AddItem("Base.Pot")
    local container = pot:getFluidContainer()
    container:Empty()
    container:addFluid(fluid, litres)
    pot:setItemHeat(M.itemHeat(celsius))
end

-- A bucket of litres of fluid.
local function bucketOf(inventory, fluid, litres)
    local container = inventory:AddItem("Base.BucketEmpty"):getFluidContainer()
    container:Empty()
    container:addFluid(fluid, litres)
end

-- The acid curd's pieces from whole cow's milk: option "tvorog" (none), "dry" or "paneer".
local ACID_PIECES = { tvorog = { M.TVOROG, "tvorog" }, dry = { M.TVOROG_DRY, "tvorogDry" }, paneer = { M.PANEER, "paneer" } }
GIVES.acidCurd = function(inventory, option)
    local Portions = require "TraditionalPreservationCore/Portions"
    local piece = ACID_PIECES[option] or ACID_PIECES.tvorog
    local _, food = M.acidCurdOf({ CowMilk = 10000 }, piece[2])
    Portions.set(inventory:AddItem(piece[1]), M.pieceFood(food, M.CHEESE_KINDS[piece[2]].pieceHunger), 1, 1)
end

-- Firm Curd and Brined Cheese as they come out of the cloth and the barrel: cow's whole-milk pieces.
local FIRM_FOOD = { hunger = M.PIECE_HUNGER, calories = 900, carbs = 9, proteins = 54, lipids = 72 }
GIVES.firmCurd = function(inventory)
    local Portions = require "TraditionalPreservationCore/Portions"
    local piece = inventory:AddItem(M.FIRM_CURD)
    Portions.set(piece, { hunger = M.PIECE_HUNGER, calories = 900, carbohydrates = 9, lipids = 72, proteins = 54 }, 1, 1)
end
GIVES.brinedCheese = function(inventory, salty)
    inventory:AddItem(M.brinedCheeseOf({ piece = { food = FIRM_FOOD, weight = M.PIECE_KG * M.BRINED_WEIGHT }, ageShare = 0,
        salty = salty == "salty" }))
end

-- The pressed hard cheese (TraditionalPreservationDairyHardCheese): 20 L of cow's milk's curd, 2.2 kg pressed.
local function hardRecord(tough)
    local kg, food = M.hardCurdOf({ ml = 20000, fluid = "CowMilk" })
    return { kg = kg, food = food, milk = "Cow", tough = tough == true, cloth = "Base.CheeseCloth", pressed = 0 }
end
-- A Cheese (Pressing): option "tough", or "pressed" (its 12 hours done: put it in and Take Done).
GIVES.pressing = function(inventory, option)
    local record = hardRecord(option == "tough")
    if option == "pressed" then record.pressed = M.PRESS_HOURS end
    M.pressingOf(record, inventory)
end
-- A wheel at stage option: "unsalted" (none), "green" (salted today), "young" (60 days at 12 C), "mature" (180), "tough"
-- (young and tough), or "cut" (a young wheel with a piece cut off).
GIVES.wheel = function(inventory, stage)
    local now = getGameTime():getWorldAgeHours()
    local item = M.wheelOf(hardRecord(stage == "tough"), inventory, now)
    if not stage or stage == "unsalted" then return item end
    M.saltWheel(item, now)
    local wheel = item:getModData()[M.WHEEL_KEY]
    wheel.ripen.age = (stage == "mature" and M.MATURE_HOURS) or (stage == "green" and 0) or M.YOUNG_HOURS
    M.keepWheel(item, now)
    if stage == "cut" then M.cutWheel(item, inventory, false, now) end
    return item
end
-- A Hard Cheese piece cut from a young wheel (option "mature": from a mature one); the rest of the wheel goes.
GIVES.hardCheese = function(inventory, option)
    local item = GIVES.wheel(inventory, option == "mature" and "mature" or "young")
    M.cutWheel(item, inventory, false, getGameTime():getWorldAgeHours())
    local items = inventory:getItems()
    local rest = items:get(items:size() - 1)
    if rest:getFullType() == M.CHEESE_WHEEL_CUT then inventory:DoRemoveItem(rest) end
end

-- One kit per kind of test, so each new dairy (kefir, emmental-style, brined cheese) adds an entry here.
local KITS = {
    yogurt = {
        about = "a yogurt for a starter, a Ceramic Jar, a Ceramic Pot, a glass jar and four empty yogurt containers",
        give = function(inventory)
            inventory:AddItem(M.YOGHURT)
            inventory:AddItem("Base.ClayJar")
            inventory:AddItem("Base.ClayPot")
            inventory:AddItem("Base.EmptyJar")
            for _ = 1, 4 do inventory:AddItem(M.EMPTY_CUP) end
        end,
    },
    crock = {
        about = string.format("%d wheat grains; warm the cauldron with TPC.cauldron(1, 40) by a Stone Hearth (Cauldron)", M.CROCK_WHEAT),
        give = function(inventory)
            for _ = 1, M.CROCK_WHEAT do inventory:AddItem(M.WHEAT) end
        end,
    },
    butter = {
        about = "nine Butter, a Salt, a cooking pot, a saucepan, a Ripped Sheet to strain through and a burnt pot to scrape out: salt one, clarify six in the pot and two in the saucepan (Cooking 2); TPC.kit() for the cauldron",
        give = function(inventory)
            for _ = 1, 9 do inventory:AddItem(M.BUTTER) end
            inventory:AddItem("Base.Salt")
            inventory:AddItem("Base.Pot")
            inventory:AddItem("Base.Saucepan")
            inventory:AddItem("Base.RippedSheets")
            inventory:AddItem(M.BURNT_BUTTER["Base.Pot"]):setBurnt(true)
        end,
    },
    kefir = {
        about = "a Packet of Kefir Grains, 25 live Kefir Grains, a pot of 2 L of cow's milk kefir, a pot of 1 L of cow's milk (25 grains are the full ratio for it: 24 h in the Culturing Pot at 18-25 C), a Strainer, a Ripped Sheet, and a Sheet and 2 Stones for a Drying Cloth (TP Core) to dry grains on",
        give = function(inventory)
            inventory:AddItem(M.GRAIN_PACKET)
            for _ = 1, M.grainsFor(1000) do GIVES.grains(inventory) end
            for _, fill in ipairs({ { "CowKefir", 2 }, { "CowMilk", 1 } }) do
                local pot = inventory:AddItem("Base.Pot")
                pot:getFluidContainer():Empty()
                pot:getFluidContainer():addFluid(fill[1], fill[2])
            end
            inventory:AddItem(M.STRAINER)
            inventory:AddItem("Base.RippedSheets")
            inventory:AddItem("Base.Sheet")
            for _ = 1, 2 do inventory:AddItem("Base.Stone2") end
        end,
    },
    cream = {
        about = "the butter balance: a Setting Pan to place, buckets of 10 L and 5 L of cow's milk (raw), a bucket of 4 L of sheep's milk, two empty cooking pots and a saucepan to skim into, a jar for buttermilk; place the pan, pour 5 L in, TPD.rise() to set the cream, Skim the Cream (Cooking 1); and a hammer, 2 planks and 2 nails to build the churn (Build menu, Farming) and a bucket of 5 L of cream to churn at once: 4 Butters, the last smaller",
        give = function(inventory)
            inventory:AddItem("TraditionalPreservationDairy.SettingPan")
            inventory:AddItem("Base.Hammer")
            for _ = 1, 2 do
                inventory:AddItem("Base.Plank")
                inventory:AddItem("Base.Nails")
            end
            -- Buckets: a cooking pot holds only 1.5 L.
            for _, fill in ipairs({ { "Base.Bucket", "CowMilk", 10 }, { "Base.Bucket", "CowMilk", 5 },
                    { "Base.Bucket", "SheepMilk", 4 }, { "Base.Bucket", M.CREAM, 5 } }) do
                local vessel = inventory:AddItem(fill[1])
                vessel:getFluidContainer():Empty()
                vessel:getFluidContainer():addFluid(fill[2], fill[3])
            end
            for _, empty in ipairs({ "Base.Pot", "Base.Pot", "Base.Saucepan", "Base.EmptyJar" }) do
                inventory:AddItem(empty):getFluidContainer():Empty()
            end
        end,
    },
    vat = {
        about = "the copper vat: a Copper Vat to fit on a Stone Hearth (TPC.kit(\"stone\") for one; it needs nothing else), 2 buckets of 10 L of cow's milk (raw) to pour in; and 2 Copper Sheets, 4 quarter bars for legs (an Iron Bar, a Steel Bar and 2 Steel Rod quarters, mixed), 3 charcoal, a ball-peen hammer, tongs, a chisel and the magazine to forge another (a Forge, Blacksmith 4)",
        give = function(inventory)
            inventory:AddItem(CopperVat.ITEM)
            for _ = 1, 2 do
                local bucket = inventory:AddItem("Base.Bucket")
                bucket:getFluidContainer():Empty()
                bucket:getFluidContainer():addFluid("CowMilk", 10)
            end
            for _ = 1, 2 do inventory:AddItem("Base.CopperSheet") end
            for _, leg in ipairs({ "Base.IronBarQuarter", "Base.SteelBarQuarter", "Base.SteelRodQuarter", "Base.SteelRodQuarter" }) do
                inventory:AddItem(leg)
            end
            for _ = 1, 3 do inventory:AddItem("Base.Charcoal") end
            for _, tool in ipairs({ "Base.BallPeenHammer", "Base.Tongs", "Base.MetalworkingChisel", "Base.SmithingMag2" }) do
                inventory:AddItem(tool)
            end
        end,
    },
    set = {
        about = "the set: a Copper Vat to fit on a Stone Hearth (TPC.kit(\"stone\") for one), 2 buckets of 10 L of cow's milk (raw), a bucket of 5 L of skim milk (sets too), a pot of 2 L of scalded milk (refused), jars of 100 ml of liquid rennet at full strength, at 40% and spent, a Kitchen Knife to cut the curd, Ripped Sheets and a Cheesecloth to drain it in, and what builds a Draining Board (a Plank, a Long Stick, an empty Bucket, a saw and a hammer; Build menu, Farming, Carpentry 1); bank the fire, pour the milk in, Add Rennet from the slot, Cut the Curd, Take the Curd, put it on the board, Unwrap Done",
        give = function(inventory)
            inventory:AddItem(CopperVat.ITEM)
            for _, fill in ipairs({ { "CowMilk", 10 }, { "CowMilk", 10 }, { "SkimCowMilk", 5 } }) do
                local bucket = inventory:AddItem("Base.Bucket")
                bucket:getFluidContainer():Empty()
                bucket:getFluidContainer():addFluid(fill[1], fill[2])
            end
            local pot = inventory:AddItem("Base.Pot")
            pot:getFluidContainer():Empty()
            pot:getFluidContainer():addFluid("ScaldedCowMilk", 2)
            for _, strength in ipairs({ 1, 0.4, 0.05 }) do GIVES.liquidRennet(inventory, strength) end
            for _, tool in ipairs({ "Base.KitchenKnife", "Base.RippedSheets", "Base.CheeseCloth", "Base.Plank", "Base.LongStick",
                "Base.Saw", "Base.Hammer" }) do inventory:AddItem(tool) end
            inventory:AddItem("Base.Bucket"):getFluidContainer():Empty()
        end,
    },
    stomach = {
        about = string.format("the stomach: a Calf Stomach (full strength) and a Lamb Stomach from a lamb killed at 120 days (two thirds), %d salt (a Salt, %d uses), a Plank and a Flat Stone to salt them in a Salting Tub (TP Core; Build menu, Woodwork 2)",
            2 * M.STOMACH_SALT, 10),
        give = function(inventory)
            GIVES.calfStomach(inventory)
            GIVES.lambStomach(inventory, 120)
            inventory:AddItem("Base.Salt")
            inventory:AddItem("Base.Plank")
            inventory:AddItem("Base.FlatStone")
        end,
    },
    hang = {
        about = "to dry stomachs on a Drying Frame: 4 Salted Calf Stomachs and 4 Salted Lamb Stomachs (one from a lamb killed at 120 days), a raw Calf Stomach (refused: salt it first), and what builds a frame (6 Long Sticks, 3 Nails, 4 Twine and a Hammer; TP Core, Build menu, Furniture, Woodwork 2)",
        give = function(inventory)
            for _ = 1, 4 do GIVES.saltedCalfStomach(inventory) end
            for i = 1, 4 do GIVES.saltedLambStomach(inventory, i == 1 and 120 or nil) end
            GIVES.calfStomach(inventory)
            for _ = 1, 6 do inventory:AddItem("Base.LongStick") end
            for _ = 1, 3 do inventory:AddItem("Base.Nails") end
            for _ = 1, 4 do inventory:AddItem("Base.Twine") end
            inventory:AddItem("Base.Hammer")
        end,
    },
    rennet = {
        about = string.format("liquid rennet: a Dried Calf Stomach (full strength, %d slices), a Dried Lamb Stomach from a lamb killed at 120 days (two thirds, %d slices), a Kitchen Knife, a jar of 1 L of Brine (10 slices fit), a jar of 0.3 L of Brine and 0.2 L of water (5 fit), a jar of 0.2 L of Brine and 0.3 L of water (refused: too weak), and a jar of 100 ml of full-strength liquid rennet",
            M.SLICES[M.STOMACHS.cowcalf], M.SLICES[M.STOMACHS.lamb]),
        give = function(inventory)
            GIVES.driedCalfStomach(inventory)
            GIVES.driedLambStomach(inventory, 120)
            inventory:AddItem("Base.KitchenKnife")
            for _, fill in ipairs({ { 1, 0 }, { 0.3, 0.2 }, { 0.2, 0.3 } }) do
                local container = inventory:AddItem("Base.EmptyJar"):getFluidContainer()
                container:Empty()
                container:addFluid("Brine", fill[1])
                if fill[2] > 0 then container:addFluid("Water", fill[2]) end
            end
            GIVES.liquidRennet(inventory)
        end,
    },
    ricotta = {
        about = string.format("ricotta: a Copper Vat to fit on a Stone Hearth (TPC.kit(\"stone\") for one), two buckets of 5 L of Whey (Fresh), a bucket of 5 L of Whey (Souring) (half the ricotta), a bucket of 5 L of Soured Whey (the acid; refused as the whey), 2 Vinegar (a use for %g L of whey), Ripped Sheets and a Cheesecloth to drain it in; pour the whey in, Add Acid, stoke the fire to %d C (or TPD.ricotta()), Skim the Ricotta, Unwrap the Ricotta after %d h (or TPD.drain())",
            M.VINEGAR_WHEY_ML / 1000, M.RICOTTA_C, M.CHEESE_KINDS.ricotta.drainHours),
        give = function(inventory)
            inventory:AddItem(CopperVat.ITEM)
            for _, stage in ipairs({ "sweet", "sweet", "souring", "soured" }) do GIVES.whey(inventory, stage) end
            for _ = 1, 2 do inventory:AddItem("Base.Vinegar2") end
            inventory:AddItem("Base.RippedSheets")
            inventory:AddItem("Base.CheeseCloth")
        end,
    },
    acidcurd = {
        about = string.format("the acid curd: a bucket of 10 L of Soured Cow's Milk and one of 10 L of Soured Skim (pour into the cauldron, bank the fire: tvorog in about %d h at %d C, or into the Copper Vat banked, about 3 h; stoked, dry), a bucket of 9 L of cow's milk (stoke the cauldron to steaming, Add Vinegar: paneer), 3 Vinegar (a use for %g L), a pot of 3 L of soured milk and one of 3 L of milk, both at 95 C (Strain the Curd, Curdle with Vinegar), 3 Cheesecloths, a Tvorog, a Tvorog (Dry) and a Paneer piece",
            M.TVOROG_HOURS, M.TVOROG_FULL_C, M.PANEER_ML_PER_USE / 1000),
        give = function(inventory)
            bucketOf(inventory, "SourCowMilk", 10)
            bucketOf(inventory, "SourSkimCowMilk", 10)
            bucketOf(inventory, "CowMilk", 9)
            for _ = 1, 3 do inventory:AddItem("Base.Vinegar2") end
            hotPot(inventory, "SourCowMilk", 3, 95)
            hotPot(inventory, "CowMilk", 3, 95)
            for _ = 1, 3 do inventory:AddItem("Base.CheeseCloth") end
            for _, option in ipairs({ "tvorog", "dry", "paneer" }) do GIVES.acidCurd(inventory, option) end
        end,
    },
    brined = {
        about = "the brined cheese, end to end: a Copper Vat to fit on a Stone Hearth (TPC.kit(\"stone\") for one), a bucket of 10 L of cow's milk (raw), a Yogurt and a jar of 0.5 L of Whey (Souring) to culture it, a jar of 100 ml of liquid rennet, a Kitchen Knife and a Cheesecloth (bundle left draining about a day: Firm Curd; TPD.firm() for now); and for the barrel (a Brine Barrel: TP Core, Build menu, Woodwork 3, or TPC.kit(\"barrel\")): 8 Firm Curd, a bucket of 7 L of clean water and 3 L of Brine (right: 3 in 10), a jar of 1 L of water (too weak on its own), a jar of 0.6 L of Brine (too strong on its own), a Salt, a Ripped Sheet and a Plank; Salt and Seal, then TPD.ripen() to finish it; and 2 Brined Cheese (one salty) to put back",
        give = function(inventory)
            inventory:AddItem(CopperVat.ITEM)
            local bucket = inventory:AddItem("Base.Bucket"):getFluidContainer()
            bucket:Empty()
            bucket:addFluid("CowMilk", 10)
            inventory:AddItem(M.YOGHURT)
            local jar = inventory:AddItem("Base.EmptyJar"):getFluidContainer()
            jar:Empty()
            jar:addFluid(M.SOURING_WHEY, 0.5)
            GIVES.liquidRennet(inventory)
            for _, tool in ipairs({ "Base.KitchenKnife", "Base.CheeseCloth", "Base.Salt", "Base.RippedSheets", "Base.Plank" }) do
                inventory:AddItem(tool)
            end
            for _ = 1, 8 do GIVES.firmCurd(inventory) end
            for _, fill in ipairs({ { 7, 3, "Base.Bucket" }, { 1, 0, "Base.EmptyJar" }, { 0, 0.6, "Base.EmptyJar" } }) do
                local container = inventory:AddItem(fill[3]):getFluidContainer()
                container:Empty()
                if fill[1] > 0 then container:addFluid("Water", fill[1]) end
                if fill[2] > 0 then container:addFluid("Brine", fill[2]) end
            end
            GIVES.brinedCheese(inventory)
            GIVES.brinedCheese(inventory, "salty")
        end,
    },
    limed = {
        about = "eggs in limewater: 16 fresh Eggs, 2 Wild Eggs and 2 Turkey Eggs, a 5-day-old Egg and a fertilised one (both refused), an Egg (Limed) taken out 2 months ago, a bucket of 9 L of Limewater and a jar of 1 L to top up; and to make your own, 2 Slaked Lime and a bucket of 4 L of clean water (Stir In Slaked Lime, 24 h to settle); a Plank to cover the barrel. The barrel: a Brine Barrel (TP Core, Build menu, Woodwork 3, or TPC.kit(\"barrel\")): Pour In Limewater, then Put In Egg; TPD.eggs() reads it, TPD.keepEggs(days) moves its clock",
        give = function(inventory)
            local function eggs(fullType, count)
                for _ = 1, count do inventory:AddItem(fullType) end
            end
            eggs("Base.Egg", 16)
            eggs("Base.WildEggs", 2)
            eggs("Base.TurkeyEgg", 2)
            inventory:AddItem("Base.Egg"):setAge(5)
            inventory:AddItem("Base.Egg"):setFertilized(true)
            inventory:AddItem(M.limedEggOf({ fullType = "Base.Egg", keep = 60, speed = 1 }))
            for _, fill in ipairs({ { "Base.Bucket", "Limewater", 9 }, { "Base.EmptyJar", "Limewater", 1 }, { "Base.Bucket", "Water", 4 } }) do
                local container = inventory:AddItem(fill[1]):getFluidContainer()
                container:Empty()
                container:addFluid(fill[2], fill[3])
            end
            inventory:AddItem("TraditionalPreservationCore.SlakedLime")
            inventory:AddItem("TraditionalPreservationCore.SlakedLime")
            inventory:AddItem("Base.Plank")
        end,
    },
    salted = {
        about = "salted eggs: 16 fresh Eggs, 2 Wild Eggs and 2 Turkey Eggs, a fertilised Egg (refused), a Salted Egg (Curing) taken out at 60% and an Overcured one, a bucket of 9 L of Brine and a jar of 1 L of weak brine (3 in 10, refused), a Salt to stir in when the eggs have weakened it, and a Plank to cover the barrel. The barrel: a Brine Barrel (TP Core, Build menu, Woodwork 3, or TPC.kit(\"barrel\")): Pour In Brine, then Put In Egg; TPD.salted() reads it, TPD.cureSalted(days) moves its batches on",
        give = function(inventory)
            local function eggs(fullType, count)
                for _ = 1, count do inventory:AddItem(fullType) end
            end
            eggs("Base.Egg", 16)
            eggs("Base.WildEggs", 2)
            eggs("Base.TurkeyEgg", 2)
            inventory:AddItem("Base.Egg"):setFertilized(true)
            inventory:AddItem(M.saltedEggOf({ fullType = "Base.Egg", cure = 0.6, out = 0 }))
            inventory:AddItem(M.saltedEggOf({ fullType = "Base.Egg", cure = 2, out = 5 }))
            for _, fill in ipairs({ { "Base.Bucket", 0, 9 }, { "Base.EmptyJar", 0.7, 0.3 } }) do
                local container = inventory:AddItem(fill[1]):getFluidContainer()
                container:Empty()
                if fill[2] > 0 then container:addFluid("Water", fill[2]) end
                container:addFluid("Brine", fill[3])
            end
            inventory:AddItem("Base.Salt")
            inventory:AddItem("Base.Plank")
        end,
    },
    hard = {
        about = "the pressed hard cheese, end to end: a Copper Vat to fit on a Stone Hearth (TPC.kit(\"stone\") for one), 4 buckets of 10 L of cow's milk (raw; 40 L makes 4.4 kg of curd, two hoops), a jar of 100 ml of liquid rennet, a Kitchen Knife, 2 Cheesecloths and 3 Salt; what builds a Cheese Press (3 Planks, 4 Nails, 2 Stone Blocks, an empty Bucket, a Hammer and a Saw; Build menu, Furniture, Carpentry 1), an empty Jar to drain its whey into; and to try each step alone: a Cheese (Pressing), one tough, one already pressed, wheels unsalted, green, young, mature and cut, and 2 Hard Cheese (one mature). Set it, Cut the Curd, stoke to 37-45 C for 30 min (or TPD.cook()), bank it, Take the Curd, Put In the press, TPD.press(), Take Done, Salt the Wheel, TPD.wheel(60), Cut a Piece",
        give = function(inventory)
            inventory:AddItem(CopperVat.ITEM)
            for _ = 1, 4 do
                local bucket = inventory:AddItem("Base.Bucket"):getFluidContainer()
                bucket:Empty()
                bucket:addFluid("CowMilk", 10)
            end
            GIVES.liquidRennet(inventory)
            for _, tool in ipairs({ "Base.KitchenKnife", "Base.CheeseCloth", "Base.CheeseCloth", "Base.Salt", "Base.Salt",
                    "Base.Salt", "Base.Plank", "Base.Plank", "Base.Plank", "Base.StoneBlock", "Base.StoneBlock",
                    "Base.Hammer", "Base.Saw" }) do
                inventory:AddItem(tool)
            end
            for _ = 1, 4 do inventory:AddItem("Base.Nails") end
            inventory:AddItem("Base.Bucket"):getFluidContainer():Empty()
            inventory:AddItem("Base.EmptyJar"):getFluidContainer():Empty()
            GIVES.pressing(inventory)
            GIVES.pressing(inventory, "tough")
            GIVES.pressing(inventory, "pressed")
            for _, stage in ipairs({ "unsalted", "green", "young", "mature", "cut" }) do GIVES.wheel(inventory, stage) end
            GIVES.hardCheese(inventory)
            GIVES.hardCheese(inventory, "mature")
        end,
    },
    whey = {
        about = "whey souring: three buckets of 5 L of whey, Whey (Fresh), Whey (Souring) and Soured Whey, and an empty Jar to pour sweet whey onto souring (it sours with it)",
        give = function(inventory)
            for _, stage in ipairs({ "sweet", "souring", "soured" }) do GIVES.whey(inventory, stage) end
            inventory:AddItem("Base.EmptyJar")
        end,
    },
    wrap = {
        about = "a Lidded Clay Pot, a Sheet and Twine, to make a Wrapped Clay Pot",
        give = function(inventory)
            inventory:AddItem("TraditionalPreservationDairy.YoghurtPot")
            inventory:AddItem("Base.Sheet")
            inventory:AddItem("Base.Twine")
        end,
    },
}

function TPD.kit(kind)
    local kit = KITS[kind or "yogurt"]
    if not kit then
        local names = {}
        for name in pairs(KITS) do table.insert(names, name) end
        table.sort(names)
        for _, name in ipairs(names) do say(string.format("TPD.kit(\"%s\"): %s", name, KITS[name].about)) end
        return
    end
    kit.give(getPlayer():getInventory())
    say("Gave " .. kit.about .. ".")
end

-- The Stone Hearth with the Copper Vat fitted

local function nearestVat()
    local fire = Fire.fittedNear(getPlayer():getSquare(), CopperVat.ID)[1]
    if not fire then return say(string.format("No Stone Hearth with the Copper Vat within %d tiles.", Fire.FIRE_RADIUS)) end
    Fire.World.track(fire)
    return fire
end

function TPD.vatInfo()
    local fire = nearestVat()
    if not fire then return end
    local vat = CopperVat.of(fire)
    local fireModData = Fire.fireModData(fire:getModData())
    say(string.format("%d,%d,%d %s, fuel %d min, sprite %s; vat %.1f L %s at %.1f C (%s), heading for %s, fire until %s",
        fire:getX(), fire:getY(), fire:getZ(),
        Fire.isBanked(fire) and string.format("banked (%.1f min reckoned)", fireModData.fuel or 0)
            or fire:isLit() and "lit" or "out", fire:getFuelAmount(), fire:getSprite():getName(),
        (vat.ml or 0) / 1000, tostring(vat.fluid), vat.tempC or 0, CauldronFluid.look(vat),
        Fire.isBurning(fire) and string.format("%g C", CauldronFluid.fireTarget(vat, fireModData.banked, CopperVat.KETTLE)) or "the air",
        fireModData.fireUntil and string.format("%.2f", fireModData.fireUntil) or "-"))
    local left = M.setHoursLeft(vat)
    say(string.format("rennet: %s, %.1f full-strength ml, dose %.0f%%, set %.0f%%, %s",
        M.rennetStage(vat), vat[M.RENNET_KEY] or 0, M.doseOf(vat) * 100, (vat[M.SET_KEY] or 0) * 100,
        left and string.format("sets in %.0f min at this heat", left * 60) or "not setting now"))
    local factor, why = M.ricottaWhey(vat)
    say(string.format("ricotta: %s, acid %.0f%% (%.0f ml of it), %s", tostring(M.ricottaState(vat, getGameTime():getWorldAgeHours()) or why or "whey"),
        M.acidDose(vat) * 100, vat[M.ACID_ML_KEY] or 0,
        M.ricottaIn(vat) and string.format("%.2f kg on the scotta", vat[M.RICOTTA_KG_KEY])
            or factor and string.format("would give %.2f kg at %d C", M.ricottaOf(vat), M.RICOTTA_C) or "none from this"))
end

function TPD.ricotta()
    local fire = nearestVat()
    if not fire then return end
    local vat = CopperVat.of(fire)
    local at = getGameTime():getWorldAgeHours()
    if not M.ricottaIn(vat) then
        local factor, why = M.ricottaWhey(vat)
        if not factor or (vat[M.CURD_KG_KEY] or 0) > 0 then return say("No ricotta from the vat: " .. tostring(why or "the curd is still in it")) end
        vat.tempC = 92
        M.formRicotta(vat, at, CopperVat.KETTLE)
    end
    vat[M.RICOTTA_AT_KEY] = at - M.RICOTTA_HOLD_HOURS
    vat.tempC = math.max(vat.tempC or 0, 92)
    Fire.World.refresh(fire)
    TPD.vatInfo()
end

function TPD.vat(litres, celsius, fluid)
    if (litres ~= nil and type(litres) ~= "number") or (celsius ~= nil and type(celsius) ~= "number") then
        return say("TPD.vat(litres, celsius, fluid): numbers first, e.g. TPD.vat(20, 10, \"CowMilk\")")
    end
    if fluid and not Fluid.Get(fluid) then
        return say(string.format("No fluid named %s. Milk is CowMilk, SheepMilk or AnimalMilk", tostring(fluid)))
    end
    local fire = nearestVat()
    if not fire then return end
    local vat = CopperVat.of(fire)
    CauldronFluid.take(vat)
    litres = litres or 20
    if litres > 0 then
        CauldronFluid.pourInto(vat, fluid or "CowMilk", math.floor(litres * 1000), celsius or 10, getGameTime():getWorldAgeHours(),
            CopperVat.KETTLE)
    end
    Fire.World.refresh(fire)
    TPD.vatInfo()
end

function TPD.vatRennet(dose)
    if dose ~= nil and type(dose) ~= "number" then return say("TPD.vatRennet(dose): a number of full doses, e.g. 1") end
    local fire = nearestVat()
    if not fire then return end
    local vat = CopperVat.of(fire)
    local added, why = M.addRennet(vat, M.fullDoseMl(vat.ml or 0) * (dose or 1), 1)
    if added <= 0 then return say("No rennet went in: " .. tostring(why)) end
    Fire.World.refresh(fire)
    TPD.vatInfo()
end

function TPD.vatSet(minutes)
    if minutes ~= nil and type(minutes) ~= "number" then return say("TPD.vatSet(minutes): a number, e.g. 30") end
    local fire = nearestVat()
    if not fire then return end
    local vat = CopperVat.of(fire)
    if (vat[M.RENNET_KEY] or 0) <= 0 then return say("No rennet working in the vat: TPD.vatRennet() first") end
    if minutes then
        local share = minutes / 60 / M.SET_HOURS
        vat[M.SET_KEY] = (vat[M.SET_KEY] or 0) + share
        if vat[M.SET_KEY] < 1 then
            Fire.World.refresh(fire)
            return TPD.vatInfo()
        end
    end
    -- Done, as the set ends: the rennet used, the curd set.
    vat[M.SET_KEY] = 1
    M.stepSet(vat, 0, 35, 35)
    Fire.World.refresh(fire)
    TPD.vatInfo()
end

function TPD.settle()
    local fire = nearestVat()
    if not fire then return end
    local vat = CopperVat.of(fire)
    if not M.curdState(vat, getGameTime():getWorldAgeHours()) then return say("No cut curd in the vat: Cut the Curd first") end
    vat[M.CUT_KEY] = getGameTime():getWorldAgeHours() - M.SETTLE_HOURS
    Fire.World.refresh(fire)
    say(string.format("The curd (%.1f kg) has settled.", vat[M.CURD_KG_KEY]))
end

-- Every Fresh Cheese (Draining) carried or on a loaded Draining Board has firmed now (drained too): Unwrap gives Firm
-- Curd.
function TPD.firm()
    local at = getGameTime():getWorldAgeHours()
    local count = 0
    local function firm(record)
        if not M.firms(record) then return end
        record.start = math.min(record.start, at - M.drainHoursOf(record))
        M.updateFirm(record, at)
        record.firmAge.age = M.firmHoursOf(record)
        count = count + 1
    end
    local items = getPlayer():getInventory():getAllTypeRecurse(M.DRAINING_CHEESE)
    for index = 0, items:size() - 1 do
        local record = items:get(index):getModData()[M.DRAIN_KEY]
        if record then firm(record) end
    end
    for _, station in ipairs(TraditionalPreservationDairyWorld.stations("board")) do
        for _, record in ipairs(M.boardOf(station).bundles) do firm(record) end
        TraditionalPreservationDairyWorld.refresh(station)
    end
    say(string.format("%d draining cheese(s) firmed: Unwrap gives Firm Curd.", count))
end

-- The nearest loaded Brine Barrel holding kind's batch (TP Core's; the cheese when nil), or nil.
local function nearestCheeseBarrel(kind)
    local World = TraditionalPreservationCoreBrineBarrel
    if not World then return nil end
    local BrineBarrel = require "TraditionalPreservationCore/BrineBarrel"
    local player, best, bestDistance = getPlayer(), nil, math.huge
    for _, station in ipairs(World.barrels()) do
        if BrineBarrel.batchKind(BrineBarrel.of(station)) == (kind or M.CHEESE_KIND) then
            local square = station:getSquare()
            local distance = IsoUtils.DistanceTo(player:getX(), player:getY(), square:getX(), square:getY())
            if distance < bestDistance then best, bestDistance = station, distance end
        end
    end
    return best
end

function TPD.barrel()
    local station = nearestCheeseBarrel()
    if not station then return say("No Brine Barrel of cheese loaded.") end
    local BrineBarrel = require "TraditionalPreservationCore/BrineBarrel"
    local barrel = TraditionalPreservationCoreBrineBarrel.updateBarrel(station)
    local status = M.cheeseStatus(barrel, nil, barrel.place)
    say(string.format("%s: %d pieces, brine %.1f L at %.1f in 10 (%s)", status.stage, barrel.pieces and M.cheeseLeft(barrel) or M.cheesePieces(barrel),
        BrineBarrel.brineOf(barrel), BrineBarrel.strength(barrel), barrel.band or M.brineBand(BrineBarrel.strength(barrel))))
    say(string.format("%s at %.1f C, progress %.0f%%, rate %.2f, %s", tostring(status.place), status.temperature, (status.progress or 0) * 100,
        status.rate or 0, status.hoursLeft and string.format("%.0f h to go", status.hoursLeft)
        or status.daysLeft and string.format("keeps %.0f more days", status.daysLeft) or ""))
    if status.hotHours then say(string.format("%.0f h above %d C (spoiled at %d)", status.hotHours, M.CHEESE_HOT_C, M.CHEESE_HOT_HOURS)) end
end

-- The nearest cheese barrel's ripening moves on days at full speed (none: straight to ready).
function TPD.ripen(days)
    local station = nearestCheeseBarrel()
    if not station then return say("No Brine Barrel of cheese loaded.") end
    local barrel = TraditionalPreservationCoreBrineBarrel.updateBarrel(station)
    if barrel.stage == "Fermenting" then
        barrel.ripen = days and math.min(barrel.ripen + days * 24, M.CHEESE_RIPEN_HOURS) or M.CHEESE_RIPEN_HOURS
    elseif M.cheeseRipening(barrel) > 0 then
        -- Each ripening piece; ripe ones turn over at the next look.
        for _, piece in ipairs(barrel.pieces) do
            if piece.ripen then piece.ripen = days and math.min(piece.ripen + days * 24, M.CHEESE_RIPEN_HOURS) or M.CHEESE_RIPEN_HOURS end
        end
    else
        return say("Nothing ripening: " .. tostring(barrel.stage))
    end
    TraditionalPreservationCoreBrineBarrel.refresh(station)
    TPD.barrel()
end

-- The nearest barrel of eggs in limewater: its eggs, the oldest's keeping, the limewater, its place.
function TPD.eggs()
    local station = nearestCheeseBarrel(M.LIMED_KIND)
    if not station then return say("No Brine Barrel of limed eggs loaded.") end
    local barrel = TraditionalPreservationCoreBrineBarrel.updateBarrel(station)
    local status = M.limedStatus(barrel, nil, barrel.place)
    say(string.format("%s: %d eggs, %.1f L of limewater; %s at %.1f C, keeping rate %.2f", status.stage, M.limedLeft(barrel),
        status.brine, tostring(status.place), status.temperature, status.rate or 0))
    say(status.flat and "the limewater is flat" or status.covered and "covered" or string.format("uncovered: flat in %.0f h", status.airLeft or 0))
    if status.progress then
        say(string.format("oldest %.0f%% kept, %s, %d past their keeping", status.progress * 100,
            status.daysLeft and string.format("%.0f more days", status.daysLeft) or "keeps", status.past or 0))
    end
end

-- The nearest barrel of eggs moves on days of keeping at a cellar's pace (each egg at its own speed).
function TPD.keepEggs(days)
    local station = nearestCheeseBarrel(M.LIMED_KIND)
    if not station then return say("No Brine Barrel of limed eggs loaded.") end
    local barrel = TraditionalPreservationCoreBrineBarrel.updateBarrel(station)
    for _, egg in ipairs(barrel.eggs or {}) do egg.keep = egg.keep + (days or 30) * (egg.speed or 1) end
    TraditionalPreservationCoreBrineBarrel.refresh(station)
    TPD.eggs()
end

-- The nearest barrel of eggs: its limewater stands days more in the open air (uncovered only; 29: a day from flat).
function TPD.airEggs(days)
    local station = nearestCheeseBarrel(M.LIMED_KIND)
    if not station then return say("No Brine Barrel of limed eggs loaded.") end
    local barrel = TraditionalPreservationCoreBrineBarrel.updateBarrel(station)
    if barrel.cover then return say("Covered: no air counts. Uncover it first.") end
    barrel.air = (barrel.air or 0) + (days or 29) * 24
    TraditionalPreservationCoreBrineBarrel.refresh(station)
    TPD.eggs()
end

-- The nearest barrel of salted eggs: its batches, the brine, its place.
function TPD.salted()
    local station = nearestCheeseBarrel(M.SALTED_KIND)
    if not station then return say("No Brine Barrel of salted eggs loaded.") end
    local BrineBarrel = require "TraditionalPreservationCore/BrineBarrel"
    local barrel = TraditionalPreservationCoreBrineBarrel.updateBarrel(station)
    local status = M.saltedStatus(barrel, nil, barrel.place)
    say(string.format("%s: %d eggs, %.1f L of brine at %.2f in 10 (%s); %s at %.1f C, curing rate %.2f", status.stage, M.saltedLeft(barrel),
        status.brine, BrineBarrel.strength(barrel), BrineBarrel.strength(barrel) >= M.SALTED_STRONG - 1e-6 and "strong" or "too weak",
        tostring(status.place), status.temperature, status.rate or 0))
    for _, batch in ipairs(barrel.batches or {}) do
        say(string.format("  batch %d: %d %s, cure %.2f (%s)%s", batch.id, batch.count, batch.fullType, batch.cure, M.saltedStage(batch.cure),
            batch.back and string.format(", put back, %.1f days out", batch.out or 0) or ""))
    end
end

-- The nearest barrel of salted eggs: every batch cures days more at 20 C.
function TPD.cureSalted(days)
    local station = nearestCheeseBarrel(M.SALTED_KIND)
    if not station then return say("No Brine Barrel of salted eggs loaded.") end
    local barrel = TraditionalPreservationCoreBrineBarrel.updateBarrel(station)
    for _, batch in ipairs(barrel.batches or {}) do batch.cure = batch.cure + (days or M.SALTED_CURE_DAYS) / M.SALTED_CURE_DAYS end
    TraditionalPreservationCoreBrineBarrel.refresh(station)
    TPD.salted()
end

function TPD.drain()
    local at = getGameTime():getWorldAgeHours()
    local carried = 0
    for fullType in pairs(M.DRAINING_BUNDLES) do
        local items = getPlayer():getInventory():getAllTypeRecurse(fullType)
        for index = 0, items:size() - 1 do
            local record = items:get(index):getModData()[M.DRAIN_KEY]
            if record then
                record.start = at - M.drainHoursOf(record)
                carried = carried + 1
            end
        end
    end
    local onBoards = 0
    for _, station in ipairs(TraditionalPreservationDairyWorld.stations("board")) do
        for _, record in ipairs(M.boardOf(station).bundles) do
            record.start = at - M.drainHoursOf(record)
            onBoards = onBoards + 1
        end
        TraditionalPreservationDairyWorld.refresh(station)
    end
    say(string.format("%d draining cheese(s) and ricotta carried and %d on boards drained.", carried, onBoards))
end

function TPD.boards()
    local stations = TraditionalPreservationDairyWorld.stations("board")
    if #stations == 0 then return say("No Draining Board loaded and tracked. Right-click one to start tracking it.") end
    local at = getGameTime():getWorldAgeHours()
    for _, station in ipairs(stations) do
        TraditionalPreservationDairyWorld.refresh(station)
        local board = M.boardOf(station)
        local container = station:getFluidContainer()
        say(string.format("%d,%d,%d: %d of %d bundles, %.2f L of whey", station:getX(), station:getY(), station:getZ(),
            #board.bundles, M.BOARD_MOST, container and container:getAmount() or 0))
        for _, record in ipairs(board.bundles) do
            say(string.format("  %.2f kg, %.0f min to drain, %.0f of %.0f ml dripped", record.kg, M.drainHoursLeft(record, at) * 60,
                M.drippedMl(record, at), record.dripMl or 0))
        end
    end
end

-- The vat's cut curd has cooked now (option "tough": gone past 45 C too): Take the Curd gives Cheese (Pressing).
function TPD.cook(tough)
    local fire = nearestVat()
    if not fire then return end
    local vat = CopperVat.of(fire)
    if (vat[M.CURD_KG_KEY] or 0) <= 0 then return say("No cut curd in the vat: Cut the Curd first") end
    vat[M.COOK_KEY] = M.COOK_HOURS
    if tough == "tough" then vat[M.TOUGH_KEY] = true end
    Fire.World.refresh(fire)
    say(string.format("The curd has cooked: %.1f kg pressed, %d bundle(s)%s.", vat[M.HARD_KG_KEY] or 0,
        M.bundlesFor(vat[M.HARD_KG_KEY] or 0), vat[M.TOUGH_KEY] and ", tough" or ""))
end

-- Every Cheese (Pressing) carried or in a loaded press is pressed hours more (none: done).
function TPD.press(hours)
    local count = 0
    local function press(record)
        record.pressed = math.min((record.pressed or 0) + (hours or M.PRESS_HOURS), M.PRESS_HOURS)
        count = count + 1
    end
    local carried = getPlayer():getInventory():getAllEvalRecurse(M.isPressing)
    for i = 0, carried:size() - 1 do press(carried:get(i):getModData()[M.PRESSING_KEY]) end
    for _, station in ipairs(TraditionalPreservationDairyWorld.stations("press")) do
        for _, record in ipairs(M.pressOf(station).wheels) do press(record) end
        TraditionalPreservationDairyWorld.refresh(station)
    end
    say(string.format("%d bundle(s) pressed %s.", count, hours and string.format("%g h more", hours) or "through"))
end

-- Every loaded Cheese Press: its wheels, hours pressed, the unsalted days kept.
function TPD.presses()
    local stations = TraditionalPreservationDairyWorld.stations("press")
    if #stations == 0 then return say("No Cheese Press loaded and tracked. Right-click one to start tracking it.") end
    local at = getGameTime():getWorldAgeHours()
    for _, station in ipairs(stations) do
        TraditionalPreservationDairyWorld.refresh(station)
        local press = M.pressOf(station)
        say(string.format("%d,%d,%d: %d of %d hoops", station:getX(), station:getY(), station:getZ(), #press.wheels, M.PRESS_MOST))
        for _, record in ipairs(press.wheels) do
            say(string.format("  %.2f kg %s%s, %.1f of %d h pressed, %.1f unsalted days kept of %d", record.kg, record.milk or "?",
                record.tough and " (tough)" or "", M.pressedHours(record, at), M.PRESS_HOURS, M.unsaltedDays(record), M.UNSALTED_DAYS[2]))
        end
    end
end

-- The salted wheels you carry ripen days more at 12 C (none: to young); each one's line.
function TPD.wheel(days)
    local wheels = getPlayer():getInventory():getAllEvalRecurse(M.isWheel)
    if wheels:size() == 0 then return say("No Cheese Wheel carried.") end
    for i = 0, wheels:size() - 1 do
        local item = wheels:get(i)
        local wheel = M.keepWheel(item)
        if wheel.salted and days ~= 0 then
            wheel.ripen.age = days and wheel.ripen.age + days * 24 or math.max(wheel.ripen.age, M.YOUNG_HOURS)
            M.keepWheel(item)
        end
        say(string.format("%s %.2f kg %s: %s, ripened %.0f of %d days at 12 C (mature at %d), %.0f h above %d C, age %.1f of %g days%s",
            item:getName(), M.wheelKg(wheel), wheel.milk or "?", wheel.salted and "salted" or "unsalted",
            wheel.ripen and wheel.ripen.age / 24 or 0, M.YOUNG_HOURS / 24, M.MATURE_HOURS / 24, wheel.hot and wheel.hot.age or 0,
            M.WHEEL_HOT_C, item:getAge(), item:getOffAgeMax(), wheel.tough and ", tough" or ""))
    end
end

function TPD.fitVat(on)
    local fire = Fire.near(getPlayer():getSquare(), Fire.isFire)[1]
    if not fire then return say(string.format("No Stone Hearth within %d tiles.", Fire.FIRE_RADIUS)) end
    Fire.World.track(fire)
    if on == false then Fire.unfit(fire) else Fire.fit(fire, CopperVat.ID) end
    Fire.World.refresh(fire)
    say(on == false and "Took off what was fitted." or "Fitted the Copper Vat.")
end

local function crocks()
    return TraditionalPreservationDairyWorld.stations(true)
end

function TPD.crocks()
    local stations = crocks()
    if #stations == 0 then return say("No crock loaded and tracked. Right-click one to start tracking it.") end
    for _, station in ipairs(stations) do
        local crock = TraditionalPreservationDairyWorld.updateCrock(station)
        local line = string.format("%d,%d,%d %s, %s", station:getX(), station:getY(), station:getZ(), M.crockStage(crock), tostring(crock.place))
        if crock.workHours then
            local status = M.crockStatus(crock, M.getLedger(), crock.place)
            line = line .. string.format(": %.1f/%.0f h at %.0f%% speed, %s h left", crock.workHours, M.crockHours(crock), status.rate * 100,
                status.hoursLeft and string.format("%.1f", status.hoursLeft) or "never")
        end
        say(line)
    end
end

local function ageCrocks(hours)
    for _, station in ipairs(crocks()) do
        local crock = TraditionalPreservationDairyWorld.crockOf(station)
        if crock.workHours then crock.workHours = crock.workHours + hours end
        TraditionalPreservationDairyWorld.refresh(station)
    end
    say(string.format("Moved %d crock(s) on by %.1f hours.", #crocks(), hours))
end

-- Every loaded station on by this many hours: an incubator runs them again from the recorded weather, a crock's
-- stage takes them as hours at the best temperature.
-- The fluid in every loaded churn and Setting Pan aged hours at where each stands (the milk clock: cream, buttermilk,
-- milk and skim sour and go off), then redrawn.
local function ageFluidStations(hours)
    local now, count = getGameTime():getWorldAgeHours(), 0
    for _, kind in ipairs({ "churn", "pan" }) do
        for _, station in ipairs(TraditionalPreservationDairyWorld.stations(kind)) do
            local keeping = FluidAgeing.forecast(station, now)
            local fluidAge, fluidKind = FluidAgeing.look(station, now)
            if keeping and keeping.rate and fluidAge and fluidKind then
                fluidAge.age = fluidAge.age + hours * keeping.rate
                FluidAgeing.apply(station:getFluidContainer(), fluidAge, fluidKind)
                TraditionalPreservationDairyWorld.refresh(station)
                count = count + 1
            end
        end
    end
    say(string.format("Aged the fluid in %d churn(s) and Setting Pan(s) by %.1f hours where each stands.", count, hours))
end

function TPD.age(hours)
    hours = hours or 1
    agePots(hours)
    ageCrocks(hours)
    ageFluidStations(hours)
    TPD.pots()
    TPD.crocks()
end

-- Every milk container in the player's inventory, brought up to now.
local function carriedMilk()
    local now, carried = getGameTime():getWorldAgeHours(), {}
    local items = getPlayer():getInventory():getAllEvalRecurse(function(item) return item:getFluidContainer() ~= nil end)
    for i = 0, items:size() - 1 do
        local item = items:get(i)
        local fluidAge, fluidKind = FluidAgeing.look(item, now)
        if fluidAge or FluidAgeing.fluidKindIn(item:getFluidContainer()) then table.insert(carried, { item = item, fluidAge = fluidAge, fluidKind = fluidKind }) end
    end
    return carried
end

function TPD.ages()
    local carried = carriedMilk()
    if #carried == 0 then return say("You carry no milk or kefir.") end
    for _, milk in ipairs(carried) do
        local item, fluidAge, fluidKind = milk.item, milk.fluidAge, milk.fluidKind
        local fluid = item:getFluidContainer():getPrimaryFluid()
        if not fluidAge then
            say(string.format("%s: %s, no age (sealed store milk, or milk going off is switched off)", item:getDisplayName(),
                fluid and fluid:getFluidTypeString() or "?"))
        else
            local left = FluidAgeing.hoursLeft(fluidAge, fluidKind)
            local frost = fluidKind == M.KEFIR_KIND and ", " .. frostText(M.keepKefirFrost(item)) or ""
            say(string.format("%s: %s, %s%s, age %.1f h at 20 C, next stage in %s h at 20 C, %s%s", item:getDisplayName(),
                fluid and fluid:getFluidTypeString() or "?", FluidAgeing.stage(fluidAge, fluidKind), FluidAgeing.inState(fluidAge, M.SCALDED_STATE) and " (scalded)" or "",
                fluidAge.age, left and string.format("%.1f", left) or "never", tostring(fluidAge.place), frost))
        end
    end
end

function TPD.sour(hours)
    hours = hours or M.MILK_TURN_HOURS
    local count = 0
    for _, milk in ipairs(carriedMilk()) do
        if milk.fluidAge then
            milk.fluidAge.age = milk.fluidAge.age + hours
            FluidAgeing.apply(milk.item:getFluidContainer(), milk.fluidAge, milk.fluidKind)
            count = count + 1
        end
    end
    say(string.format("Aged %d container(s) of milk or kefir by %.1f hours. TPD.ages() to see them.", count, hours))
end

-- What makes a station's tile block: the object's class, its sprite's flags and the square's, within 3 tiles.
local TILES_RADIUS = 3

-- Butter

-- Butter carried, and in containers (a fridge, a freezer, a crate) within TP Core's PlaceKeepingUI.REACH tiles.
local function nearbyButter()
    return PlaceKeepingUI.near(M.BUTTER_DAYS)
end

function TPD.butter()
    if not M.butterByPlace() then say("Butter keeping by place is off in the sandbox.") end
    local butter = nearbyButter()
    if #butter == 0 then return say("No Butter or Salted Butter on you or within " .. PlaceKeepingUI.REACH .. " tiles.") end
    for _, item in ipairs(butter) do say(M.BUTTER_KEEPER.describe(item)) end
end

function TPD.rancid(days)
    days = days or 10
    local butter = nearbyButter()
    for _, item in ipairs(butter) do M.BUTTER_KEEPER.age(item, days) end
    say(string.format("Kept %d butter for %d days at their places. TPD.butter() to see them.", #butter, days))
end

-- Kefir grains

local GRAIN_TYPES = { [M.GRAIN] = true, [M.GRAIN_DRYING] = true }

function TPD.grains()
    local found = PlaceKeepingUI.near(GRAIN_TYPES)
    if #found == 0 then return say("No Kefir Grains or grains on a cloth on you or within " .. PlaceKeepingUI.REACH .. " tiles.") end
    local now, ledger = getGameTime():getWorldAgeHours(), M.getLedger()
    for _, item in ipairs(found) do
        if item:getFullType() == M.GRAIN then
            local grain = M.keepGrain(item, now)
            local clock = grain.clock
            say(string.format("%s: %s, starved %.1f h at 20 C (Hungry at %d, dead at %d), in %s, %s", item:getDisplayName(),
                grain.grainState, clock and clock.starve.age or 0, M.GRAIN_HUNGRY_HOURS, M.GRAIN_DEAD_HOURS,
                tostring(clock and clock.starve.place), frostText(item:getModData()[M.FROST_KEY])))
        else
            local drying = M.keepDrying(item, now)
            if drying then
                local left = M.dryingHoursLeft(drying, M.placeTemperature(ledger, drying.dry.place), drying.dry.place)
                say(string.format("%s: %d grains, dried %.1f of %d h, %s h left in %s", item:getDisplayName(), drying.count,
                    drying.dry.age, M.GRAIN_DRY_HOURS, left and string.format("%.1f", left) or "never", tostring(drying.dry.place)))
            end
        end
    end
end

function TPD.starve(hours)
    hours = hours or M.GRAIN_HUNGRY_HOURS
    local found, now = PlaceKeepingUI.near(GRAIN_TYPES), getGameTime():getWorldAgeHours()
    for _, item in ipairs(found) do
        if item:getFullType() == M.GRAIN then
            local grain = M.keepGrain(item, now)
            if grain.clock then
                grain.clock.starve.age = grain.clock.starve.age + hours
                M.keepGrain(item, now)
            end
        else
            local drying = M.keepDrying(item, now)
            if drying then
                drying.dry.age = drying.dry.age + hours
                M.keepDrying(item, now)
            end
        end
    end
    say(string.format("Starved or dried %d item(s) by %.1f hours. TPD.grains() to see them.", #found, hours))
end

-- Frost
-- Hours of frost added to a record by hand, as if it had frozen that long: true if that froze it through.
local function addFrost(record, hours)
    if not record then return false end
    record.age = record.age + hours
    return Frost.frozenThrough(record, hours)
end

-- Freezes for hours, the sandbox's Frost harms aside: live kefir grains (loose, wet on a Drying Cloth, in a kefir pot),
-- the kefir you carry and in kefir pots, and the yogurts and starters on you and within PlaceKeepingUI.REACH tiles.
-- Each counts the hours on its own frost record, so 6 freezes anything through.
function TPD.frost(hours)
    hours = hours or Frost.THROUGH_HOURS
    local now, count = getGameTime():getWorldAgeHours(), 0
    for _, item in ipairs(PlaceKeepingUI.near({ [M.GRAIN] = true })) do
        local grain = M.keepGrain(item, now)
        if addFrost(item:getModData()[M.FROST_KEY], hours) then
            M.frostGrain(grain, now)
            M.nameGrain(item, grain)
        end
        count = count + 1
    end
    for _, item in ipairs(PlaceKeepingUI.near(M.FROST_FOODS)) do
        local record = M.keepFrost(item, now)
        if record then
            addFrost(record, hours)
            M.frostFood(item, record, hours)
            count = count + 1
        end
    end
    for _, milk in ipairs(carriedMilk()) do
        if milk.fluidKind == M.KEFIR_KIND and addFrost(M.keepKefirFrost(milk.item, now), hours) then
            M.frostKefir(milk.item, milk.fluidAge, milk.fluidKind)
        end
        if milk.fluidKind == M.KEFIR_KIND then count = count + 1 end
    end
    for _, station in ipairs(pots()) do
        local batch = TraditionalPreservationDairyWorld.updateIncubator(station, now)
        if addFrost(batch.grainFrost, hours) then M.frostPotGrains(batch) end
        if addFrost(batch.kefirFrost, hours) and batch.kefirAge then M.separateKefir(batch.kefirAge) end
        TraditionalPreservationDairyWorld.refresh(station)
    end
    local cloths = Station.near(getPlayer():getSquare(), PlaceKeepingUI.REACH, DryingCloth.isCloth)
    for _, cloth in ipairs(cloths) do
        for _, lot in ipairs((DryingCloth.update(cloth, now)).lots) do
            if lot.kind == M.GRAINS_ON_CLOTH.name and DryingCloth.state(lot) == "wet" and lot.data then
                if addFrost(lot.data.frost, hours) then lot.data.hungry = true end
            end
        end
    end
    say(string.format("Froze %d item(s), %d Culturing Pot(s) and %d Drying Cloth(s) for %s hours. TPD.grains(), TPD.ages(), TPD.pots() to see them.",
        count, #pots(), #cloths, tostring(hours)))
end

function TPD.tiles()
    local stations = Station.near(getPlayer():getSquare(), TILES_RADIUS, function(isoObject)
        return M.stationKind(isoObject) ~= nil or M.hasKettle(isoObject)
    end)
    for _, station in ipairs(stations) do
        local square = station:getSquare()
        local props, squareProps = station:getSprite():getProperties(), square:getProperties()
        local attached = station:getAttachedAnimSprite()
        local blocks = instanceof(station, "IsoThumpable") and string.format(" blockAll %s passThrough %s",
            tostring(station:isBlockAllTheSquare()), tostring(station:isCanPassThrough())) or ""
        say(string.format("%d,%d %s%s %s: sprite solid %s solidtrans %s; square solid %s solidtrans %s; attached %d",
            square:getX(), square:getY(), station:getClass():getSimpleName(), blocks, station:getSprite():getName(),
            tostring(props:has(IsoFlagType.solid)), tostring(props:has(IsoFlagType.solidtrans)),
            tostring(squareProps:has(IsoFlagType.solid)), tostring(squareProps:has(IsoFlagType.solidtrans)),
            attached and attached:size() or 0))
    end
end

say("Debug commands loaded. Type TPD.help() in the Lua console.")

-- Cream rising (butter balance): each container of raw milk carried, and every loaded Setting Pan.
local function creamOwners()
    local owners = {}
    local items = getPlayer():getInventory():getAllEvalRecurse(function(item) return item:getFluidContainer() ~= nil end)
    for i = 0, items:size() - 1 do table.insert(owners, items:get(i)) end
    for _, pan in ipairs(TraditionalPreservationDairyWorld.stations("pan")) do table.insert(owners, pan) end
    return owners
end

local function ownerName(owner)
    if instanceof(owner, "InventoryItem") then return owner:getDisplayName() end
    return string.format("Setting Pan at %d,%d,%d", owner:getX(), owner:getY(), owner:getZ())
end

function TPD.cream()
    local now, count = getGameTime():getWorldAgeHours(), 0
    for _, owner in ipairs(creamOwners()) do
        local record, found = M.creamLook(owner, now)
        if record then
            count = count + 1
            local forecast = M.creamForecast(owner, now)
            say(string.format("%s: %.1f L, %s, %.1f of %d rising hours (%s%s), %s, cream %.2f L",
                ownerName(owner), record.litres, tostring(M.creamPlaceOf(owner) or record.place), M.creamCount(record),
                M.CREAM_HOURS, M.creamRisen(record) and "risen" or "rising", record.pan and ", pan" or ", deep",
                forecast and (forecast.frozen and "frozen: waiting" or string.format("%.0f h to go at %.2f an hour",
                    forecast.hoursLeft, forecast.rate)) or "?", (M.creamSplit(found, 1))))
        end
    end
    if count == 0 then say("No raw milk carried or in a loaded Setting Pan. Right-click a pan once to start tracking it.") end
end

-- hours: clock hours more at where each stands, the milk ageing those hours there too (it may sour first, as it would
-- waiting); none: straight to risen, the milk's age left alone.
function TPD.rise(hours)
    local now, ledger, count = getGameTime():getWorldAgeHours(), M.getLedger(), 0
    for _, owner in ipairs(creamOwners()) do
        local record = M.creamLook(owner, now)
        if record then
            if hours then
                local keeping = FluidAgeing.forecast(owner, now)
                local fluidAge, fluidKind = FluidAgeing.look(owner, now)
                if keeping and keeping.rate and fluidAge and fluidKind then
                    fluidAge.age = fluidAge.age + hours * keeping.rate
                    FluidAgeing.apply(owner:getFluidContainer(), fluidAge, fluidKind)
                end
                local place = M.creamPlaceOf(owner) or record.place
                local celsius = place == FluidAgeing.FRIDGE and FluidAgeing.FRIDGE_C or M.placeTemperature(ledger, place)
                record.hours = record.hours + hours * M.creamRiseRate(celsius)
                record.work = record.work + hours * M.deepRiseRate(celsius)
            else
                record.hours = math.max(record.hours, M.CREAM_HOURS)
                record.work = math.max(record.work, M.CREAM_HOURS)
            end
            count = count + 1
            if not instanceof(owner, "InventoryItem") then TraditionalPreservationDairyWorld.refresh(owner) end
        end
    end
    say(string.format("Cream %s in %d container(s) and pan(s). TPD.cream() to see them.",
        hours and ("rose " .. tostring(hours) .. " hours more") or "risen", count))
end

-- The stomachs drying on the frames: days at full speed at every place (their totals on the ledger), as perfect
-- drying weather; each hanging stomach catches up at its frame's next look.
function TPD.dry(days)
    days = days or 10
    local ledger = M.fillStomachLedger(M.getLedger())
    for _, place in ipairs(Weather.PLACES) do ledger["stomachDry" .. place] = ledger["stomachDry" .. place] + days * 24 end
    say(string.format("Added %g days of full-speed drying for the stomachs on the frames: usable at %d days, fully dry at %d.",
        days, M.USABLE_HOURS / 24, M.FULL_HOURS / 24))
end

-- Liquid rennet (TraditionalPreservationDairyRennet)

local function carriedRennet()
    local found, now = {}, getGameTime():getWorldAgeHours()
    local items = getPlayer():getInventory():getAllEvalRecurse(function(item) return item:getFluidContainer() ~= nil end)
    for i = 0, items:size() - 1 do
        local item = items:get(i)
        M.steepLook(item, now)
        FluidAgeing.look(item, now)
        if M.rennetForecast(item, now) then table.insert(found, item) end
    end
    return found
end

function TPD.rennet()
    local found = carriedRennet()
    if #found == 0 then return say("You carry no steeping or liquid rennet.") end
    for _, item in ipairs(found) do
        local forecast = M.rennetForecast(item)
        local litres = item:getFluidContainer():getAmount()
        if forecast.steeping then
            local record = item:getModData()[M.STEEP_KEY]
            say(string.format("%s: %.2f L steeping, %d slice(s), %.1f of %d h soaked, %s, about %.0f%% strength, at %s",
                item:getDisplayName(), litres, forecast.slices, record.work, M.STEEP_HOURS,
                forecast.frozen and "frozen" or string.format("%.1f h to go here", forecast.hoursLeft),
                forecast.strength * 100, tostring(record.place)))
        else
            local fluidAge = item:getModData()[FluidAgeing.KEY]
            say(string.format("%s: %.2f L, strength %.0f%%, %.0f ml a full vat, age %.0f h at 10 C (spent at %.0f), half-life here %s, at %s",
                item:getDisplayName(), litres, forecast.strength * 100, forecast.doseMl, fluidAge and fluidAge.age or 0,
                M.SPENT_HOURS, forecast.halfDays and string.format("%.0f days", forecast.halfDays) or "none",
                tostring(fluidAge and fluidAge.place)))
        end
    end
end

function TPD.soak(hours)
    hours = hours or M.STEEP_HOURS
    local count, now = 0, getGameTime():getWorldAgeHours()
    local items = getPlayer():getInventory():getAllEvalRecurse(function(item) return item:getFluidContainer() ~= nil end)
    for i = 0, items:size() - 1 do
        local item = items:get(i)
        local record = M.steepLook(item, now)
        if record then
            record.work = record.work + hours
            M.steepLook(item, now)
            count = count + 1
        end
    end
    say(string.format("Soaked %d container(s) %g hours more. TPD.rennet() to see them.", count, hours))
end

function TPD.fade(days)
    days = days or M.HALF_LIFE_HOURS / 24
    local count, now = 0, getGameTime():getWorldAgeHours()
    for _, item in ipairs(carriedRennet()) do
        local fluidAge, fluidKind = FluidAgeing.look(item, now)
        if fluidAge and fluidKind.process == M.RENNET_PROCESS then
            fluidAge.age = fluidAge.age + days * 24
            FluidAgeing.apply(item:getFluidContainer(), fluidAge, fluidKind)
            count = count + 1
        end
    end
    say(string.format("Aged %d container(s) of liquid rennet by %g days at 10 C. TPD.rennet() to see them.", count, days))
end
