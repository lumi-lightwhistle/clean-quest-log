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
	ns.PickTurnin() -- the turn-in picked (S.obj "end")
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
	T.eq(ns.S.obj, "end", "the picked turn-in kept")
	-- another quest: the place and the zone go
	ns.S.mapZ = AZ
	ns.SelectQuest(6184)
	T.eq(ns.S.obj, nil)
	T.eq(ns.S.mapZ, nil)
	T.ok(q, "the model's quest")
end)

T.test("the page's turn-in line: the map icon on its left; a click picks the turn-in, the map on its zone", function()
	local ns = open(92069, opts(WOLVES))
	local P = ns.F.pageBlocks
	T.ok(P.metaIcon:IsShown(), "the icon")
	local kb, ib, LK = box(ns, P.metaKey), box(ns, P.metaIcon), ns.Layout.link
	T.near(kb.x, ib.x + LK.icon + LK.gap, TOL, "the key after the icon and the chain link's gap")
	T.near(ib.w, LK.icon, TOL, "the chain link's icon size")
	local bb, vb = box(ns, P.metaBtn), box(ns, P.metaVal)
	T.near(bb.x, ib.x, TOL, "the link from the icon")
	T.near(bb.x + bb.w, vb.x + vb.w, TOL, "to the value's end")
	ns.SetDrawer(true)
	P.metaBtn:Click()
	T.eq(ns.S.want, false, "the chain's drawer shut: the whole map shows (the user, 14 Dec)")
	T.eq(CleanQuestLogCharDB.drawerWant, false, "saved, as the map's button does")
	T.eq(ns.DrawerIsOpen(), false)
	T.eq(ns.S.obj, "end")
	T.eq(ns.S.mapZ, 16)
	T.eq(ns.F.mapCtx.ui, AZ_UI, "the map on the turn-in's zone")
	-- the icons idea off: no icon, the words from the line's start
	ns.SetIdea("icons", false)
	T.eq(P.metaIcon:IsShown(), false, "no icon")
	T.near(box(ns, P.metaKey).x, ib.x, TOL, "the key where the icon was")
	ns.SetIdea("icons", true)
end)

T.test("the turn-in line under the pointer: hot blue, underlined, the icon lit; a tooltip says what a click does", function()
	local ns = open(92069, opts(WOLVES))
	local P, C = ns.F.pageBlocks, ns.C
	T.eq(P.metaUnder:IsShown(), false)
	T.eq(P.metaIconHi:IsShown(), false)
	P.metaBtn:GetScript("OnEnter")(P.metaBtn)
	local r, g, b = P.metaKey:GetTextColor()
	T.near(r + g + b, C.turninHot[1] + C.turninHot[2] + C.turninHot[3], 0.001, "hot blue")
	T.ok(P.metaUnder:IsShown(), "underlined")
	T.ok(P.metaIconHi:IsShown(), "the icon lit")
	T.eq(P.metaIconHi._calls.SetBlendMode[1], "ADD")
	local lines = WOW.tooltip.lines
	T.ok(lines[1].text:find("^Turn in to "), "the NPC")
	T.ok(lines[2].text:find(P.metaBtn.at, 1, true), "where")
	T.ok(lines[#lines].text:find("^Click to show .+ on the map$"), "what a click does")
	P.metaBtn:GetScript("OnLeave")(P.metaBtn)
	T.eq(P.metaUnder:IsShown(), false)
	T.eq(P.metaIconHi:IsShown(), false)
	r = P.metaKey:GetTextColor()
	T.near(r, C.turnin[1], 0.001, "back to blue")
end)

T.test("Questie still loading: the turn-in link says the map needs Questie and opens nothing", function()
	local ns = open(6184, { ready = false })
	ns.lastToast = nil
	T.eq(ns.PickTurnin(), false)
	T.eq(ns.lastToast, "The map needs Questie")
end)
