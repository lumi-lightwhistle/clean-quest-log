-- mapmode (MM1, CQL-session-prompts/29-map-mode/BUILD-PLAN.md): the window's one layout (Lumi's mode went 14 Dec
-- 2026). The boxes (the map 697 x 465, Blizzard's windowed canvas, flush with the frame, the panel 330 with the list over the page and a grip,
-- mirrored), the window as built (title, the map's place, the lock only moving, the side switched live with the
-- top-left kept), the slot's note and our crumbs when the game's map can't come, the grip's drag and reset, the
-- settings window's List side, Blizzard's maximise, the settings saved across a login, and Blizzard's map docked.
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
	T.near(L.mm.head, 28.47, TOL, "both headers 28.47 high: the crumbs' bar flush in the band (was 39.77 and 24.44)")
	T.near(L.win.h, 540.77, TOL, "540.77 high: the lifted headers, the map, the footer")
	T.near(L.win.h, L.mm.height, TOL)
	near(B.map, { x = 6.1, y = L.sec.bot - 465, w = 697, h = 465 }, "the map flush left, its foot the panes' foot")
	local top = 30.7 - L.mm.lift -- the headers' row lifted to the frame's top bar
	near(B.band, { x = 6.1, y = top, w = 697, h = L.mm.head }, "the crumbs' band")
	T.near(B.band.y, L.head.y, TOL, "level with the list's header: its top")
	T.near(B.band.y + B.band.h, L.head.y + L.head.cap + L.head.line, TOL, "and its foot")
	T.near(L.sec.c1, 704.8, TOL, "C1 between the map and the panel")
	near(L.list, { x = 706.5, y = top + L.mm.head, w = 330 }, "the list at the panel's top")
	T.eq(L.list.h, L.SplitHeight(0.4, L.SplitRoom()), "0.4 of the room")
	T.near(B.grip.y, L.list.y + L.list.h, TOL, "the grip under the list")
	T.near(L.page.y, B.grip.y + L.mm.grip.h, TOL, "the page under the grip")
	T.near(L.page.y + L.page.h, L.strip.y - L.sec.seam, TOL, "down to the strip's seam")
	near(L.page, { x = 706.5, w = 330 }, "the page across the panel")
	T.near(L.ps.contentW, 328 - L.ps.padL - L.ps.padR, TOL, "the page's text width")
	T.near(L.listHead.tabX - L.listHead.x, L.head.pad, TOL, "the glass a pad in: no ring over the panel")
	T.near(L.close.x, 1042.6 - 24 - L.mm.max.shift, TOL, "the close box follows the right edge, shifted in")
	T.near(L.lock.x, 1042.6 - 70.34 - L.mm.max.shift, TOL, "the lock too, left of the maximise button")
	L.SetMapLayout({ side = "left", split = 0.6 })
	B = L.mmBox
	near(L.list, { x = 6.1, w = 330 }, "mirrored: the panel at the left")
	near(B.map, { x = 339.5, w = 697 }, "the map at the right")
	T.near(L.listHead.tabX, 62.11, TOL, "the glass after the book's ring")
	T.eq(L.list.h, L.SplitHeight(0.6, L.SplitRoom()))
	L.SetMapLayout({ side = "right" })
	near(L.list, { x = 706.5, w = 330 }, "back at the right")
end)

T.test("SplitHeight: the share of the room, the list and the page keeping their least", function()
	local L = T.Load().Layout
	local G = L.mm.grip
	T.eq(L.SplitHeight(0.5, 400), 200)
	T.eq(L.SplitHeight(nil, 400), 160, "no split: 0.4")
	T.eq(L.SplitHeight(0 / 0, 400), 160, "not a number: 0.4")
	T.eq(L.SplitHeight(0.1, 400), G.minList, "never under the list's least")
	T.eq(L.SplitHeight(0.01, 400), G.minList, "a split past the list's least is held there, never reset")
	T.eq(L.SplitHeight(0.9, 400), 400 - G.minPage, "the page keeps its least")
	T.eq(L.SplitHeight(0.99, 400), 400 - G.minPage, "a split past the page's least is held there, never reset")
	T.eq(L.SplitHeight(0.01, 400, 6), G.minList - 6, "give: a little past the limit while held")
	T.eq(select(2, L.SplitLimits(400.6)), 250, "the limits in whole units: the page keeps at least its least")
	T.eq(L.ValidSplit(0.95), nil)
	T.eq(L.ValidSplit(0 / 0), nil)
end)

