-- places: the selected quest's place for Map mode's map (UI/Frame/MapPlace.lua's ns.MapContext): Questie's places
-- through either data path and in Questie's own order, a dungeon's entrance, the picked place and zone dropped when
-- they go, and the page's turn-in line picking the turn-in (the map on its zone).
local TOL = 0.01

local WPL, WPL_UI = 28, 1422 -- 6184's zone (ready in the mock's log: its objectives done, only the turn-in pinned)
local AZ, AZ_UI = 16, 1447 -- 92069's (in progress)

-- Wolves in a pack in Azshara, their pelts dropped by the same wolves, a ghoul beside the pack, a gem found only in
-- The Deadmines; Ogtinc, 92069's turn-in NPC in the mock.
local function places(F)
	F.npcs[90001] = { name = "Plague Wolf", zoneID = AZ, spawns = { [AZ] = { { 40, 50 }, { 41, 51 }, { 40.5, 49 } } } }
	F.npcs[90002] = { name = "Ghoul", zoneID = AZ, spawns = { [AZ] = { { 40.6, 50.4 } } } }
	F.npcs[90004] = { name = "Defias Gemcutter", zoneID = 1581, spawns = { [1581] = { { -1, -1 } } } }
	F.npcs[99001] = { name = "Ogtinc", zoneID = AZ, spawns = { [AZ] = { { 42.4, 42.6 } } } }
	F.quests[92069] = { name = "Claws That Rend, Tusks that Gore", questLevel = 56, zoneOrSort = AZ,
		preQuestSingle = {}, preQuestGroup = {}, childQuests = {}, startedBy = { {}, {}, {} },
		finishedBy = { { 99001 }, {}, {} } }
end

-- Questie's places for 92069 (objectives: QuestieDB's objectives field), its items and its zones.
local function opts(objectives)
	return { items = { [90003] = { name = "Wolf Pelt", npcDrops = { 90001 } },
		[90005] = { name = "Deadmines Gem", npcDrops = { 90004 } } },
		zones = { ui = { [WPL] = WPL_UI, [1581] = 291, [AZ] = AZ_UI },
			dungeons = { [1581] = { "The Deadmines", { { 40, 42.5, 71.7 } } } } },
		extra = { [92069] = { objectives = objectives } } }
end

local function open(sel, o, setup)
	T.MockLog()
	local F = T.FakeQuestie(o)
	if o and o.zones then
		places(F)
	end
	WOW.areaNames[40], WOW.areaNames[1581] = "Westfall", "The Deadmines"
	if setup then
		setup(F)
	end
	local ns = T.Load({ cdb = { selected = sel, drawerWant = true } })
	ns.Show()
	return ns
end

local WOLVES = { { { 90001, "Plague Wolf" }, { 90002, "Ghoul" } }, {}, { { 90003, "Wolf Pelt" } } }

local function box(ns, region, ref)
	local wl, wt = WOW.AbsRect(ref or ns.frame)
	local l, t, r, b = WOW.AbsRect(region)
	return { x = l - wl, y = wt - t, w = r - l, h = t - b }
end

T.test("Questie's own reordering: an objects-first quest lists its object first", function()
	local o = opts({ { { 90001, "Plague Wolf" } }, { { 90007, "Lost Crate" } }, {} })
	local ns = open(92069, o, function(F)
		F.objects[90007] = { name = "Crate", zoneID = AZ, spawns = { [AZ] = { { 60, 60 } } } }
		LibQuestieDB.ObjectiveFirst = { objectObjectiveFirst = { [92069] = true } }
	end)
	local objs = ns.Questie.Objectives(92069)
	T.eq(objs[1].name, "Lost Crate")
	T.eq(objs[2].name, "Plague Wolf")
end)

