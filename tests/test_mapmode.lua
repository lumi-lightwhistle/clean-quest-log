-- mapmode (MM1, CQL-session-prompts/29-map-mode/BUILD-PLAN.md): the second mode beside Lumi's. The boxes (the map
-- 701 x 467.33 flush with the frame, the panel 330 with the list over the page and a grip, mirrored, Lumi's put back
-- exactly), the live switch (title, drawer shut, the map moved into its place and back, the lock only moving), the
-- map zoomed to the quest's place and the breadcrumbs, the grip's drag and reset, the cog's Mode and side radios,
-- Blizzard's maximise, and Map mode saved across a login.
local TOL = 0.01

local AZ, AZ_UI = 16, 1447

-- 92069 in Azshara: a pack of wolves (Questie's places), Ogtinc the turn-in.
local function places(F)
	F.npcs[90001] = { name = "Plague Wolf", zoneID = AZ, spawns = { [AZ] = { { 40, 50 }, { 41, 51 }, { 40.5, 49 } } } }
	F.npcs[99001] = { name = "Ogtinc", zoneID = AZ, spawns = { [AZ] = { { 42.4, 42.6 } } } }
	F.quests[92069] = { name = "Claws That Rend, Tusks that Gore", questLevel = 56, zoneOrSort = AZ,
		preQuestSingle = {}, preQuestGroup = {}, childQuests = {}, startedBy = { {}, {}, {} },
		finishedBy = { { 99001 }, {}, {} } }
end

local function open(sel, db)
	T.MockLog()
	local F = T.FakeQuestie({ zones = { ui = { [AZ] = AZ_UI } },
		extra = { [92069] = { objectives = { { { 90001, "Plague Wolf" } }, {}, {} } } } })
	places(F)
	local ns = T.Load({ db = db, cdb = { selected = sel or 92069, drawerWant = true } })
	ns.Show()
	return ns
end

local function rel(ns, region)
	local wl, wt = WOW.AbsRect(ns.frame)
	local l, t, r, b = WOW.AbsRect(region)
	return { x = l - wl, y = wt - t, w = r - l, h = t - b }
end

local function near(got, want, what)
	for _, k in ipairs({ "x", "y", "w", "h" }) do
		if want[k] then
			T.near(got[k], want[k], TOL, what .. " " .. k)
		end
	end
end

-- Every number in L's boxes, by path.
local function numbers(t, path, out, seen)
	out, seen = out or {}, seen or {}
	if seen[t] then
		return out
	end
	seen[t] = true
	for k, v in pairs(t) do
		local p = path .. "." .. tostring(k)
		if type(v) == "number" then
			out[p] = v
		elseif type(v) == "table" then
			numbers(v, p, out, seen)
		end
	end
	return out
end

----------------------------------------
T.test("the boxes: the map, its band, the panel stacked; mirrored; Lumi's boxes put back exactly", function()
	local ns = T.Load()
	local L = ns.Layout
	local before = numbers(L, "L")
	L.SetMode("map", { side = "right" })
	local B = L.mmBox
	T.near(L.win.w, 1048.3, TOL, "the window: map, seam, panel and the frame")
	T.near(L.win.h, 558, TOL, "Lumi's default height")
	near(B.map, { x = 6.1, y = 535.2 - 467.33, w = 701, h = 467.33 }, "the map flush left, its foot the panes' foot")
	near(B.band, { x = 6.1, y = 30.7, w = 701, h = 535.2 - 467.33 - 30.7 }, "the crumbs' band")
	T.near(L.sec.c1, 708.8, TOL, "C1 between the map and the panel")
	near(L.list, { x = 710.5, y = 55.14, w = 330 }, "the list at the panel's top")
	T.eq(L.list.h, L.SplitHeight(0.4, L.SplitRoom()), "0.4 of the room")
	T.near(B.grip.y, L.list.y + L.list.h, TOL, "the grip under the list")
	T.near(L.page.y, B.grip.y + L.mm.grip.h, TOL, "the page under the grip")
	T.near(L.page.y + L.page.h, L.strip.y - L.sec.seam, TOL, "down to the strip's seam")
	near(L.page, { x = 710.5, w = 330 }, "the page across the panel")
	T.near(L.ps.contentW, 328 - L.ps.padL - L.ps.padR - L.thumb.w, TOL, "the page's text width")
	T.near(L.listHead.tabX - L.listHead.x, L.head.pad, TOL, "the glass a pad in: no ring over the panel")
	T.near(L.close.x, 1048.3 - 24, TOL, "the close box follows the right edge")
	T.near(L.modeBtn.x, 1048.3 - 92, TOL, "the mode button too")
	L.SetMode("map", { side = "left", split = 0.6 })
	B = L.mmBox
	near(L.list, { x = 6.1, w = 330 }, "mirrored: the panel at the left")
	near(B.map, { x = 339.5, w = 701 }, "the map at the right")
	T.near(L.listHead.tabX, 62.11, TOL, "the glass after the ring, as Lumi's")
	T.eq(L.list.h, L.SplitHeight(0.6, L.SplitRoom()))
	L.SetMode("lumi", { widths = L.DEFAULT_WIDTHS, height = L.DEFAULT_HEIGHT })
	local after = numbers(L, "L")
	for p, v in pairs(before) do
		T.near(after[p], v, 1e-9, p .. " put back")
	end
	T.eq(L.mmBox, nil)
end)

T.test("SplitHeight: the share of the room, the list and the page keeping their least", function()
	local L = T.Load().Layout
	local G = L.mm.grip
	T.eq(L.SplitHeight(0.5, 400), 200)
	T.eq(L.SplitHeight(0.01, 400), 160, "an unsaved split: 0.4")
	T.eq(L.SplitHeight(0.1, 400), G.minList, "never under the list's least")
	T.eq(L.SplitHeight(0.9, 400), 400 - G.minPage, "the page keeps its least")
	T.eq(L.ValidSplit(0.95), nil)
	T.eq(L.ValidSplit(0 / 0), nil)
end)

T.test("switching live: the title, the drawer shut, the map moved in and back, the top-left kept", function()
	local ns = open()
	local F, f, L = ns.F, ns.frame, ns.Layout
	T.ok(ns.IsWide(), "Lumi's mode with the pane open")
	local left, top = f:GetLeft(), f:GetTop()
	ns.SetMode("map")
	T.eq(CleanQuestLogDB.mode, "map", "saved")
	T.ok(ns.InMapMode())
	T.eq(ns.IsWide(), false, "the pane shut")
	T.eq(F.drawer:IsShown(), false)
	T.near(f:GetWidth(), 1048.3, TOL, "the window's width")
	T.near(f:GetHeight(), 558, TOL)
	T.near(f:GetLeft(), left, TOL, "the left edge kept")
	T.near(f:GetTop(), top, TOL, "the top kept")
	T.eq(f.TitleContainer.TitleText:GetText(), "Map & Quest Log", "Blizzard's title")
	T.eq(F.pageHead:IsShown(), false, "no page header")
	T.ok(F.mmMap:IsShown() and F.mmBand:IsShown() and F.mmGrip:IsShown() and F.maxBtn:IsShown())
	T.eq(F.map:GetParent(), F.mmMap, "the map moves into Map mode's place")
	for _, k in ipairs(F.knots) do
		T.eq(k:IsShown(), false, "no title knots")
	end
	near(rel(ns, F.mmMap), L.mmBox.map, "the map's place")
	near(rel(ns, F.list), L.list, "the list in the panel")
	near(rel(ns, F.page), L.page, "the page under it")
	ns.SetUnlocked(true)
	T.eq(F.resize.list:IsShown() or F.resize.edge:IsShown() or F.resize.corner:IsShown(), false,
		"unlocked: no resize handles, the title still moves the window")
	ns.SetUnlocked(false)
	ns.SetMode("lumi")
	T.eq(ns.InMapMode(), false)
	T.ok(ns.IsWide(), "the pane's wish opens it again")
	T.eq(F.map:GetParent(), F.mapSlot, "the map back in the pane")
	T.eq(f.TitleContainer.TitleText:GetText(), "Quest Log")
	T.ok(F.pageHead:IsShown())
	T.eq(F.maxBtn:IsShown() or F.mmMap:IsShown(), false)
	T.ok(F.mapFold:IsShown(), "the fold button back")
	T.near(L.win.w, ns.Layout.DEFAULT_WIDTHS.list + ns.Layout.DEFAULT_WIDTHS.page + 17.3, TOL, "Lumi's widths")
	ns.SetUnlocked(true)
	T.ok(F.resize.list:IsShown() and F.resize.edge:IsShown() and F.resize.corner:IsShown(), "the handles back")
end)

T.test("the map at Blizzard's size, zoomed to the quest's place; the crumbs; the turn-in line", function()
	local ns = open(92069, { mode = "map" })
	local F, L = ns.F, ns.Layout
	T.ok(F.map:IsShown())
	T.near(F.map:GetHeight(), 467.33, TOL, "467.33 high")
	T.near(F.mapView.w, 701, TOL)
	T.ok(F.mapView.iw > 701 * 1.5, "zoomed in on the pack")
	T.eq(F.mapFold:IsShown(), false, "never folded")
	local x = 40.3 / 100 * F.mapView.iw - F.mapView.ox
	T.ok(x > 200 and x < 500, "the pack near the middle")
	local text = F.mmBand.text:GetText()
	T.eq(text:sub(1, 5), "World", "the crumbs start at World")
	T.ok(text:find(F.mapCtx.zName, 1, true), "and end at the zone")
	T.eq(F.mmMap.note:IsShown(), false)
	-- the page's turn-in line turns the map to the turn-in; the pane's wish stays
	local want = CleanQuestLogCharDB.drawerWant
	ns.PickTurnin()
	T.eq(ns.S.obj, "end")
	T.eq(ns.IsWide(), false)
	T.eq(CleanQuestLogCharDB.drawerWant, want, "the pane's wish untouched")
	T.near(L.mm.map.w, 701, TOL)
end)

T.test("the grip: a drag trades the list's height for the page's, saved; a double-click puts 0.4 back", function()
	local ns = open(92069, { mode = "map" })
	local F, L = ns.F, ns.Layout
	local g = F.mmGrip
	local h0 = L.list.h
	WOW.cursorY = 300
	g:GetScript("OnMouseDown")(g, "LeftButton")
	WOW.cursorY = 260 -- 40 units down
	WOW.NextFrame()
	T.near(L.list.h, h0 + 40, TOL, "the list 40 taller")
	near(rel(ns, F.list), { h = h0 + 40 }, "the list frame follows")
	near(rel(ns, F.page), L.page, "the page follows")
	g:GetScript("OnMouseUp")(g)
	T.near(CleanQuestLogDB.mapSplit, (h0 + 40) / L.SplitRoom(), 1e-6, "saved")
	WOW.Advance(1)
	g:GetScript("OnMouseDown")(g, "LeftButton")
	g:GetScript("OnMouseUp")(g)
	g:GetScript("OnMouseDown")(g, "LeftButton")
	T.eq(CleanQuestLogDB.mapSplit, nil, "the default is not saved")
	T.eq(L.list.h, h0, "0.4 again")
end)

T.test("the cog: Mode radios, Map mode options > Quest log side; each shuts the menu", function()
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
	local ns = open()
	ns.F.cog:GetScript("OnClick")(ns.F.cog)
	local function find(list, text)
		for _, it in ipairs(list) do
			if it.text == text then
				return it
			end
		end
	end
	T.eq(items[2].text, "Mode")
	local lumi, map = find(items, "Lumi's mode"), find(items, "Map mode")
	T.ok(lumi.isSel() and not map.isSel(), "Lumi's mode by default")
	T.eq(map.setSel(), MenuResponse.CloseAll)
	T.ok(ns.InMapMode() and map.isSel())
	local side = find(find(items, "Map mode options").items, "Quest log side")
	local right, left = find(side.items, "Right, map on the left"), find(side.items, "Left, map on the right")
	T.ok(right.isSel(), "right by default")
	T.eq(left.setSel(), MenuResponse.CloseAll)
	T.eq(CleanQuestLogDB.mapSide, "left")
	T.near(rel(ns, ns.F.mmMap).x, 339.5, TOL, "mirrored at once")
	T.near(rel(ns, ns.F.list).x, 6.1, TOL)
	lumi.setSel()
	T.eq(ns.InMapMode(), false)
end)

T.test("maximise: the game opens its world map full screen on the zone shown, its own way", function()
	local calls = {}
	WOW.cvars.miniWorldMap = "1"
	SetCVar = function(k, v)
		WOW.cvars[k] = tostring(v)
	end
	C_Map.OpenWorldMap = function(ui)
		calls[#calls + 1] = { ui = ui, mini = GetCVar("miniWorldMap") }
	end
	local ns = open(92069, { mode = "map" })
	local b = ns.F.maxBtn
	b:GetScript("OnClick")(b)
	T.eq(ns.frame:IsShown(), false, "this window shuts")
	T.eq(#calls, 1)
	T.eq(calls[1].ui, AZ_UI, "the zone shown here")
	T.eq(calls[1].mini, "0", "maximised, as Blizzard's button saves it")
	C_Map.OpenWorldMap, SetCVar = nil, nil
end)

T.test("Map mode saved: the window opens in it after a login; unknown values dropped", function()
	local ns = open(92069, { mode = "map", mapSide = "left", mapSplit = 0.55 })
	T.ok(ns.InMapMode())
	T.eq(ns.MapSide(), "left")
	T.eq(ns.Layout.list.h, ns.Layout.SplitHeight(0.55, ns.Layout.SplitRoom()))
	ns = open(92069, { mode = "lumi?", mapSide = "up", mapSplit = 2 })
	T.eq(ns.InMapMode(), false)
	T.eq(CleanQuestLogDB.mode, nil)
	T.eq(CleanQuestLogDB.mapSide, nil)
	T.eq(CleanQuestLogDB.mapSplit, nil)
end)

----------------------------------------
-- Blizzard's map docked (UI/Frame/MapDock.lua, the user's Option B): a stand-in WorldMapFrame. C_Map.OpenWorldMap
-- queues the game's WORLD_MAP_OPEN; deliver() runs it as the game does on the next frame (shows the map windowed or
-- maximised by miniWorldMap, its quest panel by questLogOpen, sets the map and resets the zoom).
----------------------------------------
local function fakeMap()
	local w = CreateFrame("Frame", "WorldMapFrame", UIParent)
	w:Hide()
	w:SetSize(702, 534)
	w:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, 0)
	w.mapID, w.maxed, w.opens, w.zooms, w.queue = 1453, false, {}, {}, {}
	function w.GetMapID(self)
		return self.mapID
	end
	function w.IsMaximized(self)
		return self.maxed
	end
	function w.GetHitRectInsets()
		return 0, 0, 0, 0
	end
	local sc = CreateFrame("Frame", nil, w)
	w.ScrollContainer, sc.min = sc, true
	function sc.GetScaleForMinZoom()
		return 0.5
	end
	function sc.GetScaleForMaxZoom()
		return 2
	end
	function sc.IsAtMinZoom(self)
		return self.min
	end
	function w.InstantPanAndZoom(self, s, x, y)
		self.zooms[#self.zooms + 1] = { s = s, x = x, y = y, combat = WOW.lockdown }
		sc.min = false
	end
	function w.HandleUserActionMaximizeSelf(self)
		self.maxed = true
	end
	w.NavBar = CreateFrame("Frame", nil, w)
	w.NavBar:SetPoint("TOPLEFT", w, "TOPLEFT", 66, -25)
	w.BorderFrame = CreateFrame("Frame", nil, w)
	w.BorderFrame.Bg = w:CreateTexture(nil, "BACKGROUND")
	w.SidePanelToggle = CreateFrame("Button", nil, w)
	w.BlackoutFrame = CreateFrame("Frame", nil, w)
	QuestMapFrame = CreateFrame("Frame", "QuestMapFrame", w)
	QuestMapFrame:Hide()
	SetCVar = function(k, v)
		WOW.cvars[k] = v ~= nil and tostring(v) or nil
	end
	WOW.cvars.miniWorldMap, WOW.cvars.questLogOpen = "0", "1"
	C_Map.OpenWorldMap = function(ui)
		w.opens[#w.opens + 1] = { ui = ui, mini = GetCVar("miniWorldMap"), log = GetCVar("questLogOpen") }
		w.queue[#w.queue + 1] = ui or false
	end
	function w.deliver()
		local q = w.queue
		w.queue = {}
		for _, ui in ipairs(q) do
			if not w:IsShown() then
				if not w.shownOnce then -- the first show after a login reads the CVars; later ones keep the last state
					w.shownOnce = true
					w.maxed = GetCVar("miniWorldMap") ~= "1"
					QuestMapFrame:SetShown(GetCVar("questLogOpen") == "1")
				end
				w.BlackoutFrame:SetShown(w.maxed)
				w:Show()
			end
			if ui then
				w.mapID, sc.min = ui, true
			end
			WOW.Fire("WORLD_MAP_OPEN", ui or nil)
		end
		WOW.NextFrame()
	end
	return w
end

local function dockOpen(sel)
	local w = fakeMap()
	local ns = open(sel or 92069, { mode = "map" })
	w.deliver() -- the open
	w.deliver() -- the game sets the map afresh for the docked size (another map, then the quest's)
	return ns, w
end

T.test("Blizzard's map docked: opened by the game windowed with no quest panel, the canvas over the slot", function()
	local ns, w = dockOpen()
	local F, D = ns.F, ns.MapDock
	T.eq(w.opens[1].ui, AZ_UI, "opened at the quest's map")
	T.eq(w.opens[1].mini, "1", "windowed while the game opens it")
	T.eq(w.opens[1].log, "0", "no quest panel")
	T.eq(GetCVar("miniWorldMap"), "0", "the player's settings back")
	T.eq(GetCVar("questLogOpen"), "1")
	T.ok(w:IsShown() and not w.maxed and not QuestMapFrame:IsShown())
	T.ok(D.Docked())
	T.eq(F.map:IsShown(), false, "our drawn map hidden")
	local p, rel, rp, x, y = w:GetPoint(1)
	T.eq(rel, F.mmMap, "anchored to the slot")
	T.eq(p .. rp, "TOPLEFTTOPLEFT")
	T.eq(x, -D.IN_L)
	T.eq(y, D.SPACER)
	T.near(w:GetWidth(), 701 + D.IN_L + D.IN_R, TOL, "the canvas 701 wide")
	T.near(w:GetHeight(), 467.33 + D.SPACER + D.IN_B, TOL, "and 467.33 high")
	T.eq(w:GetFrameStrata(), "HIGH")
	T.eq(w.BorderFrame:IsShown() or w.BorderFrame.Bg:IsShown() or w.SidePanelToggle:IsShown(), false, "its border hidden")
	T.eq(select(2, w.NavBar:GetPoint(1)), F.mmCrumbSlot, "Blizzard's crumbs in our band")
	T.eq(F.mmNav and F.mmNav:IsShown() or F.mmBand.text:IsShown(), false, "ours hidden")
	T.eq(F.mmMap.note:IsShown(), false)
	T.eq(w.opens[2].ui ~= AZ_UI and w.opens[3].ui, AZ_UI, "set afresh from another map")
	T.eq(#w.zooms, 0, "never zoomed from here (it would taint the canvas)")
end)

T.test("the dock follows: the game's panel layout moving it, a pick, combat, shut by the game, M, Esc", function()
	local ns, w = dockOpen()
	local F, D = ns.F, ns.MapDock
	w:ClearAllPoints()
	w:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, 0) -- UpdateUIPanelPositions
	WOW.NextFrame()
	T.eq(select(2, w:GetPoint(1)), F.mmMap, "put back in the slot next frame")
	-- the user browsed to another map; the quest asked again (in combat too): its zone's map, the game's way
	local n = #w.opens
	WOW.EnterCombat()
	T.eq(#w.opens, n, "nothing at combat's start")
	w.mapID = 947
	D.key = nil
	ns.RenderDrawer()
	T.eq(#w.opens, n + 1)
	T.eq(w.opens[n + 1].ui, AZ_UI)
	w.deliver()
	WOW.LeaveCombat()
	-- the game sizes it (its own windowed size): back to the slot's size, the same slot so no fresh map
	n = #w.opens
	w:SetSize(702, 534)
	WOW.NextFrame()
	T.near(w:GetHeight(), 467.33 + D.SPACER + D.IN_B, TOL, "the slot's height again")
	T.eq(#w.opens, n)
	-- the game shuts it (M with a windowed map, another panel): a note, a click opens it again
	w:Hide()
	WOW.NextFrame()
	T.eq(D.Docked(), false)
	T.ok(F.mmMap.note:IsShown(), "the note")
	T.eq(select(2, w:GetPoint(1)), UIParent, "back in its own place")
	F.mmMap:GetScript("OnMouseUp")(F.mmMap)
	w.deliver()
	w.deliver()
	T.ok(D.Docked(), "docked again")
	-- M maximises it (the game sizes and places it): this window steps aside, the map stays where the game put it
	w.maxed = true
	w:ClearAllPoints()
	w:SetPoint("TOP", UIParent, "TOP", 0, 0)
	w:SetSize(1703, 1200)
	WOW.NextFrame()
	T.eq(select(2, w:GetPoint(1)), UIParent, "the game's place")
	T.near(w:GetWidth(), 1703, TOL, "the game's size")
	T.eq(ns.frame:IsShown(), false)
	T.ok(w:IsShown(), "the game's big map")
	T.eq(w:GetFrameStrata(), "MEDIUM")
	-- reopened, then our maximise button: the docked map shut with the window, the game opens it again as it was last
	-- shown (windowed here) in its own place, its own maximise button back
	w.maxed = false
	w:Hide()
	w:SetSize(702, 534) -- the game's windowed size
	ns.Show()
	w.deliver()
	w.deliver()
	T.ok(D.Docked())
	ns.F.maxBtn:GetScript("OnClick")(ns.F.maxBtn)
	T.eq(ns.frame:IsShown(), false)
	T.eq(w:IsShown(), false, "shut from here")
	w.deliver()
	T.ok(w:IsShown() and not w.maxed, "opened by the game as last shown")
	T.ok(w.BorderFrame:IsShown(), "its own maximise button")
	T.eq(D.Docked(), false)
	T.eq(select(2, w:GetPoint(1)), UIParent)
	-- reopened, then shut from here: the map back in its place and shut
	w.maxed = false
	w:Hide()
	ns.Show()
	w.deliver()
	w.deliver()
	T.ok(D.Docked())
	ns.Hide()
	T.eq(w:IsShown(), false, "shut with the window")
	T.eq(select(2, w:GetPoint(1)), UIParent)
	T.near(w:GetWidth(), 702, TOL, "its own size")
	T.ok(w.BorderFrame:IsShown() and w.SidePanelToggle:IsShown(), "its border back")
	-- last shown maximised (M): opened as it was, docked maximised with its blackout hidden; M then shuts it
	w.maxed = true
	ns.Show()
	w.deliver()
	w.deliver()
	T.ok(D.Docked() and w.maxed, "docked maximised")
	T.eq(w.BlackoutFrame:IsShown(), false, "no full-screen blackout")
	T.eq(select(2, w:GetPoint(1)), F.mmMap)
	w:Hide()
	WOW.NextFrame()
	T.ok(F.mmMap.note:IsShown(), "shut by the game: the note")
	T.ok(w.BlackoutFrame:IsShown(), "its blackout back for the game's next show")
	ns.Hide()
end)

T.test("the dock: Lumi's mode, closing in combat, a tracker's quest panel, no map in time", function()
	local ns, w = dockOpen()
	local D = ns.MapDock
	ns.SetMode("lumi")
	T.eq(w:IsShown(), false, "Lumi's mode shuts it")
	T.eq(D.Docked(), false)
	ns.SetMode("map")
	w.deliver()
	w.deliver()
	T.ok(D.Docked())
	-- a tracker opens the map's quest panel at a quest: the map stays where the game put it with its panel, the quest
	-- opens here; once the panel shuts it docks again
	QuestMapFrame:Show()
	w:ClearAllPoints()
	w:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, 0) -- the game's SetQuestLogPanelShown: its width, its place
	w:SetWidth(702 + 333)
	WOW.NextFrame()
	T.eq(D.Docked(), false)
	T.eq(select(2, w:GetPoint(1)), UIParent, "where the game put it")
	T.near(w:GetWidth(), 1035, TOL, "the game's width kept")
	T.ok(QuestMapFrame:IsShown(), "its panel left as the game set it")
	T.ok(ns.F.mmMap.note:IsShown())
	QuestMapFrame:Hide()
	WOW.NextFrame()
	w.deliver()
	w.deliver()
	T.ok(D.Docked(), "docked again")
	-- closing in combat leaves Blizzard's map open in its own place (HideUIPanel is refused then)
	WOW.EnterCombat()
	w.deliver()
	ns.Hide()
	T.ok(w:IsShown())
	T.eq(select(2, w:GetPoint(1)), UIParent)
	T.eq(WOW.blockedPanels or 0, 0, "no refused call")
	WOW.LeaveCombat()
	-- the game never opens its map: the drawn map from then on
	w:Hide()
	C_Map.OpenWorldMap = function() end
	ns.Show()
	WOW.Advance(2)
	WOW.NextFrame()
	T.ok(D.broken)
	T.ok(ns.F.map:IsShown(), "our drawn map")
end)