T.test("the window as built: the title, the map's place, the panel; the lock only moves; the side live", function()
	local ns = open()
	local F, f, L = ns.F, ns.frame, ns.Layout
	T.ok(ns.InMapMode())
	T.near(f:GetWidth(), 1042.6, TOL, "the window's width")
	T.near(f:GetHeight(), L.mm.height, TOL)
	T.eq(f.TitleContainer.TitleText:GetText(), "Map & Quest Log", "Blizzard's title")
	T.eq(F.pageHead, nil, "no page header")
	T.eq(F.map, nil, "no drawn map")
	T.ok(F.mmMap:IsShown() and F.mmBand:IsShown() and F.mmGrip:IsShown() and F.maxBtn:IsShown())
	near(rel(ns, F.mmMap), L.mmBox.map, "the map's place")
	near(rel(ns, F.list), L.list, "the list in the panel")
	near(rel(ns, F.page), L.page, "the page under it")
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
	ns.SetMapSide("left")
	ns.ApplyMode()
	T.near(f:GetLeft(), left, TOL, "the left edge kept")
	T.near(f:GetTop(), top, TOL, "the top kept")
	near(rel(ns, F.mmMap), { x = 339.5, w = 697 }, "the map at the right")
	near(rel(ns, F.list), { x = 6.1, w = 330 }, "the list at the left")
end)

T.test("no game map: the slot says so, our crumbs; the turn-in line turns the place and shuts the chain", function()
	local ns = open(92069)
	local F = ns.F
	T.ok(F.mmMap.note:IsShown(), "the note")
	T.eq(F.mmMap.note:GetText(), "The game's map can't open here.")
	local text = F.mmBand.text:GetText()
	T.eq(text:sub(1, 5), "World", "the crumbs start at World")
	T.ok(text:find(F.mapCtx.zName, 1, true), "and end at the zone")
	ns.PickTurnin()
	T.eq(ns.S.obj, "end")
	T.eq(CleanQuestLogCharDB.drawerWant, false, "the chain's drawer shut (the user, 14 Dec)")
end)

T.test("the grip takes the mouse past the rod: into the list's foot, the page's top margin; less over the tabs", function()
	local ns = open(92069)
	local F, L = ns.F, ns.Layout
	local B, Z = L.mmBox, L.mm.grip
	local hit = rel(ns, F.mmGrip)
	near(hit, { x = B.grip.x, y = B.grip.y - Z.reach.list, w = L.mm.panel,
		h = Z.reach.list + B.grip.h + Z.reach.page }, "the grip's hit")
	local rod = rel(ns, F.mmGrip.rod)
	T.near(rod.y + rod.h / 2, B.grip.y + B.grip.h / 2, TOL, "the rod on the seam")
	T.near(rod.w, L.mm.panel, TOL, "the rod across the panel")
	T.ok(hit.y + 0.5 > L.ls.y + L.ls.h - L.row.h / 4, "the list's last row loses at most a quarter")
	T.ok(hit.y + hit.h < L.ps.y + L.ps.padT, "clear of the page's first line")
	ns.SetMapChain("tab")
	T.ok(L.mmBox.tabs, "the page's tabs strip")
	near(rel(ns, F.mmGrip), { h = Z.reach.list + B.grip.h + Z.reach.tabs }, "less into the tabs")
end)

T.test("the grip: a drag trades the list's height for the page's, saved; a double-click puts 0.4 back", function()
	local ns = open(92069)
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
	T.ok(L.list.h > h0, "a glide back, not a jump")
	WOW.Advance(0.5)
	T.eq(L.list.h, h0, "0.4 again")
end)

-- Drags the grip from y 300 to each y in turn (a frame each), then lets go; returns the list's heights seen.
local function drag(ns, ys, noUp)
	local g, L = ns.F.mmGrip, ns.Layout
	WOW.cursorY = 300
	g:GetScript("OnMouseDown")(g, "LeftButton")
	local seen = {}
	for i, y in ipairs(ys) do
		WOW.cursorY = y
		WOW.NextFrame()
		seen[i] = L.list.h
	end
	if not noUp then
		g:GetScript("OnMouseUp")(g)
	end
	return seen