T.test("Questie's places through either data path: creatures, items from their droppers or objects, dungeons", function()
	for _, api in ipairs({ "public", "internal" }) do
		local o = opts({ { { 90001, "Plague Wolf" } }, {}, { { 90003, "Wolf Pelt" }, { 90006 } } })
		o.api = api
		o.items[90006] = { name = "Lost Crate", objectDrops = { 90007 } }
		local ns = open(92069, o, function(F)
			F.objects[90007] = { name = "Crate", zoneID = AZ, spawns = { [AZ] = { { 60, 60 } } } }
		end)
		local Q = ns.Questie
		local objs = Q.Objectives(92069)
		T.eq(#objs, 3, api)
		T.eq(objs[1].kind, "slay")
		T.eq(#objs[1].spawns[AZ], 3)
		T.eq(objs[2].kind, "loot", "dropped by the wolves")
		T.eq(#objs[2].spawns[AZ], 3)
		T.eq(objs[3].kind, "object", "found in a crate")
		T.eq(objs[3].name, "Lost Crate", "no text: the item's name")
		T.eq(objs[3].spawns[AZ][1][1], 60)
		T.eq(Q.IsDungeon(1581), true)
		T.eq(Q.IsDungeon(AZ), false)
		local d = Q.Dungeon(1581)
		T.eq(d.name, "The Deadmines")
		T.eq(d.zoneID, 40)
		T.eq(d.x, 42.5)
		T.eq(Q.Dungeon(AZ), nil)
	end
end)

T.test("a new quest drops the picked place and zone; a zone the quest no longer touches is dropped", function()
	local gem = { { { 90001, "Plague Wolf" } }, {}, { { 90005, "Deadmines Gem" } } }
	local ns = open(92069, opts(gem))
	local F = ns.F
	ns.PickPlace(1)
	ns.S.mapZ = 1581
	ns.RenderDrawer()
	T.eq(F.mapCtx.ui, 291, "the chosen zone's map")
	-- the gem done: the Deadmines leave the quest's zones, so the chosen zone goes
	local q = ns.M.byId[92069]
	local gemObj
	for _, o in ipairs(F.mapCtx.pl.objs) do
		if o.name == "Deadmines Gem" then
			gemObj = o
		end
	end
	T.ok(gemObj, "the gem's objective")
	local keep = ns.Logic.MapPlaces
	ns.Logic.MapPlaces = function(...)
		local pl = keep(...)
		for _, o in ipairs(pl.objs) do
			if o.name == "Deadmines Gem" then
				o.done, o.z, o.why = true, nil, nil
			end
		end
		return pl
	end
	ns.RenderDrawer()
	ns.Logic.MapPlaces = keep
	T.eq(ns.S.mapZ, nil, "the chosen zone dropped")
	T.eq(F.mapCtx.ui, AZ_UI, "back on the quest's zone")
	T.eq(ns.S.obj, 1, "the picked wolves kept")
	-- another quest: the place and the zone go
	ns.S.mapZ = AZ
	ns.SelectQuest(6184)
	T.eq(ns.S.obj, nil)
	T.eq(ns.S.mapZ, nil)
	T.ok(q, "the model's quest")
end)

T.test("the page's turn-in line: a map icon where it fits; a click picks the turn-in, the map on its zone", function()
	local ns = open(92069, opts(WOLVES))
	local P = ns.F.pageBlocks
	T.ok(P.metaIcon:IsShown(), "the icon")
	local vb, ib = box(ns, P.metaVal), box(ns, P.metaIcon)
	T.near(ib.x, vb.x + vb.w + 4, TOL, "4 after the value")
	T.near(ib.w, 10, TOL)
	ns.SetDrawer(false)
	P.metaBtn:Click()
	T.eq(ns.S.want, false, "the chain's wish stays")
	T.eq(ns.S.obj, "end")
	T.eq(ns.S.mapZ, 16)
	T.eq(ns.F.mapCtx.ui, AZ_UI, "the map on the turn-in's zone")
	-- a value too long for the icon: the icon left off, the value still the link. The NPC's name is lengthened so the
	-- line fits without the icon but not with it (the stub's text is half its size a character).
	local base = open(6184, opts(WOLVES))
	local M, Lp = base.Layout.meta, base.Layout.ps
	local per = base.Type.body / 2
	local free = Lp.contentW - base.F.pageBlocks.metaKey:GetStringWidth() - M.gap
	local others = #base.F.pageBlocks.metaVal:GetText() - #"Flint Shadowmore"
	local name = ("Flint Shadowmore" .. ("e"):rep(80)):sub(1, math.floor(free / per) - others)
	local ns2 = open(6184, opts(WOLVES), function(F)
		F.npcs[12425].name = name
	end)
	local P2 = ns2.F.pageBlocks
	T.eq(P2.metaWrap:IsShown(), false, "6184's line still one line")
	T.eq(P2.metaIcon:IsShown(), false, "no room for the icon")
	T.ok(P2.metaBtn:IsShown(), "the link")
	T.near(box(ns2, P2.metaBtn).w, box(ns2, P2.metaVal).w, TOL, "the link covers the value")
end)

T.test("Questie still loading: the turn-in link says the map needs Questie and opens nothing", function()
	local ns = open(6184, { ready = false })
	ns.lastToast = nil
	T.eq(ns.PickTurnin(), false)
	T.eq(ns.lastToast, "The map needs Questie")
end)
