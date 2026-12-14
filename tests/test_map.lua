-- map (build 3): the zone map at the top of the pane: the game's art tiles and explored overlays across the pane at
-- the map's aspect, Questie's pins (by Questie's own icon paths) at each objective's biggest area and the turn-in, a
-- pin picked from the map (the selection panel's objective and turn-in states), close pins under a
-- "+N" bead and far ones held on the edge of the folded strip, a dungeon on its own map with its chips, "No places
-- known", the player's arrow, and the page's turn-in line opening the pane with the turn-in picked.
local TOL = 0.01

local PINS = "Interface\\AddOns\\Questie\\Icons\\"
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

local function shown(list)
	local out = {}
	for _, f in ipairs(list or {}) do
		if f:IsShown() then
			out[#out + 1] = f
		end
	end
	return out
end

local function pinFor(ns, key)
	for _, b in ipairs(shown(ns.F.mapPinList)) do
		if b.place and b.place.key == key then
			return b
		end
	end
	return nil
end

T.test("the art: the zone's tiles across the pane at the map's aspect, the explored overlays above them", function()
	local ns = open(6184, opts(WOLVES), function()
		local tiles = {}
		for i = 1, 12 do
			tiles[i] = 5000 + i
		end
		WOW.mapArt[WPL_UI] = { layer = { layerWidth = 1002, layerHeight = 668, tileWidth = 256, tileHeight = 256 },
			tiles = tiles }
		WOW.explored[WPL_UI] = { { textureWidth = 300, textureHeight = 200, offsetX = 100, offsetY = 50,
			fileDataIDs = { 7001, 7002 } }, { textureWidth = 10, textureHeight = 10, offsetX = 0, offsetY = 0,
			fileDataIDs = { 7003 }, isShownByMouseOver = true } }
	end)
	local F = ns.F
	local m = box(ns, F.map)
	T.near(m.w, 254.6, TOL, "the pane's width")
	T.near(m.h, 169.8, TOL, "the map's aspect")
	local tiles = shown(F.mapTiles)
	T.eq(#tiles, 14, "4 x 3 tiles and the explored overlay's 2 (not the mouse-over one)")
	local k = 254.6 / 1002
	local t1 = box(ns, tiles[1], F.mapCanvas)
	T.near(t1.w, 256 * k, TOL)
	T.near(t1.x, 0, TOL)
	local t6 = box(ns, tiles[6], F.mapCanvas)
	T.near(t6.x, 256 * k, TOL, "row 2, column 2")
	T.near(t6.y, 256 * k * 668 / 668 * (169.8 / 254.6) / (668 / 1002), 0.05)
	local ex = box(ns, tiles[13], F.mapCanvas)
	T.near(ex.x, 100 * k, TOL, "the overlay at its offset")
	T.eq(select(1, tiles[13]:GetDrawLayer()), "BACKGROUND")
	T.eq(select(2, tiles[13]:GetDrawLayer()), 2, "above the tiles (1)")
	T.eq(tiles[13]:GetTexture(), 7001)
	T.ok(F.mapHasArt, "art drawn")
	-- no art for the map: no tiles, the map's own fill stays
	WOW.mapArt[WPL_UI] = nil
	F.mapArtKey = nil
	ns.RenderDrawer()
	T.eq(#shown(F.mapTiles), 0)
	T.eq(F.mapHasArt, false)
end)

T.test("pins: each objective at its biggest area with Questie's icon, close pins under +N; the turn-in", function()
	local ns = open(92069, opts(WOLVES))
	local F = ns.F
	local wolf = pinFor(ns, 1)
	T.ok(wolf, "the wolves' pin")
	T.eq(wolf.icon:GetTexture(), PINS .. "slay.blp")
	local pelt = pinFor(ns, 3)
	T.eq(pelt, nil, "the pelts share the wolves' place: under the bead")
	local beads = shown(F.mapBeads)
	T.eq(#beads, 1)
	T.eq(beads[1].text:GetText(), "+2", "the ghouls and the pelts")
	local wb, bb = box(ns, wolf, F.map), box(ns, beads[1], F.map)
	T.near(bb.x + bb.w / 2, wb.x + wb.w / 2 + 11, TOL, "11 right of the pin")
	-- the wolves' pin at their pack's centre
	local v = F.mapView
	T.near(wb.x + wb.w / 2, (40 + 41 + 40.5) / 3 / 100 * v.iw - v.ox, 0.05)
	local e = pinFor(ns, "end")
	T.ok(e, "the turn-in's pin")
	T.eq(e.icon:GetTexture(), PINS .. "complete.blp")
	T.ok(#shown(F.mapAreas) >= 1, "the lit area")
	-- a quest ready to turn in (6184): its objectives done, only the turn-in pinned
	local ns2 = open(6184, opts(WOLVES))
	T.eq(pinFor(ns2, 1), nil, "no objective pins")
	T.ok(pinFor(ns2, "end"), "the turn-in")
end)

T.test("a pin picks the objective: the panel's name, verb and zone; again lets it go", function()
	local ns = open(92069, opts(WOLVES))
	local F = ns.F
	pinFor(ns, 1):Click()
	T.eq(ns.S.obj, 1)
	T.eq(F.trayState, "objective")
	T.eq(F.trayText.title:GetText(), "Plague Wolf")
	T.eq(F.trayText.sub:GetText(), "Kill \194\183 Azshara")
	T.near(box(ns, pinFor(ns, 1)).w, 12 * 1.25, TOL, "the picked pin a quarter bigger")
	pinFor(ns, 1):Click()
	T.eq(ns.S.obj, nil, "picked again: let go")
	T.eq(F.trayState, "quest")
	-- no chain: no sub-header, the objectives lead the panel; picking the pelt's place (its pin is under the bead)
	T.eq(F.chainSub:IsShown(), false, "no chain: no sub-header")
	T.ok(F.placesHead:IsShown(), "the objectives lead the panel")
	ns.PickPlace(3, AZ)
	T.eq(ns.S.obj, 3)
	T.eq(F.trayText.sub:GetText(), "Collect \194\183 Azshara")
	T.ok(pinFor(ns, 3), "a picked pin comes out from under the bead")
	-- a chained quest: no objectives; a chain row picked, the step wins and the place goes
	local ns2 = open(6184, opts(WOLVES))
	local F2 = ns2.F
	T.eq(F2.placesHead:IsShown(), false, "a chain: the card alone")
	T.eq(F2.chainSub.label:GetText(), "Quest chain")
	ns2.PickPlace("end")
	T.eq(ns2.S.obj, "end")
	F2.chainRows[1]:Click()
	T.eq(ns2.S.obj, nil)
	T.eq(ns2.S.pick, 1)
end)

T.test("a picked place is never hidden under a bead: the turn-in beside the pack gives way", function()
	local ns = open(92069, opts(WOLVES), function(F)
		F.npcs[99001].spawns = { [AZ] = { { 40.5, 50 } } }
	end)
	T.ok(pinFor(ns, "end"), "nothing picked: the turn-in leads")
	T.eq(pinFor(ns, 1), nil, "the wolves under its bead")
	ns.PickPlace(1)
	T.ok(pinFor(ns, 1), "the picked wolves shown")
	T.eq(pinFor(ns, "end"), nil, "the turn-in under the bead now")
	ns.PickPlace("end")
	T.ok(pinFor(ns, "end"), "the turn-in picked: shown")
end)

T.test("a new quest drops the picked place and zone; a zone the quest no longer touches is dropped", function()
	local gem = { { { 90001, "Plague Wolf" } }, {}, { { 90005, "Deadmines Gem" } } }
	local ns = open(92069, opts(gem))
	local F = ns.F
	ns.PickPlace(1)
	ns.ChooseMapZone(1581)
	T.eq(F.mapUi, 291)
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
	T.eq(F.mapUi, AZ_UI, "back on the quest's zone")
	T.eq(ns.S.obj, 1, "the picked wolves kept")
	-- another quest: the place and the zone go
	ns.ChooseMapZone(AZ)
	ns.SelectQuest(6184)
	T.eq(ns.S.obj, nil)
	T.eq(ns.S.mapZ, nil)
	T.ok(q, "the model's quest")
end)

T.test("the art is drawn once per zone and size: a redraw of the same quest leaves it", function()
	local ns = open(92069, opts(WOLVES))
	local K, n = ns.DrawerKit, 0
	local keep = K.DrawArt
	K.DrawArt = function(...)
		n = n + 1
		return keep(...)
	end
	ns.RenderDrawer()
	ns.PickPlace(1)
	T.eq(n, 0, "same zone, same size: no redraw")
	ns.FoldMap(true)
	T.eq(n, 1, "the strip's size: drawn again")
	ns.RenderDrawer()
	T.eq(n, 1, "the art keys on the zone and its overlays, not the selected quest (B7)")
	local ui = ns.F.mapUi
	WOW.explored[ui] = WOW.explored[ui] or {}
	table.insert(WOW.explored[ui], { textureWidth = 256, textureHeight = 256, offsetX = 0, offsetY = 0,
		fileDataIDs = { 777001 } })
	ns.RenderDrawer()
	T.eq(n, 2, "a newly explored overlay: drawn again")
	K.DrawArt = keep
end)

T.test("the folded strip: 44 high, zoomed on the objective, far pins held on the edge with a pointer", function()
	local ns = open(92069, opts(WOLVES))
	local F = ns.F
	ns.FoldMap(true)
	T.near(box(ns, F.map).h, 44, TOL)
	T.eq(F.mapStripLabel.s1:GetText(), "Azshara")
	T.ok(F.mapStripLabel.s2:GetText():find("Plague Wolf", 1, true) or F.mapStripLabel.s2:GetText():find("Turn in", 1,
		true), F.mapStripLabel.s2:GetText())
	-- the strip centres on the wolves; Ogtinc, 7.4 % north, is above it: held on the top edge, pointing up
	local e = pinFor(ns, "end")
	T.ok(e, "the turn-in's pin")
	T.ok(e.place.angle ~= nil and e.place.angle < 0, "held on the edge, pointing up")
	T.eq(#shown(F.mapPointers), 1, "its pointer")
	T.eq(#shown(F.mapChips), 0, "no chips on the strip")
	ns.FoldMap(false)
	T.near(box(ns, F.map).h, 169.8, TOL)
	T.eq(pinFor(ns, "end").place.angle, nil, "open: the whole zone, nothing held")
	T.eq(#shown(F.mapPointers), 0)
end)

T.test("a dungeon: its own map, \"X is inside\", the chips Inside / Turn in; a chip shows that zone", function()
	local gem = { {}, {}, { { 90005, "Deadmines Gem" } } }
	local ns = open(92069, opts(gem))
	local F = ns.F
	T.eq(F.chainSub:IsShown(), false, "no chain: no sub-header")
	T.ok(F.placesHead:IsShown(), "the objectives lead the panel")
	T.eq(F.mapUi, 291, "the dungeon's own map")
	T.ok(F.mapDungeon:IsShown(), "the dungeon's label")
	T.eq(F.mapDungeon.d2:GetText(), "The Deadmines")
	T.eq(F.mapDungeon.d3:GetText(), "Dungeon \194\183 entrance in Westfall")
	T.ok(F.mapDungeon.d1:GetText():find("is inside", 1, true), F.mapDungeon.d1:GetText())
	local chips = shown(F.mapChips)
	T.eq(#chips, 2)
	T.eq(chips[1].key:GetText(), "Inside")
	T.eq(chips[1].name:GetText(), "The Deadmines")
	T.eq(chips[2].key:GetText(), "Turn in")
	T.eq(chips[2].name:GetText(), "Azshara")
	chips[2]:Click()
	T.eq(ns.S.mapZ, 16)
	T.eq(F.mapUi, 1447)
	T.eq(F.mapDungeon:IsShown(), false)
	T.ok(pinFor(ns, "end"), "the turn-in's pin in its zone")
	pinFor(ns, "end"):Click()
	T.eq(ns.S.obj, "end")
	T.eq(F.trayState, "turnin")
	T.eq(F.trayText.badge:GetText(), "TURN IN")
	T.eq(F.trayText.title:GetText(), "Ogtinc")
	T.eq(F.trayText.sub:GetText(), "Azshara \194\183 42.4, 42.6")
	-- Map mode's map (the drawn fallback): no chips (the user, docs/decisions.md "Map mode")
	ns.SetMode("map")
	T.ok(ns.F.map:IsShown())
	T.eq(#shown(F.mapChips), 0, "no chips in Map mode")
	ns.SetMode("lumi")
end)

T.test("a dungeon with no map art: its entrance zone's map, the door pinned; its name from ZoneDB", function()
	local gem = { {}, {}, { { 90005, "Deadmines Gem" } } }
	local o = opts(gem)
	o.zones.ui[40] = 1436 -- the entrance zone, Westfall
	local ns = open(92069, o, function()
		WOW.mapArt[1436] = { layer = { layerWidth = 1002, layerHeight = 668, tileWidth = 256, tileHeight = 256 },
			tiles = { 5001 } }
		WOW.mapInfo = { [1436] = { name = "Westfall" } }
		WOW.areaNames[1581] = nil -- Questie's own dungeon IDs are no area in this client
	end)
	local F = ns.F
	T.eq(F.mapUi, 1436, "the entrance zone's map, not the dungeon's (no art)")
	T.ok(F.mapHasArt, "its art drawn")
	T.ok(F.mapDungeon:IsShown(), "the dungeon's label stays")
	local door
	for _, b in ipairs(shown(F.mapPinList)) do
		if b.place and b.place.atlas == "Dungeon" then
			door = b
		end
	end
	T.ok(door, "the door's pin")
	for _, b in ipairs(shown(F.mapPinList)) do
		T.eq(b.place.atlas, "Dungeon", "no pin at the dungeon's own coordinates on the entrance zone's art")
	end
	T.eq(door.icon:GetAtlas(), "Dungeon")
	T.eq(door.place.title, "The Deadmines")
	T.ok(door:GetFrameLevel() > F.mapDungeon:GetFrameLevel(), "above the dungeon's label")
	T.eq(shown(F.mapChips)[1].name:GetText(), "The Deadmines", "the chip has the dungeon's name, not ?")
	T.eq(ns.Questie.ZoneName(1581), "The Deadmines")
	-- the world map goes to the entrance zone too
	WOW.mapInfo[291] = nil
	T.eq(ns.ShowOnMap({ name = "Gem", zoneID = 1581 }), 1436)
	WOW.mapArt[1436], WOW.mapInfo = nil, nil
end)

T.test("no places: the map dimmed and saying so; a goal picked says No places known for it", function()
	local ns = open(92069) -- not in the fixture: no turn-in, no objectives
	local F = ns.F
	T.ok(F.mapNone:IsShown(), "Questie has no places")
	T.ok(F.mapNone.n1:IsShown())
	T.eq(#shown(F.mapPinList), 0)
	T.ok(F.placesHead:IsShown(), "the log's goals lead the panel")
	local o = ns.MapContext().pl.objs[1]
	T.ok(not o.pts and o.why ~= "inside", "no places for the first goal")
	ns.PickPlace(o.i, o.z)
	T.ok(F.mapNote:IsShown(), "the note")
	T.eq(F.mapNote.text:GetText(), "No places known for " .. o.name)
	T.ok(F.trayText.sub:GetText():find("Questie knows no places", 1, true), F.trayText.sub:GetText())
	local r, g, b = F.trayText.sub:GetTextColor()
	T.near(r, ns.C.trayLabel[1], 1e-6, "dim")
	ns.FoldMap(true)
	T.eq(F.mapStripLabel.s2:GetText(), "No places known")
	T.eq(F.mapNone.n1:IsShown(), false, "the strip: dimmed only")
end)

T.test("the player's arrow: on the map shown, turned to the player's facing; gone off it", function()
	local ns = open(6184, opts(WOLVES), function()
		WOW.playerMap, WOW.playerPos, WOW.facing = WPL_UI, { 0.25, 0.5 }, 1.5
	end)
	local F = ns.F
	WOW.Advance(0.3)
	T.ok(F.mapMe:IsShown(), "the arrow")
	local me = box(ns, F.mapMe, F.map)
	local v = F.mapView
	T.near(me.x + me.w / 2, 25 / 100 * v.iw - v.ox, TOL)
	T.near(me.y + me.h / 2, 50 / 100 * v.ih - v.oy, TOL)
	T.eq(F.mapMe._calls.SetRotation[1], 1.5)
	WOW.playerMap = 1436
	WOW.Advance(0.3)
	T.eq(F.mapMe:IsShown(), false, "another map")
end)

T.test("the page's turn-in line: a map icon where it fits; a click opens the pane with the turn-in picked", function()
	local ns = open(92069, opts(WOLVES))
	local P = ns.F.pageBlocks
	T.ok(P.metaIcon:IsShown(), "the icon")
	local vb, ib = box(ns, P.metaVal), box(ns, P.metaIcon)
	T.near(ib.x, vb.x + vb.w + 4, TOL, "4 after the value")
	T.near(ib.w, 10, TOL)
	ns.SetDrawer(false)
	T.eq(ns.S.want, false)
	P.metaBtn:Click()
	T.eq(ns.S.want, true, "the pane opened")
	T.eq(ns.S.obj, "end")
	T.eq(ns.S.mapZ, 16)
	T.eq(ns.F.trayText.title:GetText(), "Ogtinc")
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

T.test("the warm-up: once Questie is ready, the closed window draws the pane and its map art ahead of the first open",
	function()
		T.MockLog()
		local o = opts(WOLVES)
		o.ready = false
		places(T.FakeQuestie(o))
		local tiles = {}
		for i = 1, 12 do
			tiles[i] = 5000 + i
		end
		WOW.mapArt[WPL_UI] = { layer = { layerWidth = 1002, layerHeight = 668, tileWidth = 256, tileHeight = 256 },
			tiles = tiles }
		local ns = T.Load({ cdb = { selected = 6184, drawerWant = true } })
		local F = ns.F
		WOW.Advance(3)
		T.eq(ns.frame:IsShown(), false)
		T.eq(ns.DrawerIsOpen(), false, "Questie loading: nothing drawn yet")
		T.eq(#shown(F.mapTiles), 0)
		Questie.API.isReady = true
		WOW.Advance(1)
		T.eq(ns.frame:IsShown(), false, "the window stays closed")
		T.ok(ns.DrawerIsOpen(), "the pane drawn")
		T.eq(#shown(F.mapTiles), 12, "the zone's tiles set on their textures")
		T.eq(F.mapTiles[1]:GetTexture(), 5001)
		T.ok(F.drawerChain ~= nil and #F.drawerChain.rows > 0, "the chain worked out")
		T.eq(ns.S.sel, 6184, "the saved selection kept")
		T.eq(ns.cdb.selected, 6184)
		T.eq(ns.Prewarm(), false, "once")
		ns.Show()
		T.ok(ns.DrawerIsOpen() and #shown(F.mapTiles) == 12, "the first open draws the same")
		WOW.mapArt[WPL_UI] = nil
	end)

T.test("the warm-up waits while the window is open, and runs without Questie after a minute", function()
	T.MockLog()
	T.FakeQuestie({ ready = false })
	local ns = T.Load({ cdb = { selected = 6184, drawerWant = true } })
	local I = ns.Input
	ns.Show()
	WOW.Advance(70)
	T.eq(I.warmed, nil, "open: it waits")
	ns.Hide()
	WOW.Advance(1)
	T.eq(I.warmed, true, "closed, past the minute: done without Questie")
	T.eq(ns.DrawerIsOpen(), false, "no pane without Questie")
	T.ok(ns.M ~= nil, "the model built")
	T.eq(I.warmTicker, nil, "the poll stopped")
end)
