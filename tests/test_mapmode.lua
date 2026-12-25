-- mapmode (MM1, CQL-session-prompts/29-map-mode/BUILD-PLAN.md): the window's one layout (Lumi's mode went 14 Dec
-- 2026). The boxes (the map 697 x 465, Blizzard's windowed canvas, flush with the frame, the panel 330 holding the
-- list or the quest's page, mirrored), the window as built (title, the map's place, the lock only moving, the side
-- switched live with the top-left kept), the slot's note and our crumbs when the game's map can't come, the settings
-- window's List side, Blizzard's maximise, the settings saved across a login, and Blizzard's map docked.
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

-- page: the window opens on the quest's page (left open at the last close), so the docked map opens at the quest's
-- map; else on the list, at the player's (D.PlayerMap).
local function open(sel, db, page)
	T.MockLog()
	local F = T.FakeQuestie({ zones = { ui = { [AZ] = AZ_UI } },
		extra = { [92069] = { objectives = { { { 90001, "Plague Wolf" } }, {}, {} } } } })
	places(F)
	local ns = T.Load({ db = db, cdb = { selected = sel or 92069, drawerWant = true } })
	if page then
		ns.OpenSwap(true)
	end
	ns.Show()
	return ns
end

local rel = T.box

local function near(got, want, what)
	for _, k in ipairs({ "x", "y", "w", "h" }) do
		if want[k] then
			T.near(got[k], want[k], TOL, what .. " " .. k)
		end
	end
end

----------------------------------------
T.test("the boxes: the map, its band, the panel stacked; mirrored", function()
	local ns = T.Load()
	local L = ns.Layout
	local B = L.mmBox
	T.near(L.win.w, 1042.6, TOL, "the window: map, seam, panel and the frame, 6.1 each side")
	T.near(L.head.cap + L.head.line, 28.47, TOL, "both headers 28.47 high: the crumbs' bar flush in the band (was 39.77 and 24.44)")
	T.near(L.win.h, 540.77, TOL, "540.77 high: the lifted headers, the map, the footer")
	near(B.map, { x = 6.1, y = L.sec.bot - 465, w = 697, h = 465 }, "the map flush left, its foot the panes' foot")
	local top = 28.1 -- the headers' row on the frame's top bar
	near(B.band, { x = 6.1, y = top, w = 697, h = 28.47 }, "the crumbs' band")
	T.near(B.band.y, L.head.y, TOL, "level with the list's header: its top")
	T.near(B.band.y + B.band.h, L.head.y + L.head.cap + L.head.line, TOL, "and its foot")
	T.near(L.sec.c1, 704.8, TOL, "C1 between the map and the panel")
	near(L.list, { x = 706.5, y = top + 28.47, w = 330 }, "the list at the panel's top")
	T.near(L.list.y + L.list.h, L.sec.bot, TOL, "the list down to the footer: the whole panel (round 39)")
	near(L.page, { x = L.list.x, y = L.list.y, w = L.list.w, h = L.strip.y - L.list.y }, "the page in the list's place, to its bar")
	T.near(L.strip.y + L.strip.h, L.sec.bot, TOL, "the bar on the footer")
	T.near(L.ps.contentW, 328 - L.ps.padL - L.ps.padR, TOL, "the page's text width")
	T.near(L.listHead.tabX - L.listHead.x, L.head.pad, TOL, "the glass a pad in: no ring over the panel")
	T.near(L.close.x + L.close.w, 1042.6 - 8.87, TOL, "the close box follows the right edge, shifted in")
	T.near(L.lock.x, L.close.x - 72 / 1.8, TOL, "the lock too, left of the maximise button")
	L.Arrange({ side = "left", xp = true })
	near(L.list, { x = 6.1, w = 330 }, "mirrored: the panel at the left")
	near(B.map, { x = 339.5, w = 697 }, "the map at the right")
	T.near(L.listHead.tabX, 62.11, TOL, "the glass after the book's ring")
	L.Arrange({ side = "right", xp = true })
	near(L.list, { x = 706.5, w = 330 }, "back at the right")
end)

T.test("the window as built: the title, the map's place, the panel; the lock only moves; the side live", function()
	local ns = open()
	local F, f, L = ns.F, ns.frame, ns.Layout
	T.near(f:GetWidth(), 1042.6, TOL, "the window's width")
	T.near(f:GetHeight(), L.win.h, TOL)
	T.eq(f.TitleContainer.TitleText:GetText(), "Map & Quest Log", "Blizzard's title")
	T.eq(F.pageHead, nil, "no page header")
	T.eq(F.map, nil, "no drawn map")
	T.ok(F.mmMap:IsShown() and F.mmBand:IsShown() and F.maxBtn:IsShown())
	near(rel(ns, F.mmMap), L.mmBox.map, "the map's place")
	near(rel(ns, F.list), L.list, "the list in the panel")
	near(rel(ns, F.page), L.page, "the page in the list's place")
	-- the map's filter button centred in the band's fill (the user, 15 Dec 2026: "the core button ... vertically centered")
	local slot, band, size = rel(ns, F.mmFilterSlot), L.mmBox.band, L.mm.crumb.filter.size * L.mm.crumb.scale
	T.near(slot.y + slot.h / 2, band.y + L.head.cap / 2, TOL, "the filter button's centre on the fill's centre")
	T.near(slot.h, size, TOL, "the filter button's slot its size")
	-- the title bar's buttons: cog, lock, maximise, close, as far apart each (the user, 14 Dec 2026)
	local gap, row = L.mm.max.gap, { rel(ns, F.cog), rel(ns, F.lock), rel(ns, F.maxBtn), rel(ns, F.close) }
	for i = 1, 3 do
		T.near(row[i].x + row[i].w + gap, row[i + 1].x, TOL, "title button " .. i .. " then the next, a gap apart")
	end
	T.eq(F.resize, nil, "no resize handles")
	ns.SetUnlocked(true)
	T.ok(ns.Unlocked(), "unlocked: the title moves the window")
	ns.SetUnlocked(false)
	local left, top = f:GetLeft(), f:GetTop()
	ns.KeepSettings({ mapSide = "left" })
	ns.ApplyMode()
	T.near(f:GetLeft(), left, TOL, "the left edge kept")
	T.near(f:GetTop(), top, TOL, "the top kept")
	near(rel(ns, F.mmMap), { x = 339.5, w = 697 }, "the map at the right")
	near(rel(ns, F.list), { x = 6.1, w = 330 }, "the list at the left")
end)
-- the map's slot over the page instead of its box
T.catches("PlaceBox(F.mmMap, f, B.map", "PlaceBox(F.mmMap, f, L.page")

T.test("no game map: the slot says so, our crumbs; the turn-in line turns the place and shuts the chain", function()
	local ns = open(92069)
	local F = ns.F
	T.ok(F.mmMap.note:IsShown(), "the note")
	T.eq(F.mmMap.note:GetText(), "The game's map can't open here.")
	T.ok(F.mmPath:IsVisible(), "our path (tests/test_path.lua)")
	ns.PickTurnin()
	T.eq(ns.S.panel.obj, "end")
	T.eq(CleanQuestLogCharDB.drawerWant, false, "the chain's drawer shut (the user, 14 Dec)")
end)

