-- maprules: the zone map's pure rules (build 3; UI/Drawer/Map/MapRules.lua and PlaceRules.lua): Questie's objectives
-- matched to the log's goals, each objective's zone and points (its own zone first, a dungeon as "inside"), the zones
-- a quest touches and which one the map shows, spawn points grouped into areas, the view's size and offset, a pin
-- held on the edge, close pins under a "+N" bead, where a zoomed map centres, the "Where to go" rows and the strip's
-- line. No frames.
local TOL = 1e-6

local function logic()
	return T.Load().Logic
end

local function dungeon(z)
	return z == 1581
end

T.test("MatchGoals: by name (equal, contained either way), else by index when the lists match", function()
	local Logic = logic()
	local m, used = Logic.MatchGoals({ { name = "Defias Trapper" }, { name = "Red Leather Bandana" } },
		{ { name = "Red Leather Bandana: 2/15" }, { name = "Defias Trapper slain" } })
	T.eq(m[1], 2)
	T.eq(m[2], 1)
	T.ok(used[1] and used[2])
	m = Logic.MatchGoals({ { name = "Apple" }, { name = "Pear" } }, { { name = "Gold" }, { name = "Silver" } })
	T.eq(m[1], 1, "same length: by index")
	T.eq(m[2], 2)
	m = Logic.MatchGoals({ { name = "Apple" } }, { { name = "Gold" }, { name = "Silver" } })
	T.eq(m[1], nil, "different lengths, no name: no goal")
	m = Logic.MatchGoals({ { name = "Wolf" }, { name = "Wolf Pelt" } }, { { name = "Wolf Pelt" }, { name = "Wolf" } })
	T.eq(m[1], 2, "exact names first")
	T.eq(m[2], 1)
	m = Logic.MatchGoals({ { name = "Wolf" }, { name = "Wolf Pelt" } },
		{ { name = "Wolf Pelt: 2/5" }, { name = "Wolf slain: 3/8" } })
	T.eq(m[2], 1, "the longer name takes its goal before the shorter can")
	T.eq(m[1], 2, "the kill keeps the kill's count")
end)

