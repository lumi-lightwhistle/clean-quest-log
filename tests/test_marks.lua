-- marks (MM4; the user, 14 Dec: only what the game draws, plus the hover's glow): the game's own quest area on
-- Blizzard's docked map (UI/Frame/MapMarks.lua). The settings saved and validated, their checkboxes and the zoom note
-- in the cog's Map and Questie groups; the pick's blob (our QuestPOIFrame at the quest's map); nothing for a quest the
-- game has no POI for; pins: no area for the pick; a hovered list row's quest: its area and a glow per open spawn point
-- in the shown zone (capped; none for the pick, another zone or a ready quest), skipped where Questie glows it itself;
-- no Questie: no glow; nothing while the map shows another zone or isn't docked, back when it is.

local AZ, AZ_UI = 16, 1447
local DESO, DESO_UI = 405, 1443
local CW, CH = 1002, 668 -- the canvas (WorldMapFrame.ScrollContainer.Child) as the game makes it docked

-- 92069 in Azshara: a pack of wolves and one far off (two clusters), Ogtinc the turn-in; 6805 (in progress) with
-- spawns in Azshara, 3509 (in progress) in Desolace, 6804 ready (nothing to do).
local function places(F)
	F.npcs[90001] = { name = "Plague Wolf", zoneID = AZ,
		spawns = { [AZ] = { { 40, 50 }, { 41, 51 }, { 40.5, 49 }, { 70, 20 } } } }
	F.npcs[99001] = { name = "Ogtinc", zoneID = AZ, spawns = { [AZ] = { { 42.4, 42.6 } } } }
	F.npcs[90002] = { name = "Rumbler", zoneID = AZ, spawns = { [AZ] = { { 20, 80 } } } }
	F.npcs[90003] = { name = "Beast", zoneID = DESO, spawns = { [DESO] = { { 30, 30 } } } }
	F.npcs[90004] = { name = "Naga", zoneID = AZ, spawns = { [AZ] = { { 60, 60 } } } }
	F.quests[92069] = { name = "Claws That Rend, Tusks that Gore", questLevel = 56, zoneOrSort = AZ,
		preQuestSingle = {}, preQuestGroup = {}, childQuests = {}, startedBy = { {}, {}, {} },
		finishedBy = { { 99001 }, {}, {} } }
end

local function extra()
	return {
		[92069] = { objectives = { { { 90001, "Plague Wolf" } }, {}, {} } },
		[6805] = { name = "Stormers and Rumblers", questLevel = 57, zoneOrSort = AZ, objectives = { { { 90002, "Rumbler" } }, {}, {} } },
		[3509] = { name = "The Name of the Beast", questLevel = 58, zoneOrSort = DESO, objectives = { { { 90003, "Beast" } }, {}, {} } },
		[6804] = { name = "Poisoned Water", questLevel = 56, zoneOrSort = AZ, objectives = { { { 90004, "Naga" } }, {}, {} } },
	}
end

-- A stand-in WorldMapFrame with its canvas (as test_mapmode's, plus ScrollContainer.Child); OpenWorldMap queues the
-- game's open, deliver() runs it.
local function fakeMap()
	local w = CreateFrame("Frame", "WorldMapFrame", UIParent)
	w:Hide()
	w:SetSize(702, 534)
	w:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, 0)
	w.mapID, w.maxed, w.queue, w.zooms = 1453, false, {}, 0
	function w.GetMapID(self)
		return self.mapID
	end
	function w.IsMaximized(self)
		return self.maxed
	end
	function w.GetHitRectInsets()
		return 0, 0, 0, 0
	end
	function w.InstantPanAndZoom(self)
		self.zooms = self.zooms + 1
	end
	local sc = CreateFrame("Frame", nil, w)
	w.ScrollContainer = sc
	sc.Child = CreateFrame("Frame", nil, sc)
	sc.Child:SetSize(CW, CH)
	sc.Child:SetScale(0.7)
	sc.Child:SetPoint("TOPLEFT", sc, "TOPLEFT", 0, 0)
	w.NavBar = CreateFrame("Frame", nil, w)
	w.BorderFrame = CreateFrame("Frame", nil, w)
	w.SidePanelToggle = CreateFrame("Button", nil, w)
	QuestMapFrame = CreateFrame("Frame", "QuestMapFrame", w)
	QuestMapFrame:Hide()
	SetCVar = function(k, v)
		WOW.cvars[k] = v ~= nil and tostring(v) or nil
	end
	C_Map.OpenWorldMap = function(ui)
		w.queue[#w.queue + 1] = ui or false
	end
	function w.deliver()
		local q = w.queue
		w.queue = {}
		for _, ui in ipairs(q) do
			w:Show()
			if ui then
				w.mapID = ui
			end
			WOW.Fire("WORLD_MAP_OPEN", ui or nil)
		end
		WOW.NextFrame()
	end
	return w
end

local function dockOpen(db, onMap)
	T.MockLog()
	local w = fakeMap()
	WOW.questsOnMap[AZ_UI] = onMap or {}
	local F = T.FakeQuestie({ zones = { ui = { [AZ] = AZ_UI, [DESO] = DESO_UI } }, extra = extra() })
	places(F)
	local ns = T.Load({ db = db, cdb = { selected = 92069, drawerWant = true } })
	ns.Show()
	w.deliver()
	w.deliver()
	T.ok(ns.MapDock.Docked(), "docked")
	return ns, w
end

local function blob(ns, kind)
	local b = ns.MapMarks.blobs and ns.MapMarks.blobs[kind]
	return b and b:IsShown() and b or nil
end

----------------------------------------
-- The settings and the menu
----------------------------------------
T.test("the settings: saved, validated, the defaults left unset; the old Other quests dropped", function()
	T.MockLog()
	T.FakeQuestie()
	local ns = T.Load({ db = { mapShows = "pins", mapHover = "off", mapOthers = "dim" } })
	T.eq(ns.MapShows(), "pins")
	T.eq(ns.MapHover(), "off")
	T.eq(CleanQuestLogDB.mapOthers, nil, "Other quests (our dimmed areas) is gone")
	ns = T.Load({ db = { mapShows = "areas", mapHover = 1 } })
	T.eq(CleanQuestLogDB.mapShows, nil, "our own areas dropped")
	T.eq(CleanQuestLogDB.mapHover, nil)
	T.eq(ns.MapShows(), "blob", "the game's area by default")
	T.eq(ns.MapHover(), "on", "hover shows its place")
	ns = T.Load({ db = { mapShows = "blob", mapHover = "on" } })
	T.eq(CleanQuestLogDB.mapShows, nil, "the default not saved")
	T.eq(CleanQuestLogDB.mapHover, nil)
	ns.SetMapShows("pins")
	T.eq(CleanQuestLogDB.mapShows, "pins")
	ns.SetMapShows("glow")
	T.eq(CleanQuestLogDB.mapShows, "blob")
end)

T.test("the cog: Map > the picked quest's area, hover, the zoom note; Questie > glow, skip; the menu stays open", function()
	local m = T.FakeMenu()
	local ns = dockOpen(nil, { 92069 })
	ns.F.cog:GetScript("OnClick")(ns.F.cog)
	local map = m.Find(m.items, "Map").items
	T.eq(m.Shape(map), "c:Show the picked quest's area | c:Hovering a quest in the list shows it on the map"
		.. " | b:The game's map can't be zoomed by add-ons")
	T.eq(m.Find(map, "Other quests"), nil, "no Other quests")
	T.eq(map[3].enabled, false, "the zoom note, greyed")
	local shows = map[1]
	T.ok(shows.isSel(), "the game's area by default")
	T.ok(blob(ns, "pick"), "drawn")
	T.eq(shows.setSel(), MenuResponse.Refresh, "the menu stays open")
	T.eq(CleanQuestLogDB.mapShows, "pins")
	T.eq(blob(ns, "pick"), nil, "redrawn at once: pins only")
	T.eq(map[2].setSel(), MenuResponse.Refresh)
	T.eq(CleanQuestLogDB.mapHover, "off")
	local qs = m.Find(m.items, "Questie").items
	T.eq(m.Shape(qs), "c:Glow where to go when hovering a quest | c:Skip our glow when Questie already glows it")
	T.eq(qs[1].setSel(), MenuResponse.Refresh)
	T.eq(CleanQuestLogDB.mapHoverGlow, false)
	T.eq(qs[2].setSel(), MenuResponse.Refresh)
	T.eq(CleanQuestLogDB.mapGlowSkip, false)
	MenuUtil, MenuResponse = nil, nil
end)

----------------------------------------
-- The quest on the map
----------------------------------------
T.test("blob: our QuestPOIFrame at the quest's map draws the pick, Blizzard's textures and alphas", function()
	local ns, w = dockOpen(nil, { 92069, 6805 })
	local host, child = ns.MapMarks.host, w.ScrollContainer.Child
	T.ok(host and host:IsShown(), "our frame")
	T.eq(host:GetParent(), child, "on the map's canvas")
	T.eq(host._all, child, "all over it")
	T.eq(host:IsMouseEnabled(), false, "takes no mouse")
	T.eq(host:GetFrameLevel(), ns.Layout.mm.marks.level, "at the game's quest blob level (over the art and fog)")
	local b = blob(ns, "pick")
	T.ok(b, "the pick's blob shown")
	T.eq(b.mapID, AZ_UI, "SetMapID(ui)")
	T.eq(table.concat(b.blobs, ","), "92069", "DrawBlob(sel, true)")
	T.eq(b.fill, "Interface\\WorldMap\\UI-QuestBlob-Inside")
	T.eq(b.border, "Interface\\WorldMap\\UI-QuestBlob-Outside")
	T.eq(b.fillAlpha, 128)
	T.eq(b.borderAlpha, 192)
	T.eq(b.scalar, 1.0)
	T.eq(b:IsMouseEnabled(), false)
	T.eq(ns.MapMarks.marks, nil, "nothing drawn of ours")
	T.eq(w.zooms, 0, "never zoomed")
end)

T.test("a quest the game has no POI for on this map: no area at all (never a wrong one); pins: nothing", function()
	local ns = dockOpen(nil, { 6805 })
	T.eq(blob(ns, "pick"), nil, "no blob")
	T.eq(ns.MapMarks.marks, nil, "and nothing of ours")
	local ns2 = dockOpen({ mapShows = "pins" }, { 92069 })
	T.eq(blob(ns2, "pick"), nil, "pins only: nothing")
end)

T.test("hover: a quest row under the pointer shows the game's area, dimmer than the pick; off does nothing", function()
	local ns = dockOpen(nil, { 92069, 6805 })
	ns.SetSearch("Stormers") -- 6805's row in view
	local row
	for _, r in ipairs(ns.F.rows) do
		if r:IsShown() and r.data and r.data.kind == "quest" and r.data.q.id == 6805 then
			row = r
		end
	end
	T.ok(row, "6805's row")
	row:GetScript("OnEnter")(row)
	local h = blob(ns, "hover")
	T.ok(h, "its area")
	T.eq(table.concat(h.blobs, ","), "6805")
	T.eq(h.fillAlpha, ns.C.markBlob.hover[1], "dimmer than the pick")
	T.ok(ns.C.markBlob.hover[1] < ns.C.markBlob.pick[1])
	T.ok(blob(ns, "pick"), "the pick's still drawn")
	row:GetScript("OnLeave")(row)
	T.eq(blob(ns, "hover"), nil, "cleared on leave")
	ns.MarkHover(3509)
	T.eq(blob(ns, "hover"), nil, "a quest the game has no POI for here: nothing")
	ns.MarkHover(92069)
	T.eq(blob(ns, "hover"), nil, "the pick itself: nothing more")
	ns.MarkHover(nil)
	ns.SetMapHover("off")
	row:GetScript("OnEnter")(row)
	T.eq(blob(ns, "hover"), nil, "off: does nothing")
end)

----------------------------------------
-- The hover's glow (Questie's spawn points)
----------------------------------------
-- The shown glows: { x, y, size } on our canvas, in draw order; each checked for the game's glow, added, warm.
local function shownGlows(ns)
	local out = {}
	for _, t in ipairs(ns.MapMarks.glows or {}) do
		if t:IsShown() and t:GetParent():IsShown() then
			local _, rel, rp, x, y = t:GetPoint(1)
			T.eq(rel, ns.MapMarks.host, "on our frame")
			T.eq(rp, "TOPLEFT")
			T.eq(t:GetAtlas(), "UI-QuestPoi-OuterGlow", "the game's POI glow")
			T.eq(t._calls.SetBlendMode[1], "ADD", "added light")
			local r, g, b = t:GetVertexColor()
			T.near(r, ns.C.markGlow[1], 0.001)
			T.near(g, ns.C.markGlow[2], 0.001)
			T.near(b, ns.C.markGlow[3], 0.001)
			out[#out + 1] = { x = x, y = -y, size = t:GetWidth() }
		end
	end
	return out
end

T.test("glow: a hovered quest's spawn points in the shown zone, one glow each, over the blobs; none for the pick", function()
	local ns = dockOpen(nil, { 92069, 6805 })
	T.eq(#shownGlows(ns), 0, "nothing for the pick alone")
	ns.MarkHover(6805)
	local g = shownGlows(ns)
	T.eq(#g, 1, "6805's one Rumbler")
	T.near(g[1].x, 20 / 100 * CW, 0.01)
	T.near(g[1].y, 80 / 100 * CH, 0.01)
	T.eq(g[1].size, ns.Layout.mm.marks.glow)
	T.ok(blob(ns, "hover"), "the game's area too")
	local gf = ns.MapMarks.glows[1]:GetParent()
	T.ok(gf:GetFrameLevel() > blob(ns, "pick"):GetFrameLevel(), "the glows over both areas")
	T.eq(gf:IsMouseEnabled(), false, "take no mouse")
	-- a quest the game has no area for still glows (classic quests): 92069's wolves while 6805 is picked
	ns.SelectQuest(6805)
	ns.MarkHover(92069)
	T.eq(#shownGlows(ns), 4, "the pack of three and the far one")
	-- the pick itself: no glow
	ns.MarkHover(6805)
	T.eq(#shownGlows(ns), 0, "none for the pick")
	-- another zone's quest: none
	ns.MarkHover(3509)
	T.eq(#shownGlows(ns), 0, "Desolace's beast: not on this map")
	-- a ready quest: nothing to do, none
	ns.MarkHover(6804)
	T.eq(#shownGlows(ns), 0, "ready: none")
	ns.MarkHover(nil)
	T.eq(#shownGlows(ns), 0, "cleared on leave")
	-- the settings: the glow off, hover off; the pick's area off leaves the hover alone
	ns.SetMapHoverGlow(false)
	ns.MarkHover(92069)
	T.eq(#shownGlows(ns), 0, "glow off")
	ns.SetMapHoverGlow(true)
	T.eq(#shownGlows(ns), 4, "on again at once")
	ns.SetMapShows("pins")
	T.eq(#shownGlows(ns), 4, "the picked quest's area off: the hover still glows")
	T.eq(blob(ns, "pick"), nil)
	ns.SetMapHover("off")
	T.eq(#shownGlows(ns), 0, "hover off: nothing")
end)

T.test("glow: capped at L.mm.marks.max a draw", function()
	T.MockLog()
	local w = fakeMap()
	WOW.questsOnMap[AZ_UI] = {}
	local F = T.FakeQuestie({ zones = { ui = { [AZ] = AZ_UI, [DESO] = DESO_UI } }, extra = extra() })
	places(F)
	local many = {}
	for i = 1, 450 do
		many[i] = { (i % 90) + 5, math.floor(i / 90) * 10 + 5 }
	end
	F.npcs[90002].spawns = { [AZ] = many }
	local ns = T.Load({ cdb = { selected = 92069, drawerWant = true } })
	ns.Show()
	w.deliver()
	w.deliver()
	ns.MarkHover(6805)
	T.eq(#shownGlows(ns), ns.Layout.mm.marks.max, "400, no more")
	T.eq(ns.Layout.mm.marks.max, 400)
end)

T.test("Questie's own glow: skipped for its focused quest with always-glow on (a number or \"id index\"); not when off", function()
	local ns = dockOpen(nil, { 92069, 6805 })
	Questie.db = { profile = { alwaysGlowMap = true }, char = { TrackerFocus = 6805 } }
	T.eq(ns.Questie.GlowsQuest(6805), true)
	T.eq(ns.Questie.GlowsQuest(92069), false, "another quest")
	ns.MarkHover(6805)
	T.eq(#shownGlows(ns), 0, "Questie glows it already: ours skipped")
	T.ok(blob(ns, "hover"), "the game's area still shown")
	Questie.db.char.TrackerFocus = "6805 2" -- one objective focused
	T.eq(ns.Questie.GlowsQuest(6805), true, "the string form")
	ns.SetMapGlowSkip(false)
	T.eq(#shownGlows(ns), 1, "the skip off: ours too")
	ns.SetMapGlowSkip(true)
	T.eq(#shownGlows(ns), 0)
	Questie.db.profile.alwaysGlowMap = false
	T.eq(ns.Questie.GlowsQuest(6805), false, "always-glow off: Questie fades it like the rest")
	ns.RenderMarks()
	T.eq(#shownGlows(ns), 1, "ours shows")
	Questie.db.profile.alwaysGlowMap = true
	Questie.db.char.TrackerFocus = "92069"
	T.eq(ns.Questie.GlowsQuest(6805), false, "focus on another quest")
	ns.RenderMarks()
	T.eq(#shownGlows(ns), 1)
	-- half a Questie: no db, no profile, no char, no focus: false, no error, nothing written
	for _, db in ipairs({ nil, {}, { profile = { alwaysGlowMap = true } }, { char = { TrackerFocus = 6805 } },
		{ profile = { alwaysGlowMap = true }, char = {} } }) do
		Questie.db = db
		T.eq(ns.Questie.GlowsQuest(6805), false)
	end
	local db = setmetatable({}, { __index = function()
		error("an AceDB section made on read")
	end })
	Questie.db = db
	T.eq(ns.Questie.GlowsQuest(6805), false, "read through rawget")
	T.eq(next(db), nil, "nothing written")
	Questie = nil
	T.eq(ns.Questie.GlowsQuest(6805), false, "no Questie")
	T.eq(ns.Questie.Loaded(), false)
end)

T.test("no Questie: the hover shows the game's area only, no glow, no error", function()
	T.MockLog()
	local w = fakeMap()
	WOW.questsOnMap[AZ_UI] = { 92069, 6805 }
	local ns = T.Load({ cdb = { selected = 92069, drawerWant = true } })
	ns.Show()
	w.deliver()
	w.deliver()
	T.eq(ns.Questie.Loaded(), false)
	ns.MarkHover(6805)
	T.eq(#shownGlows(ns), 0, "no glow")
	T.eq(ns.lastError, nil)
end)

----------------------------------------
-- When ours shows
----------------------------------------
T.test("another zone browsed: ours hidden; back on the quest's zone: redrawn; released or not docked: none", function()
	local ns, w = dockOpen(nil, { 92069 })
	local host = ns.MapMarks.host
	T.ok(host:IsShown())
	w.mapID = 947 -- the user browses to Azeroth
	WOW.NextFrame()
	T.eq(host:IsShown(), false, "hidden on another map")
	w.mapID = AZ_UI
	WOW.NextFrame()
	T.ok(host:IsShown(), "back")
	T.ok(blob(ns, "pick"), "drawn again")
	ns.MarkHover(6805)
	ns.Hide()
	T.eq(host:IsShown(), false, "released with the window")
	T.eq(ns.MapMarks.hover, nil, "the hover forgotten")
	-- no docked map (the game's map absent): nothing of ours is made
	WorldMapFrame, QuestMapFrame, C_Map.OpenWorldMap = nil, nil, nil
	T.MockLog()
	local F = T.FakeQuestie({ zones = { ui = { [AZ] = AZ_UI } }, extra = extra() })
	places(F)
	local ns2 = T.Load({ cdb = { selected = 92069 } })
	ns2.Show()
	WOW.NextFrame()
	T.eq(ns2.MapMarks.host, nil, "not docked: nothing made")
end)
