-- xp: the bar's numbers (Logic.XP / MidX / XPTip) against the mock's default state, clamps, outline, labels, max
-- level; the ready segment's tooltip (Logic.ReadyTip, the panes build's BUILD-BRIEF section 3); and the bar as drawn
-- from the snapshot, on the footer with no side labels.
local B = dofile(CQL_ROOT .. "/tests/fixtures/boxes.lua")
local box = B.states.default.boxes
local P = { level = 56, xp = 7802, max = 187900 }
local Q6184 = { id = 6184, title = "Flint Shadowmore", xp = 4950, ready = true }

T.test("default state matches the mock's fills, outline and middle label", function()
	local Logic = T.Load().Logic
	local d = Logic.XP(P, 73510, 16, Q6184)
	T.near(d.c, box["div#win>div.xpb:9>div.xpc:0>div.f1:0"].w, 0.02, "purple width")
	T.near(d.blueW, box["div#win>div.xpb:9>div.xpc:0>div.f2.go:1"].w, 0.02, "blue width")
	local o = box["div#win>div.xpb:9>div.xps.go:1"]
	-- the mock's box sits 1 outside the selection; ours is inset 1.1 inside it (the user's decision 3, Themes)
	T.near(d.outline.x, o.x - 14 + 1 + 1.1, 0.02, "outline x")
	T.near(d.outline.w, o.w - 2 - 2.2, 0.02, "outline w")
	T.eq(d.outline.hidden, false)
	T.eq(d.outline.ghost, false)
	T.eq(d.mid, "+4,950")
	T.eq(d.left.gold, "Level 56")
	T.eq(d.left.rest, "  7,802 / 187,900")
	T.eq(d.right.ice, "+73,510 XP")
	T.eq(d.right.levelUp, nil)
	local l = box["div#xpl>span.l:0"].w
	local r = box["div#xpl>span.r:2"].w
	local m = box["div#xpl>span.m:1"]
	T.near(Logic.MidX(l, r, m.w, d.outline.s0, d.outline.s1), m.x - 14, 0.02, "middle label x")
	T.near(d.c + 14 - 6, box["div#win>div.xpb:9>span.xpk:0"].x, 0.02, "spark centred on the purple end")
end)

T.test("clamps, hidden narrow outline, ghost and level-up", function()
	local Logic = T.Load().Logic
	local d = Logic.XP({ level = 10, xp = 1, max = 10000 }, 0, 0, nil)
	T.eq(d.c, 5, "a sliver is drawn 5 wide")
	T.eq(d.blueW, 0)
	d = Logic.XP({ level = 10, xp = 9999, max = 10000 }, 0, 0, nil)
	T.eq(d.c, 803, "never closer than 5 to the end")
	d = Logic.XP({ level = 10, xp = 0, max = 10000 }, 0, 0, nil)
	T.eq(d.c, 0)
	T.eq(d.spark, false)
	d = Logic.XP({ level = 10, xp = 5000, max = 10000 }, 6000, 2, { xp = 10, ready = false })
	T.eq(d.c, 404)
	T.eq(d.r, 808, "ready XP past the end fills the bar")
	T.ok(d.right.levelUp and d.right.levelUp:find("level 11"), "level-up suffix")
	T.eq(d.outline.ghost, true)
	T.eq(d.outline.hidden, true, "too narrow for dashes: hidden")
	T.eq(d.mid, "+10", "its +N still shows")
	d = Logic.XP({ level = 10, xp = 5000, max = 10000 }, 0, 0, { xp = 1000, ready = false })
	T.near(d.outline.s0, 404, 1e-9)
	T.near(d.outline.s1, 484.8, 1e-9)
end)

T.test("middle label clamps between the side labels and hides when it can't fit", function()
	local Logic = T.Load().Logic
	T.eq(Logic.MidX(100, 100, 40, 0, 10), 110, "clamped to the left label")
	T.eq(Logic.MidX(100, 100, 40, 800, 808), 808 - 100 - 10 - 40, "clamped to the right label")
	T.eq(Logic.MidX(400, 400, 40, 300, 320), nil, "no room")
end)

