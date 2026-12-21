-- maprules: the quest's places, pure rules (build 3; UI/Drawer/Map/MapRules.lua): Questie's objectives matched to the
-- log's goals, each objective's zone and points (its own zone first, a dungeon as "inside"), the zones a quest
-- touches and which one the map shows. No frames.
local function logic()
	return T.Load().Logic
end

local function dungeon(z)
	return z == 1581
end

T.test("Logic.Lower: names compared in lower case with no spaces at either end; a goal matched that way", function()
	local Logic = logic()
	T.eq(Logic.Lower("  Plague Wolf Pelt \t"), "plague wolf pelt")
	T.eq(Logic.Lower(nil), "")
	T.eq(Logic.Lower(12), "12")
	local m = Logic.MatchGoals({ { name = " plague WOLF " } }, { { name = "Rat" }, { name = "Plague Wolf" } })
	T.eq(m[1], 2, "matched despite case and spaces")
	T.eq(Logic.ObjVerb({ goal = { text = "  DESTROY the cart" } }), Logic.ObjVerb({ goal = { text = "destroy the cart" } }),
		"the verb read the same way")
end)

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

T.test("MapClickQuest: a click on Questie's quest icon or Blizzard's quest pin opens that quest, only one in the log", function()
	local Logic = logic()
	local log = { [26] = true, [79008] = true }
	local function onQuest(id)
		return log[id] == true
	end
	T.eq(Logic.MapClickQuest({ questie = true, id = 26, type = "monster" }, onQuest), 26, "Questie's objective icon")
	T.eq(Logic.MapClickQuest({ questie = true, id = 79008, type = "complete" }, onQuest), 79008, "Questie's turn-in")
	T.eq(Logic.MapClickQuest({ pin = true, id = "26" }, onQuest), 26, "Blizzard's quest pin, its id as given")
	T.eq(Logic.MapClickQuest({ questie = true, id = 27, type = "item" }, onQuest), nil, "a quest not in the log: nothing")
	T.eq(Logic.MapClickQuest({ pin = true, id = 27 }, onQuest), nil, "a pin for a quest not taken: nothing")
	T.eq(Logic.MapClickQuest({ questie = true, id = 26, type = "available" }, onQuest), nil, "a quest Questie offers")
	T.eq(Logic.MapClickQuest({ questie = true, id = 26, type = "manual" }, onQuest), nil, "Questie's town icons")
	T.eq(Logic.MapClickQuest({ questie = true, id = 26, type = "monster", manual = true }, onQuest), nil, "a manual icon")
	T.eq(Logic.MapClickQuest({ questie = true, id = 26, type = "monster", mini = true }, onQuest), nil, "the minimap's")
	T.eq(Logic.MapClickQuest({ questie = true, id = 26, type = "monster", mod = true }, onQuest), nil,
		"a modifier or the chat box: Questie's own click")
	T.eq(Logic.MapClickQuest({ pin = true, id = 26, mod = true }, onQuest), nil, "the game's own shift-click")
	T.eq(Logic.MapClickQuest({ id = 26 }, onQuest), nil, "neither an icon nor a pin")
	T.eq(Logic.MapClickQuest({ pin = true, id = 0 }, onQuest), nil, "no quest")
	T.eq(Logic.MapClickQuest({ pin = true, id = 2.5 }, onQuest), nil, "not an id")
	T.eq(Logic.MapClickQuest({ pin = true, id = 26 }, nil), nil, "no log to check: nothing")
	T.eq(Logic.MapClickQuest(nil, onQuest), nil)
end)
