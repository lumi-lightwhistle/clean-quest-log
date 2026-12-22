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

-- The window shown with 92069 selected, Blizzard's map docked; its page open (the pick's marks show only with it,
-- UI/Frame/MapMarks.lua) unless list: the list, as the window opens. before(): run once the fake Questie and map are
-- made, before the add-on loads; its result is returned third.
local function dockOpen(db, onMap, list, before)
	T.MockLog()
	local w = fakeMap()
	WOW.questsOnMap[AZ_UI] = onMap or {}
	local F = T.FakeQuestie({ zones = { ui = { [AZ] = AZ_UI, [DESO] = DESO_UI } }, extra = extra() })
	places(F)
	local extra = before and before()
	local ns = T.Load({ db = db, cdb = { selected = 92069, drawerWant = true } })
	ns.Show()
	if not list then
		ns.OpenSwap()
	end
	w.deliver()
	w.deliver()
	T.ok(ns.MapDock.Docked(), "docked")
	return ns, w, extra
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

-- What shows: "pick" / "hover" blobs as their DrawBlob ids, glows by whose ("pick n, hover n": the pick's drawn first).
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
	for i in ipairs(shownGlows(ns)) do
		local kind = i <= ns.MapMarks.picked and "pick" or "hover"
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
	T.eq(ns.C.markGlowAlpha.pick, 0.7, "the pick's glow faint at rest (the user's picks, 16 Dec 2026: 70%)")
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
	ns.OpenSwap() -- the page: the pick's marks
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
T.test("Questie's own glow: none of ours while its \"Map Icons Glow\" is on (it glows every quest's icons); read only", function()
	local ns = dockOpen({ mapAreas = "both" }, { 92069, 6805 })
	Questie.db = { profile = { alwaysGlowMap = true }, char = { TrackerFocus = 6805 } }
	T.eq(ns.Questie.GlowsQuest(6805), true, "always-glow on: Questie glows it")
	T.eq(ns.Questie.GlowsQuest(92069), true, "not only its tracker's focus: every quest (_ApplyBaseGlow)")
	Questie.db.char = nil
	T.eq(ns.Questie.GlowsQuest(92069), true, "no focus at all")
	hover(ns, 6805)
	T.eq(shown(ns), "pick area 92069; hover area 6805", "Questie glows both: ours skipped, the areas stay")
	Questie.db.profile.alwaysGlowMap = false
	T.eq(ns.Questie.GlowsQuest(92069), false, "always-glow off: ours")
	ns.RenderMarks()
	T.eq(shown(ns), "pick area 92069; hover area 6805; pick glow 4; hover glow 1", "ours shows")
	T.eq(ns.Questie.GlowsQuest(nil), false, "no quest")
	-- half a Questie: no db, no profile: false, no error, nothing written
	for _, db in ipairs({ {}, { char = { TrackerFocus = 6805 } }, { profile = {} } }) do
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
	local prof = setmetatable({}, { __index = function()
		error("a profile key read through AceDB's defaults")
	end })
	Questie.db = { profile = prof }
	T.eq(ns.Questie.GlowsQuest(6805), false, "the option read raw (AceDB copies its defaults in)")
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
			out[#out + 1] = { x = x * k, y = -y * k, mark = s.markF:IsShown(), ping = s.rings:IsPlaying(),
				ring = s.rings.tex[1]:GetWidth(), str = s.ringF:GetAlpha(), k = k }
		end
	end
	return out
end

-- The rings' motion (the smooth-pulse round, 17 Dec 2026; the user's pick, "Smooth 3", each from near the spot):
-- three pulses, each grown 0.15 to 1.5 eased out over 1.1 s, faded in over 0.1 s, out evenly from 30% of the way; one
-- every 0.75 s (overlapping by 0.35 s), each on its own ring.
local function smoothPulses(rings, size)
	T.eq(#rings.tex, 3, "three pulses, a ring each")
	for i, t in ipairs(rings.tex) do
		local at = (i - 1) * 0.75
		T.eq(t:GetTexture(), "Interface\\Minimap\\UI-Minimap-Ping-Expand", "Blizzard's ping")
		T.eq(t._calls.SetBlendMode[1], "ADD")
		T.near(t:GetWidth(), size, 0.0001, "its size")
		T.eq(t:GetAlpha(), 0, "seen only while it plays")
		local sc, up, down = unpack(rings.anims[i]._anims)
		T.eq(sc._kind, "Scale")
		T.eq(sc._calls.SetScaleFrom[1], 0.15, "from near the spot: 10% of its full size")
		T.eq(sc._calls.SetScaleTo[1], 1.5)
		T.eq((sc._calls.SetSmoothing or {})[1], "OUT", "eased out: fast from the spot, slowing as it grows")
		T.near(sc._calls.SetDuration[1], 1.1, 1e-9, "each pulse 1.1 s")
		T.near(sc._calls.SetStartDelay[1], at, 1e-9, "pulse " .. i .. " at " .. at .. " s")
		T.eq(up._calls.SetFromAlpha[1] .. ">" .. up._calls.SetToAlpha[1], "0>1", "faded in")
		T.near(up._calls.SetStartDelay[1], at, 1e-9)
		T.near(up._calls.SetDuration[1], 0.1, 1e-9, "over 0.1 s")
		T.eq(down._calls.SetFromAlpha[1] .. ">" .. down._calls.SetToAlpha[1], "1>0", "then out")
		T.near(down._calls.SetStartDelay[1], at + 0.33, 1e-9, "from 30% of the way")
		T.near(down._calls.SetDuration[1], 0.77, 1e-9, "to its end")
		T.eq(down._calls.SetSmoothing, nil, "evenly")
	end
	T.near(rings.anims[3]._anims[1]._calls.SetStartDelay[1] + 1.1, 2.6, 1e-9, "the ping 2.6 s long")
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
	T.eq(sp.glow:GetAtlas(), "UI-QuestPoi-OuterGlow", "the game's POI glow")
	T.eq(sp.glow._calls.SetBlendMode[1], "ADD")
	T.eq(sp.disc:GetAtlas(), "UI-QuestPoi-QuestNumber")
	T.eq(sp.mark:GetAtlas(), "UI-QuestIcon-TurnIn-Normal")
	T.eq(sp.disc._calls.SetDesaturated[1], true, "greyed: the quest isn't ready")
	T.eq((sp.rings.tex[1]._calls.SetDesaturated or {})[1], true, "its rings grey too")
	T.eq(sp.glowF:IsShown(), false, "and no light under it")
	T.ok(sp.note:IsShown() and sp.plate.shown, "a note under it")
	T.eq(sp.note:GetText(), (ns.Logic.TurninNote(ns.M.byId[92069])), "how far the quest is")
	T.ok(sp.note:GetText():find("^Not finished"), sp.note:GetText())
	local function noteAt(x) -- its middle from the mark's, the mark x from the left of a map 600 wide
		ns.MapPing.PlaceNote(sp, x, 40, 600)
		return select(4, sp.note:GetPoint(1)) - A.ring / 2
	end
	local half = sp.note:GetStringWidth() / 2 + A.note.padX
	T.near(noteAt(300), 0, 0.01, "under the mark")
	T.near(noteAt(10), half + A.note.side - 10, 0.01, "in from the map's left side, whole")
	T.near(noteAt(590), 10 - half - A.note.side, 0.01, "and from its right")
	noteAt(300)
	T.near(sp.f:GetScale(), A.pin / 0.7, 0.0001, "the ping pin's scale: its size kept at any zoom")
	T.eq(sp.markF:GetFrameLevel(), sp.ringF:GetFrameLevel() + 1, "the POI over the ping")
	T.ok(sp.glowF:GetFrameLevel() < sp.ringF:GetFrameLevel(), "the glow under")
	smoothPulses(sp.rings, A.ring) -- the turn-in line's ping moves as the tracker click's (the user, 17 Dec 2026)
	T.near(s[1].str, 1, 1e-9, "at full strength")
	WOW.FinishAnimations()
	T.eq(sp.rings:IsPlaying(), false, "three pulses, then still")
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
	T.eq(ns.MapPing.pool[1].glowF:IsShown(), false, "the log says unfinished: no glow, whatever Questie shows")
	T.ok(ns.MapPing.pool[1].note:IsVisible(), "and the note says why under Questie's own mark")
	WOW.quests[92069].complete = true
	WOW.Fire("QUEST_LOG_UPDATE")
	WOW.Advance(1)
	T.ok(ns.MapPing.pool[1].glowF:IsShown(), "finished: the glow")
	T.ok(read > 0, "Questie's frames read")
	T.eq(_G.QuestieFrame901:GetScale(), 1, "Questie's pin untouched")
	QuestieLoader.ImportModule = old
end)

----------------------------------------
-- A tracker click's pulse (UI/Frame/MapPing.lua; the tracker ping round, 16 Dec 2026)
----------------------------------------
-- Questie's pins on the docked map (read only): { name, id, Type, x, y[, extra] }, read through QuestieMap.questIdFrames.
local function questiePins(list)
	local child, frames = WorldMapFrame.ScrollContainer.Child, {}
	for _, p in ipairs(list) do
		local f = CreateFrame("Button", p[1], child)
		f.data, f.x, f.y, f.UiMapID = { Id = p[2], Type = p[3] }, p[4], p[5], AZ_UI
		for k, v in pairs(p[6] or {}) do
			f[k] = v
		end
		frames[p[2]] = frames[p[2]] or {}
		frames[p[2]][p[1]] = p[1]
	end
	local old = QuestieLoader.ImportModule
	QuestieLoader.ImportModule = function(self, m)
		if m == "QuestieMap" then
			return { questIdFrames = frames }
		end
		return old(self, m)
	end
end

-- The pick's glows' alpha (all the same), or nil when none shows.
local function pickAlpha(ns)
	local g = shownGlows(ns)[1]
	return g and g.alpha
end

T.test("a tracker click, no pin of the game's: a soft pulse on each of Questie's icons; the glow full, then 70%", function()
	-- 92069 picked; the game lists it on Azshara but draws no pin for it (Forever's quests, in game 16 Dec 2026)
	local ns = dockOpen(nil, { 92069 })
	local A = ns.Layout.mm.ping
	questiePins({ { "QuestieFrame911", 92069, "monster", 40, 50 }, { "QuestieFrame912", 92069, "item", 70, 20 },
		{ "QuestieFrame913", 92069, "monster", 40, 50, { miniMapIcon = true } },
		{ "QuestieFrame914", 92069, "available", 10, 10 }, { "QuestieFrame915", 6805, "monster", 20, 80 } })
	T.eq(pickAlpha(ns), 0.7, "a list pick: the glow faint, no pulse")
	T.eq(#spotsShown(ns), 0)
	T.eq(CleanQuestLog.OpenQuest(92069), true, "a tracker's click")
	T.eq(pickAlpha(ns), 1, "the glow full at once")
	WOW.NextFrame()
	local s = spotsShown(ns)
	table.sort(s, function(a, b)
		return a.x < b.x
	end)
	T.eq(#s, 2, "each of the quest's objective icons on this map: not its minimap twin, its start, another quest's")
	T.near(s[1].x, 40 / 100 * CW, 0.01, "at Questie's icon")
	T.near(s[2].y, 20 / 100 * CH, 0.01)
	T.ok(s[1].ping and s[2].ping, "both pulsing")
	T.eq(s[1].mark or s[2].mark, false, "no icon of ours")
	local sp = ns.MapPing.pool[1]
	-- the user's picks (the noticeable-ping round, 17 Dec 2026): 140% size, twice as bright; alone, so bold
	T.near(sp.ringF:GetAlpha(), 0.8, 0.0001, "twice today's 40%")
	T.near(sp.rings.tex[1]:GetWidth(), 64 * 1.4, 0.5, "140% of today's ring")
	smoothPulses(sp.rings, A.ring)
	WOW.FinishAnimations()
	T.eq(sp.rings:IsPlaying(), false, "three pulses, then still")
	T.eq(sp.glowF:IsShown(), false, "the ping only: no NPC glow")
	WOW.Advance(2.6 - 0.1) -- the pick's glow full for the ping's length
	T.eq(pickAlpha(ns), 1, "full while the pulse plays")
	WOW.Advance(0.1 + A.soft.settle / 2)
	local mid = pickAlpha(ns)
	T.ok(mid > 0.7 and mid < 1, "easing to its rest: " .. tostring(mid))
	WOW.Advance(A.soft.settle)
	T.eq(pickAlpha(ns), 0.7, "settled at 70%, and stays")
	T.eq(ns.MapPing.mode, nil, "the pulse let go")
	T.eq(#spotsShown(ns), 0)
	-- the turn-in line's click after a pulse: its full ping; not ready, our turn-in POI solid grey with no glow behind
	ns.F.pageBlocks.metaBtn:Click()
	sp = ns.MapPing.pool[1]
	T.near(sp.ringF:GetAlpha(), 1, 0.0001, "the turn-in's ping at full strength")
	T.near(sp.rings.tex[1]:GetWidth(), A.ring, 0.0001, "and full size")
	T.ok(sp.markF:IsShown(), "our turn-in POI: Questie draws no finisher yet")
	T.eq(sp.markF:GetAlpha(), 1, "solid, not faded (the user, 16 Dec 2026)")
	T.eq(sp.disc._calls.SetDesaturated[1], true, "grey")
	T.eq(sp.glowF:IsShown(), false, "not ready: no glow behind it")
end)

T.test("Swap's Back: the pick's glow and the turn-in mark leave the map; the list's hover still glows; the page: back", function()
	local ns, w = dockOpen(nil, {}, true)
	T.eq(CleanQuestLog.OpenQuest(92069), true)
	w.deliver() -- the quest's map: the window opened on the list, at the player's
	WOW.Advance(3)
	T.eq(ns.SwapView(), "page")
	T.eq(shown(ns), "pick glow 4")
	ns.F.pageBlocks.metaBtn:Click()
	T.eq(#spotsShown(ns), 1, "the turn-in marked")
	ns.SwapBack()
	WOW.NextFrame()
	T.eq(ns.SwapView(), "list")
	T.eq(shown(ns), "", "Back: no glow of the pick's")
	T.eq(#spotsShown(ns), 0, "nor the turn-in's mark")
	T.eq(ns.MapPing.driver:GetScript("OnUpdate"), nil, "its watch stopped")
	hover(ns, 6805)
	T.eq(shown(ns), "hover glow 1", "a hovered row still glows")
	hover(ns, nil)
	T.eq(ns.OpenQuest(92069), true)
	WOW.NextFrame()
	T.eq(ns.SwapView(), "page")
	T.eq(shown(ns), "pick glow 4", "the page again: the pick's glow back")
end)

T.test("a pulse's rings: bold alone, soft in a crowd; icons on or near one spot one ring (the crowded-quests round)", function()
	local ns = dockOpen(nil, { 92069 })
	local A = ns.Layout.mm.ping
	-- two icons on one spot (Doomrigger's Clasp's twin spawns); two 0.4% apart (Pawn Captures Queen's loot and object);
	-- a pair 30 units apart (a crowd); another quest's icon on the first spot: not the quest's
	questiePins({ { "QuestieFrame931", 92069, "monster", 34.8, 85.3 }, { "QuestieFrame932", 92069, "item", 34.8, 85.3 },
		{ "QuestieFrame933", 92069, "item", 80.39, 81.39 }, { "QuestieFrame934", 92069, "object", 80, 81 },
		{ "QuestieFrame935", 92069, "object", 60, 20 }, { "QuestieFrame936", 92069, "object", 60 + 3000 / CW, 20 },
		{ "QuestieFrame937", 6805, "monster", 34.8, 85.3 } })
	T.eq(CleanQuestLog.OpenQuest(92069), true)
	WOW.NextFrame()
	local s = spotsShown(ns)
	table.sort(s, function(a, b)
		return a.x < b.x
	end)
	T.eq(#s, 4, "one ring per spot: the twins merged, the near pair merged, the crowd's two kept")
	T.near(s[1].x, 34.8 / 100 * CW, 0.01, "on the twins' spot")
	for _, i in ipairs({ 1, 4 }) do
		T.near(s[i].ring, A.ring, 1e-9, "alone: bold, full size")
		T.near(s[i].str, 0.8, 1e-9, "and twice the 16 Dec strength")
	end
	for _, i in ipairs({ 2, 3 }) do
		T.near(s[i].ring, 64 * 0.55, 1e-9, "in a crowd: the 16 Dec ring, shrunk to its gap (55% at least)")
		T.near(s[i].str, 0.65, 1e-9, "at 65% (the user, 17 Dec 2026)")
		T.ok(s[i].ping, "pulsing")
	end
	smoothPulses(ns.MapPing.pool[1].rings, 64 * 0.55)
end)

T.test("crowd rings: bold where no other spot is within a bold ring; shrunk to the gap; fainter the more there are", function()
	local Logic = T.Load({}).Logic
	local C = { ring = 64, str = 0.65, small = 0.55, many = 6 }
	-- on a 1000 x 1000 canvas: a bold ring 120 wide, the crowd's 80
	local out = Logic.RingLooks({ { 10, 10 }, { 22, 10 }, { 50, 50 }, { 56, 50 }, { 90, 90 } }, 1000, 1000, 120, 80, C)
	T.eq(out[1].bold and out[2].bold, true, "120 apart: still alone, both bold")
	T.eq(out[1].size .. " " .. out[1].str, "1 1")
	T.eq(out[3].bold or out[4].bold or false, false, "60 apart: a crowd")
	T.near(out[3].size, 0.75, 1e-9, "its gap over the crowd's full ring")
	T.near(out[3].str, 0.65, 1e-9, "two in the crowd: 65%")
	T.eq(out[5].bold, true, "far from all")
	local many = {}
	for i = 1, 24 do
		many[i] = { i * 1.5, 50 }
	end
	out = Logic.RingLooks(many, 1000, 1000, 120, 80, C)
	T.near(out[1].size, 0.55, 1e-9, "15 apart: shrunk to 55% at most")
	T.near(out[1].str, 0.65 * 0.5, 1e-9, "24 in the crowd: half as bright (the root of 6 / 24)")
	T.eq(#Logic.RingLooks({ { 50, 50 } }, 1000, 1000, 120, 80, C), 1)
	T.eq(Logic.RingLooks({ { 50, 50 } }, 1000, 1000, 120, 80, C)[1].bold, true, "a lone spot: bold")
end)

T.test("Swap: a list click that opens the page pulses as a tracker click does", function()
	local ns, w = dockOpen(nil, { 92069 }, true)
	questiePins({ { "QuestieFrame921", 92069, "monster", 30, 60 } })
	T.eq(ns.SwapView(), "list")
	T.rowFor(ns, 92069):Click()
	T.eq(ns.SwapView(), "page", "the page opened")
	T.eq(ns.MapPing.mode, "pulse", "the tracker click's pulse (the user, 16 Dec 2026)")
	w.deliver() -- the quest's map: the window opened on the list, at the player's
	T.eq(pickAlpha(ns), 1, "the glow full")
	local s = spotsShown(ns)
	T.eq(#s, 1)
	T.ok(s[1].ping, "pulsing on Questie's icon")
end)

T.test("a tracker click where the game shows its own pin: one full ring on Blizzard's pin, none on Questie's (Fix 1)", function()
	local ns, w = dockOpen(nil, { 92069 })
	local A = ns.Layout.mm.ping
	questiePins({ { "QuestieFrame921", 92069, "monster", 40, 50 }, { "QuestieFrame922", 92069, "monster", 70, 20 } })
	local pin = CreateFrame("Button", nil, w.ScrollContainer.Child) -- the game's quest pin (QuestDataProvider's)
	pin.questID, pin.normalizedX, pin.normalizedY = 92069, 0.631, 0.255 -- MapCanvasPinMixin:SetPosition's fields
	function w.EnumeratePinsByTemplate(_, t)
		return pairs(t == "QuestPinTemplate" and { [pin] = true } or {})
	end
	T.eq(ns.MapMarks.GamePin(w, 6805), false, "another quest's")
	pin:Hide()
	T.eq(ns.MapMarks.GamePin(w, 92069), false, "a hidden pin")
	pin:Show()
	T.eq(ns.MapMarks.GamePin(w, 92069), pin, "the game's pin")
	CleanQuestLog.OpenQuest(92069)
	WOW.NextFrame()
	local s = spotsShown(ns)
	T.eq(#s, 1, "one set of rings: Blizzard's pin only, never Questie's as well (both sources on)")
	T.near(s[1].x, 63.1 / 100 * CW, 0.01, "on the game's pin")
	T.near(s[1].y, 25.5 / 100 * CH, 0.01)
	T.ok(s[1].ping, "pulsing")
	T.eq(s[1].mark, false, "the game's pin marks it: no icon of ours")
	T.near(s[1].ring, A.ring, 0.0001, "a full ring")
	T.eq(pin:GetScale(), 1, "the game's pin untouched")
	-- the game's pin gone (Quest Objectives unticked): Questie's icons again
	pin:Hide()
	CleanQuestLog.OpenQuest(92069)
	WOW.NextFrame()
	T.eq(#spotsShown(ns), 2, "Questie's two icons")
end)

T.test("a tracker click with the window shut: Esc before the map shows drops it; a late map plays none", function()
	local ns, w = dockOpen(nil, {})
	local A = ns.Layout.mm.ping
	questiePins({ { "QuestieFrame941", 92069, "monster", 40, 50 } })
	ns.Hide()
	T.eq(CleanQuestLog.OpenQuest(92069), true, "a tracker's click opens the window")
	T.ok(ns.MapDock.opening, "the game's map on its way")
	T.eq(ns.MapPing.mode, "pulse")
	ns.Hide() -- Esc before the map shows
	T.eq(ns.MapPing.mode, nil, "shut while the map opened: dropped")
	w.deliver()
	ns.Show()
	w.deliver()
	w.deliver()
	WOW.NextFrame()
	T.eq(#spotsShown(ns), 0, "opened again: no pulse out of the blue")
	-- the map docked only after the wait (a lock in combat, a redock): the click's pulse dropped, not played late
	ns.Hide()
	w.deliver()
	CleanQuestLog.OpenQuest(92069)
	w.queue = {} -- the game's open never came
	WOW.Advance(A.wait + 0.2)
	T.ok(ns.MapDock.broken, "the slot's note")
	ns.MapDock.Redock()
	w.deliver()
	w.deliver()
	WOW.NextFrame()
	T.ok(ns.MapDock.Docked(), "docked at last")
	T.eq(ns.MapPing.mode, nil, "too late: no pulse")
	T.eq(#spotsShown(ns), 0, "none played late")
end)

T.test("ready to hand in: the full ping on Questie's finisher pins only; no pins: none later; a pick or shut: gone", function()
	local ns, w = dockOpen(nil, {})
	local A = ns.Layout.mm.ping
	questiePins({ { "QuestieFrame931", 6804, "complete", 50, 60 }, { "QuestieFrame932", 6804, "monster", 30, 30 } })
	CleanQuestLog.OpenQuest(6804)
	WOW.NextFrame()
	local s = spotsShown(ns)
	T.eq(#s, 1, "the turn-in NPC only")
	T.near(s[1].x, 50 / 100 * CW, 0.01)
	T.ok(s[1].ping, "pinged")
	local sp = ns.MapPing.pool[1]
	T.near(sp.ringF:GetAlpha(), 1, 0.0001, "the full ping")
	T.near(sp.rings.tex[1]:GetWidth(), A.ring, 0.0001)
	T.eq(s[1].mark, false, "Questie's pin marks it: no POI of ours")
	-- Questie draws no pin for it on this map: nothing, and no ping later
	CleanQuestLog.OpenQuest(3509)
	w.mapID = AZ_UI -- (the stub's map stays; ctx.ui is Desolace's: not shown)
	WOW.Advance(A.wait + 0.2)
	T.eq(ns.MapPing.mode, nil, "the map never showed its zone: let go")
	ns.SelectQuest(92069)
	CleanQuestLog.OpenQuest(92069)
	WOW.Advance(A.wait + 0.2)
	T.eq(ns.MapPing.mode, nil, "Questie drew no icon for it in time: let go")
	T.eq(#spotsShown(ns), 0)
	-- another pick while it waits or plays: gone, the glow at rest
	questiePins({ { "QuestieFrame933", 92069, "monster", 40, 50 } })
	CleanQuestLog.OpenQuest(92069)
	WOW.NextFrame()
	T.eq(#spotsShown(ns), 1)
	ns.SelectQuest(6805)
	WOW.NextFrame()
	T.eq(ns.MapPing.mode, nil, "another pick: gone")
	T.eq(#spotsShown(ns), 0)
	T.eq(ns.MapMarks.lift, 0, "the glow at its rest")
	-- our own list pick: no pulse; the window shut while one waits: none when it opens again
	ns.SelectQuest(92069)
	T.eq(ns.MapPing.mode, nil, "a list pick: no pulse")
	CleanQuestLog.OpenQuest(92069)
	ns.Hide()
	T.eq(ns.MapPing.mode, nil, "shut: dropped")
end)

----------------------------------------
-- Other quests dimmed (UI/Frame/MapDim.lua; the user's picks, 17 Dec 2026: "Dim others, other quests at 35%, while a
-- quest is open"; the one exception to "Questie is read-only": its map icons' frame alpha)
----------------------------------------
-- Questie 12's world-map icons placed on the docked map, as its HereBeDragons layer lists them: { name, quest id,
-- Type[, fields] }; each with Questie's FadeIn / FadeOut (its focus fade on the texture, counted). Returns the icons by
-- name and the placed set (add or remove to place or lift one).
local function dimIcons(list, opts)
	opts = opts or {}
	WOW.addonMeta.Questie = { Version = opts.version or "12.21.0" }
	Questie.db = { profile = { iconFadeLevel = 0.3 } }
	local child, by, placed = WorldMapFrame.ScrollContainer.Child, {}, {}
	for _, p in ipairs(list) do
		local f = CreateFrame("Button", p[1], child)
		f.data = { Id = p[2], Type = p[3], QuestData = { FadeIcons = p[4] and p[4].fadeIcons } }
		f.fadeIns, f.fadeOuts = 0, 0
		function f.FadeIn(self)
			self.faded, self.fadeIns = nil, self.fadeIns + 1
		end
		function f.FadeOut(self)
			self.faded, self.fadeOuts = true, self.fadeOuts + 1
		end
		for k, v in pairs(p[4] or {}) do
			if k ~= "fadeIcons" then
				f[k] = v
			end
		end
		by[p[1]], placed[f] = f, true
	end
	local hbd = { EnumerateWorldMapIcons = function()
		if opts.broken then
			error("gone")
		end
		return pairs(placed)
	end }
	local old = QuestieLoader.ImportModule
	QuestieLoader.ImportModule = function(self, m)
		if m == "HBDPins" then
			return not opts.noModule and hbd or nil
		end
		return old(self, m)
	end
	return { by = by, placed = placed }
end

-- The window open with Questie's icons (dimIcons) made before the add-on loads: ns, by, placed, the map.
local function dimOpen(list, opts)
	local ns, w, d = dockOpen(nil, nil, nil, function()
		return dimIcons(list, opts)
	end)
	return ns, d.by, d.placed, w
end

-- The docked map's next walk: MapDim walks every 6 docked ticks.
local function walks(n)
	for _ = 1, 6 * (n or 1) do
		WOW.NextFrame()
	end
end

-- Every icon's frame alpha, by name, rounded.
local function alphas(by)
	local out = {}
	for name, f in pairs(by) do
		out[name] = math.floor(f:GetAlpha() * 1000 + 0.5) / 1000
	end
	return out
end

local DIM_ICONS = {
	{ "QF1", 92069, "monster" }, { "QF2", 92069, "complete" },
	{ "QF3", 6805, "monster" }, { "QF4", 6805, "available" }, { "QF5", 3509, "complete" },
	{ "QF6", 6805, "monster", { miniMapIcon = true } }, { "QF7", 6805, "manual", { isManualIcon = true } },
}

T.test("dim others: while a quest's page is open, other quests' Questie icons at 35%, the open quest's full", function()
	local ns, by = dimOpen(DIM_ICONS)
	by.QF5:SetAlpha(0.5) -- Questie's own: a party member's objective (set before our first walk by Questie's draw)
	ns.MapDim.Restore()
	walks()
	T.same(alphas(by), { QF1 = 1, QF2 = 1, QF3 = 0.35, QF4 = 0.35, QF5 = 0.175, QF6 = 1, QF7 = 1 },
		"the open quest's full; another quest's objective, giver, turn-in at 35% (of Questie's own alpha); its minimap twin and the town icon untouched")
	T.eq(ns.C.mapDim, 0.35)
	-- another quest opened: the two swap
	ns.SelectQuest(6805)
	WOW.NextFrame()
	T.same(alphas(by), { QF1 = 0.35, QF2 = 0.35, QF3 = 1, QF4 = 1, QF5 = 0.175, QF6 = 1, QF7 = 1 }, "the open quest changed: at once")
	-- Back: as Questie left them
	ns.SwapBack()
	WOW.NextFrame()
	T.same(alphas(by), { QF1 = 1, QF2 = 1, QF3 = 1, QF4 = 1, QF5 = 0.5, QF6 = 1, QF7 = 1 }, "Back: restored")
	ns.OpenSwap()
	walks()
	T.same(alphas(by).QF1, 0.35, "the page again: dimmed again")
	ns.Hide()
	T.same(alphas(by), { QF1 = 1, QF2 = 1, QF3 = 1, QF4 = 1, QF5 = 0.5, QF6 = 1, QF7 = 1 }, "the window shut: restored")
end)

T.test("dim others: Questie's redraws and reused icons are set again on the next walk; a lifted icon back on the map keeps its own alpha", function()
	local ns, by, placed, w = dimOpen(DIM_ICONS)
	walks()
	T.same(alphas(by).QF3, 0.35)
	-- Questie redraws QF3 (progress): a new draw, its alpha set to 1 by Questie; QF1's frame reused for another quest
	by.QF3.data = { Id = 6805, Type = "monster", QuestData = {} }
	by.QF3:SetAlpha(1)
	by.QF1.data = { Id = 3509, Type = "monster", QuestData = {} }
	by.QF1:SetAlpha(1)
	WOW.NextFrame()
	T.same(alphas(by).QF3, 1, "not walked every frame")
	walks()
	T.same(alphas(by).QF3, 0.35, "Questie's redraw: dimmed again")
	T.same(alphas(by).QF1, 0.35, "a reused icon now another quest's: dimmed")
	-- a new icon placed by Questie's draw queue
	local f = CreateFrame("Button", "QF8", WorldMapFrame.ScrollContainer.Child)
	f.data, f.fadeIns = { Id = 92069, Type = "item", QuestData = {} }, 0
	f:SetAlpha(1)
	placed[f], by.QF8 = true, f
	walks()
	T.same(alphas(by).QF8, 1, "the open quest's new icon: full")
	-- QF4 off the map (another zone browsed) and back: its own alpha stays Questie's, not ours twice over
	placed[by.QF4] = nil
	walks()
	placed[by.QF4] = true
	walks()
	T.same(alphas(by).QF4, 0.35, "back on the map: 35%, not 35% of 35%")
	-- another map shown: its icons dimmed at once, not a walk later
	local f = CreateFrame("Button", "QF9", WorldMapFrame.ScrollContainer.Child)
	f.data = { Id = 3509, Type = "monster", QuestData = {} }
	f:SetAlpha(1)
	placed[f], by.QF9 = true, f
	w.mapID = 947
	WOW.NextFrame()
	T.same(alphas(by).QF9, 0.35, "another map: its icons dimmed at once")
	w.mapID = AZ_UI
	WOW.NextFrame()
	-- QF4 off the shown map at Back: restored all the same
	placed[by.QF4] = nil
	ns.SwapBack()
	WOW.NextFrame()
	T.same(alphas(by).QF4, 1, "restored to Questie's own, off the shown map too")
	-- Questie redrew QF3 while dimmed and we restore after: its new alpha stands
	ns.OpenSwap()
	walks()
	by.QF3.data = { Id = 6805, Type = "monster", QuestData = {} }
	by.QF3:SetAlpha(0.5)
	ns.SwapBack()
	WOW.NextFrame()
	T.same(alphas(by).QF3, 0.5, "Questie's own redraw left as it is")
end)

T.test("dim others: the open quest out of Questie's focus fade (its FadeIn), faded back on restore; others it faded stay at 30%", function()
	-- Questie's focus on another quest (its "follow super tracking"): every log quest but that one faded
	local ns, by = dimOpen({ { "QF1", 92069, "monster", { faded = true, fadeIcons = true } },
		{ "QF2", 92069, "complete", { fadeIcons = true } },
		{ "QF3", 6805, "monster", { faded = true, fadeIcons = true } }, { "QF4", 3509, "monster" } })
	walks()
	T.eq(by.QF1.fadeIns, 1, "the open quest's faded icon: Questie's own FadeIn")
	T.eq(by.QF1.faded, nil)
	T.same(alphas(by), { QF1 = 1, QF2 = 1, QF3 = 1, QF4 = 0.35 },
		"another quest Questie faded to 30% left there (never fainter); one it didn't: 35%")
	walks()
	T.eq(by.QF1.fadeIns, 1, "once")
	ns.SwapBack()
	WOW.NextFrame()
	T.eq(by.QF1.fadeOuts, 1, "restored: Questie's fade back, as Questie wants it (FadeIcons)")
	T.eq(by.QF2.fadeOuts, 0, "a turn-in, never faded by Questie: left")
	T.eq(by.QF3.fadeOuts, 0, "not ours to fade")
	-- Questie's focus cleared while the page is open (its UnFocus: FadeIcons off): Back fades nothing back
	ns.OpenSwap()
	walks()
	T.eq(by.QF1.fadeIns, 2, "the page again: lit again")
	by.QF1.data.QuestData.FadeIcons = nil
	ns.SwapBack()
	WOW.NextFrame()
	T.eq(by.QF1.fadeOuts, 1, "no FadeOut of ours: Questie no longer fades it")
end)

T.test("dim others' setting: on by default, its tick box under Map; off restores every icon at once, on dims again; greyed when Questie can't be dimmed", function()
	local ns, by = dimOpen(DIM_ICONS)
	walks()
	T.eq(ns.DimOthers(), true, "on by default")
	T.same(alphas(by).QF3, 0.35)
	ns.F.cog:Click()
	WOW.Advance(0.1)
	local r = T.SettingRow(ns, "Dim other quests' icons")
	T.ok(r and not r.blocker:IsShown(), "Questie 12: the tick box usable")
	r:Click()
	T.eq(ns.DimOthers(), false, "off")
	T.eq(ns.db.dimOthers, false, "saved (account-wide)")
	T.same(alphas(by), { QF1 = 1, QF2 = 1, QF3 = 1, QF4 = 1, QF5 = 1, QF6 = 1, QF7 = 1 }, "off: every icon restored at once")
	walks(2)
	T.same(alphas(by).QF3, 1, "off: none dimmed later")
	r:Click()
	T.eq(ns.DimOthers(), true, "on again")
	T.same(alphas(by).QF3, 0.35, "on: dimmed at once")
	ns.Hide()
	-- a saved off loads off
	local ns2, _, d2 = dockOpen({ dimOthers = false }, nil, nil, function()
		return dimIcons(DIM_ICONS)
	end)
	walks()
	T.eq(ns2.DimOthers(), false)
	T.same(alphas(d2.by).QF3, 1, "saved off: nothing dimmed")
	ns2.Hide()
	-- another Questie major: greyed, with what it needs on hover
	ns, by = dimOpen(DIM_ICONS, { version = "13.0.0" })
	ns.F.cog:Click()
	WOW.Advance(0.1)
	r = T.SettingRow(ns, "Dim other quests' icons")
	T.ok(r.blocker:IsShown() and math.abs(r:GetAlpha() - 0.4) < 1e-6, "Questie 13: greyed")
	r.blocker:GetScript("OnEnter")(r.blocker)
	T.ok(GameTooltip:IsShown(), "the tooltip says what it needs")
	r.blocker:GetScript("OnLeave")(r.blocker)
end)

T.test("dim others fails safe: another Questie major, its pieces gone or an error: nothing dimmed, all restored", function()
	local ns, by = dimOpen(DIM_ICONS, { version = "13.0.0" })
	walks()
	T.same(alphas(by).QF3, 1, "Questie 13: not dimmed")
	ns.Hide()
	ns, by = dimOpen(DIM_ICONS, { noModule = true })
	walks()
	T.same(alphas(by).QF3, 1, "no HereBeDragons pins module: not dimmed")
	ns.Hide()
	ns, by = dimOpen(DIM_ICONS, { broken = true })
	walks()
	T.same(alphas(by).QF3, 1, "its list errors: not dimmed")
	ns.Hide()
	ns, by = dimOpen(DIM_ICONS)
	walks()
	T.same(alphas(by).QF3, 0.35)
	-- an icon that errors mid-walk (a new draw whose frame is broken): off for the session, everything restored
	T.errorsExpected = true
	by.QF4.data = { Id = 6805, Type = "available", QuestData = {} }
	by.QF4.GetAlpha = function()
		error("broken")
	end
	walks()
	T.eq(ns.MapDim.off, true, "off after an error")
	T.same(alphas({ QF3 = by.QF3, QF5 = by.QF5 }), { QF3 = 1, QF5 = 1 }, "the others restored")
	T.eq(ns.errors[1] and ns.errors[1].area, "map dim", "the error kept")
	walks()
	T.same(alphas({ QF3 = by.QF3 }).QF3, 1, "stays off")
end)

T.test("a map click on a quest's icon opens its page: Questie's icons and Blizzard's pins, a click not a drag; the map stays", function()
	-- the user, 21 Dec 2026 (UI/Frame/MapClick.lua): the list shows, 92069 picked; the docked map on Azshara
	local ns, w = dockOpen(nil, { 92069 }, true)
	w.mapID = AZ_UI
	questiePins({ { "QuestieFrame921", 6805, "monster", 20, 80 }, { "QuestieFrame922", 92069, "available", 10, 10 },
		{ "QuestieFrame923", 4242, "monster", 30, 30 }, { "QuestieFrame924", 3509, "monster", 50, 50, { isManualIcon = true } } })
	local under, mod = nil, false
	GetMouseFoci = function()
		return { under }
	end
	IsModifierKeyDown = function()
		return mod
	end
	local function click(down, up)
		under = down
		WOW.Fire("GLOBAL_MOUSE_DOWN", "LeftButton")
		under = up == nil and down or up or nil
		WOW.Fire("GLOBAL_MOUSE_UP", "LeftButton")
		WOW.NextFrame()
	end
	local opens = #w.queue
	click(_G.QuestieFrame923)
	T.eq(ns.S.sel, 92069, "a quest not in the log: nothing")
	T.eq(ns.SwapView(), "list")
	click(_G.QuestieFrame922)
	T.eq(ns.SwapView(), "list", "a quest Questie offers: nothing")
	click(_G.QuestieFrame924)
	T.eq(ns.S.sel, 92069, "Questie's town icon: nothing")
	mod = true
	click(_G.QuestieFrame921)
	T.eq(ns.S.sel, 92069, "with a modifier the click is Questie's own")
	mod = false
	click(_G.QuestieFrame921, false)
	T.eq(ns.S.sel, 92069, "pressed on the icon, let go elsewhere (a drag of the map): nothing")
	click(_G.QuestieFrame921)
	T.eq(ns.S.sel, 6805, "Questie's objective icon: its quest picked")
	T.eq(ns.SwapView(), "page", "and its page open, as a tracker's click")
	T.eq(w:GetMapID(), AZ_UI, "the map stays where it was clicked")
	T.eq(#w.queue, opens, "no map set")
	T.eq(ns.MapPing.mode, "pulse", "the pulse, as a list click")
	T.eq(ns.MapPing.here, true, "on the map shown")
	-- Blizzard's quest pin for 92069 (QuestPinMixin's questID), and the map on another zone the quest isn't in
	w.mapID = DESO_UI
	local pin = CreateFrame("Button", nil, WorldMapFrame.ScrollContainer.Child)
	pin.questID = 92069
	click(pin)
	T.eq(ns.S.sel, 92069, "Blizzard's pin: its quest")
	T.eq(ns.SwapView(), "page")
	T.eq(w:GetMapID(), DESO_UI, "still the map that was clicked")
	T.eq(#w.queue, opens)
	-- the open quest's own icon: the pulse alone, the page kept as it is
	local renders = ns.S.sel
	click(pin)
	T.eq(ns.S.sel, renders)
	T.eq(ns.MapPing.mode, "pulse")
	-- a frame off the map, or the map not docked: nothing
	local off = CreateFrame("Button", nil, UIParent)
	off.questID = 6805
	click(off)
	T.eq(ns.S.sel, 92069, "not on the docked map")
	ns.Hide()
	click(_G.QuestieFrame921)
	T.eq(ns.S.sel, 92069, "the window shut: nothing")
end)