end

T.test("the grip held at its limits: past either the seam leans a little, never snaps back; let go, it settles", function()
	local ns = open(92069)
	local L, G = ns.Layout, ns.Layout.mm.grip
	local room = L.SplitRoom()
	local lo, hi = L.SplitLimits(room)
	local h0 = L.list.h
	-- down past the page's least: far, farther, very far (a fast throw)
	local seen = drag(ns, { 300 - (hi - h0) - 30, 300 - (hi - h0) - 200, -5000 }, true)
	for i, h in ipairs(seen) do
		T.ok(h > hi and h <= hi + G.give, "leaning past the page's least, step " .. i .. ": " .. h)
	end
	T.ok(seen[3] >= seen[1], "more pull, more lean")
	-- back inside: it follows again, the grab's offset kept
	WOW.cursorY = 300 - 20
	WOW.NextFrame()
	T.eq(L.list.h, h0 + 20, "follows again once back")
	WOW.cursorY = -5000
	WOW.NextFrame()
	ns.F.mmGrip:GetScript("OnMouseUp")(ns.F.mmGrip)
	T.near(CleanQuestLogDB.mapSplit, hi / room, 1e-6, "the limit saved, not the lean")
	WOW.Advance(0.5)
	T.eq(L.list.h, hi, "settled on the limit")
	-- up past the list's least
	WOW.Advance(1)
	seen = drag(ns, { 300 + (hi - lo) + 40, 5000 })
	T.ok(seen[2] < lo and seen[2] >= lo - G.give, "leaning past the list's least")
	T.near(CleanQuestLogDB.mapSplit, lo / room, 1e-6, "the list's least saved")
	WOW.Advance(0.5)
	T.eq(L.list.h, lo, "settled on the list's least")
end)

T.test("the grip: no jump on the grab, a click alone saves nothing, let go off the window, hidden mid-drag", function()
	local ns = open(92069)
	local F, L = ns.F, ns.Layout
	local g = F.mmGrip
	local h0 = L.list.h
	local seen = drag(ns, { 300, 300 })
	T.eq(seen[1], h0, "taking hold moves nothing")
	T.eq(CleanQuestLogDB.mapSplit, nil, "a click alone saves nothing")
	-- the button let go where no OnMouseUp reaches the grip
	WOW.Advance(1)
	local was = rawget(_G, "IsMouseButtonDown")
	local held = true
	_G.IsMouseButtonDown = function()
		return held
	end
	drag(ns, { 280 }, true)
	T.eq(L.list.h, h0 + 20)
	held = false
	WOW.NextFrame()
	T.eq(g.drag, nil, "the drag ends")
	T.near(CleanQuestLogDB.mapSplit, (h0 + 20) / L.SplitRoom(), 1e-6, "and is saved")
	_G.IsMouseButtonDown = was
	-- hidden mid-drag: the drag ends, saved
	WOW.Advance(1)
	drag(ns, { 290 }, true)
	g:Hide()
	T.eq(g.drag, nil, "hidden: the drag ends")
	T.eq(g:GetScript("OnUpdate"), nil, "nothing left running")
	T.near(CleanQuestLogDB.mapSplit, (h0 + 30) / L.SplitRoom(), 1e-6)
	g:Show()
end)

