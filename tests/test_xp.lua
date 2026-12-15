-- xp: the XP bar's rules (UI/Footer/XPRules.lua) and how the bar draws them.

-- The bar: Logic.XPBar / XPCentre against the numbers the mock's own bar5 gave for its presets
-- (..\CQL-session-prompts\10-xp-bar\site\xp.js, app.js; BW 771, rad 6), less the selected quest (the user, 14 Dec
-- 2026: the bar is earned + ready only), the feather join (..\CQL-session-prompts\xp-colour-swarm\v2\bar.js) and the
-- tooltip T1 (Logic.XPTip5) against dr.js.
----------------------------------------
local BW, RAD = 771, 6
local FW = 24 / 1.8 -- the feather join: 24 screen pixels at 1.8 a unit
local R22 = 3975 -- the four ready quests: 625 + 1,350 + 250 + 1,750 ("... and that note you found")
local PRESETS = { -- name, player, then the mock's c, r, R, N, levelUp
	{ "Now", { level = 22, xp = 5992, max = 27300 }, 169.2246153846154, 281.4856043956044, 3975, 4, false },
	{ "Near the end", { level = 22, xp = 21000, max = 27300 }, 593.0769230769231, 705.3379120879121, 3975, 4, false },
	{ "Ready to level", { level = 22, xp = 24000, max = 27300 }, 677.8021978021978, 771, 3975, 4, true },
	{ "Exactly enough", { level = 22, xp = 23325, max = 27300 }, 658.7390109890109, 771, 3975, 4, true },
	{ "Level 59", { level = 59, xp = 160000, max = 209800 }, 587.9885605338418, 765, 48350, 5, false },
}