T.test("the settings: Quest list side, right by default; Left mirrors the window at once", function()
	local ns = open()
	local side = T.Setting(ns, "Quest list side")
	T.eq(#side.segs, 2, "two sides, no mode (Lumi's went 14 Dec 2026)")
	local left, right = T.Choice(side, "Left side"), T.Choice(side, "Right side")
	T.ok(right.on, "right by default")
	WOW.Advance(0.6)
	left:Click()
	T.eq(CleanQuestLogDB.mapSide, "left")
	T.ok(left.on and not right.on, "left picked")
	T.near(rel(ns, ns.F.mmMap).x, 6.1, TOL, "not in sight: the settings first cover both sides")
	WOW.Advance(0.6)
	T.near(rel(ns, ns.F.mmMap).x, 339.5, TOL, "mirrored behind them")
	T.near(rel(ns, ns.F.list).x, 6.1, TOL)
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
	local ns = open(92069)
	local b = ns.F.maxBtn
	b:GetScript("OnClick")(b)
	T.eq(ns.frame:IsShown(), false, "this window shuts")
	T.eq(#calls, 1)
	T.eq(calls[1].ui, AZ_UI, "the zone shown here")
	T.eq(calls[1].mini, "0", "maximised, as Blizzard's button saves it")
	C_Map.OpenWorldMap, SetCVar = nil, nil
end)

T.test("the side saved across a login; unknown values, an old save's mode and split dropped", function()
	local ns = open(92069, { mode = "lumi", mapSide = "left", mapSplit = 0.55, mapSel = "split" })
	T.eq(CleanQuestLogDB.mode, nil, "the old mode dropped")
	T.eq(CleanQuestLogDB.mapSplit, nil, "the old split dropped (\"Under the list\" went 17 Dec 2026)")
	T.eq(CleanQuestLogDB.mapSel, nil, "and its choice")
	T.eq(ns.Setting("mapSide"), "left")
	ns = open(92069, { mapSide = "up", mapSplit = 2, widths = { list = 300 }, height = 600 })
	T.eq(CleanQuestLogDB.mapSide, nil)
	T.eq(CleanQuestLogDB.mapSplit, nil)
	T.eq(CleanQuestLogDB.widths, nil, "Lumi's widths dropped")
	T.eq(CleanQuestLogDB.height, nil, "and its height")
end)

----------------------------------------
-- Blizzard's map docked (UI/Map/MapDock.lua, the user's Option B): T.FakeMap (tests/harness.lua) stands in for
-- WorldMapFrame.
----------------------------------------
local fakeMap = T.FakeMap

local function dockOpen(sel)
	local w = fakeMap()
	local ns = open(sel or 92069, nil, true)
	w.deliver() -- the open
	w.deliver() -- the game sets the map afresh for the docked size (another map, then the quest's)
	return ns, w
end

T.test("Blizzard's map docked: opened by the game windowed with no quest panel, the canvas over the slot", function()
	local ns, w = dockOpen()
	local F, D = ns.F, ns.MapDock
	T.eq(w:GetMapID(), AZ_UI, "at the quest's map")
	T.eq(w.opens[1].mini, "1", "windowed while the game opens it")
	T.eq(w.opens[1].log, "0", "no quest panel")
	T.eq(GetCVar("miniWorldMap"), "0", "the player's settings back")
	T.eq(GetCVar("questLogOpen"), "1")
	T.ok(w:IsShown() and not w.maxed and not QuestMapFrame:IsShown())
	T.ok(D.Docked())
	local p, rel, rp, x, y = w:GetPoint(1)
	T.eq(rel, F.mmMap, "anchored to the slot")
	T.eq(p .. rp, "TOPLEFTTOPLEFT")
	T.eq(x, -D.IN_L)
	T.eq(y, D.SPACER)
	T.near(w:GetWidth(), 697 + D.IN_L + D.IN_R, TOL, "the canvas 697 wide: the game's own windowed size")
	T.near(w:GetHeight(), 465 + D.SPACER + D.IN_B, TOL, "and 465 high")
	T.eq(w:GetFrameStrata(), ns.frame:GetFrameStrata(), "the window's strata (one stack)")
	T.eq(w.BorderFrame:IsShown() or w.BorderFrame.Bg:IsShown() or w.SidePanelToggle:IsShown(), false, "its border hidden")
	T.eq(select(2, w.NavBar:GetPoint(1)), F.mmCrumbSlot, "Blizzard's crumbs in our band")
	T.near(w.NavBar:GetScale(), ns.Layout.mm.crumb.scale, 1e-6, "at the band's scale")
	T.eq(w.NavBar:GetAlpha(), 0, "clear: our path is what shows (UI/Map/MapPath.lua)")
	T.ok(w.NavBar:IsShown(), "its clicks the game's")
	T.ok(F.mmPath:IsVisible(), "our path under it")
	T.eq(F.mmMap.note:IsShown(), false)
	T.eq(w.opens[1].ui == nil and w.opens[2].ui, AZ_UI, "opened at no map, then set at the slot's size")
	T.eq(#w.zooms, 0, "never zoomed from here (it would taint the canvas)")
end)

T.test("the refresh's in-between map: never a map the client hasn't (Forever has no cosmic map, 946)", function()
	local ns, w = dockOpen()
	local info = C_Map.GetMapInfo
	C_Map.GetMapInfo = function(ui)
		return ui ~= 946 and { mapID = ui, mapType = ui == 947 and 1 or 3, parentMapID = ui == 947 and 946 or 947 } or nil
	end
	w.setMap(947) -- Azeroth shown, its parent the cosmic map
	local n = #w.opens
	ns.MapDock.Refresh(947)
	T.eq(#w.opens - n, 2, "set afresh from another map")
	T.ok(w.opens[n + 1].ui ~= 946, "never a map the client hasn't")
	T.eq(w.opens[n + 2].ui, 947)
	C_Map.GetMapInfo = info
end)
-- the refresh's in-between map one the client hasn't (Forever's cosmic map)
T.catches("mapType ~= WORLD and info.", "")

T.test("D.Points: a frame's anchors, every one, as it has them (kept to put the map and its parked frames back)", function()
	local ns = open()
	local D, f = ns.MapDock, ns.frame
	local t = f:CreateTexture()
	t:SetPoint("TOPLEFT", f, "TOPLEFT", 3, -4)
	t:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -5, 6)
	local p = D.Points(t)
	T.eq(#p, 2, "both anchors")
	local want = { { "TOPLEFT", f, "TOPLEFT", 3, -4 }, { "BOTTOMRIGHT", f, "BOTTOMRIGHT", -5, 6 } }
	for i = 1, 2 do
		for k = 1, 5 do
			T.ok(p[i][k] == want[i][k], ("anchor %d, value %d"):format(i, k))
		end
	end
	T.eq(#D.Points(f:CreateTexture()), 0, "none: none")
end)
-- D.Points keeps the first anchor only
T.catches("[i] = { f:GetPoint(i", "[i] = { f:GetPoint(1")

T.test("the settings window's scale in combat: the locked map waits, then fits the new scale once combat ends", function()
	local ns, w = dockOpen()
	local D = ns.MapDock
	local before, size = w:GetScale(), w:GetWidth()
	w.IsProtected = function()
		return true
	end
	WOW.EnterCombat()
	ns.KeepSettings({ scale = 110 })
	T.eq(w:GetScale(), before, "untouched in combat")
	WOW.NextFrame()
	T.eq(w:GetScale(), before, "still waiting")
	WOW.LeaveCombat()
	WOW.NextFrame()
	T.near(w:GetScale(), before * 1.1, 1e-6, "then fitted to the new scale: the map's own")
	T.eq(D.Stands(), "docked", "nothing left to do")
	T.near(w:GetWidth(), size, 1e-6, "its size in its own units kept: the game's canvas, no new zoom levels")
end)

-- A map locked in combat (a secure frame hung on it by someone): every move of it or its parts, and our shut of it,
-- would be refused ("Interface action failed"); counted here instead.
local function lock(w)
	local refused = {}
	w.IsProtected = function()
		return true
	end
	local function guard(f, name)
		for _, m in ipairs({ "SetPoint", "ClearAllPoints", "SetAllPoints", "SetSize", "SetWidth", "SetHeight",
			"SetFrameStrata", "SetHitRectInsets", "SetScale" }) do
			local real = f[m]
			f[m] = function(self, ...)
				if WOW.lockdown then
					refused[#refused + 1] = name .. ":" .. m
					return
				end
				return real(self, ...)
			end
		end
	end
	guard(w, "map")
	guard(w.NavBar, "nav")
	guard(QuestMapFrame, "panel")
	local hide = HideUIPanel
	HideUIPanel = function(f)
		if f == w and WOW.lockdown and not WOW.secure then
			refused[#refused + 1] = "HideUIPanel"
			return
		end
		return hide(f)
	end
	return refused
end

T.test("a map locked in combat: the window opens without it, a note says so; docked once combat ends; none refused",
	function()
		local w = fakeMap()
		local refused = lock(w)
		local ns = open(92069)
		local D, F = ns.MapDock, ns.F
		WOW.EnterCombat()
		w.deliver() -- the game shows its map in combat (its own show is allowed)
		T.eq(D.Docked(), false, "not taken in combat")
		T.ok(ns.frame:IsShown(), "the window open")
		T.ok(F.mmMap.note:IsShown(), "the slot's note")
		T.eq(F.mmMap.note:GetText(), "The map joins once combat ends.")
		WOW.NextFrame()
		T.eq(D.Docked(), false, "still waiting")
		WOW.LeaveCombat()
		WOW.NextFrame()
		w.deliver()
		T.ok(D.Docked(), "docked once combat ends")
		T.eq(select(2, w:GetPoint(1)), F.mmMap, "in the slot")
		T.eq(F.mmMap.note:IsShown(), false, "the note gone")
		T.eq(#refused, 0, table.concat(refused, ", "))
	end)
-- the slot blank meanwhile
T.catches("ns.Redraw({ rest = true }) -- the slot's note", "local _ = 0")
-- a locked map docked in combat
T.catches("if ns.Locked(w) then -", "if false then -")

T.test("a map locked in combat: shut there, it stays put; once combat ends it goes back (and shuts); none refused",
	function()
		local ns, w = dockOpen()
		local D, F = ns.MapDock, ns.F
		local refused = lock(w)
		WOW.EnterCombat()
		ns.Hide()
		WOW.NextFrame()
		T.eq(ns.frame:IsShown(), false, "the window shut")
		T.ok(w:IsShown(), "the map can't be shut in combat")
		T.eq(select(2, w:GetPoint(1)), F.mmMap, "nor moved")
		WOW.LeaveCombat()
		WOW.NextFrame()
		T.eq(D.Docked(), false, "put back once combat ends")
		T.eq(select(2, w:GetPoint(1)), UIParent, "in its own place")
		T.eq(w:IsShown(), false, "and shut")
		-- the window back before combat ends: the map never left its slot, and stays
		ns.Show()
		w.deliver()
		w.deliver()
		T.ok(D.Docked())
		WOW.EnterCombat()
		ns.Hide()
		ns.Show()
		WOW.NextFrame()
		T.ok(D.Docked(), "still docked")
		WOW.LeaveCombat()
		WOW.NextFrame()
		T.ok(D.Docked() and ns.frame:IsShown() and w:IsShown(), "and stays docked once combat ends")
		-- the game shuts it in combat (Esc): the window goes with it; the map put back once combat ends
		WOW.EnterCombat()
		w:Hide()
		WOW.NextFrame()
		T.eq(ns.frame:IsShown(), false, "the window went with the map")
		WOW.LeaveCombat()
		WOW.NextFrame()
		T.eq(D.Docked(), false)
		T.eq(select(2, w:GetPoint(1)), UIParent, "put back")
		-- M maximises it in combat: the window steps aside; the map left as the game placed it once combat ends
		ns.Show()
		w.deliver()
		w.deliver()
		T.ok(D.Docked())
		WOW.EnterCombat()
		w.maxed = true
		WOW.NextFrame()
		T.eq(ns.frame:IsShown(), false, "the window stepped aside")
		WOW.LeaveCombat()
		WOW.NextFrame()
		T.eq(D.Docked(), false)
		T.ok(w:IsShown(), "the game's big map stays")
		T.eq(#refused, 0, table.concat(refused, ", "))
	end)
-- a locked map moved back in combat (refused: left stranded)
T.catches("if ns.Locked(w) then\n\t\treturn\n", "if false then\n\t\treturn\n")

T.test("a map locked in combat, the window waiting: no open of ours in combat, whatever redraws; it joins after",
	function()
		local w = fakeMap()
		local refused = lock(w)
		local ns = open(92069)
		local D = ns.MapDock
		WOW.EnterCombat()
		w.deliver() -- our open's map shows in combat: the window waits
		T.eq(D.Stands(), "waiting ours")
		w:Hide() -- the game shuts it (M)
		WOW.NextFrame()
		ns.RenderDrawer() -- any redraw in combat (an objective ticks)
		T.eq(#w.queue, 0, "no open of ours in combat")
		T.eq(D.Stands(), "waiting ours", "still")
		T.eq(w:IsShown(), false)
		WOW.LeaveCombat()
		WOW.NextFrame()
		w.deliver()
		T.ok(D.Docked(), "it joins once combat ends")
		T.ok(D.watch.on, "watched")
		T.eq(GetCVar("miniWorldMap"), "0", "the CVars freed")
		w.deliver() -- the game sets the map afresh for the docked size
		-- opened in combat with the map shut: the game's map isn't opened; the note; it joins once combat ends
		ns.Hide()
		WOW.NextFrame()
		T.eq(w:IsShown(), false, "shut with the window")
		WOW.EnterCombat()
		ns.Show()
		WOW.NextFrame()
		T.eq(#w.queue, 0, "not opened in combat")
		T.eq(ns.F.mmMap.note:GetText(), "The map joins once combat ends.")
		WOW.LeaveCombat()
		WOW.NextFrame()
		w.deliver()
		T.ok(D.Docked(), "joined after")
		T.eq(#refused, 0, table.concat(refused, ", "))
	end)
-- our open once the fight is over goes unwatched
T.catches('if is == "away" or is == "broken" then', 'if is == "away" or is == "broken" or is == "opening" then')
-- it waits on with the fight over
T.catches("\t\tD.To(\"away\")\n\t\tagain(at.view)\n", "\t\tD.To(\"away\")\n")

T.test("a map locked in combat: the window back after the game shut it opens without it; our open's map goes with us",
	function()
		local ns, w = dockOpen()
		local D, F = ns.MapDock, ns.F
		local refused = lock(w)
		WOW.EnterCombat()
		w:Hide() -- Esc: the game shuts its map, the window goes with it
		WOW.NextFrame()
		T.eq(ns.frame:IsShown(), false)
		ns.Show() -- L, still in combat
		WOW.NextFrame()
		WOW.NextFrame()
		T.ok(ns.frame:IsShown(), "the window stays open")
		T.eq(F.mmMap.note:GetText(), "The map joins once combat ends.", "without the map")
		WOW.LeaveCombat()
		WOW.NextFrame()
		w.deliver()
		T.ok(D.Docked() and w:IsShown(), "put back, then docked again")
		T.eq(select(2, w:GetPoint(1)), F.mmMap)
		-- our own open's map shows in combat, locked; the window shuts before combat ends: the map shut after it
		ns.Hide()
		WOW.NextFrame()
		ns.Show() -- out of combat: our open
		WOW.EnterCombat()
		w.deliver()
		T.eq(D.Stands(), "waiting ours", "the window waits")
		ns.Hide()
		WOW.NextFrame()
		T.ok(w:IsShown(), "it can't be shut in combat")
		WOW.LeaveCombat()
		WOW.NextFrame()
		T.eq(w:IsShown(), false, "shut once combat ends, as our open showed it")
		T.eq(D.watch.on, false, "and the watch stops")
		-- the same, the window back before combat ends: the map joins after all
		ns.Show()
		WOW.EnterCombat()
		w.deliver()
		ns.Hide()
		WOW.NextFrame()
		ns.Show()
		WOW.LeaveCombat()
		WOW.NextFrame()
		T.eq(D.Stands(), "docked", "joined")
		T.eq(#refused, 0, table.concat(refused, ", "))
	end)
-- the window back after the game shut a locked map: no note, never taken again
T.catches("\t\t\tat.back, at.shut = true, nil", "\t\t\tat.shut = nil")
-- a map our open showed in combat left open after the window went
T.catches('at.ours and D.Map():IsShown() and "shutting" or "away"', '"away"')
-- and shut under the window that came back
T.catches('elseif at.is == "shutting" then', "elseif false then")

-- The game refuses C_Map.OpenWorldMap from add-on code in combat ("Interface action failed", taint.log 21 Dec 2026):
-- the stub's map counts it in w.refused.
T.test("opened in combat, the map not locked: no open of ours till combat ends, nothing refused; the map joins then",
	function()
		local ns, w = dockOpen()
		local D, F = ns.MapDock, ns.F
		ns.Hide()
		WOW.NextFrame()
		T.eq(w:IsShown(), false, "shut with the window")
		-- the user's case: L in a fight, the map shut
		WOW.playerMap = AZ_UI
		local tiles = {}
		for i = 1, 12 do
			tiles[i] = 1000 + i
		end
		WOW.mapArt[AZ_UI] = { layer = { layerWidth = 1002, layerHeight = 668, tileWidth = 256, tileHeight = 256 },
			tiles = tiles }
		local n = #w.opens
		WOW.EnterCombat()
		ns.Show()
		WOW.NextFrame()
		ns.RenderDrawer() -- any redraw in combat
		WOW.NextFrame()
		T.ok(ns.frame:IsShown(), "the window opens")
		T.eq(w.refused or 0, 0, "none refused")
		T.eq(#w.opens, n, "no open in combat")
		T.eq(GetCVar("miniWorldMap"), "0", "the player's settings untouched")
		T.eq(F.mmMap.note:GetText(), "The map joins once combat ends.")
		-- a placeholder, not a blank slot: the player's zone, greyed, under the note on its plate (the user, 21 Dec)
		local host = F.mmMap
		local function art()
			local on = 0
			for _, t in ipairs(host.tiles or {}) do
				on = on + (t:IsShown() and 1 or 0)
			end
			return on
		end
		T.eq(art(), 12, "the zone's art under it")
		T.ok(host.plate and host.plate:IsShown(), "the note on its plate")
		T.near(host.tiles[4]:GetWidth(), host:GetWidth() * (1002 - 768) / 1002, TOL, "the art's edge tiles cut to the slot")
		T.near(host.tiles[1]:GetHeight() * 668 / 256, host:GetHeight(), TOL, "the art fills the slot")
		-- another zone meanwhile: its art, under the same note
		local was, art1 = WOW.playerMap, host.tiles[1]:GetTexture()
		WOW.mapArt[948] = { layer = WOW.mapArt[was].layer, tiles = { 9001, 9002, 9003, 9004, 9005, 9006, 9007, 9008, 9009, 9010, 9011, 9012 } }
		WOW.playerMap = 948
		ns.Redraw({ chain = true })
		T.eq(art(), 12)
		T.ok(host.tiles[1]:GetTexture() == 9001 and art1 ~= 9001, "the zone you are in now")
		WOW.playerMap = was
		WOW.LeaveCombat()
		WOW.NextFrame()
		T.eq(#w.opens, n + 1, "opened once combat ends")
		w.deliver()
		w.deliver()
		T.ok(D.Docked() and w:IsShown(), "docked")
		T.eq(art(), 0, "the placeholder gone with the map in")
		T.eq(host.plate:IsShown(), false)
		-- the game's own map shown in combat (M), then L: docked at once, its map set once combat ends
		ns.Hide()
		WOW.NextFrame()
		WOW.playerMap = nil -- the game shows the map it was asked for, not the player's
		WOW.EnterCombat()
		w.byPlayer(947)
		WOW.NextFrame()
		ns.Show()
		WOW.NextFrame()
		T.ok(D.Docked(), "docked in combat (moving it is allowed)")
		T.eq(w.refused or 0, 0, "none refused")
		n = #w.opens
		WOW.LeaveCombat()
		WOW.NextFrame()
		T.ok(#w.opens > n, "its map set once combat ends")
		T.eq(D.Stands(), "docked")
		-- closed with a map still owed: nothing set after
		w.deliver()
		WOW.EnterCombat()
		ns.PickQuest(92069)
		T.eq(D.Stands(), "docked owed")
		ns.Hide()
		T.eq(D.Stands(), "leaving shut", "dropped with the dock")
		WOW.LeaveCombat()
	end)
-- a shut map opened in combat for a window opened then (the game refuses it)
T.catches("refused or ns.Locked(w) then", "ns.Locked(w) then")
-- C_Map.OpenWorldMap called in combat (refused: Interface action failed)
T.catches("elseif ns.InCombat() then\n\t\tat.owed", "elseif false then\n\t\tat.owed")
-- a map set in combat never set once combat ends
T.catches("(D.at.owed or D.at.had.unfit) and not ns.InCombat()", "false")
-- the slot at rest a blank fill (no placeholder map under the note)
T.catches("ns.DrawMapArt(host, ui, w, h, L.mm.rest", "type(host, ui, w, h, L.mm.rest")
-- the slot at rest keeps the picture of the zone you left
T.catches("{ note, tostring(ui), w, h }", "{ note, w, h }")

T.test("the dock follows: the game's panel layout moving it, a pick, combat, shut by the game, M, Esc", function()
	local ns, w = dockOpen()
	local F, D = ns.F, ns.MapDock
	w:ClearAllPoints()
	w:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, 0) -- UpdateUIPanelPositions
	WOW.NextFrame()
	T.eq(select(2, w:GetPoint(1)), F.mmMap, "put back in the slot next frame")
	-- the user browsed to another map; the quest asked again in combat: its zone's map, the game's way, once combat
	-- ends (the game refuses our open in combat)
	local n = #w.opens
	WOW.EnterCombat()
	T.eq(#w.opens, n, "nothing at combat's start")
	w.mapID = 947
	D.Forget()
	ns.RenderDrawer()
	WOW.NextFrame()
	T.eq(#w.opens, n, "no open in combat")
	T.eq(w.refused or 0, 0, "none refused")
	WOW.LeaveCombat()
	WOW.NextFrame()
	T.eq(#w.opens, n + 1, "once combat ends")
	T.eq(w.opens[n + 1].ui, AZ_UI)
	w.deliver()
	-- the game sizes it (its own windowed size): back to the slot's size, the same slot so no fresh map
	n = #w.opens
	w:SetSize(702, 534)
	WOW.NextFrame()
	T.near(w:GetHeight(), 465 + D.SPACER + D.IN_B, TOL, "the slot's height again")
	T.eq(#w.opens, n)
	-- the game shuts it (M with a windowed map, another panel): the window goes with it, one piece; reopened, docked
	w:Hide()
	WOW.NextFrame()
	T.eq(D.Docked(), false)
	T.eq(ns.frame:IsShown(), false, "the window shut with the map")
	T.eq(select(2, w:GetPoint(1)), UIParent, "back in its own place")
	ns.Show()
	w.deliver()
	w.deliver()
	T.ok(D.Docked(), "docked again")
	T.eq(F.mmMap.note:IsShown(), false, "no note")
	-- M maximises it (the game sizes and places it): this window steps aside, the map stays where the game put it
	w.maxed = true
	w:ClearAllPoints()
	w:SetPoint("TOP", UIParent, "TOP", 0, 0)
	w:SetSize(1703, 1200)
	w.NavBar:SetPoint("TOPLEFT", w, "TOPLEFT", 8, -25) -- Maximize moves its TOPLEFT only
	WOW.NextFrame()
	T.eq(select(2, w:GetPoint(1)), UIParent, "the game's place")
	for i = 1, w.NavBar:GetNumPoints() do
		T.ok(select(2, w.NavBar:GetPoint(i)) ~= F.mmCrumbSlot, "no crumb point left on our band: " .. i)
	end
	T.near(w:GetWidth(), 1703, TOL, "the game's size")
	T.eq(w.NavBar:GetScale(), 1, "its crumbs at their own scale")
	T.eq(w.NavBar:GetAlpha(), 1, "and seen again")
	T.eq(ns.frame:IsShown(), false)
	T.ok(w:IsShown(), "the game's big map")
	T.eq(w:GetFrameStrata(), "MEDIUM")
	-- A client without a native maximise control: keep the map available for the map key.
	w.maxed = false
	w:Hide()
	w:SetSize(702, 534) -- the game's windowed size
	ns.Show()
	w.deliver()
	w.deliver()
	T.ok(D.Docked())
	ns.F.maxBtn:GetScript("OnClick")(ns.F.maxBtn)
	T.ok(ns.frame:IsShown() and w:IsShown() and D.Docked())
	ns.Hide()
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
	w.BlackoutFrame:Show()
	ns.Show()
	w.deliver()
	w.deliver()
	T.ok(D.Docked() and w.maxed, "docked maximised")
	T.eq(w.BlackoutFrame:IsShown(), false, "no full-screen blackout")
	T.eq(select(2, w:GetPoint(1)), F.mmMap)
	w:Hide()
	WOW.NextFrame()
	T.eq(ns.frame:IsShown(), false, "shut by the game: the window with it")
	T.ok(w.BlackoutFrame:IsShown(), "its blackout back for the game's next show")
end)
-- the dock goes on placing a map the game maximised
T.catches("elseif D.Maxed(w) and not had.max then", "elseif false then")
-- the window left open, its map shut by the game; a map shut by the game placed on
T.catches("\t\tns.Hide() -- the game shut it", "\t\t-- the game shut it")
T.catches("the window goes with it, as one piece\n\t\treturn\n", "the window goes with it, as one piece\n")

T.test("one stack: the window, the docked map and the layer over it, in one strata, raised together", function()
	local ns, w = dockOpen()
	local F = ns.F
	local filter = CreateFrame("Button", nil, w)
	filter:SetFrameStrata("HIGH") -- the filter button's template
	w.WorldMapTrackingOptionsButton = filter
	ns.Hide()
	ns.Show()
	w.deliver()
	w.deliver()
	local other = CreateFrame("Frame", nil, UIParent) -- another add-on's window, toplevel in the same strata
	local function order(what)
		local f, o = ns.frame, F.mmOver
		T.eq(w:GetFrameStrata() .. o:GetFrameStrata() .. filter:GetFrameStrata(), string.rep(f:GetFrameStrata(), 3),
			what .. ": one strata")
		local a, m, v = f:GetRaisedFrameLevel(), w:GetRaisedFrameLevel(), o:GetRaisedFrameLevel()
		T.ok(a < m and m < v, what .. ": raised in order, the window, the map, the layer")
		return a, v
	end
	order("docked")
	-- the other window raised (a click on it): ours stays as it is, under it as one piece
	other:Raise()
	WOW.Fire("GLOBAL_MOUSE_DOWN", "LeftButton")
	WOW.NextFrame()
	local a, v = order("other raised")
	T.ok(other:GetRaisedFrameLevel() > v, "the other window over all of ours")
	-- a click on the window: the game raises it; the map and the layer follow it at once, over the other window
	ns.frame:Raise()
	WOW.Fire("GLOBAL_MOUSE_DOWN", "LeftButton")
	WOW.NextFrame()
	a = order("window raised")
	T.ok(a > other:GetRaisedFrameLevel(), "all of ours over the other window")
	-- a click on the map (or the game setting it): the whole stack again, the window first
	other:Raise()
	w:Raise()
	WOW.NextFrame()
	a = order("map raised")
	T.ok(a > other:GetRaisedFrameLevel(), "the window came up with the map")
	-- a click on the layer (the chain drawer)
	other:Raise()
	F.mmOver:Raise()
	WOW.Fire("GLOBAL_MOUSE_DOWN", "LeftButton")
	WOW.NextFrame()
	a = order("layer raised")
	T.ok(a > other:GetRaisedFrameLevel())
	-- a Blizzard panel opened (the character pane): the game's panel manager raises its panels in order, the map then
	-- the pane; ours go where the map went and the pane stays over them
	local pane = CreateFrame("Frame", nil, UIParent)
	local panels = { left = w, center = pane }
	GetUIPanel = function(key)
		return panels[key]
	end
	w:Raise()
	pane:Raise()
	WOW.NextFrame()
	order("a panel opened")
	T.ok(pane:GetRaisedFrameLevel() > F.mmOver:GetRaisedFrameLevel(), "the pane over all of ours")
	GetUIPanel = nil
	-- released: its filter button's own strata back
	ns.Hide()
	T.eq(filter:GetFrameStrata(), "HIGH", "the filter button's strata back")
end)

T.test("Esc closes the window and the docked map as one piece, from Swap's page too", function()
	local ns, w = dockOpen()
	local F, D = ns.F, ns.MapDock
	-- the game's Esc: CloseAllWindows shuts the map (a UI panel) and our catcher in one press
	T.ok(WOW.PressEscape())
	WOW.NextFrame()
	T.eq(ns.frame:IsShown(), false, "the window")
	T.eq(w:IsShown(), false, "and the map")
	T.eq(D.Docked(), false)
	T.eq(select(2, w:GetPoint(1)), UIParent, "the map back in its own place")
	ns.Show()
	w.deliver()
	w.deliver()
	T.ok(D.Docked(), "reopened: docked again")
	T.eq(F.mmMap.note:IsShown(), false, "no note")
	-- Swap's quest page: one Esc still closes everything (no step back)
	ns.OpenQuest(92069)
	T.eq(ns.SwapView(), "page")
	T.eq(#WOW.escHandlers, 0, "no Esc handler of ours: one taints the game's own (SpellStopCasting refused, in game)")
	WOW.PressEscape()
	WOW.NextFrame()
	T.eq(ns.frame:IsShown() or w:IsShown(), false, "both shut from the page")
	-- in combat: the game shuts its own map; ours follows (no refused call)
	ns.Show()
	w.deliver()
	w.deliver()
	WOW.EnterCombat()
	WOW.PressEscape()
	WOW.NextFrame()
	T.eq(ns.frame:IsShown() or w:IsShown(), false, "both shut in combat")
	T.eq(WOW.blockedPanels or 0, 0, "no refused call")
	WOW.LeaveCombat()
end)

T.test("the dock: a request's quest panel parked while docked, closing in combat, no map in time", function()
	local ns, w = dockOpen()
	local D, F = ns.MapDock, ns.F
	-- a request opens the map's quest panel (the game's SetQuestLogPanelShown: its width, its place): the map stays
	-- docked, the canvas as wide as before, the panel parked off the screen at its own size, no clicks from its gap
	QuestMapFrame:SetSize(333, 500)
	QuestMapFrame:SetPoint("TOPRIGHT", w, "TOPRIGHT", -3, -25)
	QuestMapFrame:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", -3, 3)
	local home = { QuestMapFrame:GetPoint(1) }
	w.questLogWidth = 333
	QuestMapFrame:Show()
	w:ClearAllPoints()
	w:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, 0)
	w:SetWidth(702 + 333)
	w.SidePanelToggle:Show()
	WOW.NextFrame()
	T.ok(D.Docked(), "still docked")
	T.eq(select(2, w:GetPoint(1)), F.mmMap, "in the slot")
	T.near(w:GetWidth(), 697 + D.IN_L + D.IN_R + 333, TOL, "the canvas still 697 wide, the panel's gap past it")
	T.ok(QuestMapFrame:IsShown(), "the game's panel left open (never shut from here)")
	T.ok(D.Parked() and not D.PanelShown(), "parked")
	T.eq(select(2, QuestMapFrame:GetPoint(1)), UIParent, "off the screen")
	T.near(QuestMapFrame:GetWidth(), 333, TOL, "at its own size")
	T.eq(w._calls.SetHitRectInsets[2], 333, "the gap takes no clicks")
	T.eq(w.SidePanelToggle:IsShown(), false, "the toggle the game showed hidden again")
	T.eq(F.mmMap.note:IsShown(), false, "no note")
	-- the game shuts the panel (M): it goes back to its place, unseen
	QuestMapFrame:Hide()
	w:SetWidth(702)
	WOW.NextFrame()
	T.eq(D.Parked(), false)
	local back = { QuestMapFrame:GetPoint(1) }
	T.ok(back[1] == home[1] and back[2] == w and back[3] == home[3] and back[4] == -3, "where the game had it")
	T.near(w:GetWidth(), 697 + D.IN_L + D.IN_R, TOL)
	-- closed by add-on code in combat (HideUIPanel is refused then): Blizzard's map out of sight, its panel still parked;
	-- once combat ends the map shuts and the panel goes back (tests/test_combatclose.lua: every route)
	QuestMapFrame:Show()
	WOW.NextFrame()
	T.ok(D.Parked())
	WOW.EnterCombat()
	ns.Hide()
	T.ok(w:IsShown())
	T.ok(w:GetRight() < 0, "off the screen")
	T.ok(D.Parked(), "the panel kept out of sight")
	T.eq(WOW.blockedPanels or 0, 0, "no refused call")
	WOW.NextFrame()
	T.ok(w:IsShown(), "still open in combat")
	WOW.LeaveCombat()
	WOW.NextFrame()
	T.eq(w:IsShown(), false, "shut once combat ends")
	T.eq(D.Parked(), false, "the panel back")
	T.eq(select(2, QuestMapFrame:GetPoint(1)), w)
	-- the game never opens its map: the slot says so while the window stays open
	w:Hide()
	local openMap = C_Map.OpenWorldMap
	C_Map.OpenWorldMap = function() end
	ns.Show()
	WOW.Advance(2)
	WOW.NextFrame()
	T.eq(D.Stands(), "broken")
	T.ok(ns.F.mmMap.note:IsShown(), "the note")
	T.eq(ns.F.mmMap.note:GetText(), "The game's map can't open here.")
	-- closed and opened again (the Game Menu that refused it gone): the map docks after all
	C_Map.OpenWorldMap = openMap
	ns.Hide()
	ns.Show()
	w.deliver()
	w.deliver()
	T.eq(D.Stands(), "docked", "tried again")
	T.eq(ns.F.mmMap.note:IsShown(), false, "no note")
end)

----------------------------------------
-- Set once (lean-down SP1, the user's "skip when unchanged", 16 Dec 2026; the slot at the game's own canvas, 16 Dec):
-- the game's own show makes its view at the slot's size, so the refresh sets nothing when that view fits (D.Fits), the
-- quest's map once when the show left another, and afresh (two sets) when the view is older. T.FakeMap models the
-- game's view.
----------------------------------------
-- no tiles: MapPlace's art stays absent, as elsewhere here; zoom levels from 0.8 of the fit (Forever's layer fields)
local LAYER = { layerWidth = 1002, layerHeight = 668, minScale = 0.8, maxScale = 2.4, additionalZoomSteps = 1 }

-- others: the other maps' own layers (by map ID), the quest's map keeping layer.
local function artOpen(layer, others)
	local w = fakeMap()
	for _, ui in ipairs({ AZ_UI, 1453, 947, 946 }) do
		WOW.mapArt[ui] = { layer = ui ~= AZ_UI and others and others[ui] or layer or LAYER }
	end
	local ns = open(92069, nil, true)
	w.deliver() -- the open
	w.deliver() -- another map, then the quest's
	return ns, w
end

-- The window opened again straight onto the selected quest's page, as a tracker's click (L alone opens the list).
local function showPage(ns)
	T.eq(ns.OpenQuest(ns.S.sel), true)
end

-- Close and open the window again on the page: the map's sets for that open.
local function reopen(ns, w)
	ns.Hide()
	WOW.NextFrame()
	local n = #w.opens
	showPage(ns)
	w.deliver()
	w.deliver()
	return #w.opens - n
end

-- The game's view as a fresh set leaves it: the map, zoom levels for the slot's canvas, least zoom, centred.
local function freshView(w, ui, what)
	local sc = w.ScrollContainer
	T.eq(w:GetMapID(), ui, what .. ": the map")
	T.near(sc.baseScale, math.min(sc:GetWidth() / 1002, sc:GetHeight() / 668), 1e-9, what .. ": zoom levels for the slot")
	T.ok(sc:IsAtMinZoom(), what .. ": least zoom")
	T.near(sc:GetNormalizedHorizontalScroll(), 0.5, 1e-9, what .. ": centred across")
	T.near(sc:GetNormalizedVerticalScroll(), 0.5, 1e-9, what .. ": centred down")
end

T.test("set once: every open sets the map once (ours) when the game's view fits; a new Scale or art too; stale, afresh",
	function()
		local ns, w = artOpen()
		local D, sc = ns.MapDock, w.ScrollContainer
		T.eq(w.turns, 1, "the first open: ours alone, at the slot's size")
		freshView(w, AZ_UI, "first open")
		local base = sc.baseScale
		sc.baseScale = base * 1.05 -- zoom levels made for another size, the view otherwise as fresh
		T.eq(D.Fits(w, AZ_UI), false, "zoom levels made for another size: no fit")
		sc.baseScale = base
		T.eq(reopen(ns, w), 1, "a reopen with nothing changed sets the map once")
		T.ok(D.Docked(), "docked")
		freshView(w, AZ_UI, "reopened")
		w.userView(sc.zoomLevels[2].scale, 0.3, 0.6) -- the user zooms and pans while docked
		local n = #w.opens
		w:ClearAllPoints()
		w:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, 0) -- the game lays out its panels anew (another one opened)
		WOW.NextFrame()
		T.eq(select(2, w:GetPoint(1)), ns.F.mmMap, "back in its slot")
		T.eq(#w.opens, n, "nothing set: the user's zoom and pan kept")
		T.eq(reopen(ns, w), 1, "after the user's zoom and pan: once")
		freshView(w, AZ_UI, "after the user's zoom")
		WOW.playerMap = 1453 -- the map's show lands on the player's map (fresh, at the slot's size): one set of ours
		T.eq(reopen(ns, w), 2, "the player on another map: our open, then one set")
		freshView(w, AZ_UI, "the player elsewhere")
		WOW.playerMap = nil
		-- the Scale changed while shut: set afresh, then once again
		ns.Hide()
		WOW.NextFrame()
		ns.KeepSettings({ scale = 110 })
		T.eq(reopen(ns, w), 1, "a new Scale: the map's own scale follows, its canvas the same: once")
		freshView(w, AZ_UI, "a new Scale")
		-- the art changed under the same map ID (phasing), the player there: the game's show makes the view anew
		WOW.playerMap = AZ_UI
		local artIDs = { [AZ_UI] = 1 }
		C_Map.GetMapArtID = function(ui)
			return artIDs[ui]
		end
		T.eq(reopen(ns, w), 1, "the art's first ID seen: once")
		freshView(w, AZ_UI, "the art's first ID")
		artIDs[AZ_UI] = 2
		T.eq(reopen(ns, w), 1, "another art: the same")
		freshView(w, AZ_UI, "another art")
		WOW.playerMap = nil
		artIDs[AZ_UI] = 3 -- phased while docked: the next refresh (a rescale's) sets it afresh
		local n0 = #w.opens
		ns.KeepSettings({ scale = 105 })
		w.deliver()
		T.eq(#w.opens - n0, 2, "phased while docked: a rescale sets it afresh")
		freshView(w, AZ_UI, "phased while docked")
		-- the user browsed the map at the game's own size and came back: its zoom levels, made for that size, are the
		-- slot's
		ns.Hide()
		WOW.NextFrame()
		w.setMap(947)
		w.setMap(AZ_UI)
		T.ok(math.abs(sc.baseScale - math.min(697 / 1002, 465 / 668)) < 1e-9, "made for the game's size")
		local n = #w.opens
		showPage(ns)
		w.deliver()
		w.deliver()
		T.eq(#w.opens - n, 1, "made for the game's size, the slot's: once")
		freshView(w, AZ_UI, "made for the game's size")
		-- the same, with the player elsewhere: the game's show lands on the player's map: one set of ours
		ns.Hide()
		WOW.NextFrame()
		w.setMap(947)
		w.setMap(AZ_UI)
		WOW.playerMap = 1453
		T.eq(reopen(ns, w), 2, "remade by the game's show at the slot's size: our open and one set")
		freshView(w, AZ_UI, "remade by the show")
		WOW.playerMap = nil
		T.eq(#w.zooms, 0, "never zoomed from here")
	end)
-- every open sets the map afresh (SP1's skip gone)
T.catches("shown == ui and D.Fits(w, ui)", "false")
-- zoom levels the game made for another size pass for the slot's
T.catches(" math.abs(sc.baseScale - base) <= base * 1e-4 and", "")
-- a map phased to other art while docked passes for fresh
T.catches("w.mapArtID ~= C_Map.GetMapArtID(ui)", "false")
-- the show's fresh view of the player's map wasted: the full refresh
T.catches("if shown == ui then\n\t\tD.SecureMap(another(ui))", "if true then\n\t\tD.SecureMap(another(ui))")
-- the docked map at its own scale: at another Scale the slot isn't the game's canvas
T.catches("SetScale(scaleFor(w, host)", "SetScale(1")

-- The view after a reopen from a zoomed and panned view, and the released map: the old path (no skip) and set once
-- must give the same, with and without the game's quest panel open (it moves the canvas's right edge).
-- Both run in one session, each from the same docked, zoomed and panned view.
local function zoomedReopen(ns, w, old)
	local D, sc = ns.MapDock, w.ScrollContainer
	local fits = D.Fits
	if old then
		D.Fits = function()
			return false
		end
	end
	w.userView(sc.zoomLevels[2].scale, 0.3, 0.6)
	local opens = reopen(ns, w)
	w.deliver() -- nothing left queued
	WOW.NextFrame()
	local v = { ui = w:GetMapID(), s = sc:GetCanvasScale(), x = sc:GetNormalizedHorizontalScroll(),
		y = sc:GetNormalizedVerticalScroll(), w = w:GetWidth(), h = w:GetHeight(), cw = sc:GetWidth(), ch = sc:GetHeight() }
	ns.Hide()
	WOW.NextFrame()
	v.pt = { w:GetPoint(1) }
	v.rw, v.rh, v.shown = w:GetWidth(), w:GetHeight(), w:IsShown()
	D.Fits = fits
	showPage(ns) -- docked again for the next run, the same map and slot
	w.deliver()
	w.deliver()
	return v, opens
end

-- The other maps' own layers: the player's map and the refresh's in-between maps unlike the quest's.
local OTHERS = {
	[1453] = { layerWidth = 1400, layerHeight = 700, minScale = 0.6, maxScale = 1.8, additionalZoomSteps = 2 },
	[947] = { layerWidth = 800, layerHeight = 760, minScale = 1, maxScale = 1, additionalZoomSteps = 0 },
	[946] = { layerWidth = 1100, layerHeight = 600, minScale = 0.9, maxScale = 3, additionalZoomSteps = 1 },
}

-- { quest panel, player's map, the other maps' own layers, the map's OnShow before the requested set }
for _, case in ipairs({ { true, 1453, true }, { false, 1453, true, true } }) do
	local panel, player, others, showFirst = case[1], case[2], case[3], case[4]
	T.test(("set once: a zoomed and panned reopen gives the old path's view and release, %s%s%s%s"):format(
		panel and "the quest panel open" or "no quest panel", player and ", the player on another map" or "",
		others and ", other maps unlike it" or "", showFirst and ", the show first" or ""), function()
		local ns, w = artOpen(nil, others and OTHERS)
		WOW.nested = showFirst and "at once" or nil
		WOW.playerMap = player
		if panel then -- a request's quest panel (the game's SetQuestLogPanelShown): parked while docked
			w.questLogWidth = 333
			QuestMapFrame:SetSize(333, 500)
			QuestMapFrame:Show()
			w:SetWidth(702 + 333)
			WOW.NextFrame()
		end
		local o, oldOpens = zoomedReopen(ns, w, true)
		local v, opens = zoomedReopen(ns, w, false)
		T.eq(oldOpens, 2, "the old path: the open, and the quest's map after the show's own, the player's")
		T.eq(opens, 2, "the reopen's the same")
		T.eq(v.ui, o.ui, "the map")
		for _, k in ipairs({ "s", "x", "y", "w", "h", "cw", "ch", "rw", "rh" }) do
			T.near(v[k], o[k], 1e-9, "as the old path: " .. k)
		end
		T.eq(v.shown, o.shown, "shut as the old path")
		for i = 1, 5 do
			T.eq(v.pt[i], o.pt[i], "released to the old path's place " .. i)
		end
		T.eq(#w.zooms, 0, "never zoomed from here")
	end)
end

T.test("set once: a map whose least zoom overflows the slot (minScale above 1), at 80%: the old path's view",
	function()
		local ns, w = artOpen({ layerWidth = 1002, layerHeight = 668, minScale = 1.2, maxScale = 2.4 })
		ns.KeepSettings({ scale = 80 })
		w.deliver() -- nothing queued: the map's own scale follows, its canvas the same
		local o, oldOpens = zoomedReopen(ns, w, true)
		local v, opens = zoomedReopen(ns, w, false)
		T.eq(oldOpens, 3)
		T.eq(opens, 3, "the show's reset keeps some of the pan: set afresh, as before")
		for _, k in ipairs({ "s", "x", "y", "w", "h", "cw", "ch", "rw", "rh" }) do
			T.near(v[k], o[k], 1e-9, "as the old path: " .. k)
		end
	end)

T.test("set once: a zoom or pan still on its way when the map docks: set afresh", function()
	local ns, w = artOpen()
	local sc = w.ScrollContainer
	w.afterShow = function() -- the game's show reset the view; a wheel turn the same frame (its target only)
		sc.targetScale = sc.zoomLevels[2].scale
	end
	T.eq(reopen(ns, w), 3, "a pending zoom: set afresh")
	w.afterShow = function()
		sc.targetScrollX = 0.4
	end
	T.eq(reopen(ns, w), 3, "a pending pan: set afresh")
	w.afterShow = nil
	T.eq(reopen(ns, w), 1, "settled: once")
end)
-- a zoom still on its way passes for the reset view
T.catches(" sc.targetScale == s and", "")

T.test("set once: the game's view unreadable (a field gone): the full refresh, no error; a maximised map as before",
	function()
		local ns, w = artOpen()
		local D, sc = ns.MapDock, w.ScrollContainer
		w.expandedMapInsetsByMapID = nil
		T.eq(reopen(ns, w), 3, "the insets' state unreadable: set afresh")
		w.expandedMapInsetsByMapID[AZ_UI] = true -- an inset the user expanded (the game's own table, set afresh)
		T.eq(reopen(ns, w), 3, "an inset expanded: set afresh")
		local base = sc.baseScale
		w.afterShow = function() -- (the game's show makes it)
			sc.baseScale, w.afterShow = nil, nil
		end
		T.eq(reopen(ns, w), 3, "no baseScale: set afresh")
		T.ok(sc.baseScale, "made by the game again")
		local norm = sc.GetNormalizedHorizontalScroll
		sc.GetNormalizedHorizontalScroll = nil
		T.eq(D.Fits(w, AZ_UI), false, "a method gone: no fit, no error")
		T.eq(reopen(ns, w), 3, "a method gone: set afresh")
		sc.GetNormalizedHorizontalScroll = norm
		T.near(sc.baseScale, base, 1e-9)
		T.eq(reopen(ns, w), 1, "readable again: once")
		-- last shown maximised: set afresh; its own size kept for the game
		ns.Hide()
		WOW.NextFrame()
		w.maxed = true
		w:SetSize(1703, 1200)
		local n = #w.opens
		ns.Show()
		T.near(w:GetWidth(), 1703, TOL, "its size as the game left it while it opens")
		w.deliver()
		w.deliver()
		T.eq(#w.opens - n, 3, "a maximised map: set afresh")
		ns.Hide()
		WOW.NextFrame()
		T.near(w:GetWidth(), 1703, TOL, "put back at its own size")
	end)

T.test("the map at the window's scale while docked (110%), its own again when put back; in combat once combat ends",
	function()
		UIParent:SetScale(0.8) -- (the game's own UI scale)
		local ns, w = artOpen()
		local D = ns.MapDock
		ns.KeepSettings({ scale = 110 })
		WOW.NextFrame()
		T.near(w:GetEffectiveScale(), ns.F.mmMap:GetEffectiveScale(), 1e-9, "the window's scale while docked")
		T.near(w:GetWidth(), 697 + D.IN_L + D.IN_R, TOL, "the game's own canvas, in the map's units")
		T.near(w.NavBar:GetScale(), ns.Layout.mm.crumb.scale, 1e-9, "its crumbs at the band's scale, within it")
		ns.Hide()
		WOW.NextFrame()
		T.eq(w:GetScale(), 1, "put back: its own scale")
		T.near(w:GetWidth(), 702, TOL, "and its own size")
		local refused = lock(w)
		ns.Show()
		w.deliver()
		WOW.EnterCombat()
		ns.Hide()
		WOW.NextFrame()
		T.near(w:GetScale(), ns.frame:GetScale(), 1e-9, "kept while locked")
		WOW.LeaveCombat()
		WOW.NextFrame()
		WOW.NextFrame()
		T.eq(w:GetScale(), 1, "its own scale once combat ends")
		T.eq(w:IsShown(), false, "shut")
		T.eq(#refused, 0, table.concat(refused, ", "))
	end)
-- the map put back at the window's scale
T.catches("w:SetScale(was.scale) -- the game", "local _ = 0 -- the game")

T.test("docked from the full-screen map, the game shrinking it (for its quest panel) is noted, and it stays docked",
	function()
		local ns, w = dockOpen()
		local D = ns.MapDock
		D.at.had.max = true -- as when docked from the full-screen map; the map is windowed now
		local stacks, stack = 0, ns.Stack
		ns.Stack = function(...)
			stacks = stacks + 1
			return stack(...)
		end
		WOW.NextFrame()
		ns.Stack = stack
		T.eq(D.at.had and D.at.had.max, false, "the shrink noted")
		T.ok(stacks > 0, "that same frame the map placed and the stack raised")
		T.ok(D.Docked() and ns.frame:IsShown(), "still docked, the window open")
		T.ok(D.watch.on, "still watched")
	end)
-- the game's shrink of a full-screen map not noted
T.catches("had.max = false -- shrunk", "local _ = 0 -- shrunk")
-- the game's shrink skips that frame's placing
T.catches("\t\tD.LendArrow(w)\n\tend\n\tns.Try(", "\t\tD.LendArrow(w)\n\t\treturn\n\tend\n\tns.Try(")

T.test("an early maximise or quick reopen cannot cancel the next map", function()
	local w = fakeMap()
	local ns = open(92069)
	ns.F.maxBtn:Click()
	T.ok(ns.frame:IsShown() and ns.MapDock.Stands() == "opening", "loading stays visible")
	ns.Hide()
	ns.Show()
	w.deliver()
	w.deliver()
	T.ok(w:IsShown() and ns.MapDock.Docked() and ns.frame:IsShown(), "reopened")
end)

T.test("a full map already docked keeps the browsed zone and rebuilds its zoom for the big canvas", function()
	local w = fakeMap()
	w.shownOnce, w.maxed = true, true
	w:SetSize(1703, 1200)
	WOW.playerMap = 1453
	WOW.mapArt[AZ_UI] = { layer = LAYER }
	local ns = open(92069, nil, true)
	w.deliver()
	w.deliver()
	T.eq(w:GetMapID(), AZ_UI)
	ns.F.maxBtn:Click()
	w.deliver()
	w.deliver()
	T.ok(w:IsShown() and w.maxed and not ns.frame:IsShown())
	T.eq(w:GetMapID(), AZ_UI)
	T.ok(ns.MapDock.Fits(w, AZ_UI), "full canvas")
end)

T.test("the window shut while the game opens its map: shut again as it shows, not docked, no watch left", function()
	local w = fakeMap()
	local ns = open(92069)
	local D = ns.MapDock
	T.eq(D.Stands(), "opening", "the game's map on its way")
	ns.Hide()
	T.eq(D.Stands(), "opening cancel")
	local docks, dock = 0, D.Dock
	D.Dock = function(...)
		docks = docks + 1
		return dock(...)
	end
	w.deliver()
	WOW.NextFrame()
	WOW.NextFrame()
	D.Dock = dock
	T.eq(D.Stands(), "away", "the open over")
	T.eq(docks, 0, "a cancelled open never taken, not even for a frame")
	T.eq(w:IsShown(), false, "the map shut again")
	T.eq(D.watch.on, false, "no watch left")
end)
-- a cancelled open docked for a frame
T.catches("\t\telseif ns.InCombat() then\n\t\t\tD.Dock(w)", "\t\telseif true then\n\t\t\tD.Dock(w)")

-- The window opened on the list: the player's own map (the user, 17 Dec 2026: "the player's CURRENT zone", not the
-- zone the map was last left on); on a quest's page (left open at the close, or a tracker's click): that quest's map.
local PLAYER_UI = 1453

-- Every map with art (D.Fits: a fitting view sets nothing more), the player on PLAYER_UI.
local function withArt()
	for _, ui in ipairs({ AZ_UI, PLAYER_UI, 1429, 947, 946 }) do
		WOW.mapArt[ui] = { layer = LAYER }
	end
end

local function listOpen()
	local w = fakeMap()
	withArt()
	WOW.playerMap = PLAYER_UI
	local ns = open(92069) -- 92069 still selected, its page shut: the list
	w.deliver()
	w.deliver()
	return ns, w
end

T.test("opened on the list: the player's map, one set (the show's own); a page's quest turns it; Back turns it back", function()
	local ns, w = listOpen()
	T.eq(ns.SwapView(), "list")
	T.ok(ns.MapDock.Docked(), "docked")
	T.eq(#w.opens, 1, "one set: the show's own")
	T.eq(w:GetMapID(), PLAYER_UI, "at the player's map, not the selected quest's")
	-- a redraw on the list (a log update) leaves it
	ns.RenderDrawer()
	w.deliver()
	T.eq(#w.opens, 1, "a redraw on the list: no set")
	-- the selected quest's page (the same quest as selected): its map now
	T.eq(ns.PickQuest(92069), true)
	w.deliver()
	T.eq(ns.SwapView(), "page")
	T.eq(w:GetMapID(), AZ_UI, "the page: its quest's map")
	-- Back: the player's map again (the user, 17 Dec 2026: "go back to where you are whenever you go back out of a
	-- quest"), set once; a redraw on the list then leaves the user's own browsing alone
	local n = #w.opens
	ns.SwapBack()
	w.deliver()
	T.eq(#w.opens - n, 1, "Back: one set")
	T.eq(w.opens[n + 1].ui, PLAYER_UI, "at the player's map")
	T.eq(w:GetMapID(), PLAYER_UI)
	w.setMap(947) -- the user browses
	ns.RenderDrawer()
	w.deliver()
	T.eq(#w.opens - n, 1, "a redraw on the list: no set")
	T.eq(w:GetMapID(), 947, "the user's map kept")
	WOW.playerMap = nil
end)

T.test("asked for in a fight, then something else: once it ends the map is at the last asked for, not at the one left", function()
	local ns, w = listOpen()
	local function fight(during)
		WOW.EnterCombat()
		during()
		WOW.NextFrame()
		T.eq(w.refused or 0, 0, "none asked of the game in the fight")
		WOW.LeaveCombat()
		WOW.NextFrame()
		w.deliver()
		return w:GetMapID()
	end
	local n = #w.opens
	T.eq(fight(function()
		ns.PickQuest(92069)
		WOW.NextFrame()
		ns.SwapBack()
	end), PLAYER_UI, "a quest of another zone opened, then Back: your own zone, as the list shows it")
	T.eq(#w.opens, n, "and nothing set")
	T.eq(fight(function()
		ns.PickQuest(92069)
	end), AZ_UI, "its page still open: its zone")
	ns.SwapBack()
	w.deliver()
	T.eq(w:GetMapID(), PLAYER_UI)
	T.eq(fight(function()
		ns.PickQuest(92069)
		WOW.NextFrame()
		w.ScrollContainer.baseScale = w.ScrollContainer.baseScale * 1.05 -- (its zoom levels are to be made anew)
		ns.KeepSettings({ scale = 110 })
	end), AZ_UI, "the window made larger meanwhile: its zone still")
	WOW.playerMap = nil
end)
-- the map owed from a fight comes though another is shown and wanted by then
T.catches("\t\tat.owed = nil\n\t\tif ui == shown then", "\t\tif ui == shown then")
-- a new scale in a fight forgets the map asked for in it
T.catches("ui or at.owed or shown", "ui or shown")
-- a pick's map asked of the game in the fight (refused: Interface action failed)
T.catches("elseif not shown or ns.InCombat() then", "elseif not shown then")

T.test("its zoom levels to be made anew in a fight, then an icon clicked on it: made once the fight ends", function()
	local ns, w = listOpen()
	WOW.EnterCombat()
	w.ScrollContainer.baseScale = w.ScrollContainer.baseScale * 1.05 -- (as made for another size)
	ns.KeepSettings({ scale = 110 })
	WOW.NextFrame()
	T.eq(ns.MapDock.Stands(), "docked unfit", "fixture: held back")
	ns.MapClick.Open(92069)
	WOW.NextFrame()
	T.eq(w.refused or 0, 0, "none asked of the game in the fight")
	WOW.LeaveCombat()
	WOW.NextFrame()
	w.deliver()
	T.eq(w:GetMapID(), PLAYER_UI, "the map clicked")
	T.ok(ns.MapDock.Fits(w, PLAYER_UI), "whole in its slot")
	T.eq(ns.MapDock.Stands(), "docked", "nothing left to do")
	WOW.playerMap = nil
end)
-- only the map asked for is kept over a fight, not that its view is still to be made
T.catches("(D.at.owed or D.at.had.unfit) and", "D.at.owed and")

T.test("a quest picked in a fight, then its icon clicked on the map: once the fight ends the map is still the one clicked", function()
	local ns, w = listOpen()
	WOW.EnterCombat()
	ns.PickQuest(92069)
	T.eq(ns.MapDock.Stands(), "docked owed", "fixture: its zone waits for the fight's end")
	ns.MapClick.Open(92069)
	WOW.LeaveCombat()
	WOW.NextFrame()
	w.deliver()
	T.eq(w:GetMapID(), PLAYER_UI)
	WOW.playerMap = nil
end)
T.catches("no redraw\n\t\tns.MapDock.AskedFor()\n", "no redraw\n")

T.test("a quest picked while the game has the docked map shut for a moment: its zone once the map is back", function()
	local ns, w = listOpen()
	local function pick()
		local n = #w.opens
		w:Hide()
		ns.PickQuest(92069)
		T.eq(#w.opens, n, "none asked of the game while it has the map shut")
		w:Show()
		WOW.NextFrame()
	end
	pick()
	w.deliver()
	T.eq(w:GetMapID(), AZ_UI)
	ns.SwapBack()
	w.deliver()
	WOW.EnterCombat()
	pick()
	T.eq(w:GetMapID(), PLAYER_UI, "in a fight: not yet")
	WOW.LeaveCombat()
	WOW.NextFrame()
	w.deliver()
	T.eq(w:GetMapID(), AZ_UI, "but as it ends")
	WOW.playerMap = nil
end)
T.catches("elseif not shown or ns.InCombat() then", "elseif ns.InCombat() then")
T.catches("or w and D.MapOf(view)", "or shown and D.MapOf(view)")

T.test("closed on the list: reopened on the player's map, wherever the map was left or the player went", function()
	local ns, w = listOpen()
	w.setMap(947) -- the user browses another map
	ns.Hide()
	WOW.NextFrame()
	WOW.playerMap = 1429 -- the player moved on
	local turns = w.turns
	ns.Show()
	w.deliver()
	w.deliver()
	T.eq(w:GetMapID(), 1429, "the player's map now")
	T.eq(w.turns - turns, 1, "turned once, by the show")
	-- a page left open at the close: reopened on the list too, at the player's map (the user, 21 Dec 2026)
	T.eq(ns.PickQuest(92069), true)
	w.deliver()
	T.eq(w:GetMapID(), AZ_UI, "the page: its quest's map")
	ns.Hide()
	WOW.NextFrame()
	ns.Show()
	w.deliver()
	w.deliver()
	T.eq(ns.SwapView(), "list", "not the page")
	T.eq(w:GetMapID(), 1429, "the player's map")
	WOW.playerMap = nil
end)

T.test("closed on the list, a tracker's click opens a quest: its map alone, as from its page", function()
	local ns, w = listOpen()
	ns.Hide()
	WOW.NextFrame()
	local n = #w.opens
	w.setMap(947) -- (as the map was left)
	local turns = w.turns
	T.eq(CleanQuestLog.OpenQuest(92069), true)
	w.deliver()
	w.deliver()
	T.eq(w:GetMapID(), AZ_UI, "the quest's map")
	T.eq(#w.opens - n, 2, "the open, and its map after the show's own, the player's")
	T.eq(w.turns - turns, 2, "turned twice in all: the show's and the quest's")
	WOW.playerMap = nil
end)
-- the open asked for the quest's map, which the show's own then replaces
T.catches("D.SecureMap() -- at no map", "D.SecureMap(D.MapOf(view)) -- at")

T.test("the player's map: up to a parent with art; none (an instance here), the game's own pick; already shown, taken",
	function()
		local w = fakeMap()
		withArt()
		WOW.playerMap = 2001 -- a map with no art (a cave's floor), its parent the zone
		WOW.mapInfo = { [2001] = { mapID = 2001, parentMapID = PLAYER_UI } }
		C_Map.MapHasArt = function(ui)
			return ui ~= 2001
		end
		local ns = open(92069)
		w.deliver()
		T.eq(w:GetMapID(), PLAYER_UI, "the parent with art")
		ns.Hide()
		WOW.NextFrame()
		WOW.playerMap = nil -- no map for the player (an instance: Forever has none)
		ns.Show()
		T.eq(w.opens[#w.opens].ui, nil, "no map named: the game's own open picks")
		w.deliver()
		w.deliver()
		T.ok(ns.MapDock.Docked(), "docked")
		ns.Hide()
		WOW.NextFrame()
		-- the game's own map open (M) on another map, then the window on the list: taken at the player's map
		WOW.playerMap = PLAYER_UI
		C_Map.OpenWorldMap()
		w.deliver()
		w.setMap(947) -- the user browses it
		T.eq(w:IsShown() and w:GetMapID(), 947)
		ns.Show()
		w.deliver()
		T.eq(w:GetMapID(), PLAYER_UI, "the player's map")
	end)

----------------------------------------
-- No fade while docked (the user, 17 Dec 2026: "solid always" in this window; Blizzard's fade, by mapFade, otherwise):
-- UI/Map/MapDockSolid.lua. The fader (T.FakeMap's stand-in) is never called by the add-on and the map's alpha never
-- written by it: the map's frame buffer off and its frames ignoring its alpha while docked, as they were once released.
----------------------------------------
-- The map's drawn alpha, as the player sees it: its canvas's.
local function drawn(w)
	return WOW.DrawnAlpha(w.ScrollContainer)
end

T.test("walking while docked: the map drawn solid, the fader's alpha and mapFade untouched; standing, the same",
	function()
		local ns, w = dockOpen()
		w.walk(true)
		T.eq(w:GetAlpha(), 0.5, "the fader still sets the map's alpha (never written from here)")
		T.eq(drawn(w), 1, "the canvas drawn solid")
		T.eq(WOW.DrawnAlpha(QuestMapFrame), 1, "and every frame of the map's")
		T.eq(w:IsFrameBuffer(), false, "its frame buffer off while docked")
		w.walk(false)
		T.eq(drawn(w), 1, "standing: solid")
		T.eq(GetCVar("mapFade"), "1", "the player's mapFade setting untouched")
		-- a redraw, a pick, the watch's frames: still solid, nothing set again
		ns.RenderDrawer()
		WOW.NextFrame()
		w.walk(true)
		T.eq(drawn(w), 1)
	end)

T.test("released, the game's fade at once: the window shut then M, Blizzard's maximise, a close in combat", function()
	local ns, w = dockOpen()
	local sc = w.ScrollContainer
	T.eq(sc:IsIgnoringParentAlpha(), true, "docked: the canvas ignores the map's alpha")
	-- the window shut: the map shut with it, as it was; the game's own map (M) fades as the game's does
	ns.Hide()
	T.eq(w:IsShown(), false)
	T.eq(w:IsFrameBuffer(), true, "its frame buffer back")
	T.eq(sc:IsIgnoringParentAlpha(), false, "each frame as it was")
	C_Map.OpenWorldMap() -- M
	w.deliver()
	w.walk(true)
	T.eq(drawn(w), 0.5, "the game's map fades while walking")
	w.walk(false)
	T.eq(drawn(w), 1)
	w:Hide()
	-- docked, then M maximises it: the window steps aside, the game's big map fades
	ns.Show()
	w.deliver()
	w.deliver()
	T.ok(ns.MapDock.Docked())
	w.walk(true)
	T.eq(drawn(w), 1, "docked: solid")
	w.maxed = true
	w:SetSize(1703, 1200)
	WOW.NextFrame()
	T.eq(ns.frame:IsShown(), false, "the window stepped aside")
	T.ok(w:IsShown(), "the game's big map")
	T.eq(drawn(w), 0.5, "faded at once: the player still walking")
	w.walk(false)
	T.eq(drawn(w), 1)
	w.maxed = false
	w:Hide()
	w:SetSize(702, 534)
	-- docked, the window shut in combat by add-on code: the map out of sight till combat ends, then as it was
	ns.Show()
	w.deliver()
	w.deliver()
	T.ok(ns.MapDock.Docked())
	WOW.EnterCombat()
	ns.Hide()
	T.ok(w:IsShown() and w:GetRight() < 0, "out of sight till combat ends")
	WOW.LeaveCombat()
	WOW.NextFrame()
	T.eq(w:IsShown(), false, "shut once combat ends")
	w:Show()
	w.walk(true)
	T.eq(drawn(w), 0.5, "released: the game's fade")
	T.eq(GetCVar("mapFade"), "1", "mapFade untouched throughout")
end)

T.test("a map shown faded when the window takes it: solid at once; frames ignoring its alpha already stay so", function()
	local w = fakeMap()
	C_Map.OpenWorldMap() -- the game's own map, the player walking
	w.deliver()
	w.walk(true)
	local own = CreateFrame("Frame", nil, w) -- a frame of the map's that ignores its alpha by its own choice
	own:SetIgnoreParentAlpha(true)
	T.eq(drawn(w), 0.5)
	local ns = open(92069, nil, true)
	w.deliver()
	w.deliver()
	T.ok(ns.MapDock.Docked())
	T.eq(drawn(w), 1, "taken: solid")
	ns.Hide()
	T.eq(own:IsIgnoringParentAlpha(), true, "its own choice kept")
	T.eq(w.ScrollContainer:IsIgnoringParentAlpha(), false, "the rest as they were")
end)

T.test("put away and back (D.Cycle, a pick's Quest Objectives): the game's own while shut, solid again once docked",
	function()
		local ns, w = dockOpen()
		local D = ns.MapDock
		local seen
		T.eq(D.Cycle(function()
			seen = { w:IsFrameBuffer(), w.ScrollContainer:IsIgnoringParentAlpha() }
		end), true)
		T.eq(seen[1], true, "shut: its frame buffer back")
		T.eq(seen[2], false, "and its frames as they were")
		w.deliver()
		w.deliver()
		T.ok(D.Docked(), "docked again")
		w.walk(true)
		T.eq(drawn(w), 1, "solid again")
	end)