T.test("the settings window: List side, right by default; Left mirrors the window at once", function()
	local ns = open()
	local side = T.Setting(ns, "List side")
	T.eq(#side.segs, 2, "two sides, no mode (Lumi's went 14 Dec 2026)")
	local left, right = T.Choice(side, "Left"), T.Choice(side, "Right")
	T.ok(right.fill:IsShown(), "right by default")
	left:Click()
	T.eq(CleanQuestLogDB.mapSide, "left")
	T.ok(left.fill:IsShown() and not right.fill:IsShown(), "left picked")
	T.near(rel(ns, ns.F.mmMap).x, 339.5, TOL, "mirrored at once")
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

T.test("the side and split saved across a login; unknown values and an old save's mode dropped", function()
	local ns = open(92069, { mode = "lumi", mapSide = "left", mapSplit = 0.55 })
	T.ok(ns.InMapMode(), "Map mode whatever the old save says")
	T.eq(CleanQuestLogDB.mode, nil, "the old mode dropped")
	T.eq(ns.MapSide(), "left")
	T.eq(ns.Layout.list.h, ns.Layout.SplitHeight(0.55, ns.Layout.SplitRoom()))
	ns = open(92069, { mapSide = "up", mapSplit = 2, widths = { list = 300 }, height = 600 })
	T.eq(CleanQuestLogDB.mapSide, nil)
	T.eq(CleanQuestLogDB.mapSplit, nil)
	T.eq(CleanQuestLogDB.widths, nil, "Lumi's widths dropped")
	T.eq(CleanQuestLogDB.height, nil, "and its height")
end)

----------------------------------------
-- Blizzard's map docked (UI/Frame/MapDock.lua, the user's Option B): T.FakeMap (tests/harness.lua) stands in for
-- WorldMapFrame.
----------------------------------------
local fakeMap = T.FakeMap

local function dockOpen(sel)
	local w = fakeMap()
	local ns = open(sel or 92069)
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
	T.eq(w.NavBar.InsetBorderBottom:IsShown() or w.NavBar.InsetBorderLeft:IsShown(), false, "the bar alone: no bezel")
	T.eq(w.NavBar.bg:IsShown() or w.NavBar.overlay:IsShown(), false, "the crumbs alone: no background or overlay")
	T.eq(F.mmNav and F.mmNav:IsShown() or F.mmBand.text:IsShown(), false, "ours hidden")
	T.eq(F.mmMap.note:IsShown(), false)
	T.eq(w.opens[2].ui ~= AZ_UI and w.opens[3].ui, AZ_UI, "set afresh from another map")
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

T.test("the settings window's scale in combat: the locked map waits, then fits the new scale once combat ends", function()
	local ns, w = dockOpen()
	local D = ns.MapDock
	local before, size = w:GetScale(), D.size[1]
	w.IsProtected = function()
		return true
	end
	WOW.EnterCombat()
	ns.SetScale(110)
	T.eq(w:GetScale(), before, "untouched in combat")
	T.ok(D.stale, "marked for after")
	WOW.NextFrame()
	T.eq(w:GetScale(), before, "still waiting")
	WOW.LeaveCombat()
	WOW.NextFrame()
	T.ok(not D.stale, "fitted after")
	T.near(w:GetScale(), before * 1.1, 1e-6, "to the new scale: the map's own")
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
		if f == w and WOW.lockdown then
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

T.test("a map locked in combat, the window waiting: no open of ours in combat, whatever redraws; it joins after",
	function()
		local w = fakeMap()
		local refused = lock(w)
		local ns = open(92069)
		local D = ns.MapDock
		WOW.EnterCombat()
		w.deliver() -- our open's map shows in combat: the window waits
		T.ok(D.lockWait and not D.Docked())
		w:Hide() -- the game shuts it (M)
		WOW.NextFrame()
		ns.RenderDrawer() -- any redraw in combat (an objective ticks)
		T.eq(#w.queue, 0, "no open of ours in combat")
		T.eq(D.opening, nil)
		T.eq(w:IsShown(), false)
		WOW.LeaveCombat()
		WOW.NextFrame()
		w.deliver()
		T.ok(D.Docked(), "it joins once combat ends")
		T.eq(D.driver:GetScript("OnUpdate"), D.Tick, "watched")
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
		T.ok(D.lockWait and D.lockWait.ours, "the window waits")
		ns.Hide()
		WOW.NextFrame()
		T.ok(w:IsShown(), "it can't be shut in combat")
		WOW.LeaveCombat()
		WOW.NextFrame()
		T.eq(w:IsShown(), false, "shut once combat ends, as our open showed it")
		T.eq(D.driver:GetScript("OnUpdate"), nil, "and the watch stops")
		T.eq(#refused, 0, table.concat(refused, ", "))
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
	WOW.NextFrame()
	T.eq(select(2, w:GetPoint(1)), UIParent, "the game's place")
	T.near(w:GetWidth(), 1703, TOL, "the game's size")
	T.eq(w.NavBar:GetScale(), 1, "its crumbs at their own scale")
	T.ok(w.NavBar.InsetBorderBottom:IsShown() and w.NavBar.InsetBorderRight:IsShown(), "its bezel back")
	T.ok(w.NavBar.bg:IsShown() and w.NavBar.overlay:IsShown(), "its background and overlay back")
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
	T.eq(ns.frame:IsShown(), false, "shut by the game: the window with it")
	T.ok(w.BlackoutFrame:IsShown(), "its blackout back for the game's next show")
end)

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
	ns.SetMapSel("swap")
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
	-- closing in combat leaves Blizzard's map open in its own place (HideUIPanel is refused then), its panel still
	-- parked; once combat ends the map shuts and the panel goes back
	QuestMapFrame:Show()
	WOW.NextFrame()
	T.ok(D.Parked())
	WOW.EnterCombat()
	ns.Hide()
	T.ok(w:IsShown())
	T.eq(select(2, w:GetPoint(1)), UIParent)
	T.ok(D.Parked(), "the panel kept out of sight")
	T.eq(WOW.blockedPanels or 0, 0, "no refused call")
	WOW.NextFrame()
	T.ok(w:IsShown(), "still open in combat")
	WOW.LeaveCombat()
	WOW.NextFrame()
	T.eq(w:IsShown(), false, "shut once combat ends")
	T.eq(D.Parked(), false, "the panel back")
	T.eq(select(2, QuestMapFrame:GetPoint(1)), w)
	-- the game never opens its map: the slot says so from then on
	w:Hide()
	C_Map.OpenWorldMap = function() end
	ns.Show()
	WOW.Advance(2)
	WOW.NextFrame()
	T.ok(D.broken)
	T.ok(ns.F.mmMap.note:IsShown(), "the note")
	T.eq(ns.F.mmMap.note:GetText(), "The game's map can't open here.")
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
	local ns = open(92069)
	for _, ui in ipairs({ AZ_UI, 1453, 947, 946 }) do
		WOW.mapArt[ui] = { layer = ui ~= AZ_UI and others and others[ui] or layer or LAYER }
	end
	w.deliver() -- the open
	w.deliver() -- another map, then the quest's
	return ns, w
end

-- Close and open the window again: the map's sets for that open.
local function reopen(ns, w)
	ns.Hide()
	WOW.NextFrame()
	local n = #w.opens
	ns.Show()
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
		T.eq(#w.opens, 1, "the first open: ours alone, the game's show made the view at the slot's size")
		freshView(w, AZ_UI, "first open")
		local base = sc.baseScale
		sc.baseScale = base * 1.05 -- zoom levels made for another size, the view otherwise as fresh
		T.eq(D.Fits(w, AZ_UI), false, "zoom levels made for another size: no fit")
		sc.baseScale = base
		T.eq(reopen(ns, w), 1, "a reopen with nothing changed sets the map once")
		T.ok(D.Docked(), "docked")
		freshView(w, AZ_UI, "reopened")
		w.userView(sc.zoomLevels[2].scale, 0.3, 0.6) -- the user zooms and pans while docked
		T.eq(reopen(ns, w), 1, "after the user's zoom and pan: once")
		freshView(w, AZ_UI, "after the user's zoom")
		WOW.playerMap = 1453 -- the map's show lands on the player's map (fresh, at the slot's size): one set of ours
		T.eq(reopen(ns, w), 2, "the player on another map: our open, then one set")
		freshView(w, AZ_UI, "the player elsewhere")
		WOW.playerMap = nil
		-- the Scale changed while shut: set afresh, then once again
		ns.Hide()
		WOW.NextFrame()
		ns.SetScale(110)
		T.eq(reopen(ns, w), 1, "a new Scale: the map's own scale follows, its canvas the same: once")
		freshView(w, AZ_UI, "a new Scale")
		-- the art changed under the same map ID (phasing): set afresh
		local artIDs = { [AZ_UI] = 1 }
		C_Map.GetMapArtID = function(ui)
			return artIDs[ui]
		end
		T.eq(reopen(ns, w), 1, "the art's first ID seen: our open's set remakes the view")
		freshView(w, AZ_UI, "the art's first ID")
		artIDs[AZ_UI] = 2
		T.eq(reopen(ns, w), 1, "another art: the same")
		freshView(w, AZ_UI, "another art")
		artIDs[AZ_UI] = 3 -- phased while docked: the next refresh (a rescale's) sets it afresh
		local n0 = #w.opens
		ns.SetScale(105)
		w.deliver()
		T.eq(#w.opens - n0, 2, "phased while docked: a rescale sets it afresh")
		freshView(w, AZ_UI, "phased while docked")
		C_Map.GetMapArtID = nil
		T.eq(reopen(ns, w), 1, "no art IDs again: the same")
		-- the user browsed the map at the game's own size and came back: its zoom levels, made for that size, are the
		-- slot's
		ns.Hide()
		WOW.NextFrame()
		w.setMap(947)
		w.setMap(AZ_UI)
		T.ok(math.abs(sc.baseScale - math.min(697 / 1002, 465 / 668)) < 1e-9, "made for the game's size")
		local n = #w.opens
		ns.Show()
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
	ns.Show() -- docked again for the next run, the same map and slot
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
for _, case in ipairs({ { false }, { true }, { false, 1453 }, { false, 1453, true }, { true, 1453, true },
	{ false, 1453, true, true }, { false, nil, true, true } }) do
	local panel, player, others, showFirst = case[1], case[2], case[3], case[4]
	T.test(("set once: a zoomed and panned reopen gives the old path's view and release, %s%s%s%s"):format(
		panel and "the quest panel open" or "no quest panel", player and ", the player on another map" or "",
		others and ", other maps unlike it" or "", showFirst and ", the show first" or ""), function()
		local ns, w = artOpen(nil, others and OTHERS)
		w.showFirst = showFirst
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
		local moved = player and not showFirst -- the show left the player's map: the quest's set once either way
		T.eq(oldOpens, moved and 2 or 3, "the old path: set afresh")
		T.eq(opens, moved and 2 or 1, "the reopen's sets")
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
		ns.SetScale(80)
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

T.test("set once: the game's view unreadable (a field gone): the full refresh, no error; a maximised map as before",
	function()
		local ns, w = artOpen()
		local D, sc = ns.MapDock, w.ScrollContainer
		w.expandedMapInsetsByMapID = nil
		T.eq(reopen(ns, w), 3, "the insets' state unreadable: set afresh")
		w.expandedMapInsetsByMapID[AZ_UI] = true -- an inset the user expanded (the game's own table, set afresh)
		T.eq(reopen(ns, w), 3, "an inset expanded: set afresh")
		local base = sc.baseScale
		sc.baseScale = nil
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
		local ns, w = artOpen()
		local D = ns.MapDock
		ns.SetScale(110)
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

T.test("docked from the full-screen map, the game shrinking it (for its quest panel) is noted, and it stays docked",
	function()
		local ns, w = dockOpen()
		local D = ns.MapDock
		D.saved.max = true -- as when docked from the full-screen map; the map is windowed now
		local stacks, stack = 0, ns.Stack
		ns.Stack = function(...)
			stacks = stacks + 1
			return stack(...)
		end
		WOW.NextFrame()
		ns.Stack = stack
		T.eq(D.saved and D.saved.max, false, "the shrink noted")
		T.ok(stacks > 0, "that same frame the map placed and the stack raised")
		T.ok(D.Docked() and ns.frame:IsShown(), "still docked, the window open")
		T.eq(D.driver:GetScript("OnUpdate"), D.Tick, "still watched")
	end)

T.test("the window shut while the game opens its map: shut again as it shows, not docked, no watch left", function()
	local w = fakeMap()
	local ns = open(92069)
	local D = ns.MapDock
	T.ok(D.opening, "the game's map on its way")
	ns.Hide()
	T.ok(D.opening and D.opening.cancel, "the open cancelled")
	local docks, dock = 0, D.Dock
	D.Dock = function(...)
		docks = docks + 1
		return dock(...)
	end
	w.deliver()
	WOW.NextFrame()
	WOW.NextFrame()
	D.Dock = dock
	T.eq(D.opening, nil, "the open over")
	T.eq(docks, 0, "a cancelled open never taken, not even for a frame")
	T.eq(D.saved, nil, "not docked")
	T.eq(w:IsShown(), false, "the map shut again")
	T.eq(D.driver:GetScript("OnUpdate"), nil, "no watch left")
end)