T.test("XP bar: the mock's presets (bar5), earned + ready only", function()
	local Logic = T.Load().Logic
	for _, t in ipairs(PRESETS) do
		local name, p = t[1], t[2]
		local readyXP = p.level == 59 and 48350 or R22
		local readyN = p.level == 59 and 5 or 4
		local o = Logic.XPBar(p, readyXP, readyN, BW, RAD, FW)
		T.near(o.c, t[3], 1e-6, name .. " c")
		T.near(o.r, t[4], 1e-6, name .. " r")
		T.eq(o.R, t[5], name .. " R")
		T.eq(o.N, t[6], name .. " N")
		T.eq(o.levelUp, t[7], name .. " levelUp")
		T.eq(o.need, math.max(0, p.max - p.xp - readyXP), name .. " need")
		for _, gone in ipairs({ "mid", "selDone", "past", "ghostLevel", "ol" }) do
			T.eq(o[gone], nil, name .. ": no " .. gone .. " (the selected quest is not on the bar)")
		end
	end
	local cap = Logic.XPBar({ level = 60, xp = 0, max = 0, atMax = true }, R22, 4, BW, RAD, FW)
	T.eq(cap.capped, true, "Level 60")
	T.eq(cap.join, nil, "no join at the cap")
	T.same(Logic.XPCentre({ level = 60, xp = 0, max = 0 }, cap), { { "Maximum level", "max" } })
	T.eq(#Logic.XPTip5({ level = 60, xp = 0, max = 0 }, cap, {}, "ready"), 1, "the cap's tooltip: the level only")
	T.eq(Logic.XPBar({ level = 5, xp = 10, max = 0 }, 0, 0, BW, RAD, FW).capped, true, "max XP 0: capped")
end)

T.test("XP bar: the feather join, centred on the earned part's end, 24 px, clamped to 1.4 x the shorter part", function()
	local Logic = T.Load().Logic
	-- wide parts: the full 24 px (13.3 units), half each side of c
	local o = Logic.XPBar({ level = 22, xp = 5992, max = 27300 }, R22, 4, BW, RAD, FW)
	T.near(o.join.x0, o.c - FW / 2, 1e-9, "starts half the width before c")
	T.near(o.join.x1, o.c + FW / 2, 1e-9, "ends half the width after")
	-- a thin ready part (300 XP: 8.5 units): 1.4 x it, so the ready part keeps a solid end
	local p = { level = 22, xp = 5992, max = 27300 }
	o = Logic.XPBar(p, 300, 1, BW, RAD, FW)
	local w = 1.4 * (o.r - o.c)
	T.ok(w < FW, "clamped")
	T.near(o.join.x1 - o.join.x0, w, 1e-9, "1.4 x the ready part")
	T.ok(o.join.x1 < o.r, "the join ends inside the ready part")
	-- a thin earned part (200 XP): 1.4 x it, never past the bar's start
	o = Logic.XPBar({ level = 22, xp = 200, max = 27300 }, R22, 4, BW, RAD, FW)
	T.near(o.join.x1 - o.join.x0, 1.4 * o.c, 1e-9, "1.4 x the earned part")
	T.ok(o.join.x0 > 0, "inside the bar")
	-- no ready XP, no earned XP, or no width: no join
	T.eq(Logic.XPBar(p, 0, 0, BW, RAD, FW).join, nil, "nothing ready: no join")
	T.eq(Logic.XPBar({ level = 22, xp = 0, max = 27300 }, R22, 4, BW, RAD, FW).join, nil, "nothing earned: no join")
	T.eq(Logic.XPBar(p, R22, 4, BW, RAD).join, nil, "no width: no join")
	-- levelling: the join is still there (the Lua draws it green, like the ready part)
	o = Logic.XPBar({ level = 22, xp = 24000, max = 27300 }, R22, 4, BW, RAD, FW)
	T.eq(o.levelUp, true)
	T.near(o.join.x1 - o.join.x0, FW, 1e-9)
	T.same(Logic.XPJoin(10, 10, FW), nil)
end)

local QUESTS = { -- the four ready quests of R22, and one not ready
	{ id = 1, title = "Messenger to Westfall", xp = 250, ready = true },
	{ id = 2, title = "A Dark Threat Looms", xp = 1350, ready = true },
	{ id = 4, title = "... and that note you found", xp = 1750, ready = true },
	{ id = 5, title = "Business in Auberdine", xp = 625, ready = true },
	{ id = 6, title = "Alther's Mill", xp = 1650 },
}

-- A tooltip's lines as "kind|key|value|swatch|vcol|hi".
local function flat(lines)
	local got = {}
	for _, l in ipairs(lines) do
		got[#got + 1] = l.kind .. "|" .. (l.key or "") .. "|" .. (l.value or "") .. "|" .. (l.swatch or "") .. "|"
			.. (l.vcol or (l.dim and "dim" or "")) .. (l.hi and "|hi" or "")
	end
	return got
end

T.test("XP bar: T1, one tooltip lit by the part under the pointer (dr.js tipLines T1, no selected row)", function()
	local Logic = T.Load().Logic
	local p = { level = 22, xp = 5992, max = 27300 }
	local o = Logic.XPBar(p, R22, 4, BW, RAD, FW)
	local head = { "head|Level 22|5,992 / 27,300||", "bar||||" }
	local earned = "row|Earned|5,992|cur|"
	local ready = "row|Ready to turn in \194\183 4|+3,975|ready|ice"
	local tail = { "rule||||", "row|After turning in|9,967 \194\183 37%||dim", "row|Then to level 23|17,333||dim" }
	local function want(rows)
		local w = { head[1], head[2] }
		for _, r in ipairs(rows) do
			w[#w + 1] = r
		end
		for _, r in ipairs(tail) do
			w[#w + 1] = r
		end
		return w
	end
	T.same(flat(Logic.XPTip5(p, o, QUESTS, "cur")), want({ earned .. "|hi",
		"note|22% of level 22 \194\183 21,308 to go|||", ready }), "cur")
	T.same(flat(Logic.XPTip5(p, o, QUESTS, nil)), flat(Logic.XPTip5(p, o, QUESTS, "cur")), "nil = cur")
	T.same(flat(Logic.XPTip5(p, o, QUESTS, "ready")), want({ earned, ready .. "|hi",
		"sub|... and that note you found|+1,750||", "sub|A Dark Threat Looms|+1,350||",
		"sub|Business in Auberdine|+625||", "sub|Messenger to Westfall|+250||" }), "ready: its quests, largest first")
	-- the mini bar: earned and ready, as fractions of the level; nothing more
	local bar = Logic.XPTip5(p, o, QUESTS, "cur")[2].parts
	T.eq(#bar, 2, "two parts")
	T.near(bar[1][1], 5992 / 27300, 1e-9)
	T.eq(bar[1][2], "cur")
	T.near(bar[2][1], 3975 / 27300, 1e-9)
	T.eq(bar[2][2], "ready")
	-- the ready XP levels you: the green swatch, the mini bar's green, the level line
	p = { level = 22, xp = 24000, max = 27300 }
	o = Logic.XPBar(p, R22, 4, BW, RAD, FW)
	local tip = Logic.XPTip5(p, o, QUESTS, "ready")
	local got = flat(tip)
	T.eq(got[4], "row|Ready to turn in \194\183 4|+3,975|green|ice|hi")
	T.eq(got[#got], "green|Turn them in to reach level 23|||")
	T.eq(tip[2].parts[2][2], "green")
	T.near(tip[2].parts[2][1], 3300 / 27300, 1e-9, "the mini bar's ready part stops at the level")
	-- exactly enough: 23,325 + 3,975 = 27,300 levels you
	p = { level = 22, xp = 23325, max = 27300 }
	o = Logic.XPBar(p, R22, 4, BW, RAD, FW)
	T.eq(o.levelUp, true, "exactly the missing XP levels you")
	T.eq(o.need, 0)
	T.eq(Logic.XPTip5(p, o, nil, "ready")[4].value, "+3,975", "the bar tooltip's total")
end)

T.test("XP bar: centre text, just the numbers", function()
	local Logic = T.Load().Logic
	local p = { level = 22, xp = 22600, max = 27300 }
	T.same(Logic.XPCentre(p, Logic.XPBar(p, R22, 4, BW, RAD, FW)), { { "22,600 / 27,300", "white" } })
	p = { level = 22, xp = 24000, max = 27300 }
	T.same(Logic.XPCentre(p, Logic.XPBar(p, R22, 4, BW, RAD, FW)), { { "24,000 / 27,300", "white" } }, "levelling too")
	p = { level = 22, xp = 5992, max = 27300 }
	T.same(Logic.XPCentre(p, Logic.XPBar(p, 0, 0, BW, RAD, FW)), { { "5,992 / 27,300", "white" } }, "nothing ready")
end)

T.test("Logic.RoundPath: a closed loop, its corners arcs of the radius, shrunk to fit; sharp where asked", function()
	local ns = T.Load()
	local Logic = ns.Logic
	-- a 20 x 10 box, corners of radius 3: four straights of 14 and 4, and four quarter circles
	local path, len = Logic.RoundPath({ { 0, 0, 3 }, { 20, 0, 3 }, { 20, 10, 3 }, { 0, 10, 3 } }, 0.05)
	T.near(len, 2 * (14 + 4) + 2 * math.pi * 3, 0.01, "straights plus one whole circle (chords a hair short)")
	T.eq(path[1].x, path[#path].x, "closed")
	T.eq(path[1].y, path[#path].y)
	T.near(path[1].x, 0, 1e-9, "it starts where the first corner's arc does, 3 down the left edge")
	T.near(path[1].y, 3, 1e-9)
	for _, p in ipairs(path) do
		T.ok(p.x >= -1e-9 and p.x <= 20 + 1e-9 and p.y >= -1e-9 and p.y <= 10 + 1e-9, "inside the box")
	end
	-- a box too short for the radius: the arcs shrink to half the short edges (a pill)
	local _, pill = Logic.RoundPath({ { 0, 0, 9 }, { 20, 0, 9 }, { 20, 4, 9 }, { 0, 4, 9 } }, 0.05)
	T.near(pill, 2 * 16 + 2 * math.pi * 2, 0.01, "radius 2: half of 4")
	-- sharp corners where r is nil: the plain polygon's perimeter
	local _, plain = Logic.RoundPath({ { 0, 0 }, { 20, 0 }, { 20, 10 }, { 0, 10 } }, 0.3)
	T.eq(plain, 60)
	-- open: the ends stay put (not rounded, not joined), the corners between round
	local op, olen = Logic.RoundPath({ { 0, 0, 3 }, { 20, 0, 3 }, { 20, 10, 3 }, { 0, 10, 3 } }, 0.05, true)
	T.eq(op[1].x, 0)
	T.eq(op[1].y, 0)
	T.eq(op[#op].x, 0, "ends at the last point")
	T.eq(op[#op].y, 10)
	T.near(olen, 17 + 4 + 17 + math.pi * 3, 0.01, "top, right, bottom, two quarter circles")
end)

T.test("Logic.Stripe: a stroke's box and the texture coordinates that lay the tile along it", function()
	local Logic = T.Load().Logic
	-- level, left to right: the box is the stroke; u along it from s0, v 0.25 to 0.75 (tile twice the stroke)
	local box, c = Logic.Stripe(2, 5, 12, 5, 1, 4, 5, 2.5)
	T.eq(box.x, 2)
	T.eq(box.y, 4)
	T.eq(box.w, 10)
	T.eq(box.h, 2)
	local want = { 0.5, 0.25, 0.5, 0.75, 2.5, 0.25, 2.5, 0.75 }
	for i = 1, 8 do
		T.near(c[i], want[i], 1e-9, "coord " .. i)
	end
	-- upright, top to bottom: u runs down the box
	box, c = Logic.Stripe(0, 0, 0, 6, 1, 4, 6, 0)
	T.eq(box.w, 2)
	T.eq(box.h, 6)
	T.near(c[1], 0, 1e-9, "UL at the start")
	T.near(c[3], 1, 1e-9, "LL a period on")
	-- slanted 45 degrees: the box takes the stroke's corners; A is on the line (v 0.5) at u s0
	box, c = Logic.Stripe(0, 0, 4, 4, 1, 4, 8, 0)
	local r = math.sqrt(0.5)
	T.near(box.x, -r, 1e-9)
	T.near(box.w, 4 + 2 * r, 1e-9)
	T.near(c[1], (-r - r) * r / 8, 1e-9, "UL: behind A along the line")
	T.near(c[2], 0.5, 1e-9, "UL: on the line's axis, its corner diagonal from A")
end)
