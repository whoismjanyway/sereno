--[[--
Moving between tap targets with a D-pad, for e-readers without touch
(#11). Pure Lua: works on the same nodes the screens are laid out with.

Focus.targets(nodes)        -> the tap nodes, in reading order
Focus.move(targets, i, dir) -> the index of the nearest target that way
  dir: "up" | "down" | "left" | "right"
]]

local Focus = {}

local function center(n) return n.x + n.w / 2, n.y + n.h / 2 end

--- The tap targets, top to bottom then left to right; targets that cover others (a whole card) come once.
function Focus.targets(nodes)
    local list = {}
    for _i, n in ipairs(nodes) do
        if n.kind == "tap" and n.action and n.w > 0 and n.h > 0 then list[#list + 1] = n end
    end
    table.sort(list, function(a, b)
        local ay, by = math.floor(a.y), math.floor(b.y)
        if ay ~= by then return ay < by end
        return a.x < b.x
    end)
    return list
end

local DIRS = { up = { 0, -1 }, down = { 0, 1 }, left = { -1, 0 }, right = { 1, 0 } }

--[[--
The nearest target in a direction: it must lie that way (its centre past
the current one's), and the one with the smallest distance wins, where
distance across the direction counts double so moves stay in their row
or column.
]]
function Focus.move(targets, i, dir)
    local cur = targets[i]
    if not cur then return targets[1] and 1 or nil end
    local d = DIRS[dir]
    if not d then return i end
    local cx, cy = center(cur)
    local best, best_score
    for j, n in ipairs(targets) do
        if j ~= i then
            local nx, ny = center(n)
            local along = (nx - cx) * d[1] + (ny - cy) * d[2]
            local across = math.abs((nx - cx) * d[2]) + math.abs((ny - cy) * d[1])
            if along > 0 then
                local score = along + 2 * across
                if not best_score or score < best_score then best, best_score = j, score end
            end
        end
    end
    return best or i
end

--- The rectangle to draw around a focused target.
function Focus.ring(n, width)
    return { kind = "box", id = "focus_ring", x = n.x, y = n.y, w = n.w, h = n.h, border = "text", bw = width,
        radius = 0 }
end

return Focus
