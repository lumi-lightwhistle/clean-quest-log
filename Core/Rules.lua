-- Clean Quest Log: the shared pure helpers every area uses: numbers and text (Fmt, Pct, Band, GoalName, DifficultyRGB)
-- and geometry (RoundPath, Stripe).
-- This file creates ns.Logic, the one rules table: each area's rules file adds its section to it (UI/List/ListRules,
-- UI/Page/PageRules, UI/Footer/XPRules, Data/ChainRules).
local _, ns = ...
local Logic = {}
ns.Logic = Logic

local floor, abs = math.floor, math.abs
local format, tostring = string.format, tostring

------------------------------------------------------------------------------------------------------------------------
-- Numbers and text
------------------------------------------------------------------------------------------------------------------------
-- "73,510" (the mock's toLocaleString('en-US') for whole numbers).
function Logic.Fmt(n)
	n = tonumber(n) or 0
	local neg = n < 0
	local s = tostring(floor(abs(n) + 0.5))
	local k
	repeat
		s, k = s:gsub("^(%d+)(%d%d%d)", "%1,%2")
	until k == 0
	return neg and ("-" .. s) or s
end

-- "4.2%" (the mock's pc(): one decimal).
function Logic.Pct(v)
	return format("%.1f%%", (tonumber(v) or 0) * 100)
end

-- Bitwise AND of two non-negative whole numbers, taken mod 2^32 as the game's bit.band does (pure Lua, so it also
-- runs where the bit library is missing).
function Logic.Band(a, b)
	a, b = floor(a) % 4294967296, floor(b) % 4294967296
	local out, bit = 0, 1
	while a > 0 and b > 0 do
		if a % 2 == 1 and b % 2 == 1 then
			out = out + bit
		end
		a, b, bit = floor(a / 2), floor(b / 2), bit * 2
	end
	return out
end

-- An objective line as the game gives it ("Claws of the Great Bear: 0/1" or "0/1 Claws of the Great Bear") without
-- its count.
function Logic.GoalName(text)
	text = tostring(text or "")
	local name = text:gsub("^%s*%d+%s*/%s*%d+%s*", ""):gsub("%s*:?%s*%d+%s*/%s*%d+%s*$", "")
	name = name:gsub("%s*%(%s*[Cc]omplete%s*%)%s*$", "")
	return name
end

-- The game's quest difficulty colour when GetQuestDifficultyColor is missing: the mock's stand-in thresholds (col()).
function Logic.DifficultyRGB(level, playerLevel)
	local d = (level or 0) - (playerLevel or 0)
	if d >= 5 then
		return 1, 0.098, 0.098
	elseif d >= 3 then
		return 1, 0.502, 0.251
	elseif d >= -2 then
		return 1, 0.82, 0
	elseif d >= -12 then
		return 0.251, 0.753, 0.251
	end
	return 0.502, 0.502, 0.502
end


------------------------------------------------------------------------------------------------------------------------
-- Geometry
------------------------------------------------------------------------------------------------------------------------
-- A polygon with its corners rounded, as a polyline: pts = { { x, y, r }, ... } in order, each corner an arc of
-- radius r (r 0 or nil: sharp), shrunk so it takes at most half of either edge; arcs in chords of at most `step`
-- radians. Closed (the last point is the first again) unless `open`, when the first and last points are its ends.
-- Returns { { x, y, s }, ... }, s each point's distance along the path, and the path's length. Any units, either way
-- round, convex or not.
function Logic.RoundPath(pts, step, open)
	local n, out = #pts, {}
	local sqrt, atan2, tan, cos, sin = math.sqrt, math.atan2, math.tan, math.cos, math.sin
	local function add(x, y)
		local last = out[#out]
		out[#out + 1] = { x = x, y = y, s = last and last.s + sqrt((x - last.x) ^ 2 + (y - last.y) ^ 2) or 0 }
	end
	for i = 1, n do
		local p, a, b = pts[i], pts[(i - 2) % n + 1], pts[i % n + 1]
		local ax, ay, bx, by = p[1] - a[1], p[2] - a[2], b[1] - p[1], b[2] - p[2]
		local la, lb = sqrt(ax * ax + ay * ay), sqrt(bx * bx + by * by)
		local turn = (la > 0 and lb > 0) and atan2(ax * by - ay * bx, ax * bx + ay * by) or 0 -- signed, radians
		local half = tan(abs(turn) / 2)
		if (p[3] or 0) <= 0 or abs(turn) < 1e-6 or (open and (i == 1 or i == n)) then
			add(p[1], p[2])
		else
			ax, ay = ax / la, ay / la
			local t = math.min(p[3] * half, la / 2, lb / 2) -- from the corner to where the arc meets each edge
			local r, side = t / half, turn > 0 and 1 or -1
			local sx, sy = p[1] - ax * t, p[2] - ay * t
			local cx, cy = sx - ay * r * side, sy + ax * r * side -- the centre, on the side it turns to
			local a0, k = atan2(sy - cy, sx - cx), math.max(1, math.ceil(abs(turn) / step))
			for j = 0, k do
				local ang = a0 + turn * j / k
				add(cx + r * cos(ang), cy + r * sin(ang))
			end
		end
	end
	if not open then
		add(out[1].x, out[1].y)
	end
	return out, out[#out].s
end

-- A stroke from A to B, `half` either side, drawn by an ordinary texture: the box round it (x, y down, w, h) and the
-- texture coordinates of the box's corners (UL, LL, UR, LR, as SetTexCoord's eight) that lay a tile along it: u runs
-- along the stroke, one per `per` units, starting at s0 at A; v across it, 0.5 on the line, the tile `T` units tall.
-- With the tile clamped across, only the stroke shows; any angle, any length (the client's lines drop short slanted
-- ones). Returns box, coords.
function Logic.Stripe(ax, ay, bx, by, half, T, per, s0)
	local dx, dy = bx - ax, by - ay
	local len = math.sqrt(dx * dx + dy * dy)
	dx, dy = dx / len, dy / len
	local nx, ny = -dy * half, dx * half
	local x0, x1 = math.min(ax + nx, ax - nx, bx + nx, bx - nx), math.max(ax + nx, ax - nx, bx + nx, bx - nx)
	local y0, y1 = math.min(ay + ny, ay - ny, by + ny, by - ny), math.max(ay + ny, ay - ny, by + ny, by - ny)
	local c = {}
	for _, p in ipairs({ { x0, y0 }, { x0, y1 }, { x1, y0 }, { x1, y1 } }) do
		local rx, ry = p[1] - ax, p[2] - ay
		c[#c + 1] = (s0 + rx * dx + ry * dy) / per
		c[#c + 1] = 0.5 + (rx * -dy + ry * dx) / T
	end
	return { x = x0, y = y0, w = x1 - x0, h = y1 - y0 }, c
end
