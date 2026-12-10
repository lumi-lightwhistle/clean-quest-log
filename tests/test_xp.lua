-- xp: the bar's numbers (Logic.XP / MidX / XPTip) against the mock's default state, clamps, outline, labels, max
-- level; and the bar as drawn from the snapshot.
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
	T.near(d.outline.x, o.x - 14, 0.02, "outline x")
	T.near(d.outline.w, o.w, 0.02, "outline w")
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

T.test("clamps, minimum outline, ghost and level-up", function()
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
	T.eq(d.outline.w, 4, "minimum outline width")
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
	T.eq(X.right:GetText(), "Ready to turn in  |cff62d3ef+73,510 XP|r")
	T.ok(X.mid:IsShown(), "middle label shown")
	T.eq(X.mid:GetText(), "+4,950")
end)