T.test("MapPlaces: the quest's zone first, else the zone with most points; a dungeon is inside; goals kept", function()
	local Logic = logic()
	local q = { ready = false, goals = {
		{ name = "Trapper slain", have = 3, need = 8, text = "Trapper slain: 3/8" },
		{ name = "Gem", have = 1, need = 1, text = "Gem: 1/1" },
		{ name = "Talk to the gnome", have = 0, need = 0 } } }
	local raw = {
		{ name = "Trapper", kind = "slay", spawns = { [40] = { { 10, 10 }, { 12, 12 } }, [12] = { { 50, 50 }, { 51, 51 },
			{ 52, 52 } } } },
		{ name = "Gem", kind = "loot", spawns = { [1581] = { { -1, -1 } } } },
	}
	local pl = Logic.MapPlaces(q, raw, { questZone = 40, isDungeon = dungeon,
		turnin = { name = "Gryan", zoneID = 40, x = 56.3, y = 47.5 } })
	local a, b, c = pl.objs[1], pl.objs[2], pl.objs[3]
	T.eq(a.z, 40, "its own zone, though another has more points")
	T.eq(#a.pts, 2)
	T.eq(a.goal.have, 3)
	T.eq(a.done, false)
	T.eq(b.z, 1581)
	T.eq(b.why, "inside")
	T.eq(b.pts, nil)
	T.eq(b.done, true, "1/1")
	T.eq(c.name, "Talk to the gnome", "a goal Questie doesn't know is kept")
	T.eq(c.kind, "interact")
	T.eq(c.z, 40, "placeless: the quest's zone")
	T.eq(c.pts, nil)
	T.eq(c.goal, nil, "no count to show")
	T.eq(pl["end"].name, "Gryan")
	T.eq(pl["end"].ready, false)
	pl = Logic.MapPlaces(q, { raw[1] }, { questZone = 99 })
	T.eq(pl.objs[1].z, 12, "not in its zone: the one with most points")
	T.eq(pl["end"], nil, "no turn-in")
	T.eq(Logic.MapPlaces({ ready = true, goals = {} }, { raw[1] }, {}).objs[1].done, true, "ready: all done")
	local slay = Logic.MapPlaces({ goals = { { text = "Kobold Miner slain: 0/10", have = 0, need = 10 } } }, {}, {})
	T.eq(slay.objs[1].kind, "slay", "an unknown goal that says slain is drawn as a kill")
end)

T.test("NoPlaces, MapZones and MapZone: what the map shows when nothing is chosen", function()
	local Logic = logic()
	local pl = { objs = { { i = 1, z = 12, pts = { { 1, 1 } } }, { i = 2, z = 1581, why = "inside" },
		{ i = 3, z = 40, pts = { { 2, 2 } }, done = true } }, ["end"] = { z = 40, name = "Gryan" } }
	T.eq(Logic.NoPlaces(pl), false)
	local zs = Logic.MapZones(pl)
	T.eq(#zs, 3)
	T.eq(zs[1].z, 12)
	T.eq(zs[1].what[1], "objectives")
	T.eq(zs[2].what[1], "inside")
	T.eq(zs[3].z, 40)
	T.eq(zs[3].what[1], "turn in", "a done objective's zone counts only for the turn-in")
	T.eq(Logic.MapZone(pl, nil, nil, 7), 12, "the first zone")
	T.eq(Logic.MapZone(pl, nil, 44, 7), 44, "a picked step's zone")
	T.eq(Logic.MapZone(pl, 33, 44, 7), 33, "a chosen zone wins")
	local none = { objs = { { i = 1, z = 40 } } }
	T.eq(Logic.NoPlaces(none), true)
	T.eq(Logic.MapZone(none, nil, nil, 7), 7, "nothing: the quest's zone")
end)

T.test("MapClusters: points within 78 map px are one area, the biggest first", function()
	local Logic = logic()
	local cs = Logic.MapClusters({ { 10, 10 }, { 80, 80 }, { 11, 10 }, { 12, 11 }, { 81, 80 } })
	T.eq(#cs, 2)
	T.eq(cs[1].n, 3)
	T.near(cs[1].cx, 11, TOL)
	T.near(cs[1].x0, 10 / 100 * 1024, TOL)
	T.near(cs[1].x1, 12 / 100 * 1024, TOL)
	T.eq(cs[2].n, 2)
	T.eq(#Logic.MapClusters({}), 0)
end)

T.test("MapView, MapPoint: the map at its aspect across the box, centred as far as the edges allow", function()
	local Logic = logic()
	local v = Logic.MapView(254.6, 169.8, 1, 50, 50)
	T.near(v.iw, 254.6, TOL)
	T.near(v.ih, 254.6 * 683 / 1024, TOL)
	T.near(v.ox, 0, TOL)
	T.near(v.k, 254.6 / 1024, TOL)
	v = Logic.MapView(254.6, 44, 2.6, 90, 0)
	T.near(v.iw, 254.6 * 2.6, TOL)
	T.near(v.ox, v.iw - 254.6, TOL, "held at the right edge")
	T.near(v.oy, 0, TOL, "held at the top")
	local x, y = Logic.MapPoint(v, 100, 0)
	T.near(x, 254.6, TOL)
	T.near(y, 0, TOL)
	v = Logic.MapView(100, 200, 1)
	T.near(v.ih, 200, TOL, "a box taller than the map: the map grows to fill it")
	T.near(v.iw, 200 * 1024 / 683, TOL)
end)

T.test("MapEdge: a pin outside the view is held 16 in, with the angle it points at", function()
	local Logic = logic()
	local x, y, a = Logic.MapEdge(50, 50, 254.6, 169.8)
	T.eq(a, nil, "inside: not held")
	T.eq(x, 50)
	x, y, a = Logic.MapEdge(400, 80, 254.6, 169.8)
	T.near(x, 254.6 - 16, TOL)
	T.near(y, 80, TOL)
	T.near(a, 0, TOL, "to the right")
	x, y, a = Logic.MapEdge(100, -50, 254.6, 169.8)
	T.near(y, 6 + 16 - 6, TOL)
	T.ok(a < 0, "up (screen y down)")
	x, y, a = Logic.MapEdge(100, 15, 254.6, 169.8, 24)
	T.ok(a ~= nil, "under the chips' room counts as outside")
end)

T.test("MapGroups: close pins hide behind a +N bead right of the first", function()
	local Logic = logic()
	local pins = { { x = 50, y = 50, name = "A" }, { x = 53, y = 51, name = "B" }, { x = 54, y = 49, name = "C" },
		{ x = 120, y = 50, name = "D" } }
	local beads = Logic.MapGroups(pins)
	T.eq(pins[1].hidden, false)
	T.eq(pins[2].hidden, true)
	T.eq(pins[3].hidden, true)
	T.eq(pins[4].hidden, false)
	T.eq(#beads, 1)
	T.eq(beads[1].n, 2)
	T.eq(beads[1].x, 50 + 11)
	T.eq(beads[1].names[1], "B")
end)

T.test("MapFocus: the step, the chosen objective, the turn-in when ready, else the first area", function()
	local Logic = logic()
	local pl = { objs = { { i = 1, z = 12, pts = { { 20, 30 } } }, { i = 2, z = 12, pts = { { 70, 60 } } } },
		["end"] = { z = 12, x = 40, y = 45, ready = false } }
	local x, y = Logic.MapFocus(pl, 12)
	T.near(x, 20, TOL)
	T.near(y, 30, TOL)
	x = Logic.MapFocus(pl, 12, nil, 2)
	T.near(x, 70, TOL, "the chosen objective")
	x = Logic.MapFocus(pl, 12, nil, "end")
	T.near(x, 40, TOL, "the turn-in chosen")
	x = Logic.MapFocus(pl, 12, { zoneID = 12, x = 5, y = 6 }, 2)
	T.near(x, 5, TOL, "a step here wins")
	pl["end"].ready = true
	x = Logic.MapFocus(pl, 12)
	T.near(x, 40, TOL, "ready: the turn-in")
	x, y = Logic.MapFocus(pl, 99)
	T.eq(x, 50, "another zone: the middle")
	T.eq(y, 50)
end)

T.test("MapStripLine: the folded strip's line", function()
	local Logic = logic()
	local pl = { objs = { { i = 1, name = "Trapper", z = 40, pts = { {} } } }, ["end"] = { name = "Gryan", z = 40 } }
	T.eq(Logic.MapStripLine(pl, 40), "Objectives \194\183 Trapper")
	T.eq(Logic.MapStripLine(pl, 40, true), "No places known")
	T.eq(Logic.MapStripLine(pl, 40, false, nil, 3, "The Defias"), "Step 3 \194\183 The Defias")
	T.eq(Logic.MapStripLine(pl, 40, false, { name = "The Deadmines" }), "Inside \194\183 Trapper")
	pl["end"].ready = true
	T.eq(Logic.MapStripLine(pl, 40), "Turn in \194\183 Gryan")
	pl["end"].ready = false
	T.eq(Logic.MapStripLine(pl, 12), "Turn in \194\183 Gryan", "no objective here: the turn-in")
end)

T.test("MapFit: Map mode's zoom and centre on the open spawns, the turn-in when ready, a door, else the whole zone", function()
	local Logic = logic()
	local pl = { objs = { { i = 1, z = 12, pts = { { 40, 50 }, { 44, 52 } } }, { i = 2, z = 12, done = true,
		pts = { { 90, 90 } } }, { i = 3, z = 99, pts = { { 5, 5 } } } }, ["end"] = { z = 12, x = 60, y = 40 } }
	local k, x, y = Logic.MapFit(pl, 12, 701, 467.33)
	T.near(k, 2.1, TOL, "a small pack: the most zoom")
	T.near(x, 42, TOL, "centred on the open spawns, not the done or other-zone ones")
	T.near(y, 51, TOL)
	pl.objs[1].pts = { { 5, 20 }, { 95, 80 } }
	k = Logic.MapFit(pl, 12, 701, 467.33)
	T.near(k, 1, TOL, "spread across the zone: the whole map")
	pl.objs[1].pts = { { 20, 40 }, { 80, 50 } }
	k = Logic.MapFit(pl, 12, 701, 467.33)
	T.near(k, (701 - 92) / (0.6 * 701), TOL, "the width binds, the margin kept")
	pl["end"].ready = true
	k, x, y = Logic.MapFit(pl, 12, 701, 467.33)
	T.near(k, 1.6, TOL, "ready: the turn-in alone")
	T.near(x, 60, TOL)
	T.near(y, 40, TOL)
	k, x = Logic.MapFit({ objs = {} }, 12, 701, 467.33, { x = 25, y = 75 })
	T.near(x, 25, TOL, "only a door: the door")
	k, x, y = Logic.MapFit({ objs = {} }, 12, 701, 467.33)
	T.eq(k, 1, "nothing known: the whole zone")
	T.eq(x, 50)
	T.eq(y, 50)
end)
