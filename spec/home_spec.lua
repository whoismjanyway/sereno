-- Home screen: context rules, wording and layout on several devices.
local H = require("helper")
local test, eq, truthy = H.it, H.eq, H.truthy
local Theme = require("sereno/ui/theme")
local Context = require("sereno/home/context")
local Layout = require("sereno/home/layout")
local Presenter = require("sereno/home/presenter")

local BOOKS = {
    gatsby = { title = "The Great Gatsby", authors = { "F. Scott Fitzgerald" }, percent = 0.38, status = "reading", been_opened = true },
    pride = { title = "Pride and Prejudice", authors = { "Jane Austen" }, percent = 0.12, status = "reading", been_opened = true },
    done = { title = "Done Book", percent = 1, status = "complete", been_opened = true },
    held = { title = "On Hold", percent = 0.4, status = "abandoned", been_opened = true },
    frank = { title = "Frankenstein; or, The Modern Prometheus", authors = { "Mary Shelley" }, percent = 0, status = "new" },
    s1 = { title = "Saga 1", series = "Saga", series_index = 1, percent = 1, status = "complete", been_opened = true },
    s2 = { title = "Saga 2", series = "Saga", series_index = 2, percent = 0, status = "new" },
}
local METRICS = {
    gatsby = { words = 49153, pages = { print = 179, downloaded = 180 }, readability = { label = "fairly_easy" } },
    frank = { words = 78619, pages = { print = 268 } },
}

local function sources(history, new)
    return {
        history = function() return history end,
        book_info = function(f) return BOOKS[f] end,
        new_books = function() return new or {} end,
        metrics = function(f) return METRICS[f] end,
    }
end

local EVENING = { year = 2026, month = 11, day = 2, hour = 22, min = 5, wday = 2 }

H.describe("home context")

