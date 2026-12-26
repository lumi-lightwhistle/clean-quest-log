-- marks (MM4; the user, 14 Dec: one choice, the simplest to understand): the quest areas on Blizzard's docked map
-- (UI/Map/MapMarks.lua) of the quest whose page is open; the list marks nothing. The setting (db.mapAreas) saved and
-- validated, the old fields cleared, "bz" without Questie; its choice and the Zoom note on the settings window's Map
-- page (greyed without Questie); Questie: a glow per open spawn point in the shown zone (capped); Blizzard: the game's
-- area (our QuestPOIFrame), only where the game has a POI; Both; never doubled: Questie's own glow, the game's
-- super-tracked area; nothing while the map shows another zone or isn't docked, back when it is.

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
		[6804] = { name = "Poisoned Water", questLevel = 56, zoneOrSort = AZ, objectives = { { { 90004, "Naga" } }, {}, {} },
			finishedBy = { { 99001 }, {}, {} } },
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
-- UI/Map/MapMarks.lua) unless list: the list, as the window opens. before(): run once the fake Questie and map are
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

local function blob(ns)
	local b = ns.MapMarks.area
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

-- What shows: the area as its DrawBlob ids, how many glows.
local function shown(ns)
	local parts, b, n = {}, blob(ns), #shownGlows(ns)
	if b then
		parts[1] = "area " .. table.concat(b.blobs, ",")
	end
	if n > 0 then
		parts[#parts + 1] = "glow " .. n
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
	for _, k in ipairs({ "mapShows", "mapOthers", "mapHoverGlow", "mapGlowSkip", "mapHover" }) do
		T.eq(CleanQuestLogDB[k], nil, k .. " cleared at load")
	end
	ns = T.Load({ db = { mapAreas = "blob" } })
	T.eq(CleanQuestLogDB.mapAreas, nil, "an unknown value dropped")
	T.eq(ns.MapAreas(), "questie", "Questie's glow by default with Questie")
	-- what the map's icons were picked to be, once they were: one choice, saved once
	SetCVar = function() end
	ns.SaveMapChoice("bz")
	T.eq(ns.MapAreas(), "bz")
	ns = T.Load({ db = { mapAreas = "both", mapChoice = "bz" } })
	T.eq(ns.MapAreas(), "bz", "over an older pick of the areas alone")
	T.eq(CleanQuestLogDB.mapAreas, nil, "which goes")
	ns.ResetSettings()
	T.eq(ns.MapAreas(), "bz", "an answer, no setting: Reset to defaults leaves the areas with the icons")
	-- no Questie: always the game's, the saved choice kept for its return
	Questie = nil
	T.MockLog()
	ns = T.Load({ db = { mapAreas = "both" } })
	T.eq(ns.MapAreas(), "bz", "without Questie: the game's")
	T.eq(CleanQuestLogDB.mapAreas, "both", "kept")
	Questie = { API = { isReady = true } }
	T.eq(ns.MapAreas(), "both", "back with Questie")
end)

----------------------------------------
-- The game's area
----------------------------------------
-- an older pick of the areas speaks over the map icons'
T.catches('ns.MapChoice() or ns.Setting("mapAreas")', 'ns.Setting("mapAreas")')

