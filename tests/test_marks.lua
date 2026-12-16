-- marks (MM4; the user, 14 Dec: one choice, the simplest to understand): the quest areas on Blizzard's docked map
-- (UI/Frame/MapMarks.lua), the picked quest and a hovered list row's quest alike. The setting (db.mapAreas) saved and
-- validated, the old fields cleared, "bz" without Questie; its choice, the hover switch and the Zoom note on the
-- settings window's Map page (greyed without Questie); Questie: a glow per open spawn point in the shown zone (the
-- pick's stronger; capped); Blizzard: the game's area (our QuestPOIFrame), only where the game has a POI; Both; the
-- hover skipped when it is the pick; never doubled: Questie's own glow, the game's super-tracked area; nothing while
-- the map shows another zone or isn't docked, back when it is.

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
-- The shown marks
----------------------------------------
-- The shown glows: { x, y, size, alpha } on our canvas, in draw order; each checked for the game's glow, added, warm.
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
			out[#out + 1] = { x = x, y = -y, size = t:GetWidth(), alpha = t:GetAlpha() }
		end
	end
	return out
end

-- What shows: "pick" / "hover" blobs as their DrawBlob ids, glows by alpha ("pick n, hover n").
-- A row hover reaches the map on the docked map's next tick (ns.MarkHover).
local function hover(ns, id)
	ns.MarkHover(id)
	WOW.NextFrame()
end

local function shown(ns)
	local parts = {}
	for _, kind in ipairs({ "pick", "hover" }) do
		local b = blob(ns, kind)
		if b then
			parts[#parts + 1] = kind .. " area " .. table.concat(b.blobs, ",")
		end
	end
	local n = { pick = 0, hover = 0 }
	for _, g in ipairs(shownGlows(ns)) do
		local kind = math.abs(g.alpha - ns.C.markGlowAlpha.pick) < 0.001 and "pick" or "hover"
		n[kind] = n[kind] + 1
	end
	for _, kind in ipairs({ "pick", "hover" }) do
		if n[kind] > 0 then
			parts[#parts + 1] = kind .. " glow " .. n[kind]
		end
	end
	return table.concat(parts, "; ")
end

----------------------------------------
-- The settings and the menu
----------------------------------------
T.test("the setting: one choice, validated, unset until picked; the old fields cleared; without Questie bz", function()
	T.MockLog()
	T.FakeQuestie()
	local ns = T.Load({ db = { mapShows = "pins", mapHover = "off", mapOthers = "dim", mapHoverGlow = false,
		mapGlowSkip = false, mapAreas = "both" } })
	T.eq(ns.MapAreas(), "both")
	T.eq(ns.MapHover(), "off")
	for _, k in ipairs({ "mapShows", "mapOthers", "mapHoverGlow", "mapGlowSkip" }) do
		T.eq(CleanQuestLogDB[k], nil, k .. " cleared at load")
	end
	ns = T.Load({ db = { mapAreas = "blob", mapHover = 1 } })
	T.eq(CleanQuestLogDB.mapAreas, nil, "an unknown value dropped")
	T.eq(CleanQuestLogDB.mapHover, nil)
	T.eq(ns.MapAreas(), "questie", "Questie's glow by default with Questie")
	T.eq(ns.MapHover(), "on", "hover shows its quest")
	ns.SetMapAreas("bz")
	T.eq(CleanQuestLogDB.mapAreas, "bz", "the pick saved")
	ns.SetMapAreas("questie")
	T.eq(CleanQuestLogDB.mapAreas, "questie", "saved as picked, the default too")
	ns.SetMapAreas("glow")
	T.eq(CleanQuestLogDB.mapAreas, "questie", "an unknown value: the default")
	-- no Questie: always the game's, the saved choice kept for its return
	Questie = nil
	T.MockLog()
	ns = T.Load({ db = { mapAreas = "both" } })
	T.eq(ns.MapAreas(), "bz", "without Questie: the game's")
	T.eq(CleanQuestLogDB.mapAreas, "both", "kept")
	Questie = { API = { isReady = true } }
	T.eq(ns.MapAreas(), "both", "back with Questie")
end)

T.test("Map: quest areas with Questie / Blizzard / Both, redrawn at once; the hover mark; the Zoom note", function()
	local ns = dockOpen(nil, { 92069 })
	local areas = T.Setting(ns, "Show quest areas with")
	T.eq(#areas.segs, 3)
	T.ok(T.Choice(areas, "Questie").fill:IsShown(), "Questie by default")
	T.eq(shown(ns), "pick glow 4", "the pick's glow")
	T.Choice(areas, "Blizzard"):Click()
	T.eq(CleanQuestLogDB.mapAreas, "bz")
	T.eq(shown(ns), "pick area 92069", "redrawn at once: the game's area")
	T.Choice(areas, "Both"):Click()
	T.eq(CleanQuestLogDB.mapAreas, "both")
	T.eq(shown(ns), "pick area 92069; pick glow 4")
	T.Setting(ns, "Mark the quest you point at"):Click()
	T.eq(CleanQuestLogDB.mapHover, "off")
	-- the Map page's Zoom note: the game's map can't be zoomed by add-ons
	local zoom
	for _, P in ipairs(ns.OPTION_PAGES) do
		for _, g in ipairs(P.name == "Map" and P.groups or {}) do
			for _, r in ipairs(g.rows) do
				zoom = zoom or r.kind == "inset" and r.parts[2][2]
			end
		end
	end
	T.ok(zoom and zoom:find("add-ons can't zoom it", 1, true), "the Zoom note")
end)

T.test("the settings window without Questie: quest areas greyed on Blizzard's, the game's area; no error", function()
	local ns = dockOpen(nil, { 92069 })
	Questie = nil
	local areas = T.Setting(ns, "Show quest areas with")
	T.ok(areas.blocker:IsShown(), "greyed")
	T.ok(T.Choice(areas, "Blizzard").fill:IsShown(), "Blizzard's lit")
	T.Choice(areas, "Questie"):Click()
	T.eq(CleanQuestLogDB.mapAreas, nil, "Questie can't be picked")
	ns.RenderMarks()
	T.eq(shown(ns), "pick area 92069", "the game's area")
	T.eq(ns.lastError, nil)
end)

----------------------------------------
-- The game's area
----------------------------------------
T.test("blob: our QuestPOIFrame at the quest's map draws the pick, Blizzard's textures and alphas", function()
	local ns, w = dockOpen({ mapAreas = "bz" }, { 92069, 6805 })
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
	T.eq(ns.MapMarks.glows, nil, "no glow made")
	T.eq(w.zooms, 0, "never zoomed")
end)

T.test("a quest the game has no POI for on this map: no area at all (never a wrong one)", function()
	local ns = dockOpen({ mapAreas = "bz" }, { 6805 })
	T.eq(shown(ns), "", "nothing")
end)

T.test("hover with the game's areas: a quest row under the pointer shows its area, dimmer than the pick; off: nothing", function()
	local ns = dockOpen({ mapAreas = "bz" }, { 92069, 6805 })
	ns.SetSearch("Stormers") -- 6805's row in view
	local row
	for _, r in ipairs(ns.F.rows) do
		if r:IsShown() and r.data and r.data.kind == "quest" and r.data.q.id == 6805 then
			row = r
		end
	end
	T.ok(row, "6805's row")
	row:GetScript("OnEnter")(row)
	WOW.NextFrame()
	T.eq(shown(ns), "pick area 92069; hover area 6805", "its area, and the pick's")
	T.eq(blob(ns, "hover").fillAlpha, ns.C.markBlob.hover[1], "dimmer than the pick")
	T.ok(ns.C.markBlob.hover[1] < ns.C.markBlob.pick[1])
	row:GetScript("OnLeave")(row)
	WOW.NextFrame()
	T.eq(shown(ns), "pick area 92069", "cleared on leave")
	hover(ns, 3509)
	T.eq(shown(ns), "pick area 92069", "a quest the game has no POI for here: nothing")
	hover(ns, 92069)
	T.eq(shown(ns), "pick area 92069", "the pick itself: nothing more")
	hover(ns, nil)
	ns.SetMapHover("off")
	row:GetScript("OnEnter")(row)
	WOW.NextFrame()
	T.eq(shown(ns), "pick area 92069", "off: nothing for the hover")
end)

T.test("a row hover reaches the map on its next tick, once however many rows the pointer crossed; locked, too", function()
	local ns = dockOpen(nil, { 92069, 6805 })
	ns.MarkHover(6805)
	T.eq(shown(ns), "pick glow 4", "nothing drawn by the hover itself")
	ns.MarkHover(92069)
	ns.MarkHover(3509)
	ns.MarkHover(6805) -- a sweep over rows within one frame
	WOW.NextFrame()
	T.eq(shown(ns), "pick glow 4; hover glow 1", "the last row's, on the next tick")
	hover(ns, nil)
	-- the map locked in combat (a secure frame hung on it by someone): the dock moves nothing; the marks still follow
	WorldMapFrame.IsProtected = function()
		return true
	end
	WOW.EnterCombat()
	hover(ns, 6805)
	T.eq(shown(ns), "pick glow 4; hover glow 1", "drawn by the locked map's tick")
	hover(ns, nil)
	T.eq(shown(ns), "pick glow 4", "and cleared")
	WOW.LeaveCombat()
end)

----------------------------------------
-- The three choices, the pick and the hover alike
----------------------------------------
T.test("each choice draws the pick and the hover the same way: Questie glow, Blizzard area, Both", function()
	local ns = dockOpen(nil, { 92069, 6805 })
	hover(ns, 6805)
	T.eq(shown(ns), "pick glow 4; hover glow 1", "Questie (the default): glows only, never the blue area")
	local g = shownGlows(ns)
	T.near(g[1].x, 40 / 100 * CW, 0.01, "the pick first")
	T.near(g[1].y, 50 / 100 * CH, 0.01)
	T.near(g[5].x, 20 / 100 * CW, 0.01, "then the hover's Rumbler")
	T.near(g[5].y, 80 / 100 * CH, 0.01)
	T.eq(g[1].size, ns.Layout.mm.marks.glow)
	T.eq(g[1].alpha, ns.C.markGlowAlpha.pick)
	T.eq(g[5].alpha, ns.C.markGlowAlpha.hover)
	T.ok(ns.C.markGlowAlpha.pick > ns.C.markGlowAlpha.hover, "the pick's glow a little stronger")
	ns.SetMapAreas("bz")
	T.eq(shown(ns), "pick area 92069; hover area 6805", "Blizzard: the areas only")
	ns.SetMapAreas("both")
	T.eq(shown(ns), "pick area 92069; hover area 6805; pick glow 4; hover glow 1", "Both")
	local gf = ns.MapMarks.glows[1]:GetParent()
	T.ok(gf:GetFrameLevel() > blob(ns, "pick"):GetFrameLevel(), "the glows over both areas")
	T.eq(gf:IsMouseEnabled(), false, "take no mouse")
	-- the hover skipped when it is the pick; another zone's quest, a ready one: nothing
	hover(ns, 92069)
	T.eq(shown(ns), "pick area 92069; pick glow 4", "the hover is the pick: drawn once")
	hover(ns, 3509)
	T.eq(shown(ns), "pick area 92069; pick glow 4", "Desolace's beast: not on this map")
	hover(ns, 6804)
	T.eq(shown(ns), "pick area 92069; pick glow 4", "ready: nothing to do")
	hover(ns, nil)
	-- a quest the game has no area for still glows (classic quests): 6805 picked
	ns.SelectQuest(6805)
	T.eq(shown(ns), "pick area 6805; pick glow 1")
	ns.SetMapHover("off")
	hover(ns, 92069)
	T.eq(shown(ns), "pick area 6805; pick glow 1", "hover off: nothing for the hover")
end)

T.test("glow: capped at L.mm.marks.max a draw, the pick's and the hover's together", function()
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
	hover(ns, 6805)
	T.eq(#shownGlows(ns), ns.Layout.mm.marks.max, "400, no more")
	T.eq(shown(ns), "pick glow 4; hover glow 396", "the pick's first")
	T.eq(ns.Layout.mm.marks.max, 400)
end)

----------------------------------------
-- Never doubled
----------------------------------------
T.test("Questie's own glow: no glow of ours for its focused quest with always-glow on (a number or \"id index\")", function()
	local ns = dockOpen({ mapAreas = "both" }, { 92069, 6805 })
	Questie.db = { profile = { alwaysGlowMap = true }, char = { TrackerFocus = 6805 } }
	T.eq(ns.Questie.GlowsQuest(6805), true)
	T.eq(ns.Questie.GlowsQuest(92069), false, "another quest")
	hover(ns, 6805)
	T.eq(shown(ns), "pick area 92069; hover area 6805; pick glow 4", "Questie glows 6805 already: ours skipped")
	Questie.db.char.TrackerFocus = "92069 1" -- one objective of the pick focused
	T.eq(ns.Questie.GlowsQuest(92069), true, "the string form")
	ns.RenderMarks()
	T.eq(shown(ns), "pick area 92069; hover area 6805; hover glow 1", "the pick's glow skipped")
	Questie.db.profile.alwaysGlowMap = false
	T.eq(ns.Questie.GlowsQuest(92069), false, "always-glow off: Questie fades it like the rest")
	ns.RenderMarks()
	T.eq(shown(ns), "pick area 92069; hover area 6805; pick glow 4; hover glow 1", "ours shows")
	-- half a Questie: no db, no profile, no char, no focus: false, no error, nothing written
	for _, db in ipairs({ {}, { profile = { alwaysGlowMap = true } }, { char = { TrackerFocus = 6805 } },
		{ profile = { alwaysGlowMap = true }, char = {} } }) do
		Questie.db = db
		T.eq(ns.Questie.GlowsQuest(6805), false)
	end
	Questie.db = nil
	T.eq(ns.Questie.GlowsQuest(6805), false, "no db")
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

T.test("the game's super-tracked quest: no area of ours for it (either API form, redrawn on change); none present", function()
	local ns = dockOpen({ mapAreas = "both" }, { 92069, 6805 })
	hover(ns, 6805)
	T.eq(shown(ns), "pick area 92069; hover area 6805; pick glow 4; hover glow 1", "no super-tracking API: both drawn")
	C_SuperTrack = { GetSuperTrackedQuestID = function()
		return 92069
	end }
	WOW.NextFrame()
	T.eq(shown(ns), "hover area 6805; pick glow 4; hover glow 1", "the game draws the pick's area itself: ours skipped")
	C_SuperTrack.GetSuperTrackedQuestID = function()
		return 6805
	end
	WOW.NextFrame()
	T.eq(shown(ns), "pick area 92069; pick glow 4; hover glow 1", "the tick saw the change: the hover's skipped")
	C_SuperTrack = nil
	GetSuperTrackedQuestID = function()
		return 92069
	end
	WOW.NextFrame()
	T.eq(shown(ns), "hover area 6805; pick glow 4; hover glow 1", "the old global form")
	GetSuperTrackedQuestID = function()
		return 0
	end
	WOW.NextFrame()
	T.eq(shown(ns), "pick area 92069; hover area 6805; pick glow 4; hover glow 1", "0: none")
	GetSuperTrackedQuestID = function()
		error("not here")
	end
	ns.RenderMarks()
	T.eq(shown(ns), "pick area 92069; hover area 6805; pick glow 4; hover glow 1", "an error: none")
	T.eq(ns.lastError, nil)
end)

T.test("no Questie: the game's areas whatever is saved, never a glow; nothing of Questie's at all: nothing; no error", function()
	-- Questie itself not loaded, its database alone: "bz" whatever is saved (the docked map isn't driven to the quest's
	-- zone without Questie, so the cog test above draws it: Questie gone after the dock)
	T.MockLog()
	local w = fakeMap()
	WOW.questsOnMap[AZ_UI] = { 92069, 6805 }
	local F = T.FakeQuestie({ zones = { ui = { [AZ] = AZ_UI, [DESO] = DESO_UI } }, extra = extra() })
	places(F)
	Questie = nil
	local ns = T.Load({ db = { mapAreas = "questie" }, cdb = { selected = 92069, drawerWant = true } })
	ns.Show()
	w.deliver()
	w.deliver()
	T.eq(ns.Questie.Loaded(), false)
	T.eq(ns.MapAreas(), "bz", "bz whatever is saved")
	hover(ns, 6805)
	T.eq(#shownGlows(ns), 0, "no glow")
	-- nothing of Questie's at all: nothing drawn, no error
	QuestieLoader, LibQuestieDB = nil, nil
	T.MockLog()
	w = fakeMap()
	WOW.questsOnMap[AZ_UI] = { 92069, 6805 }
	ns = T.Load({ cdb = { selected = 92069, drawerWant = true } })
	ns.Show()
	w.deliver()
	w.deliver()
	hover(ns, 6805)
	T.eq(shown(ns), "", "nothing")
	T.eq(ns.lastError, nil)
end)

----------------------------------------
-- When ours shows
----------------------------------------
T.test("another zone browsed: ours hidden; back on the quest's zone: redrawn; released or not docked: none", function()
	local ns, w = dockOpen({ mapAreas = "bz" }, { 92069 })
	local host = ns.MapMarks.host
	T.ok(host:IsShown())
	w.mapID = 947 -- the user browses to Azeroth
	WOW.NextFrame()
	T.eq(host:IsShown(), false, "hidden on another map")
	w.mapID = AZ_UI
	WOW.NextFrame()
	T.ok(host:IsShown(), "back")
	T.ok(blob(ns, "pick"), "drawn again")
	hover(ns, 6805)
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

----------------------------------------
-- The turn-in on the map (UI/Frame/MapPing.lua; the turn-in click round, 14 Dec 2026)
----------------------------------------
-- The shown spots: x, y on the canvas, whether our turn-in POI shows (no Questie pin) and whether the ping plays.
local function spotsShown(ns)
	local out = {}
	local P = ns.MapPing
	for _, s in ipairs(P.pool or {}) do
		if s.f:IsShown() and P.root:IsShown() then
			local _, rel, rp, x, y = s.f:GetPoint(1)
			T.eq(rel, P.root, "on our frame")
			T.eq(rp, "TOPLEFT")
			local k = s.f:GetScale()
			out[#out + 1] = { x = x * k, y = -y * k, mark = s.markF:IsShown(), ping = s.blink:IsPlaying() }
		end
	end
	return out
end

T.test("the turn-in line: the NPC pinged the game's way, its glow kept; browsed away and clicked: the map back, pinged", function()
	local ns, w = dockOpen(nil, { 92069 })
	local P, A = ns.F.pageBlocks, ns.Layout.mm.ping
	P.metaBtn:Click()
	local s = spotsShown(ns)
	T.eq(#s, 1, "one spot")
	T.near(s[1].x, 42.4 / 100 * CW, 0.01, "at the NPC's place")
	T.near(s[1].y, 42.6 / 100 * CH, 0.01)
	T.ok(s[1].mark, "the game's turn-in POI: Questie draws no finisher pin")
	T.ok(s[1].ping, "pinging")
	local sp = ns.MapPing.pool[1]
	T.eq(sp.ring:GetTexture(), "Interface\\Minimap\\UI-Minimap-Ping-Expand", "Blizzard's ping")
	T.eq(sp.glow:GetAtlas(), "UI-QuestPoi-OuterGlow", "the game's POI glow")
	T.eq(sp.glow._calls.SetBlendMode[1], "ADD")
	T.eq(sp.disc:GetAtlas(), "UI-QuestPoi-QuestNumber")
	T.eq(sp.mark:GetAtlas(), "UI-QuestIcon-TurnIn-Normal")
	T.eq(sp.disc._calls.SetDesaturated[1], true, "greyed: the quest isn't ready")
	T.near(sp.f:GetScale(), A.pin / 0.7, 0.0001, "the ping pin's scale: its size kept at any zoom")
	T.eq(sp.markF:GetFrameLevel(), sp.ringF:GetFrameLevel() + 1, "the POI over the ping")
	T.ok(sp.glowF:GetFrameLevel() < sp.ringF:GetFrameLevel(), "the glow under")
	T.near(sp.grow._anims[1]._calls.SetDuration[1], 0.575 * 1.2, 0.0001, "a fifth slower than the game's")
	WOW.FinishAnimations()
	T.eq(sp.blink:IsPlaying(), false, "one loop (two pings), then still")
	T.eq(sp.grow:IsPlaying(), false)
	WOW.NextFrame()
	T.ok(sp.f:IsShown(), "the glow stays while the turn-in is picked")
	-- the user browses to Azeroth: hidden; a click turns the map back and pings once it shows
	w.mapID = 947
	WOW.NextFrame()
	T.eq(#spotsShown(ns), 0, "hidden on another map")
	P.metaBtn:Click()
	T.eq(w.queue[#w.queue], AZ_UI, "the map turned back through the game")
	w.deliver()
	s = spotsShown(ns)
	T.eq(#s, 1)
	T.ok(s[1].ping, "pinged when the map shows")
	-- the map never comes: no ping later, out of the blue
	w.mapID = 947
	WOW.NextFrame()
	P.metaBtn:Click()
	w.queue = {}
	WOW.Advance(A.wait + 0.5)
	w.mapID = AZ_UI
	WOW.NextFrame()
	T.eq(spotsShown(ns)[1].ping, false, "the glow, no late ping")
	-- another quest: gone, the watch stopped
	ns.SelectQuest(6805)
	WOW.NextFrame()
	T.eq(#spotsShown(ns), 0, "cleared")
	T.eq(ns.MapPing.driver:GetScript("OnUpdate"), nil, "no OnUpdate left")
end)

T.test("Questie's finisher pins: the ping on each (read only), no POI of ours; its minimap twin, hidden and others' not", function()
	local ns = dockOpen({ mapAreas = "bz" }, { 92069 })
	local child = WorldMapFrame.ScrollContainer.Child
	local function pin(name, id, x, y, ui, extra)
		local f = CreateFrame("Button", name, child)
		f.data, f.x, f.y, f.UiMapID = { Id = id, Type = "complete" }, x, y, ui
		for k, v in pairs(extra or {}) do
			f[k] = v
		end
		return name
	end
	local names = {}
	for _, n in ipairs({ pin("QuestieFrame901", 92069, 50, 60, AZ_UI), pin("QuestieFrame902", 92069, 50, 60, AZ_UI,
		{ miniMapIcon = true }), pin("QuestieFrame903", 92069, 10, 10, AZ_UI, { hidden = true }),
		pin("QuestieFrame904", 92069, 20, 20, DESO_UI), pin("QuestieFrame905", 92069, 70, 30, AZ_UI) }) do
		names[n] = n
	end
	_G.QuestieFrame903:Hide()
	local read, old = 0, QuestieLoader.ImportModule
	QuestieLoader.ImportModule = function(self, m)
		if m == "QuestieMap" then
			read = read + 1
			return { questIdFrames = { [92069] = names } }
		end
		return old(self, m)
	end
	ns.F.pageBlocks.metaBtn:Click()
	local s = spotsShown(ns)
	table.sort(s, function(a, b)
		return a.x < b.x
	end)
	T.eq(#s, 2, "the two shown finisher pins on this map")
	T.near(s[1].x, 50 / 100 * CW, 0.01, "at Questie's pin")
	T.near(s[2].y, 30 / 100 * CH, 0.01)
	T.eq(s[1].mark or s[2].mark, false, "Questie's own pins mark them: no POI of ours")
	T.ok(s[1].ping and s[2].ping, "both pinged")
	T.ok(read > 0, "Questie's frames read")
	T.eq(_G.QuestieFrame901:GetScale(), 1, "Questie's pin untouched")
	QuestieLoader.ImportModule = old
end)