test("reading: the last book is the hero, with stable print pages and time left", function()
    local m = Context.build(sources({ "gatsby", "pride", "done", "held" }, { "frank" }), { now = EVENING })
    eq(m.state, "reading")
    eq(m.hero.file, "gatsby")
    eq(m.hero.page_total, 179)
    eq(m.hero.page_now, 68)
    eq(m.hero.minutes_left, math.ceil(49153 * 0.62 / 230))
    eq(m.shelf[1].file, "pride", "other books in progress come first")
    eq(m.shelf[1].reason, "in_progress")
    eq(m.shelf[2].file, "frank")
    eq(#m.shelf, 2, "finished and on-hold books stay off the shelf")
    eq(m.is_night, true)
    eq(m.part_of_day, "evening")
end)

test("the page method setting picks the downloaded count", function()
    local m = Context.build(sources({ "gatsby" }), { now = EVENING, page_method = "downloaded" })
    eq(m.hero.page_total, 180)
    eq(m.hero.page_method, "downloaded")
end)

test("finished: the next book in the series is up next", function()
    local m = Context.build(sources({ "s1" }, { "frank", "s2" }), { now = EVENING })
    eq(m.state, "finished")
    eq(m.shelf[1].file, "s2")
    eq(m.shelf[1].reason, "series")
    eq(m.up_next.file, "s2")
end)

test("start and empty", function()
    local m = Context.build(sources({}, { "frank" }), { now = EVENING })
    eq(m.state, "start")
    eq(m.hero.file, "frank")
    eq(Context.build(sources({}, {}), { now = EVENING }).state, "empty")
end)

test("missing files in history are skipped", function()
    local m = Context.build(sources({ "deleted.epub", "gatsby" }), { now = EVENING })
    eq(m.hero.file, "gatsby")
end)

test("durations", function()
    eq(Context.formatDuration(0), "under a minute")
    eq(Context.formatDuration(45), "45 min")
    eq(Context.formatDuration(133), "2 h 13 min")
    eq(Context.formatDuration(600), "10 h")
end)

H.describe("home wording")

local function identity(s) return s end

test("reading copy", function()
    local m = Context.build(sources({ "gatsby", "pride" }, { "frank" }), { now = EVENING })
    local copy = Presenter.present(m, identity, { time = "22:05", battery = 81 })
    eq(copy.status_left, "Monday, 2 November")
    eq(copy.status_right, "22:05 · 81%")
    eq(copy.hero_label, "Continue reading")
    eq(m.hero.progress_line, "Page 68 of 179 · 38%")
    eq(m.hero.time_line, "About 2 h 13 min left")
    eq(m.hero.detail_line, "Fairly easy read · 49,153 words")
    eq(m.shelf[1].shelf_meta, "12%")
    eq(m.shelf[2].shelf_meta, "268 pages")
    eq(m.shelf[2].short_title, "Frankenstein")
end)

test("finished copy points at the next book", function()
    local m = Context.build(sources({ "s1" }, { "s2" }), { now = EVENING })
    Presenter.present(m, identity, {})
    eq(m.hero.time_line, "Next: Saga 2")
    eq(m.shelf[1].shelf_meta, "Next in series")
end)

test("translations and separators are applied", function()
    local es = { ["Continue reading"] = "Seguir leyendo", ["Page %1 of %2 · %3%"] = "Página %1 de %2 · %3 %",
        Monday = "lunes", November = "noviembre", ["%1, %2 %3"] = "%1, %2 de %3" }
    METRICS.gatsby.pages.print = 1790
    local m = Context.build(sources({ "gatsby" }), { now = EVENING })
    local copy = Presenter.present(m, function(s) return es[s] or s end, {}, ".")
    METRICS.gatsby.pages.print = 179
    eq(copy.hero_label, "Seguir leyendo")
    eq(copy.status_left, "lunes, 2 de noviembre")
    eq(m.hero.progress_line, "Página 680 de 1.790 · 38 %")
end)

test("thousands separator", function()
    eq(Presenter.thousands(1234567, ","), "1,234,567")
    eq(Presenter.thousands(999, ","), "999")
end)

H.describe("home layout")

local DEVICES = {
    { width = 600, height = 800, dpi = 167 },
    { width = 758, height = 1024, dpi = 212 },
    { width = 1072, height = 1448, dpi = 300 },
    { width = 1236, height = 1648, dpi = 300 },
    { width = 1860, height = 2480, dpi = 300 },
    { width = 1648, height = 1236, dpi = 300 },
    { width = 800, height = 600, dpi = 167 },
}

local CASES = {
    reading = { { "gatsby", "pride" }, { "frank", "s2" } },
    finished = { { "done" }, { "frank", "s2" } },
    start = { {}, { "frank", "s2" } },
    empty = { {}, {} },
}

local Dashboard = require("sereno/home/dashboard")

local function home(t, history, new, goal, to_read)
    local src = sources(history, new)
    if to_read then src.to_read = function() return to_read end end
    local m = Context.build(src, { now = EVENING })
    m.goal = goal
    local copy = Presenter.present(m, identity, { time = "1:15", battery = 81 })
    return Dashboard.layout(t, m, copy), copy, m
end

local GOALS = {
    { "no goal", nil },
    { "goal", { today_secs = 720, goal_mins = 30, streak = 4 } },
    { "goal met", { today_secs = 5400, goal_mins = 30, streak = 1 } },
}

local SCREENS = {}
for _i, d in ipairs(DEVICES) do SCREENS[#SCREENS + 1] = d end
-- landscape (#12)
SCREENS[#SCREENS + 1] = { width = 1448, height = 1072, dpi = 300 }
SCREENS[#SCREENS + 1] = { width = 800, height = 600, dpi = 167 }

for _i, d in ipairs(SCREENS) do
    for state, case in pairs(CASES) do
        for _k, g in ipairs(GOALS) do
            test(string.format("%dx%d @%d %s, %s: the home screen fits, nothing overlaps", d.width, d.height, d.dpi, state, g[1]), function()
                local t = Theme.new(d)
                local nodes = home(t, case[1], case[2], g[2])
                local problems = Layout.check(t, nodes)
                eq(#problems, 0, table.concat(problems, "; "))
                local ids = {}
                for _j, n in ipairs(nodes) do ids[n.id or ""] = n end
                truthy(ids.status_right and ids.nav_home and ids.nav_library and ids.nav_stats and ids.nav_search, "header and 4 tabs")
                if state ~= "empty" then truthy(ids.hero_cover and ids.hero_title and ids.hero_tap, "the book") end
                if state == "reading" then truthy(ids.shelf_cover_1, "the shelf") end
                if g[2] then truthy(ids.today_line and ids.today_bar, "today") end
                for _j, n in ipairs(nodes) do
                    if n.kind ~= "tap" and n.y and n.h then
                        truthy(n.y + n.h <= t.height and n.x + n.w <= t.width + 1, n.id .. " on screen")
                    end
                end
            end)
        end
    end
end

test("every tap target on the home screen has an action and is touch-sized", function()
    local t = Theme.new(DEVICES[1])
    local nodes = home(t, { "gatsby", "pride" }, { "frank" }, GOALS[2][2])
    local targets = {}
    for _j, n in ipairs(nodes) do
        if n.kind == "tap" then
            truthy(n.action and n.action.type, "action")
            truthy(n.h >= t.touch * 0.99 and n.w >= t.touch * 0.99, n.id .. " size")
            targets[n.action.target or n.action.type] = true
        end
    end
    for _j, k in ipairs({ "open", "library", "goal", "stats", "search", "controls", "home" }) do
        truthy(targets[k], k .. " reachable")
    end
end)

test("the home screen says what's there", function()
    local t = Theme.new(DEVICES[3])
    local nodes = home(t, { "gatsby" }, { "frank" }, GOALS[2][2])
    local texts = {}
    for _j, n in ipairs(nodes) do if n.kind == "text" then texts[n.id] = n.text end end
    eq(texts.hero_label, "CONTINUE READING")
    eq(texts.hero_title, "The Great Gatsby")
    eq(texts.today_line, "12 of 30 min · 4 days in a row")
    truthy(texts.shelf_title_1, "a shelf")
    local met = home(t, {}, {}, GOALS[3][2])
    for _j, n in ipairs(met) do
        if n.id == "today_line" then eq(n.text, "Goal reached") end
        if n.id == "today_bar" then eq(n.fraction, 1, "the bar stops full") end
    end
    local empty = home(t, {}, {}, nil)
    local e = {}
    for _j, n in ipairs(empty) do if n.kind == "text" then e[n.id] = n.text end end
    eq(e.empty_title, "Your library is empty")
end)

test("D-pad: every tap target on every screen can be reached (#11)", function()
    local Focus = require("sereno/ui/focus")
    local function reach(nodes, name)
        local targets = Focus.targets(nodes)
        local seen, queue = { [1] = true }, { 1 }
        while #queue > 0 do
            local i = table.remove(queue, 1)
            for _k, dir in ipairs({ "up", "down", "left", "right" }) do
                local j = Focus.move(targets, i, dir)
                if j and not seen[j] then seen[j] = true queue[#queue + 1] = j end
            end
        end
        for i, n in ipairs(targets) do truthy(seen[i], name .. ": " .. (n.id or "?") .. " reachable") end
    end
    for _i, d in ipairs(SCREENS) do
        for state, case in pairs(CASES) do
            reach(home(Theme.new(d), case[1], case[2], GOALS[2][2]), d.width .. "x" .. d.height .. " " .. state)
        end
    end
    local targets = Focus.targets({ { kind = "tap", id = "a", x = 0, y = 0, w = 10, h = 10, action = {} },
        { kind = "tap", id = "b", x = 20, y = 0, w = 10, h = 10, action = {} },
        { kind = "tap", id = "c", x = 0, y = 20, w = 10, h = 10, action = {} } })
    eq(targets[Focus.move(targets, 1, "right")].id, "b")
    eq(targets[Focus.move(targets, 1, "down")].id, "c")
    eq(Focus.move(targets, 1, "up"), 1, "nothing above: stays")
end)

test("a collection you pick fills the shelf before new books (#8)", function()
    local t = Theme.new(DEVICES[3])
    local _n, _c, m = home(t, { "gatsby" }, { "frank" }, nil, { "missing", "s2" })
    eq(m.shelf[1].file, "s2")
    eq(m.shelf[1].reason, "to_read")
end)

test("wrapping shortens instead of overflowing", function()
    local style = { size = 20, font = "NotoSans" }
    local lines = Layout.wrap("Alice’s Adventures in Wonderland", style, 110, 2)
    eq(#lines, 2)
    truthy(lines[2]:find("…$"), lines[2])
    eq(Layout.wrap("Supercalifragilistic", style, 60, 2)[1]:find("…$") ~= nil, true)
end)

test("a measuring function from the device replaces the estimate", function()
    local t = Theme.new(DEVICES[4])
    t.measure = function() return 7 end
    eq(Layout.estimateLines(t, "x", "body", 100, 3), 3)
end)
