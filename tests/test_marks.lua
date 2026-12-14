-- marks (MM4, CQL-session-prompts/29-map-mode/site/mm.js options focus / others / hover, areas and glow): our marks on
-- Blizzard's docked map (UI/Frame/MapMarks.lua). The three settings saved and validated, their radios and the zoom
-- line in the cog's "Map mode options"; the quest's blob (our QuestPOIFrame at the quest's map) and its fallback to our
-- areas; one ring per cluster at its canvas point; one glow per spawn; pins: nothing; the other quests faint, in this
-- zone only; a hovered list row's quest; nothing while the map shows another zone or isn't docked, back when it is.
local TOL = 0.01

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

-- The shown marks: { x, y, w, h, alpha, glow, layer sublevel }, in draw order.
local function shownMarks(ns)
	local out = {}
	for _, t in ipairs(ns.MapMarks.marks or {}) do
		if t:IsShown() then
			local _, rel, rp, x, y = t:GetPoint(1)
			T.eq(rel, ns.MapMarks.host, "on our frame")
			T.eq(rp, "TOPLEFT")
			local _, sub = t:GetDrawLayer()
			out[#out + 1] = { x = x, y = -y, w = t:GetWidth(), h = t:GetHeight(), alpha = t:GetAlpha(), glow = t.glow,
				sub = sub, atlas = t:GetAtlas() }
		end
	end
	return out
end

local function blob(ns, kind)
	local b = ns.MapMarks.blobs and ns.MapMarks.blobs[kind]
	return b and b:IsShown() and b or nil
end

----------------------------------------
-- The settings and the menu
----------------------------------------
T.test("the settings: saved, validated, the defaults left unset", function()
	T.MockLog()
	T.FakeQuestie()
	local ns = T.Load({ db = { mapShows = "glow", mapOthers = "dim", mapHover = "off" } })
	T.eq(ns.MapShows(), "glow")
	T.eq(ns.MapOthers(), "dim")
	T.eq(ns.MapHover(), "off")
	ns = T.Load({ db = { mapShows = "rings", mapOthers = true, mapHover = 1 } })
	T.eq(CleanQuestLogDB.mapShows, nil, "an unknown value dropped")
	T.eq(CleanQuestLogDB.mapOthers, nil)
	T.eq(CleanQuestLogDB.mapHover, nil)
	T.eq(ns.MapShows(), "areas", "our areas by default")
	T.eq(ns.MapOthers(), "off", "the game's buttons only")
	T.eq(ns.MapHover(), "on", "hover shows its place")
	ns = T.Load({ db = { mapShows = "areas", mapHover = "on" } })
	T.eq(CleanQuestLogDB.mapShows, nil, "the default not saved")
	T.eq(CleanQuestLogDB.mapHover, nil)
	ns.SetMapShows("pins")
	T.eq(CleanQuestLogDB.mapShows, "pins")
	ns.SetMapShows("nope")
	T.eq(CleanQuestLogDB.mapShows, "areas")
end)

T.test("the cog: Map mode options > the quest on the map, other quests, hover, the zoom line; the menu stays open", function()
	local items = {}
	local function root(list)
		local r = {}
		function r:CreateTitle(t)
			list[#list + 1] = { kind = "t", text = t }
		end
		function r:CreateDivider() end
		function r:CreateCheckbox() end
		function r:CreateButton(t)
			local sub = {}
			list[#list + 1] = { kind = "b", text = t, items = sub }
			return root(sub)
		end
		function r:CreateRadio(t, isSel, setSel)
			list[#list + 1] = { kind = "r", text = t, isSel = isSel, setSel = setSel }
			return { SetEnabled = function() end }
		end
		return r
	end
	MenuResponse = { Refresh = 2, CloseAll = 4 }
	MenuUtil = { CreateContextMenu = function(owner, gen)
		gen(owner, root(items))
	end }
	local ns = dockOpen()
	ns.F.cog:GetScript("OnClick")(ns.F.cog)
	local function find(list, text)
		for _, it in ipairs(list) do
			if it.text == text then
				return it
			end
		end
	end
	local opts = find(items, "Map mode options").items
	local function texts(sub)
		local out = {}
		for _, it in ipairs(find(opts, sub).items) do
			out[#out + 1] = it.text
		end
		return table.concat(out, " | ")
	end
	T.eq(texts("The quest on the map"), "Our areas | Blizzard's area (quests that have one) | Soft glow | Pins only")
	T.eq(texts("Other quests"), "The game's buttons only | Their areas, dimmed")
	T.eq(texts("Hover a quest in the list"), "Shows its place | Does nothing")
	local zoom = find(opts, "Zoom: the game's map can't be zoomed by an add-on")
	T.ok(zoom and zoom.kind == "t", "the zoom line, a title")
	local shows = find(opts, "The quest on the map").items
	T.ok(shows[1].isSel(), "our areas by default")
	T.eq(shows[1].setSel(), MenuResponse.Refresh, "the menu stays open")
	T.eq(CleanQuestLogDB.mapShows, "areas")
	T.eq(#shownMarks(ns), 2, "redrawn at once: our areas")
	T.eq(find(opts, "Other quests").items[2].setSel(), MenuResponse.Refresh)
	T.eq(CleanQuestLogDB.mapOthers, "dim")
	T.eq(#shownMarks(ns), 3, "and the other quest's")
	T.eq(find(opts, "Hover a quest in the list").items[2].setSel(), MenuResponse.Refresh)
	T.eq(CleanQuestLogDB.mapHover, "off")
	MenuUtil, MenuResponse = nil, nil
end)

----------------------------------------
-- The quest on the map
----------------------------------------
T.test("blob: our QuestPOIFrame at the quest's map draws the pick, Blizzard's textures and alphas; no rings", function()
	local ns, w = dockOpen({ mapShows = "blob" }, { 92069, 6805 })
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
	T.eq(#shownMarks(ns), 0, "no rings")
	T.eq(blob(ns, "other"), nil, "the others: the game's buttons only")
	T.eq(w.zooms, 0, "never zoomed")
end)

T.test("blob: a quest the game has no POI for on this map gets our areas", function()
	local ns = dockOpen(nil, { 6805 })
	T.eq(blob(ns, "pick"), nil, "no blob")
	local m = shownMarks(ns)
	T.eq(#m, 2, "a ring per cluster")
	T.eq(m[1].glow, false)
end)

T.test("areas: one ring per cluster of the objective's spawns, at its canvas point, padded, at least min", function()
	local ns = dockOpen({ mapShows = "areas" }, { 92069 })
	local A = ns.Layout.mm.marks
	T.eq(blob(ns, "pick"), nil, "no blob in areas")
	local m = shownMarks(ns)
	T.eq(#m, 2, "the pack and the one far off")
	-- the pack: x 40-41, y 49-51 (percent of the canvas)
	T.near(m[1].x, 40.5 / 100 * CW, TOL, "the pack's centre x")
	T.near(m[1].y, 50 / 100 * CH, TOL, "and y")
	T.near(m[1].w, 1 / 100 * CW + 2 * A.pad, TOL, "padded past its spawns")
	T.near(m[1].h, 2 / 100 * CH + 2 * A.pad, TOL)
	T.near(m[2].x, 70 / 100 * CW, TOL, "the one far off")
	T.near(m[2].y, 20 / 100 * CH, TOL)
	T.near(m[2].w, math.max(A.min, 2 * A.pad), TOL)
	T.eq(m[1].alpha, ns.C.markAlpha.pick)
	T.eq(m[1].sub, 2, "the pick on top")
	T.eq(ns.MapMarks.marks[1]._texture, ns.MEDIA .. "MapArea", "the MapArea ring")
end)

T.test("glow: one soft glow per spawn point, added light; pins: nothing of ours", function()
	local ns = dockOpen({ mapShows = "glow" }, { 92069 })
	local A = ns.Layout.mm.marks
	local m = shownMarks(ns)
	T.eq(#m, 4, "one per spawn")
	T.eq(m[1].atlas, "UI-QuestPoi-OuterGlow")
	T.eq(ns.MapMarks.marks[1]._calls.SetBlendMode[1], "ADD")
	T.near(m[4].x, 70 / 100 * CW, TOL, "on its point")
	T.near(m[4].y, 20 / 100 * CH, TOL)
	T.near(m[1].w, A.glow, TOL)
	ns.SetMapShows("pins")
	T.eq(#shownMarks(ns), 0, "pins: no marks")
	T.eq(blob(ns, "pick"), nil, "and no blob")
	ns.SetMapOthers("dim")
	ns.MarkHover(6805)
	T.eq(#shownMarks(ns), 0, "not for the others or a hover either")
end)

----------------------------------------
-- Other quests, hover
----------------------------------------
T.test("others dimmed: every other log quest with places in this zone, faint, under the pick", function()
	local ns = dockOpen({ mapShows = "areas", mapOthers = "dim" })
	local m = shownMarks(ns)
	T.eq(#m, 3, "6805's ring, then the pick's two (3509 is in Desolace, 6804 is ready)")
	T.near(m[1].x, 20 / 100 * CW, TOL, "6805's place")
	T.eq(m[1].alpha, ns.C.markAlpha.other, "faint")
	T.eq(m[1].sub, 0, "under the pick")
	T.eq(m[2].alpha, ns.C.markAlpha.pick)
	-- blob: the others the game has a POI for in a second blob frame of ours, faint
	ns.SetMapShows("blob")
	T.eq(#shownMarks(ns), 3, "neither has a POI on the game's map here: our rings for both")
	WOW.questsOnMap[AZ_UI] = { 92069, 6805, 3509 }
	ns.RenderMarks()
	local o = blob(ns, "other")
	T.ok(o, "the others' blob")
	T.eq(table.concat(o.blobs, ","), "6805", "only those with places in this zone")
	T.eq(o.mapID, AZ_UI)
	T.eq(o.fillAlpha, ns.C.markBlob.other[1])
	T.eq(table.concat(blob(ns, "pick").blobs, ","), "92069")
	ns.SetMapOthers("off")
	T.eq(blob(ns, "other"), nil, "off: the game's buttons only")
end)

T.test("hover: a quest row under the pointer shows its place, dimmer than the pick; off does nothing", function()
	local ns = dockOpen({ mapShows = "areas" })
	ns.SetSearch("Stormers") -- 6805's row in view
	local row
	for _, r in ipairs(ns.F.rows) do
		if r:IsShown() and r.data and r.data.kind == "quest" and r.data.q.id == 6805 then
			row = r
		end
	end
	T.ok(row, "6805's row")
	row:GetScript("OnEnter")(row)
	local m = shownMarks(ns)
	T.eq(#m, 3, "its ring and the pick's")
	T.near(m[1].x, 20 / 100 * CW, TOL)
	T.eq(m[1].alpha, ns.C.markAlpha.hover, "dimmer than the pick")
	T.ok(ns.C.markAlpha.hover < ns.C.markAlpha.pick)
	row:GetScript("OnLeave")(row)
	T.eq(#shownMarks(ns), 2, "cleared on leave")
	ns.MarkHover(3509)
	T.eq(#shownMarks(ns), 2, "a quest in another zone: nothing")
	ns.MarkHover(92069)
	T.eq(#shownMarks(ns), 2, "the pick itself: nothing more")
	ns.MarkHover(nil)
	ns.SetMapHover("off")
	row:GetScript("OnEnter")(row)
	T.eq(#shownMarks(ns), 2, "off: does nothing")
end)

----------------------------------------
-- When ours shows
----------------------------------------
T.test("another zone browsed: ours hidden; back on the quest's zone: redrawn; released or not docked: none", function()
	local ns, w = dockOpen({ mapShows = "areas" }, { 92069 })
	local host = ns.MapMarks.host
	T.ok(host:IsShown())
	w.mapID = 947 -- the user browses to Azeroth
	WOW.NextFrame()
	T.eq(host:IsShown(), false, "hidden on another map")
	w.mapID = AZ_UI
	WOW.NextFrame()
	T.ok(host:IsShown(), "back")
	T.eq(#shownMarks(ns), 2, "drawn again")
	ns.MarkHover(6805)
	ns.Hide()
	T.eq(host:IsShown(), false, "released with the window")
	T.eq(ns.MapMarks.hover, nil, "the hover forgotten")
	-- no docked map (the game's map absent): nothing of ours is made
	WorldMapFrame, QuestMapFrame, C_Map.OpenWorldMap = nil, nil, nil
	T.MockLog()
	local F = T.FakeQuestie({ zones = { ui = { [AZ] = AZ_UI } }, extra = extra() })
	places(F)
	local ns2 = T.Load({ db = { mapShows = "areas" }, cdb = { selected = 92069 } })
	ns2.Show()
	WOW.NextFrame()
	T.eq(ns2.MapMarks.host, nil, "not docked: nothing made")
end)