T.test("max level shows the level only", function()
	local Logic = T.Load().Logic
	local d = Logic.XP({ level = 60, xp = 0, max = 0, atMax = true }, 5000, 2, Q6184)
	T.eq(d.capped, true)
	T.eq(d.right, nil)
	T.eq(#Logic.XPTip({ level = 60, xp = 0, max = 0, atMax = true }, 5000, 2, Q6184), 1)
end)

T.test("tooltip numbers", function()
	local Logic = T.Load().Logic
	local lines = Logic.XPTip(P, 73510, 16, Q6184)
	T.eq(lines[1].key, "Level 56")
	T.eq(lines[2].value, "7,802 (4.2%)")
	T.eq(lines[3].key, "Ready to turn in (16)")
	T.eq(lines[3].value, "+73,510 (39.1%)")
	T.eq(lines[4].key, "Flint Shadowmore")
	T.eq(lines[4].value, "+4,950 (2.6%)")
	T.eq(lines[5].key, "Ready, so already inside the blue")
	T.eq(lines[6].value, "81,312 / 187,900 (43.3%)")
	T.eq(lines[7].key, "Still needed for 57")
	T.eq(lines[7].value, "106,588")
end)

T.test("the drawn bar follows the snapshot", function()
	T.MockLog()
	local ns = T.Load()
	ns.cdb.selected = 6184
	ns.Show()
	ns.RenderXPClassic() -- classic's old bar, not shown since F6 (every theme draws the XP bar FINAL)
	local X = ns.F.xp
	T.near(X.purple:GetWidth(), 33.55, 0.01)
	T.ok(X.blue:IsShown())
	T.ok(X.outline:IsShown())
	T.eq(X.left, nil, "no level label")
	T.eq(X.right, nil, "no ready label")
	T.ok(X.mid:IsShown(), "middle label shown")
	T.eq(X.mid:GetText(), "+4,950")
	T.eq(X.bar:GetParent(), ns.F.footer, "the bar sits on the footer")
	-- the ready segment's hit frame covers the blue exactly, and shows the ready tooltip
	local function rect(r)
		local l, t, rr, b = WOW.AbsRect(r)
		return l, t, rr - l, t - b
	end
	local bl, bt, bw, bh = rect(X.blue)
	local hl, ht, hw, hh = rect(X.readyHit)
	T.ok(X.readyHit:IsShown(), "the hit frame shows")
	T.near(hl, bl, 0.01, "hit x")
	T.near(ht, bt, 0.01, "hit y")
	T.near(hw, bw, 0.01, "hit w")
	T.near(hh, bh, 0.01, "hit h")
	T.eq(X.readyHit:IsMouseEnabled(), false, "one owner: the bar takes the mouse")
	T.HoverXP(ns, X.bar, X.readyHit)
end)

-- The brief's example: level 22, 5,992 / 27,300, four ready quests (BUILD-BRIEF section 3).
local P22 = { level = 22, xp = 5992, max = 27300 }
local READY = {
	{ id = 1, title = "Messenger to Westfall", xp = 250, ready = true },
	{ id = 2, title = "A Dark Threat Looms", xp = 1350, ready = true },
	{ id = 3, title = "Alther's Mill", xp = 1650, ready = false },
	{ id = 4, title = "... and that note you found", xp = 1750, ready = true },
	{ id = 5, title = "Business in Auberdine", xp = 625, ready = true },
}

local function flat(lines)
	local out = {}
	for _, l in ipairs(lines) do
		out[#out + 1] = l.kind .. (l.dim and "~" or "") .. "|" .. (l.key or "") .. "|" .. (l.value or "")
	end
	return out
end

T.test("ready tooltip: the ready quests largest first, their total, after turning in, still needed", function()
	local Logic = T.Load().Logic
	T.same(flat(Logic.ReadyTip(P22, READY, READY[3])), {
		"title|Ready to turn in|",
		"note|Level 22 \194\183 4 quests done, not yet handed in|",
		"gap||",
		"row|... and that note you found|+1,750",
		"row|A Dark Threat Looms|+1,350",
		"row|Business in Auberdine|+625",
		"row|Messenger to Westfall|+250",
		"rule||",
		"row|Total|+3,975 XP",
		"row~|After turning in|9,967 / 27,300",
		"row~|Still needed for 23|17,333",
	})
end)

T.test("ready tooltip: a ready selected quest is the dashed part; the level reached; nothing ready; cap", function()
	local Logic = T.Load().Logic
	local lines = flat(Logic.ReadyTip(P22, READY, READY[4]))
	T.eq(lines[2], "note|Level 22 \194\183 3 quests done, not yet handed in|")
	T.eq(lines[4], "row|A Dark Threat Looms|+1,350", "the selected quest left out")
	T.eq(lines[8], "row|Total|+2,225 XP")
	T.eq(lines[9], "note|The selected quest, ... and that note you found (+1,750), is ready too: it's the dashed part."
		.. "|")
	T.eq(lines[10], "row~|After turning in|8,217 / 27,300", "after the listed quests")
	local tip = Logic.ReadyTip(P22, READY, READY[4])
	T.eq(tip[2].wrap, nil, "the level note sets the width, unwrapped")
	T.eq(tip[9].wrap, true, "the selected quest's note wraps")
	local one = flat(Logic.ReadyTip(P22, { READY[1] }, nil))
	T.eq(one[2], "note|Level 22 \194\183 1 quest done, not yet handed in|")
	local up = flat(Logic.ReadyTip({ level = 22, xp = 25000, max = 27300 }, READY, nil))
	T.eq(up[#up], "green|Turning them in takes you to level 23|", "the level-up line replaces the last two")
	T.eq(up[#up - 1], "row|Total|+3,975 XP")
	T.eq(Logic.ReadyTip(P22, { READY[3] }, nil), nil, "nothing ready")
	T.eq(Logic.ReadyTip({ level = 60, xp = 0, max = 0, atMax = true }, READY, nil), nil, "level cap")
end)

------------------------------------------------------------------------------------------------------------------------
-- The painted themes' bar, the XP bar FINAL (docs/history/THEMES-PLAN.md 8.4): Logic.XPBar / XPCentre against the
-- numbers the mock's own bar5 gives for its nine presets (..\CQL-session-prompts\10-xp-bar\site\xp.js, app.js;
-- BW 771, rad 6), the ready tooltip's noDash wording; since the design round's build D its tooltip T1 (Logic.XPTip5)
-- and its motion (Logic.XPMotion) against dr.js / dr.css.
------------------------------------------------------------------------------------------------------------------------
local BW, RAD, MINSEG = 771, 6, 3
local R22 = 3975 -- the four ready quests: 625 + 1,350 + 250 + 1,750 ("... and that note you found")
local SEL = { alther = { title = "Alther's Mill", xp = 1650 }, solomon = { title = "Solomon's Law", xp = 1850 },
	small = { title = "Bounty on Murlocs", xp = 1000 },
	note = { title = "... and that note you found", xp = 1750, ready = true } }
local PRESETS = { -- name, player, selected, then the mock's c, r, R, N, levelUp, ghostLevel, past, ol s0 / s1
	{ "Now", { level = 22, xp = 5992, max = 27300 }, SEL.alther, 169.2246153846154, 281.4856043956044, 3975, 4,
		false, false, false, 281.4856043956044, 328.0845054945055 },
	{ "Selected is complete", { level = 22, xp = 5992, max = 27300 }, SEL.note, 169.2246153846154,
		281.4856043956044, 3975, 4, false, false, false, 232.06252747252748, 281.4856043956044 }, -- the blue stays
	{ "Small quest", { level = 22, xp = 5992, max = 27300 }, SEL.small, 169.2246153846154, 281.4856043956044, 3975,
		4, false, false, false, 281.4856043956044, 309.72736263736266 },
	{ "Near the end", { level = 22, xp = 21000, max = 27300 }, SEL.solomon, 593.0769230769231, 705.3379120879121,
		3975, 4, false, false, false, 705.3379120879121, 757.5851648351648 },
	{ "Selected levels you", { level = 22, xp = 22600, max = 27300 }, SEL.alther, 638.2637362637362,
		750.5247252747253, 3975, 4, false, true, false, 750.5247252747253, 771 },
	{ "Ready to level", { level = 22, xp = 24000, max = 27300 }, SEL.solomon, 677.8021978021978, 771, 3975, 4, true,
		false, true },
	{ "Exactly enough", { level = 22, xp = 23325, max = 27300 }, SEL.alther, 658.7390109890109, 771, 3975, 4, true,
		false, true },
	{ "Level 59", { level = 59, xp = 160000, max = 209800 }, { title = "The Ruins of Kel'Theril", xp = 9850 },
		587.9885605338418, 765, 48350, 5, false, true, false, 765, 771 },
}

T.test("XP bar FINAL: the mock's presets (bar5)", function()
	local Logic = T.Load().Logic
	for _, t in ipairs(PRESETS) do
		local name, p, q = t[1], t[2], t[3]
		local readyXP = p.level == 59 and 48350 or R22
		local readyN = p.level == 59 and 5 or 4
		local o = Logic.XPBar(p, readyXP, readyN, q, BW, RAD, MINSEG)
		T.near(o.c, t[4], 1e-6, name .. " c")
		T.near(o.r, t[5], 1e-6, name .. " r")
		T.eq(o.R, t[6], name .. " R")
		T.eq(o.N, t[7], name .. " N")
		T.eq(o.levelUp, t[8], name .. " levelUp")
		T.eq(o.ghostLevel or false, t[9], name .. " ghostLevel")
		T.eq(o.past or false, t[10], name .. " past")
		if t[11] then
			T.near(o.ol.s0, t[11], 1e-6, name .. " s0")
			T.near(o.ol.s1, t[12], 1e-6, name .. " s1")
			T.eq(o.ol.green, t[9], name .. " green")
		else
			T.eq(o.ol, nil, name .. " no dashes")
		end
		T.eq(o.mid, "+" .. Logic.Fmt(q.xp), name .. " mid")
	end
	local cap = Logic.XPBar({ level = 60, xp = 0, max = 0, atMax = true }, R22, 4, nil, BW, RAD, MINSEG)
	T.eq(cap.capped, true, "Level 60")
	T.same(Logic.XPCentre({ level = 60, xp = 0, max = 0 }, cap), { { "Maximum level", "max" } })
	T.eq(#Logic.XPTip5({ level = 60, xp = 0, max = 0 }, cap, nil, {}, "ready"), 1, "the cap's tooltip: the level only")
	T.eq(Logic.XPBar({ level = 5, xp = 10, max = 0 }, 0, 0, nil, BW, RAD, MINSEG).capped, true, "max XP 0: capped")
end)

local QUESTS = { -- the four ready quests of R22, and the selected quest (not ready)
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

T.test("XP bar FINAL: T1, one tooltip lit by the part under the pointer (dr.js tipLines T1)", function()
	local Logic = T.Load().Logic
	local p = { level = 22, xp = 5992, max = 27300 }
	local q = QUESTS[5]
	local o = Logic.XPBar(p, R22, 4, q, BW, RAD, MINSEG)
	local head = { "head|Level 22|5,992 / 27,300||", "bar||||" }
	local earned = "row|Earned|5,992|cur|"
	local ready = "row|Ready to turn in \194\183 4|+3,975|ready|ice"
	local alther = "row|Alther's Mill|+1,650|sel|tag"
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
	-- the render's numbers (renders\tip\T1_cur / T1_ready / T1_sel)
	T.same(flat(Logic.XPTip5(p, o, q, QUESTS, "cur")), want({ earned .. "|hi",
		"note|22% of level 22 \194\183 21,308 to go|||", ready, alther }), "cur")
	T.same(flat(Logic.XPTip5(p, o, q, QUESTS, nil)), flat(Logic.XPTip5(p, o, q, QUESTS, "cur")), "nil = cur")
	T.same(flat(Logic.XPTip5(p, o, q, QUESTS, "ready")), want({ earned, ready .. "|hi",
		"sub|... and that note you found|+1,750||", "sub|A Dark Threat Looms|+1,350||",
		"sub|Business in Auberdine|+625||", "sub|Messenger to Westfall|+250||", alther }), "ready: its quests, largest first")
	T.same(flat(Logic.XPTip5(p, o, q, QUESTS, "sel")), want({ earned, ready, alther .. "|hi",
		"note|Selected \194\183 not done yet|||" }), "sel")
	-- the mini bar: earned, ready, the selected quest, as fractions of the level
	local bar = Logic.XPTip5(p, o, q, QUESTS, "cur")[2].parts
	T.near(bar[1][1], 5992 / 27300, 1e-9)
	T.eq(bar[1][2], "cur")
	T.near(bar[2][1], 3975 / 27300, 1e-9)
	T.eq(bar[2][2], "ready")
	T.near(bar[3][1], 1650 / 27300, 1e-9)
	T.eq(bar[3][2], "sel")
	-- a ready selected quest stays in the ready XP (the blue never moves with the selection), dashed over its share;
	-- here it is the one that levels you
	p = { level = 22, xp = 25550 - 2225, max = 27300 }
	o = Logic.XPBar(p, R22, 4, QUESTS[3], BW, RAD, MINSEG)
	local tip = Logic.XPTip5(p, o, QUESTS[3], QUESTS, "ready")
	local got = flat(tip)
	T.eq(got[4], "row|Ready to turn in \194\183 4|+3,975|green|ice|hi", "all the ready XP and count")
	T.eq(#got, 11, "its four quests listed, the selected one too")
	T.eq(got[9], "row|... and that note you found|+1,750|selGreen|tag", "the green dashed swatch")
	T.eq(got[11], "green|Turn them in to reach level 23|||")
	T.eq(flat(Logic.XPTip5(p, o, QUESTS[3], QUESTS, "sel"))[6],
		"note|Selected \194\183 done, hand it in \194\183 it would level you|||")
	T.eq(tip[2].parts[3][1], 0, "the mini bar: a ready selected quest is inside the ready part")
	-- the ready XP levels you: the green swatch and the level line
	p = { level = 22, xp = 24000, max = 27300 }
	o = Logic.XPBar(p, R22, 4, SEL.solomon, BW, RAD, MINSEG)
	got = flat(Logic.XPTip5(p, o, SEL.solomon, QUESTS, "ready"))
	T.eq(got[4], "row|Ready to turn in \194\183 4|+3,975|green|ice|hi")
	T.eq(got[#got], "green|Turn them in to reach level 23|||")
	T.eq(Logic.XPTip5(p, o, SEL.solomon, QUESTS)[2].parts[3][1], 0, "past: no selected part in the mini bar")
	-- no selected quest (or one with no known XP): no row for it
	o = Logic.XPBar(p, R22, 4, nil, BW, RAD, MINSEG)
	T.eq(#Logic.XPTip5(p, o, nil, QUESTS, "sel"), 6, "head, bar, earned, its note, ready, rule, green")
end)

T.test("XP bar FINAL: centre text", function()
	local Logic = T.Load().Logic
	local p = { level = 22, xp = 22600, max = 27300 }
	local o = Logic.XPBar(p, R22, 4, SEL.alther, BW, RAD, MINSEG)
	T.same(Logic.XPCentre(p, o), { { "22,600 / 27,300", "white" }, { "  (+1,650 XP)", "green" } })
	p = { level = 22, xp = 24000, max = 27300 }
	o = Logic.XPBar(p, R22, 4, SEL.solomon, BW, RAD, MINSEG)
	T.same(Logic.XPCentre(p, o), { { "24,000 / 27,300", "white" }, { "  (+1,850 XP)", "tag" } }, "past: still in brackets")
	p = { level = 22, xp = 5992, max = 27300 }
	T.same(Logic.XPCentre(p, Logic.XPBar(p, R22, 4, nil, BW, RAD, MINSEG)), { { "5,992 / 27,300", "white" } })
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

T.test("XP bar FINAL: the motion (dr.css .march, .glint, .lsweep, .cpulse)", function()
	local Logic = T.Load().Logic
	-- CSS easing: the ends, ease-in-out's middle, and a monotonic curve
	T.eq(Logic.Bezier(0.45, 0.05, 0.35, 1, 0), 0)
	T.eq(Logic.Bezier(0.45, 0.05, 0.35, 1, 1), 1)
	T.near(Logic.Bezier(0.42, 0, 0.58, 1, 0.5), 0.5, 1e-6)
	local last = 0
	for i = 1, 20 do
		local y = Logic.Bezier(0.45, 0.05, 0.35, 1, i / 20)
		T.ok(y >= last, "eased steps don't go back")
		last = y
	end
	local p = { level = 22, xp = 5992, max = 27300 }
	local o = Logic.XPBar(p, R22, 4, SEL.alther, BW, RAD, MINSEG)
	local w = o.r - o.c
	-- the dashes: one period in 2.3 s (2.4 until the user's in-game look, 12 Dec)
	T.near(Logic.XPMotion(0.575, o, w, 34, 46).march, 0.25, 1e-9)
	T.near(Logic.XPMotion(2.3 + 1.15, o, w, 34, 46).march, 0.5, 1e-9)
	-- the glint: linear across the ready part plus its width in the first 11 % of 9.6 s, clipped to the part
	local half = 0.11 * 9.6 / 2
	local g = Logic.XPMotion(half, o, w, 34, 46).glint
	local x = o.c - 34 + 0.5 * (w + 34)
	T.near(g.x0, x, 1e-6)
	T.near(g.x1, x + 34, 1e-6)
	T.eq(g.u0, 0)
	T.eq(g.u1, 1)
	g = Logic.XPMotion(0.01, o, w, 34, 46).glint
	T.ok(g and g.x0 == o.c and g.u0 > 0.9, "entering: clipped at the part's left end")
	T.eq(Logic.XPMotion(2, o, w, 34, 46).glint, nil, "the rest of the cycle: still")
	T.eq(Logic.XPMotion(half, o, w, 34, 46).sweep, nil, "no sweep before the level")
	T.eq(Logic.XPMotion(half, o, w, 34, 46).pulse, nil, "no pulse")
	-- no selected quest: no march
	T.eq(Logic.XPMotion(1, Logic.XPBar(p, R22, 4, nil, BW, RAD, MINSEG), w, 34, 46).march, nil)
	-- the level moment: no glint; the sweep crosses in 1.6 s of every 8, eased; the pulse peaks at 23 % (1.84 s)
	p = { level = 22, xp = 24000, max = 27300 }
	o = Logic.XPBar(p, R22, 4, SEL.solomon, BW, RAD, MINSEG)
	w = o.r - o.c + 6
	local m = Logic.XPMotion(0.8, o, w, 34, 46)
	T.eq(m.glint, nil, "no glint on the green")
	T.ok(m.sweep and m.sweep.a == 1, "mid-sweep: fully in")
	T.eq(Logic.XPMotion(1.0, o, w, 34, 46).sweep.a, 1)
	T.eq(Logic.XPMotion(2.0, o, w, 34, 46).sweep, nil, "after 21 %: gone")
	T.eq(Logic.XPMotion(8.0 + 4, o, w, 34, 46).sweep, nil, "the rest of the 8 s: still")
	T.near(Logic.XPMotion(1.84, o, w, 34, 46).pulse, 0.85, 1e-9, "the crest warms as the sweep lands")
	T.near(Logic.XPMotion(4, o, w, 34, 46).pulse, 0.25, 1e-9, "and settles, still lit")
	T.near(Logic.XPMotion(0.5, o, w, 34, 46).pulse, 0.25, 1e-9)
	-- the cap: nothing moves
	local cap = Logic.XPBar({ level = 60, xp = 0, max = 0, atMax = true }, R22, 4, SEL.alther, BW, RAD, MINSEG)
	T.same(Logic.XPMotion(1, cap, 0, 34, 46), {})
	-- Clip
	T.eq(Logic.Clip(0, 10, 20, 30), nil)
	T.same(Logic.Clip(0, 10, 5, 30), { x0 = 5, x1 = 10, u0 = 0.5, u1 = 1 })
end)

T.test("XP bar FINAL: a ready selected quest that is exactly the missing XP; one with no known XP", function()
	local Logic = T.Load().Logic
	-- 23,325 + 2,225 (the other ready) + 1,750 (the selected, ready) = 27,300: the selected quest takes you over
	local p = { level = 22, xp = 25550 - 2225, max = 27300 }
	local o = Logic.XPBar(p, R22, 4, SEL.note, BW, RAD, MINSEG)
	T.eq(o.R, R22, "the blue keeps every ready quest, the selected one too")
	T.eq(o.N, 4)
	T.eq(o.levelUp, true, "the ready XP levels you")
	T.eq(o.ghostLevel, true, "the dashes turn green")
	T.eq(o.ol.green, true)
	T.eq(o.ol.over, true, "dashed over the blue")
	T.near(o.ol.s0, 25550 / 27300 * BW, 1e-6, "its share at the blue's end")
	T.eq(o.ol.s1, o.r)
	T.eq(Logic.XPTip5(p, o, SEL.note, nil, "ready")[4].value, "+3,975", "the bar tooltip's total with it")
	-- selecting it or another quest leaves the blue where it was
	local n = Logic.XPBar(p, R22, 4, SEL.alther, BW, RAD, MINSEG)
	T.eq(n.r, o.r)
	T.eq(n.c, o.c)
	T.eq(Logic.XPBar(p, R22, 4, nil, BW, RAD, MINSEG).r, o.r)
	local quests = {
		{ id = 1, title = "Messenger to Westfall", xp = 250, ready = true },
		{ id = 2, title = "A Dark Threat Looms", xp = 1350, ready = true },
		{ id = 4, title = "... and that note you found", xp = 1750, ready = true },
		{ id = 5, title = "Business in Auberdine", xp = 625, ready = true },
	}
	local rt = Logic.ReadyTip(p, quests, quests[3], not o.ol)
	local keys = {}
	for _, l in ipairs(rt) do
		keys[#keys + 1] = (l.key or "") .. "|" .. (l.value or "")
	end
	T.eq(keys[8], "Total|+2,225 XP", "the ready tooltip's total without it")
	T.eq(keys[9], "The selected quest, ... and that note you found (+1,750), is ready too: it's the dashed part.|")
	T.eq(keys[10], "Turning them in takes you to level 23|", "P1's level-up line counts all ready XP (kept)")
	-- the other ready XP already levels you: no dashes, so the note doesn't point at them
	local p2 = { level = 22, xp = 26000, max = 27300 }
	local o2 = Logic.XPBar(p2, R22, 4, SEL.note, BW, RAD, MINSEG)
	T.eq(o2.ol, nil)
	T.eq(Logic.ReadyTip(p2, quests, quests[3], not o2.ol)[9].key,
		"The selected quest, ... and that note you found (+1,750), is ready too.")
	-- a ready selected quest with no known XP: still counted, no dashes, no bracket
	local o3 = Logic.XPBar({ level = 22, xp = 5992, max = 27300 }, R22, 4, { title = "x", ready = true }, BW, RAD,
		MINSEG)
	T.eq(o3.N, 4)
	T.eq(o3.R, R22)
	T.eq(o3.ol, nil)
	T.eq(o3.mid, nil)
end)

