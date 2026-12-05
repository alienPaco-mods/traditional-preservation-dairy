-- Cooling and setting times through the year, from forecasts read from the real game. It runs the mod's own
-- code (the ten-minute weather record, the hourly history, the pot's catch-up, the crock's ledger run), so it
-- doubles as a check that a change to that code keeps every number.
-- Run from the mod folder: luajit tools/season_report.lua [climate.csv]
-- Each line of the file: world month offset tempMin tempMean tempMax humMin humMean humMax rainy snowy
local H = dofile((os.getenv("TPCORE") or "../TraditionalPreservationCore") .. "/tests/harness.lua")
H.useModPaths()
H.installClock(0)
H.installModData()
Events = { OnInitGlobalModData = { Add = function() end }, OnInitWorld = { Add = function() end },
    OnTick = { Add = function() end }, OnGameBoot = { Add = function() end } }
dofile("42/media/lua/shared/TraditionalPreservationDairy.lua")
local M = TraditionalPreservationDairy

local MONTHS = { "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" }
-- An open roof reads the season's mean, as indoors does but for a room's winter lift (Weather.roomTemperature), so it
-- gets no column of its own. Grid is a room while the power grid is on (22 C, Weather.GRID_ROOM_C): it runs on a
-- ledger and history of its own with the grid on. Last, a lit fire under an open roof and in the open, which follow
-- the air (Fire.FIRE_LIFT).
-- The clamps (FV's) take only roots: no column.
local SKIPPED = { Covered = true, StrawClamp = true, EarthedClamp = true }
local PLACES = {}
for _, place in ipairs(M.PLACES) do
    if not SKIPPED[place] then table.insert(PLACES, place) end
    if place == "Sheltered" then table.insert(PLACES, "Grid") end
end
table.insert(PLACES, M.CAULDRON_PLAIN .. "Covered")
table.insert(PLACES, M.CAULDRON_PLAIN .. "Open")
local COLUMNS = "Indoors | Indoors, grid on | Aired room | Basement | By a fire | By banked embers | By a fire, under a roof | By a fire, in the open |"
local RULE = "|---|---|---|---|---|---|---|---|---|"
local STEPS_PER_HOUR = 6
local START_HOUR = 18   -- the evening milking, set overnight as it traditionally was
local POUR_C = 85
local KEFIR_MILK_C = 20   -- kefir milk goes in at room heat: only its place matters
local GIVE_UP_HOURS = 72
-- The long jobs: a salted stomach on a Drying Frame and a barrel of brined cheese, one started each month at each
-- place, looked at once an hour. A rainy day rains RAIN_HOURS from noon, as Fish & Meat's report has it.
local RAIN_HOURS = 6
local STOMACH_PLACES = { "Open", "Covered", "AiredRoom", "Sheltered", "Basement" }
local STOMACH_COLUMNS = "Open air | Under an open roof | Aired room | Indoors | Basement |"
local STOMACH_GIVE_UP_DAYS = 240
local CHEESE_PLACES = { "Covered", "AiredRoom", "Sheltered", "Basement" }
local CHEESE_COLUMNS = "Under an open roof | Aired room | Indoors | Basement |"
local CHEESE_GIVE_UP_DAYS = 360

local function readDays(path)
    local days = {}
    for line in io.lines(path) do
        local f = {}
        for field in line:gmatch("%S+") do table.insert(f, field) end
        -- Each month's forecast also holds the 10 days before it (offset below 0): skipped, so a month is 30 days.
        if #f >= 6 and tonumber(f[3]) >= 0 then
            table.insert(days, { world = tonumber(f[1]), offset = tonumber(f[3]), month = tonumber(f[2]), low = tonumber(f[4]), mean = tonumber(f[5]), high = tonumber(f[6]),
                humidity = tonumber(f[8]), rainy = f[10] == "true" })
        end
    end
    return days
end

-- The day's weather, coldest before dawn and warmest mid-afternoon.
local function temperatureAt(day, hour)
    local swing = math.cos((hour - 15) / 24 * 2 * math.pi)
    return swing >= 0 and day.mean + (day.high - day.mean) * swing or day.mean + (day.mean - day.low) * swing
end

-- The first sampled world's calendar year, settled (Weather.settledMeans).
local function settle(days)
    local year = {}
    for _, day in ipairs(days) do
        if day.world == days[1].world then table.insert(year, day) end
    end
    return require("TraditionalPreservationCore/Weather").settledMeans(year)
end

local days = readDays(arg[1] or "tools/climate_year.csv")
local ledger, history = M.getLedger(), M.getHistory()
local gridLedger, gridHistory = M.newLedger(0), {}
gridLedger.gridOn = true
-- The ledgers start as a long-running save's would on 1 January.
ledger.seasonTemperature, ledger.groundTemperature = settle(days)(days[1].month, days[1].offset)
gridLedger.seasonTemperature, gridLedger.groundTemperature = ledger.seasonTemperature, ledger.groundTemperature

-- The station's place, ledger and history for a column.
local function whereFor(place)
    if place == "Grid" then return "Sheltered", gridLedger, gridHistory end
    return place, ledger, history
end

-- Per month and place: a full 5 L pot and a 1 L pot with a starter, a 5 L pot with none (how long until
-- it is too cold for one), a crock fed as soon as it asks, and a 5 L kefir pot with live grains at the full ratio. All start on the first of the month at
-- START_HOUR and are brought up to date every ten minutes, the same way an unloaded station catches up.
local runs = {}
local function startRuns(month)
    for _, place in ipairs(PLACES) do
        local where, runLedger, runHistory = whereFor(place)
        local function pot(kind, ml, starter)
            local batch = {}
            M.addMilk(batch, ml, POUR_C, H.hours)
            batch.starter = starter
            table.insert(runs, { kind = kind, place = place, where = where, ledger = runLedger, history = runHistory,
                month = month, start = H.hours, batch = batch })
        end
        pot("full", 5000, "Yogurt")
        pot("small", 1000, "Yogurt")
        pot("bare", 5000, nil)
        local kefir, grains = {}, {}
        for i = 1, M.grainsFor(5000) do grains[i] = M.newGrain(M.GRAIN_LIVE, H.hours) end
        M.addGrains(kefir, grains, runLedger)
        M.addKefirMilk(kefir, 5000, KEFIR_MILK_C, H.hours, "CowMilk", runLedger)
        table.insert(runs, { kind = "kefir", place = place, where = where, ledger = runLedger, history = runHistory,
            month = month, start = H.hours, batch = kefir })
        local crock = {}
        M.startCrock(crock, runLedger)
        table.insert(runs, { kind = "crock", place = place, where = where, ledger = runLedger, history = runHistory,
            month = month, start = H.hours, batch = crock })
    end
end

local results = {}
local function resultsOf(run)
    local key = run.month .. run.place .. run.kind
    results[key] = results[key] or {}
    return results[key]
end

local function updatePot(run)
    local batch = run.batch
    local was = M.stage(batch)
    M.catchUp(batch, H.hours, run.where, run.history, run.ledger)
    local now, r = M.stage(batch), resultsOf(run)
    local since = H.hours - run.start
    if batch.wrapHour then r.wrap = batch.wrapHour - run.start end
    if was == "Cooling" and now == "TooCold" then r.cold = since end
    if now == "Ready" and not r.ready then
        r.ready = batch.readyHour - run.start
        r.milkC = batch.tempC
        run.finished = true
    end
    if since >= GIVE_UP_HOURS then run.finished = true end
end

local function updateKefir(run)
    local batch = run.batch
    M.catchUp(batch, H.hours, run.where, run.history, run.ledger)
    local r = resultsOf(run)
    if batch.readyHour then
        r.ready = batch.readyHour - run.start
        r.grains = M.grainsAfter(batch)[M.GRAIN_LIVE]
        run.finished = true
    elseif H.hours - run.start >= GIVE_UP_HOURS then
        run.finished = true
    end
end

local function updateCrock(run)
    local crock = run.batch
    M.updateCrock(crock, run.ledger, run.where)
    if crock.stage == "Waiting" then
        resultsOf(run).cultivated = H.hours - run.start
        M.feedCrock(crock, run.ledger)
    elseif crock.stage == "Ready" then
        resultsOf(run).ready = H.hours - run.start
        run.finished = true
    end
end

-- The stomach is the Drying Frame's own kind (its update, as the rack calls it); the cheese counts the ledger's
-- ripening and too-warm hours as the barrel does.
local stomachKind
for _, kind in ipairs(require("TraditionalPreservationCore/Rack").kinds()) do
    if kind.id == M.DRY_KIND then stomachKind = kind end
end
local Weather = require("TraditionalPreservationCore/Weather")
local longRuns, longResults = {}, {}
local function startLongRuns(month)
    M.fillStomachLedger(ledger)
    for _, place in ipairs(STOMACH_PLACES) do
        local piece = { dried = 0, spoiled = 0, wet = 0, strength = 1, place = place, marks = {} }
        for _, process in ipairs(M.DRY_PROCESSES) do piece.marks[process] = Weather.mark({}, ledger, process) end
        table.insert(longRuns, { kind = "stomach", month = month, place = place, start = H.hours, piece = piece })
    end
    for _, place in ipairs(CHEESE_PLACES) do
        table.insert(longRuns, { kind = "cheese", month = month, place = place, start = H.hours, ripen = 0, hot = 0,
            marks = Weather.mark({}, ledger, "cheeseRipen"), hotMarks = Weather.mark({}, ledger, "cheeseHot") })
    end
end

local function updateLongRun(run)
    local days = (H.hours - run.start) / 24
    local r = {}
    if run.kind == "stomach" then
        local piece = run.piece
        stomachKind.update(piece, run.place, H.hours, nil, ledger)
        local lost, rotten = M.stomachLost(piece)
        if rotten then r.rotten = days
        elseif piece.dried >= M.USABLE_HOURS and not run.usable then
            run.usable, run.usableLost = days, lost
        end
        if piece.dried >= M.FULL_HOURS then r.usable, r.lost, r.full, r.strength = run.usable, run.usableLost, days, piece.strength end
        if days >= STOMACH_GIVE_UP_DAYS then r.usable, r.lost, r.strength, r.gaveUp = run.usable, run.usableLost, piece.strength, true end
    else
        run.ripen = run.ripen + Weather.catchUp(run.marks, ledger, "cheeseRipen", run.place)
        run.hot = run.hot + Weather.catchUp(run.hotMarks, ledger, "cheeseHot", run.place)
        if run.hot >= M.CHEESE_HOT_HOURS then r.spoiled = days
        elseif run.ripen >= M.CHEESE_RIPEN_HOURS then r.ripe, r.hot = days, run.hot
        elseif days >= CHEESE_GIVE_UP_DAYS then r.gaveUp = true end
    end
    if next(r) then
        run.finished = true
        longResults[run.month .. run.place .. run.kind] = r
    end
end

local started = {}
for _, day in ipairs(days) do
    for hour = 0, 23 do
        if hour == START_HOUR and not started[day.month] then
            started[day.month] = true
            startRuns(day.month)
            startLongRuns(day.month)
        end
        for step = 1, STEPS_PER_HOUR do
            H.setHours(H.hours + 1 / STEPS_PER_HOUR)
            local temperature = temperatureAt(day, hour + step / STEPS_PER_HOUR)
            M.recordWeather(ledger, history, H.hours, temperature)
            M.recordWeather(gridLedger, gridHistory, H.hours, temperature)
            M.recordStomachWeather(ledger, H.hours, day.humidity, day.rainy and hour >= 12 and hour < 12 + RAIN_HOURS)
            for _, run in ipairs(runs) do
                if not run.finished then
                    if run.kind == "crock" then updateCrock(run)
                    elseif run.kind == "kefir" then updateKefir(run)
                    else updatePot(run) end
                end
            end
        end
        for _, run in ipairs(longRuns) do
            if not run.finished then updateLongRun(run) end
        end
    end
end

local function hoursText(hours)
    return hours and string.format("%.1f", hours) or "-"
end

local function get(month, place, kind, field)
    local r = results[month .. place .. kind]
    return r and r[field]
end

print(string.format("Culturing Pot: 5 L poured at %d C at %02d:00 on the first of the month, starter in.", POUR_C, START_HOUR))
print(string.format("Hours to cool to %d C (wrap on), then hours to set (%g h at the best temperature), and the", M.SET_C, M.INCUBATE_HOURS))
print(string.format("milk's temperature when it set. '-' means it hadn't set after %d hours.", GIVE_UP_HOURS))
print("")
print("| Month | Outdoors: cool / set / C | " .. COLUMNS)
print(RULE)
for month = 1, 12 do
    local cells = {}
    for _, place in ipairs(PLACES) do
        local wrap, ready = get(month, place, "full", "wrap"), get(month, place, "full", "ready")
        local milkC = get(month, place, "full", "milkC")
        table.insert(cells, string.format("%s / %s / %s", hoursText(wrap), hoursText(ready and wrap and ready - wrap),
            milkC and string.format("%.0f", milkC) or "-"))
    end
    print(string.format("| %s | %s |", MONTHS[month], table.concat(cells, " | ")))
end

print("")
print("Same, 1 L: total hours from pouring to set")
print("| Month | Outdoors | " .. COLUMNS)
print(RULE)
for month = 1, 12 do
    local cells = {}
    for _, place in ipairs(PLACES) do table.insert(cells, hoursText(get(month, place, "small", "ready"))) end
    print(string.format("| %s | %s |", MONTHS[month], table.concat(cells, " | ")))
end

print("")
print(string.format("No starter: hours after pouring 5 L until the milk is below %d C and must be reheated", M.STARTER_MIN_C))
print("| Month | Outdoors | " .. COLUMNS)
print(RULE)
for month = 1, 12 do
    local cells = {}
    for _, place in ipairs(PLACES) do table.insert(cells, hoursText(get(month, place, "bare", "cold"))) end
    print(string.format("| %s | %s |", MONTHS[month], table.concat(cells, " | ")))
end

print("")
print(string.format("Starter Culture Crock: hours to cultivate (%g at best), then total hours to starter, fed at once", M.CULTIVATE_HOURS))
print("| Month | Outdoors | " .. COLUMNS)
print(RULE)
for month = 1, 12 do
    local cells = {}
    for _, place in ipairs(PLACES) do
        table.insert(cells, string.format("%s / %s", hoursText(get(month, place, "crock", "cultivated")),
            hoursText(get(month, place, "crock", "ready"))))
    end
    print(string.format("| %s | %s |", MONTHS[month], table.concat(cells, " | ")))
end

print("")
print(string.format("Kefir: 5 L at %d C with %d live grains (the full ratio, %g h at best): hours to ready, then the",
    KEFIR_MILK_C, M.grainsFor(5000), M.KEFIR_HOURS))
print(string.format("live grains that come out. '-' means it wasn't ready after %d hours.", GIVE_UP_HOURS))
print("| Month | Outdoors | " .. COLUMNS)
print(RULE)
for month = 1, 12 do
    local cells = {}
    for _, place in ipairs(PLACES) do
        local ready = get(month, place, "kefir", "ready")
        table.insert(cells, ready and string.format("%s / %d", hoursText(ready), get(month, place, "kefir", "grains")) or "-")
    end
    print(string.format("| %s | %s |", MONTHS[month], table.concat(cells, " | ")))
end

print("")
print(string.format("Salted stomach hung on a Drying Frame on the first of the month: days until usable (%d days at full speed),",
    M.USABLE_HOURS / 24))
print(string.format("days until fully dry (%d), the share of its keeping lost by then, and its rennet strength kept if under 100%%.", M.FULL_HOURS / 24))
print(string.format("'rots N' means flies, rain or a muggy season spoiled it on day N; '-' not usable after %d days.", STOMACH_GIVE_UP_DAYS))
print("| Month | " .. STOMACH_COLUMNS)
print("|---|---|---|---|---|---|")
for month = 1, 12 do
    local cells = {}
    for _, place in ipairs(STOMACH_PLACES) do
        local r = longResults[month .. place .. "stomach"] or {}
        local cell
        if r.rotten then cell = string.format("rots %.0f", r.rotten)
        elseif not r.usable then cell = "-"
        else
            cell = string.format("%.0f / %s", r.usable, r.full and string.format("%.0f", r.full) or "-")
            if (r.lost or 0) >= 0.005 then cell = cell .. string.format(", %.0f%% lost", r.lost * 100) end
            if (r.strength or 1) < 0.995 then cell = cell .. string.format(", strength %.0f%%", r.strength * 100) end
        end
        table.insert(cells, cell)
    end
    print(string.format("| %s | %s |", MONTHS[month], table.concat(cells, " | ")))
end

print("")
print(string.format("Brined cheese salted and sealed on the first of the month, right brine, no old brine: days until ripe (%d at 12 C)",
    M.CHEESE_RIPEN_HOURS / 24))
print(string.format("and the hours above %d C by then (%d spoil the barrel). 'spoils N': too warm on day N; '-' not ripe after %d days.",
    M.CHEESE_HOT_C, M.CHEESE_HOT_HOURS, CHEESE_GIVE_UP_DAYS))
print("| Month | " .. CHEESE_COLUMNS)
print("|---|---|---|---|---|")
for month = 1, 12 do
    local cells = {}
    for _, place in ipairs(CHEESE_PLACES) do
        local r = longResults[month .. place .. "cheese"] or {}
        local cell = "-"
        if r.spoiled then cell = string.format("spoils %.0f", r.spoiled)
        elseif r.ripe then cell = string.format("%.0f / %.0f h", r.ripe, r.hot) end
        table.insert(cells, cell)
    end
    print(string.format("| %s | %s |", MONTHS[month], table.concat(cells, " | ")))
end

print("")
print("Ledger at the end")
local keys = {}
for key in pairs(ledger) do table.insert(keys, key) end
table.sort(keys)
for _, key in ipairs(keys) do print(string.format("%-20s %.9f", key, ledger[key])) end
