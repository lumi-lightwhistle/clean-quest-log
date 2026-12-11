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
	X.readyHit:GetScript("OnEnter")(X.readyHit)
	T.eq(WOW.tooltip.lines[1].text, "Ready to turn in")
	X.bar:GetScript("OnEnter")(X.bar)
	T.ok(WOW.tooltip.lines[1].text:find("^Level"), "the rest of the bar keeps the XP tooltip")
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
-- The painted themes' bar, the XP bar FINAL (THEMES-PLAN.md 8.4): Logic.XPBar / XPTip5 / XPCentre against the
-- numbers the mock's own bar5 and tip5 give for its nine presets (..\CQL-session-prompts\10-xp-bar\site\xp.js,
-- app.js; BW 771, rad 6), and the ready tooltip's noDash wording.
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
		232.06252747252748, 2225, 3, false, false, false, 232.06252747252748, 281.4856043956044 },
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
	T.eq(#Logic.XPTip5({ level = 60, xp = 0, max = 0 }, cap, nil), 1, "the cap's tooltip: the level only")
	T.eq(Logic.XPBar({ level = 5, xp = 10, max = 0 }, 0, 0, nil, BW, RAD, MINSEG).capped, true, "max XP 0: capped")
end)

T.test("XP bar FINAL: tooltip (tip5) and centre text", function()
	local Logic = T.Load().Logic
	local p = { level = 22, xp = 22600, max = 27300 }
	local o = Logic.XPBar(p, R22, 4, SEL.alther, BW, RAD, MINSEG)
	local got = {}
	for _, l in ipairs(Logic.XPTip5(p, o, SEL.alther)) do
		got[#got + 1] = (l.key or "") .. "|" .. (l.value or "") .. "|" .. (l.swatch or 0) .. (l.green and "g" or "")
	end
	T.same(got, { "Level 22||0", "Current|22,600 (82.8%)|1", "Ready to turn in (4)|+3,975 (14.6%)|2",
		"Alther's Mill|+1,650 (6.0%)|5", "Selected, not complete yet. Turning it in takes you to level 23.||0",
		"After turning in|26,575 / 27,300 (97.3%)|0", "Still needed for 23|725|0" })
	T.same(Logic.XPCentre(p, o), { { "22,600 / 27,300", "white" }, { "  (+1,650 XP)", "green" } })
	p = { level = 22, xp = 24000, max = 27300 }
	o = Logic.XPBar(p, R22, 4, SEL.solomon, BW, RAD, MINSEG)
	local tip = Logic.XPTip5(p, o, SEL.solomon)
	T.eq(tip[3].swatch, 4, "ready XP that levels you: the green swatch")
	T.eq(tip[5].key, "Selected, not complete yet. You can level without it.")
	T.eq(tip[7].key, "Ready to level")
	T.eq(tip[7].green, true)
	T.same(Logic.XPCentre(p, o), { { "24,000 / 27,300", "white" }, { "  (+1,850 XP)", "tag" } }, "past: still in brackets")
	p = { level = 22, xp = 5992, max = 27300 }
	o = Logic.XPBar(p, R22, 4, SEL.note, BW, RAD, MINSEG)
	T.eq(Logic.XPTip5(p, o, SEL.note)[5].key, "Selected, complete.")
	T.same(Logic.XPCentre(p, Logic.XPBar(p, R22, 4, nil, BW, RAD, MINSEG)), { { "5,992 / 27,300", "white" } })
end)

T.test("XP bar FINAL: a ready selected quest that is exactly the missing XP; one with no known XP", function()
	local Logic = T.Load().Logic
	-- 23,575 + 2,225 (the other ready) + 1,750 (the selected, ready) = 27,550 >= 27,300; without it 25,800 < 27,300
	local p = { level = 22, xp = 25550 - 2225, max = 27300 }
	local o = Logic.XPBar(p, R22, 4, SEL.note, BW, RAD, MINSEG)
	T.eq(o.R, 2225, "the selected quest taken out of the blue once")
	T.eq(o.N, 3)
	T.eq(o.levelUp, false, "the crest stays unlit")
	T.eq(o.ghostLevel, true, "the dashes turn green")
	T.eq(o.ol.green, true)
	T.eq(Logic.XPTip5(p, o, SEL.note)[3].value, "+2,225 (8.2%)", "the bar tooltip's total without it")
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
	-- a ready selected quest with no known XP: counted out of N, no dashes, no bracket
	local o3 = Logic.XPBar({ level = 22, xp = 5992, max = 27300 }, R22, 4, { title = "x", ready = true }, BW, RAD,
		MINSEG)
	T.eq(o3.N, 3)
	T.eq(o3.R, R22)
	T.eq(o3.ol, nil)
	T.eq(o3.mid, nil)
end)