T.test("blob: our QuestPOIFrame at the quest's map draws the open quest, Blizzard's textures and alphas", function()
	local ns, w = dockOpen({ mapAreas = "bz" }, { 92069, 6805 })
	local host, child = ns.MapMarks.host, w.ScrollContainer.Child
	T.ok(host and host:IsShown(), "our frame")
	T.eq(host:GetParent(), child, "on the map's canvas")
	T.eq(host._all, child, "all over it")
	T.eq(host:IsMouseEnabled(), false, "takes no mouse")
	T.eq(host:GetFrameLevel(), ns.Layout.mm.marks.level, "at the game's quest blob level (over the art and fog)")
	local b = blob(ns)
	T.ok(b, "the blob shown")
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

-- The list's rows light nothing on the map (the user, 23 Dec 2026: "whenever you're on the quest list and you hover over a
-- quest that's in your zone, that it starts highlighting things on the map. I want that actually gone").
T.test("the list: no row under the pointer lights anything on the map it shows, whichever areas are picked", function()
	for _, mode in ipairs({ "questie", "bz", "both" }) do
		local ns, w = dockOpen({ mapAreas = mode }, { 92069, 6805, 6804 }, true)
		w.mapID = AZ_UI -- their zone
		ns.SetSearch("e")
		WOW.RunTimers()
		WOW.NextFrame()
		local Li, seen = ns.MapLight, 0
		for _, row in ipairs(ns.F.rows) do
			if row:IsShown() and row.data and row.data.kind == "quest" then
				seen = seen + 1
				WOW.mouseOver[row] = true
				WOW.RunScript(row, "OnEnter")
				WOW.Advance(0.5)
				T.ok(row.hover:IsShown(), "the row itself still lights")
				T.eq(shown(ns), "", mode .. ": no glow, no area of its quest")
				T.eq(Li.lit or Li.small, nil, "nothing lit on the map or a small one")
				T.eq(Li.dark and Li.dark:IsShown() or false, false, "the map no darker")
				WOW.mouseOver[row] = nil
				WOW.RunScript(row, "OnLeave")
			end
		end
		T.ok(seen > 3, "fixture: quests of that zone in the list")
	end
end)
-- a list row under the pointer lights its quest on the map
T.catches("hovered, hoverKey, row.glowKey, row.waits = row, Logic.RowKey(r), Logic.RowKey(r), nil\n",
	"hovered, hoverKey, row.glowKey, row.waits = row, key(r), key(r), nil\n\tif r and r.q then ns.S.sel = r.q.id ns.S.swapOpen = true ns.F.mapCtx = ns.MapContext() end\n")

T.test("the map locked in combat (a secure frame hung on it by someone): the dock moves nothing; the marks still follow", function()
	local ns, w = dockOpen(nil, { 92069 })
	T.eq(shown(ns), "glow 4")
	WorldMapFrame.IsProtected = function()
		return true
	end
	WOW.EnterCombat()
	w.mapID = 947 -- the user turns the map
	WOW.NextFrame()
	T.eq(ns.MapMarks.host:IsShown(), false, "hidden by the locked map's tick")
	w.mapID = AZ_UI
	WOW.NextFrame()
	T.ok(ns.MapMarks.host:IsShown(), "and back")
	WOW.LeaveCombat()
end)
-- a locked map's marks stop following it
T.catches("\tns.MapMarks.Sync(F.mapCtx) -- our marks:", "\tlocal _ = locked or ns.MapMarks.Sync(F.mapCtx) -- our marks:")

----------------------------------------
-- The three choices
----------------------------------------
T.test("each choice: Questie glow, Blizzard area, Both", function()
	local ns = dockOpen(nil, { 92069, 6805 })
	T.eq(shown(ns), "glow 4", "Questie (the default): glows only, never the blue area")
	local g = shownGlows(ns)
	T.near(g[1].x, 40 / 100 * CW, 0.01)
	T.near(g[1].y, 50 / 100 * CH, 0.01)
	T.eq(g[1].size, ns.Layout.mm.marks.glow)
	T.eq(g[1].alpha, 0.7, "faint (the user's pick, 16 Dec 2026: 70%)")
	local function pick(choice) -- as App/MapChoice.lua does, without the icons
		ns.SaveMapChoice(choice)
		ns.RenderMarks()
	end
	pick("bz")
	T.eq(shown(ns), "area 92069", "Blizzard: the area only")
	pick("both")
	T.eq(shown(ns), "area 92069; glow 4", "Both")
	local gf = ns.MapMarks.glows[1]:GetParent()
	T.ok(gf:GetFrameLevel() > blob(ns):GetFrameLevel(), "the glows over the area")
	T.eq(gf:IsMouseEnabled(), false, "take no mouse")
	-- another quest's page: its own; a ready one's: nothing to do
	ns.SelectQuest(6805)
	T.eq(shown(ns), "area 6805; glow 1")
	ns.SelectQuest(6804)
	T.eq(shown(ns), "", "ready: no glow, and no area where the game has none")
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
	local ns = T.Load({ cdb = { selected = 6805, drawerWant = true } })
	ns.Show()
	ns.OpenSwap() -- the page: its quest's marks
	w.deliver()
	w.deliver()
	T.eq(#shownGlows(ns), ns.Layout.mm.marks.max, "400, no more")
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
	WOW.NextFrame()
	ns.RenderMarks()
	T.eq(shown(ns), "area 92069", "Questie glows it: ours skipped, the area stays")
	Questie.db.profile.alwaysGlowMap = false
	T.eq(ns.Questie.GlowsQuest(92069), false, "always-glow off: ours")
	ns.RenderMarks()
	T.eq(shown(ns), "area 92069; glow 4", "ours shows")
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
-- our glow on top of Questie's always-glow
T.catches('id ~= nil and prof ~= nil and rawget(prof, "alwaysGlowMap") and true or ', "")

T.test("the game's super-tracked quest: no area of ours for it, redrawn on change", function()
	local ns = dockOpen({ mapAreas = "both" }, { 92069, 6805 })
	T.eq(shown(ns), "area 92069; glow 4", "none: drawn")
	WOW.focused = 92069
	WOW.NextFrame()
	T.eq(shown(ns), "glow 4", "the game draws the pick's area itself: ours skipped")
	WOW.focused = 6805
	WOW.NextFrame()
	T.eq(shown(ns), "area 92069; glow 4", "the tick saw the change: another quest's")
	WOW.focused = 92069
	C_SuperTrack.GetSuperTrackedQuestID = function()
		error("not here")
	end
	ns.RenderMarks()
	T.eq(shown(ns), "area 92069; glow 4", "an error: none")
	T.eq(ns.lastError, nil)
end)
-- the marks read the list's kept focus, a change unseen till the event
T.catches("st = ns.SuperTracked", "st = ns.FocusedQuest")

T.test("no Questie: the game's areas whatever is saved, never a glow; nothing of Questie's at all: nothing; no error", function()
	-- Questie itself not loaded, its database alone: "bz" whatever is saved (drawn: the cog test above)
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
	T.eq(#shownGlows(ns), 0, "no glow")
	-- nothing of Questie's at all: nothing drawn, no error
	QuestieLoader, GetLibQuestieDB, LibQuestieDB = nil, nil, nil
	T.MockLog()
	w = fakeMap()
	WOW.questsOnMap[AZ_UI] = { 92069, 6805 }
	ns = T.Load({ cdb = { selected = 92069, drawerWant = true } })
	ns.Show()
	w.deliver()
	w.deliver()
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
	T.ok(blob(ns), "drawn again")
	ns.Hide()
	T.eq(host:IsShown(), false, "released with the window")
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
-- our marks drawn on whatever map the game shows
T.catches("(id and id == ctx.ui)", "id")

----------------------------------------
-- A quest opened: its places lit once (ns.LightQuest, UI/Map/MapGo.lua; one look for every ping, 23 Dec 2026)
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

local function run(secs)
	for _ = 1, math.floor(secs / 0.02 + 0.5) do
		WOW.Advance(0.02)
	end
end

-- The label's name and place on the map; nil when nothing is lit.
local function label(ns)
	local b = ns.MapLight.label
	return b and b:IsVisible() and b.title:GetText() .. "|" .. b.line:GetText() or nil
end

T.test("a tracker click: the open goals' places ringed, the map dark, the quest named; gone by itself; the glow as it was", function()
	local ns = dockOpen(nil, { 92069 })
	local Li = ns.MapLight
	T.eq(Li.lit, nil, "a list pick: nothing")
	T.eq(CleanQuestLog.OpenQuest(92069), true, "a tracker's click")
	WOW.NextFrame()
	T.eq(Li.lit.key, "open:92069")
	T.eq(#Li.lit.pts, 4, "every open goal's places on this map")
	T.ok(Li.rings.at, "their rings closing in")
	T.eq(label(ns), "Claws That Rend, Tusks that Gore|0 of 2 done \194\183 Azshara")
	run(0.6)
	T.eq(Li.dark:GetAlpha(), 1, "the rest of the map dark")
	T.eq(Li.rings.at, nil, "once")
	T.eq(shownGlows(ns)[1].alpha, 0.7, "our own glow stays as faint")
	run(1.6)
	T.eq(Li.lit or Li.go, nil, "gone by itself")
	T.eq(Li.dark:IsShown() or Li.top:IsShown(), false)
	T.ok(CleanQuestLog.OpenQuest(92069), "again")
	WOW.NextFrame()
	ns.F.pageBlocks.metaBtn:Click()
	T.eq(Li.go.p.who, "end", "a clicked place takes over")
end)

T.test("Swap's Back: the glow leaves the map; the page: back", function()
	local ns, w = dockOpen(nil, {}, true)
	T.eq(CleanQuestLog.OpenQuest(92069), true)
	w.deliver() -- the quest's map: the window opened on the list, at the player's
	WOW.Advance(3)
	T.eq(ns.SwapView(), "page")
	T.eq(shown(ns), "glow 4")
	ns.SwapBack()
	WOW.NextFrame()
	T.eq(ns.SwapView(), "list")
	T.eq(shown(ns), "", "Back: no glow of the pick's")
	T.eq(ns.OpenQuest(92069), true)
	WOW.NextFrame()
	T.eq(ns.SwapView(), "page")
	T.eq(shown(ns), "glow 4", "the page again: the pick's glow back")
end)
-- the pick's glow stays after Swap's Back
T.catches('ns.SwapView() ~= "list" and ctx and ctx.sel or nil', "ctx and ctx.sel")

T.test("Swap: a list click that opens the page rings its places on the map as bright as it was; the line under the pointer waits", function()
	local ns, w = dockOpen(nil, { 92069 }, true)
	local Li = ns.MapLight
	WOW.cursorX, WOW.cursorY = 300, 300
	T.eq(ns.SwapView(), "list")
	T.rowFor(ns, 92069):Click()
	T.eq(ns.SwapView(), "page", "the page opened")
	-- the page came under the pointer, which never moved: its line lights nothing till the pointer moves
	local b = ns.F.pageBlocks.metaBtn
	WOW.mouseOver[b] = true
	b:GetScript("OnEnter")(b)
	w.deliver() -- the quest's map: the window opened on the list, at the player's
	run(0.3)
	T.eq(Li.lit and Li.lit.key, "open:92069")
	T.ok(Li.rings.n > 0)
	T.eq(Li.dark:IsShown(), false, "the map stays bright")
	T.ok(label(ns), "named")
	T.eq(GameTooltip:IsShown(), false)
	WOW.mouseOver[b] = nil
	b:GetScript("OnLeave")(b)
	WOW.cursorX = 320
	b:GetScript("OnEnter")(b)
	run(0.2)
	T.eq(Li.lit.key, "end:92069", "moved: the pointer's line")
	T.eq(Li.dark:IsShown(), true, "and the map dark for it")
	WOW.cursorX, WOW.cursorY = nil, nil
end)
-- the map darkens when the list opens a quest
T.catches("bright = bright or false", "bright = false")
-- a list click that opens the page rings nothing
T.catches("\t\tns.LightQuest(id, true)\n", "")
-- a page opened under a still pointer lights that line
T.catches("x == G.cx and y == G.cy", "false")

T.test("no Questie: a quest opened from the list rings the game's own pin, once, the map as bright as it was", function()
	T.MockLog()
	Questie, QuestieLoader, GetLibQuestieDB, LibQuestieDB = nil, nil, nil, nil
	local w = fakeMap()
	local ns = T.Load({ cdb = { selected = 6805 } })
	local pin = CreateFrame("Button", nil, w.ScrollContainer.Child)
	pin.questID, pin.normalizedX, pin.normalizedY = 92069, 0.631, 0.255
	function w.EnumeratePinsByTemplate(_, t)
		return pairs(t == "QuestPinTemplate" and { [pin] = true } or {})
	end
	ns.HeadPlace = function()
		return { ui = AZ_UI }
	end
	ns.Show()
	w.deliver()
	ns.PickQuest(92069)
	w.deliver()
	WOW.NextFrame()
	local Li = ns.MapLight
	T.eq(ns.Questie.Loaded(), false)
	T.eq(Li.lit and Li.lit.key, "open:92069", "lit")
	T.eq(#Li.lit.pts, 1, "the game's pin alone")
	T.eq(Li.dark:IsShown(), false, "the map stays bright")
	T.eq(ns.lastError, nil)
end)

T.test("where the game shows its own pin for the quest: one ring round that, not its goals' places as well (Fix 1)", function()
	local ns, w = dockOpen(nil, { 92069 })
	local Li = ns.MapLight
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
	T.eq(#Li.on.list, 1, "one ring")
	T.eq(#Li.lit.pts, 1, "the pin alone")
	T.near(Li.on.list[1].x, 0.631 * ns.Layout.mmBox.map.w, 0.01, "on the game's pin")
	T.near(Li.on.list[1].r, ns.Layout.mm.light.around.pin, 1e-6)
	T.eq(label(ns), "Claws That Rend, Tusks that Gore|0 of 2 done \194\183 Azshara")
	T.eq(pin:GetScale(), 1, "the game's pin untouched")
	run(2.2)
	pin:Hide() -- the game's pin gone (Quest Objectives unticked): its goals' places again
	CleanQuestLog.OpenQuest(92069)
	WOW.NextFrame()
	T.eq(#Li.lit.pts, 4)
	run(2.2)
	local places = ns.QuestPlaces
	ns.QuestPlaces = function(...)
		local t = places(...)
		t.objs[1].done = true
		return t
	end
	CleanQuestLog.OpenQuest(92069)
	run(0.1)
	T.eq(Li.lit, nil, "a done goal's places left out")
	ns.QuestPlaces = places
end)
-- an opened quest's goals ringed where the game shows its own pin
T.catches("x and y and { { x * 100, y * 100 } } or ", "")
-- the game's own pin and its goals' places both
T.catches("i = 1, pin and 0 or ", "i = 1, ")
-- an opened quest's done goals ringed too
T.catches("and not o.done and ns", "and ns")

T.test("a tracker click with the window shut: Esc before the map shows drops it; a late map lights nothing", function()
	local ns, w = dockOpen(nil, {})
	local Li = ns.MapLight
	ns.Hide()
	T.eq(CleanQuestLog.OpenQuest(92069), true, "a tracker's click opens the window")
	T.eq(ns.MapDock.Stands(), "opening", "the game's map on its way")
	T.eq(Li.go and Li.go.sel, 92069)
	ns.Hide() -- Esc before the map shows
	T.eq(Li.go, nil, "shut while the map opened: dropped")
	w.deliver()
	ns.Show()
	w.deliver()
	w.deliver()
	WOW.NextFrame()
	T.eq(Li.lit, nil, "opened again: no light out of the blue")
	-- the map docked only after the wait (a lock in combat, a redock): the click's light dropped, not late
	ns.Hide()
	w.deliver()
	CleanQuestLog.OpenQuest(92069)
	w.queue = {} -- the game's open never came
	WOW.Advance(ns.Layout.mm.light.wait + 0.2)
	T.eq(ns.MapDock.Stands(), "broken", "the slot's note")
	ns.MapDock.Redock()
	w.deliver()
	w.deliver()
	WOW.NextFrame()
	T.ok(ns.MapDock.Docked(), "docked at last")
	T.eq(Li.go or Li.lit, nil, "too late: nothing")
end)
-- a light outlives a close before the map showed
T.catches("ns.MapMarks.Clear(true) -- and a tracker click's light waiting on a map", "-- (kept: a map")
-- a quest's places light up whenever the map docks, however late
T.catches("now - G.at > A.wait or ", "")

T.test("ready to hand in: whom to hand it in to; nothing of it on the map: nothing, then or later; a pick or shut: gone", function()
	local ns, w = dockOpen(nil, {})
	local Li, A = ns.MapLight, ns.Layout.mm.light
	CleanQuestLog.OpenQuest(6804)
	WOW.NextFrame()
	T.eq(Li.lit and Li.lit.key, "end:6804", "the turn-in NPC only")
	T.eq(Li.lit.look, "ready", "their gold mark")
	T.ok(Li.mark.ring:IsShown() and Li.mark.icon:IsShown())
	CleanQuestLog.OpenQuest(3509)
	w.mapID = AZ_UI -- (the stub's map stays; ctx.ui is Desolace's: not shown)
	WOW.Advance(A.wait + 0.2)
	T.eq(Li.go or Li.lit, nil, "the map never showed its zone: let go")
	-- another pick while it is lit: gone
	CleanQuestLog.OpenQuest(92069)
	WOW.NextFrame()
	T.eq(Li.lit.key, "open:92069")
	ns.SelectQuest(6805)
	run(0.5)
	T.eq(Li.go or Li.lit, nil, "another pick: gone")
	-- our own list pick: nothing; the window shut while one waits: none when it opens again
	ns.SelectQuest(92069)
	T.eq(Li.go, nil, "a list pick: nothing")
	CleanQuestLog.OpenQuest(92069)
	ns.Hide()
	T.eq(Li.go, nil, "shut: dropped")
end)
-- a ready quest opened: its goals, not whom to hand it in to
T.catches('q.ready and id == ns.S.sel and asked("end")', "nil")

----------------------------------------
-- Other quests dimmed (UI/Map/MapDim.lua; the user's picks, 17 Dec 2026: "Dim others, other quests at 35%, while a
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

-- The docked map's next walk: MapDim walks every 0.1 s.
local function walks(n)
	WOW.Advance(0.15 * (n or 1))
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
-- other quests stay dimmed after Swap's Back
T.catches("MapDim.Sync(child and ", "MapDim.Sync(child and ctx and ctx.")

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
-- Questie's redraw of an icon left at its own alpha
T.catches("rec and rec.data == d", "rec")
-- another map's icons dimmed a walk later (a flash at full)
T.catches("on or map ~= MD.map ", "on ")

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
-- a quest Questie's focus faded dimmed again (35% of its 30%)
T.catches("base * min(1, k / lvl)", "base * k")
-- Back fades the open quest's icons Questie no longer fades
T.catches("and q.FadeIcons and", "and")

T.test("dim others' setting: on by default, its switch under Map; off restores every icon at once, on dims again; greyed when Questie can't be dimmed", function()
	local ns, by = dimOpen(DIM_ICONS)
	walks()
	T.eq(ns.Setting("dimOthers"), true, "on by default")
	T.same(alphas(by).QF3, 0.35)
	local r = T.Setting(ns, "Fade other quests")
	T.ok(not r.cover:IsShown(), "Questie 12: the switch usable")
	r:Click()
	T.eq(ns.Setting("dimOthers"), false, "off")
	T.eq(ns.db.dimOthers, false, "saved (account-wide)")
	T.same(alphas(by), { QF1 = 1, QF2 = 1, QF3 = 1, QF4 = 1, QF5 = 1, QF6 = 1, QF7 = 1 }, "off: every icon restored at once")
	walks(2)
	T.same(alphas(by).QF3, 1, "off: none dimmed later")
	r:Click()
	T.eq(ns.Setting("dimOthers"), true, "on again")
	ns.F.options.done:Click() -- (while they are open the page beside them is an example's)
	T.same(alphas(by).QF3, 0.35, "on: dimmed as the settings shut")
	ns.Hide()
	-- a saved off loads off
	local ns2, _, d2 = dockOpen({ dimOthers = false }, nil, nil, function()
		return dimIcons(DIM_ICONS)
	end)
	walks()
	T.eq(ns2.Setting("dimOthers"), false)
	T.same(alphas(d2.by).QF3, 1, "saved off: nothing dimmed")
	ns2.Hide()
	-- another Questie major: greyed, with what it needs on hover
	ns, by = dimOpen(DIM_ICONS, { version = "13.0.0" })
	r = T.Setting(ns, "Fade other quests")
	T.ok(r.cover:IsShown(), "Questie 13: greyed")
	T.eq(r:GetParent().note[1]:GetText(), "This needs a newer Questie", "under its name: what it needs")
end)
-- the setting off leaves other quests dimmed
T.catches('or not ns.Setting("dimOthers") ', "")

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
	-- the user, 21 Dec 2026 (UI/Map/MapClick.lua): the list shows, 92069 picked; the docked map on Azshara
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
	local Li = ns.MapLight
	T.eq(Li.go and Li.go.sel, 6805, "its places ringed")
	T.eq(Li.go.here and Li.go.bright, true, "on the map shown, as bright as it was")
	-- Blizzard's quest pin for 92069 (QuestPinMixin's questID), and the map on another zone the quest isn't in
	w.mapID = DESO_UI
	local pin = CreateFrame("Button", nil, WorldMapFrame.ScrollContainer.Child)
	pin.questID = 92069
	click(pin)
	T.eq(ns.S.sel, 92069, "Blizzard's pin: its quest")
	T.eq(ns.SwapView(), "page")
	T.eq(w:GetMapID(), DESO_UI, "still the map that was clicked")
	T.eq(#w.queue, opens)
	-- the open quest's own icon: the rings alone, the page kept as it is
	Li.EndGo()
	click(pin)
	T.eq(ns.S.sel, 92069)
	T.eq(Li.go and Li.go.sel, 92069)
	-- a frame off the map, or the map not docked: nothing
	local off = CreateFrame("Button", nil, UIParent)
	off.questID = 6805
	click(off)
	T.eq(ns.S.sel, 92069, "not on the docked map")
	ns.Hide()
	click(_G.QuestieFrame921)
	T.eq(ns.S.sel, 92069, "the window shut: nothing")
end)
-- a click on a map icon darkens the map, or turns it
T.catches("LightQuest(id, true, true", "LightQuest(id")
