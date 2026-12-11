--[[--
The home screen. One look tells you what to read and how today is going:

  Good evening                                   8:29 · 82%
  Friday, 13 November
  ──────────────────────────────────────────────────────────
  CONTINUE READING
  [cover]   The Great Gatsby
            F. Scott Fitzgerald
            ▬▬▬▬▬▬▬──────────
            Page 68 of 179 · 38%
            About 2 h left
  ──────────────────────────────────────────────────────────
  TODAY   25 of 30 min · 6 days in a row        ▬▬▬▬▬▬▬──
  ──────────────────────────────────────────────────────────
  ON YOUR SHELF                                     See all ›
  [cover] [cover] [cover] [cover]
  ──────────────────────────────────────────────────────────
  Home        Library        Stats        Search

Tap the header for the quick controls, the book to open it, "Today" to set
your daily goal. Landscape puts the book on the left and the rest on the right.

Pure Lua: Dashboard.layout(t, model, copy) -> nodes

model: sereno/home/context's model (hero, shelf, state), plus
  goal = { today_secs, goal_mins, streak } from the reading statistics
]]

local Layout = require("sereno/home/layout")

local Dashboard = {}

local text = Layout.text

local function one(nodes, t, s)
    s.kind = "text"
    s.h = s.h or t.type[s.style].line
    s.max_lines = 1
    s.color = s.color or "text"
    s.align = s.align or "left"
    nodes[#nodes + 1] = s
    return s.y + s.h
end

local function tap(nodes, id, x, y, w, h, action)
    nodes[#nodes + 1] = { kind = "tap", id = id, x = x, y = y, w = w, h = h, action = action }
end

-- a section heading in small capitals, with an optional link on the right
local function label(nodes, t, id, s, x, y, w, link, action)
    local lw = link and Layout.textWidth(t, link, "caption") + t:space(1) or 0
    one(nodes, t, { id = id, x = x, y = y, w = w - lw, text = (s or ""):upper(), style = "micro_bold", color = "secondary" })
    if link then
        one(nodes, t, { id = id .. "_link", x = x + w - lw, y = y + t.type.micro.line - t.type.caption.line, w = lw,
            text = link, style = "caption", align = "right" })
        local tw = math.max(lw, t.touch * 2)
        tap(nodes, id .. "_link_tap", x + w - tw, y + t.type.micro.line - t.touch, tw, t.touch, action)
    end
    return y + t.type.micro.line + t:space(2)
end

local function rule(nodes, t, id, x, y, w)
    nodes[#nodes + 1] = { kind = "rule", id = id, x = x, y = y, w = w, h = t.hairline, color = "hairline" }
    return y + t.hairline
end

-- the book: cover on the left, what you need to know on the right
local function hero(nodes, t, model, copy, x, y, w, h)
    local book = model.hero
    if not book then
        y = text(nodes, t, { id = "empty_title", x = x, y = y, w = w, text = copy.empty_title or "", style = "title",
            max_lines = 2 })
        text(nodes, t, { id = "empty_body", x = x, y = y + t:space(1), w = w, text = copy.empty_body or "", style = "body",
            color = "secondary", max_lines = 3 })
        return
    end
    local y0 = y
    y = label(nodes, t, "hero_label", copy.hero_label, x, y, w)
    local room = y0 + h - y
    local cover_h = math.floor(room)
    local cover_w = math.floor(cover_h / 1.5)
    if cover_w > w * 0.4 then
        cover_w = math.floor(w * 0.4)
        cover_h = math.floor(cover_w * 1.5)
    end
    Layout.coverWithShadow(nodes, t, "hero_cover", x, y, cover_w, cover_h, book)
    local tx = x + cover_w + t:space(4)
    local tw = x + w - tx
    local bottom = y + room
    -- the title gets up to three lines when there is room for everything under it
    local under = t.type.caption.line * 4 + t:space(5)
    local lines = math.max(1, math.min(3, math.floor((room - under) / t.type.title.line)))
    lines = math.min(lines, Layout.estimateLines(t, book.title, "title", tw, lines))
    local ty = text(nodes, t, { id = "hero_title", x = tx, y = y, w = tw, text = book.title or "", style = "title",
        max_lines = lines })
    if book.authors and book.authors ~= "" and ty + t.type.caption.line <= bottom then
        ty = one(nodes, t, { id = "hero_author", x = tx, y = ty + t:space(1), w = tw, text = book.authors, style = "caption",
            color = "secondary" })
    end
    ty = ty + t:space(2)
    local bar_h = math.max(t.rule * 2, math.floor(t:mm(1)))
    if (book.percent or 0) > 0 and ty + bar_h <= bottom then
        nodes[#nodes + 1] = { kind = "bar", id = "hero_bar", x = tx, y = ty, w = tw, h = bar_h, fraction = book.percent }
        ty = ty + bar_h + t:space(2)
    end
    for _i, k in ipairs({ "progress_line", "time_line" }) do
        if book[k] and ty + t.type.caption.line <= bottom then
            ty = one(nodes, t, { id = "hero_" .. k, x = tx, y = ty, w = tw, text = book[k], style = "caption" })
        end
    end
    tap(nodes, "hero_tap", x, y0, w, h, { type = "open", file = book.file })
end

-- one line: today's minutes against the goal, the streak, and a short bar
local function today(nodes, t, model, copy, x, y, w)
    local g = model.goal
    if not g then return y end
    local h = math.max(t.touch, t.type.body.line + t:space(2))
    local cy = y + math.floor((h - t.type.body.line) / 2)
    local head = (copy.today or ""):upper()
    local lw = Layout.textWidth(t, head, "micro_bold") + t:space(3)
    one(nodes, t, { id = "today_label", x = x, y = cy + t.type.body.line - t.type.micro.line - t:space(1), w = lw,
        text = head, style = "micro_bold", color = "secondary" })
    -- the bar takes what the words leave, between 8 mm and a fifth of the width
    local words_w = Layout.textWidth(t, copy.today_line or "", "body")
    local bw = math.floor(math.max(t:mm(8), math.min(w * 0.2, w - lw - words_w - t:space(4))))
    one(nodes, t, { id = "today_line", x = x + lw, y = cy, w = w - lw - bw - t:space(3), text = copy.today_line or "",
        style = "body" })
    local mins = math.floor((g.today_secs or 0) / 60)
    local bar_h = math.max(t.rule * 2, math.floor(t:mm(1)))
    nodes[#nodes + 1] = { kind = "bar", id = "today_bar", x = x + w - bw, y = y + math.floor((h - bar_h) / 2), w = bw,
        h = bar_h, fraction = math.min(1, mins / math.max(1, g.goal_mins or 30)) }
    tap(nodes, "today_tap", x, y, w, h, { type = "goal" })
    return y + h
end

-- covers in a row (or a grid in landscape), titles under them
local function shelf(nodes, t, model, copy, x, y, w, bottom, cols, rows)
    local books = model.shelf or {}
    if #books == 0 then return end
    y = label(nodes, t, "shelf_label", copy.shelf_label, x, y, w, copy.see_all, { type = "nav", target = "library" })
    local gap = t:space(3)
    local cw = math.floor((w - (cols - 1) * gap) / cols)
    local caption = t.type.caption.line + t:space(1)
    local row_h = math.floor((bottom - y - (rows - 1) * gap) / rows)
    local ch = math.min(math.floor(cw * 1.5), row_h - caption)
    if ch < t.touch then return end
    local cover_w = math.min(cw, math.floor(ch / 1.5))
    for i = 1, math.min(#books, cols * rows) do
        local b = books[i]
        local col, row = (i - 1) % cols, math.floor((i - 1) / cols)
        local bx = x + col * (cw + gap)
        local by = y + row * (row_h + gap)
        local cx = bx + math.floor((cw - cover_w) / 2)
        Layout.coverWithShadow(nodes, t, "shelf_cover_" .. i, cx, by, cover_w, ch, b)
        one(nodes, t, { id = "shelf_title_" .. i, x = bx, y = by + ch + t:space(1), w = cw, text = b.short_title or b.title or "",
            style = "caption", align = "center" })
        tap(nodes, "shelf_tap_" .. i, bx, by, cw, ch + caption, { type = "open", file = b.file })
    end
end

function Dashboard.layout(t, model, copy)
    local nodes = {}
    local x, w = t.margin, t.content_width
    local y = Layout.header(nodes, t, copy, x, t:space(3), w, t.landscape) + t:space(2)
    -- the header opens the quick controls
    tap(nodes, "header_tap", 0, 0, t.width, math.max(t.touch, y), { type = "controls" })
    y = rule(nodes, t, "header_rule", x, y, w) + t:space(4)
    local nav_top = Layout.navBar(nodes, t, copy, t.height)
    local bottom = nav_top - t:space(3)

    if t.landscape then
        local lw = math.floor((w - t.gutter * 2) * 0.5)
        local rx, rw = x + lw + t.gutter * 2, w - lw - t.gutter * 2
        hero(nodes, t, model, copy, x, y, lw, bottom - y)
        local ry = y
        if model.goal then
            ry = today(nodes, t, model, copy, rx, y, rw)
            ry = rule(nodes, t, "today_rule", rx, ry + t:space(2), rw) + t:space(4)
        end
        shelf(nodes, t, model, copy, rx, ry, rw, bottom, 2, 2)
        return nodes
    end

    local room = bottom - y
    -- the book gets about 40% of the page, the shelf the rest
    -- small screens give the shelf a little more, so its covers stay readable
    local share = t.height_mm < 125 and 0.4 or 0.45
    local hero_h = model.hero and math.floor(room * share) or math.floor(room * 0.3)
    hero(nodes, t, model, copy, x, y, w, hero_h)
    y = rule(nodes, t, "hero_rule", x, y + hero_h + t:space(3), w)
    if model.goal then
        y = today(nodes, t, model, copy, x, y + t:space(1), w)
        y = rule(nodes, t, "today_rule", x, y + t:space(1), w)
    end
    -- a second row of covers when a tall screen has room for full-size covers in both
    local cols = t:mm(110) < w and 5 or 4
    local cw = (w - (cols - 1) * t:space(3)) / cols
    local need = 2 * (cw * 1.5 + t.type.caption.line + t:space(1)) + t:space(3) + t.type.micro.line + t:space(2)
    local rows = (bottom - y - t:space(4)) >= need and #(model.shelf or {}) > cols and 2 or 1
    shelf(nodes, t, model, copy, x, y + t:space(4), w, bottom, cols, rows)
    return nodes
end

return Dashboard
