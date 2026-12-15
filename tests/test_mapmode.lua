-- mapmode (MM1, CQL-session-prompts/29-map-mode/BUILD-PLAN.md): the window's one layout (Lumi's mode went 14 Dec
-- 2026). The boxes (the map 701 x 467.33 flush with the frame, the panel 330 with the list over the page and a grip,
-- mirrored), the window as built (title, the map's place, the lock only moving, the side switched live with the
-- top-left kept), the slot's note and our crumbs when the game's map can't come, the grip's drag and reset, the cog's
-- side radios, Blizzard's maximise, the settings saved across a login, and Blizzard's map docked.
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

----------------------------------------
T.test("the boxes: the map, its band, the panel stacked; mirrored", function()
	local ns = T.Load()
	local L = ns.Layout
	local B = L.mmBox
	T.near(L.win.w, 1046.6, TOL, "the window: map, seam, panel and the frame, 6.1 each side")
	T.near(L.mm.head, 28.47, TOL, "both headers 28.47 high: the crumbs' bar flush in the band (was 39.77 and 24.44)")
	T.near(L.win.h, 543.1, TOL, "543.1 high: the lifted headers, the map, the footer")
	T.near(L.win.h, L.mm.height, TOL)
	near(B.map, { x = 6.1, y = L.sec.bot - 467.33, w = 701, h = 467.33 }, "the map flush left, its foot the panes' foot")
	local top = 30.7 - L.mm.lift -- the headers' row lifted to the frame's top bar
	near(B.band, { x = 6.1, y = top, w = 701, h = L.mm.head }, "the crumbs' band")
	T.near(B.band.y, L.head.y, TOL, "level with the list's header: its top")
	T.near(B.band.y + B.band.h, L.head.y + L.head.cap + L.head.line, TOL, "and its foot")
	T.near(L.sec.c1, 708.8, TOL, "C1 between the map and the panel")
	near(L.list, { x = 710.5, y = top + L.mm.head, w = 330 }, "the list at the panel's top")
	T.eq(L.list.h, L.SplitHeight(0.4, L.SplitRoom()), "0.4 of the room")
	T.near(B.grip.y, L.list.y + L.list.h, TOL, "the grip under the list")
	T.near(L.page.y, B.grip.y + L.mm.grip.h, TOL, "the page under the grip")
	T.near(L.page.y + L.page.h, L.strip.y - L.sec.seam, TOL, "down to the strip's seam")
	near(L.page, { x = 710.5, w = 330 }, "the page across the panel")
	T.near(L.ps.contentW, 328 - L.ps.padL - L.ps.padR, TOL, "the page's text width")
	T.near(L.listHead.tabX - L.listHead.x, L.head.pad, TOL, "the glass a pad in: no ring over the panel")
	T.near(L.close.x, 1046.6 - 24 - L.mm.max.shift, TOL, "the close box follows the right edge, shifted in")
	T.near(L.lock.x, 1046.6 - 70.34 - L.mm.max.shift, TOL, "the lock too, left of the maximise button")
	L.SetMapLayout({ side = "left", split = 0.6 })
	B = L.mmBox
	near(L.list, { x = 6.1, w = 330 }, "mirrored: the panel at the left")
	near(B.map, { x = 339.5, w = 701 }, "the map at the right")
	T.near(L.listHead.tabX, 62.11, TOL, "the glass after the book's ring")
	T.eq(L.list.h, L.SplitHeight(0.6, L.SplitRoom()))
	L.SetMapLayout({ side = "right" })
	near(L.list, { x = 710.5, w = 330 }, "back at the right")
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
	T.near(f:GetWidth(), 1046.6, TOL, "the window's width")
	T.near(f:GetHeight(), L.mm.height, TOL)
	T.eq(f.TitleContainer.TitleText:GetText(), "Map & Quest Log", "Blizzard's title")
	T.eq(F.pageHead, nil, "no page header")
	T.eq(F.map, nil, "no drawn map")
	T.ok(F.mmMap:IsShown() and F.mmBand:IsShown() and F.mmGrip:IsShown() and F.maxBtn:IsShown())
	for _, k in ipairs(F.knots) do
		T.eq(k:IsShown(), false, "no title knots")
	end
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
	near(rel(ns, F.mmMap), { x = 339.5, w = 701 }, "the map at the right")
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

T.test("the cog: Layout > Quest log on the left / right; each shuts the menu", function()
	local m = T.FakeMenu()
	local ns = open()
	ns.OpenIdeaMenu(ns.F.cog) -- the old menu, kept (the cog opens the settings window)
	T.eq(m.items[2].text, "Layout", "no Mode radios")
	T.eq(m.Find(m.items, "Lumi's mode"), nil)
	local lay = m.Find(m.items, "Layout").items
	local right, left = m.Find(lay, "Quest log on the right"), m.Find(lay, "Quest log on the left")
	T.eq(left.kind, "radio")
	T.ok(right.isSel(), "right by default")
	T.eq(left.setSel(), MenuResponse.CloseAll)
	T.eq(CleanQuestLogDB.mapSide, "left")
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
	for _, key in ipairs({ "InsetBorderBottomLeft", "InsetBorderBottomRight", "InsetBorderBottom", "InsetBorderLeft",
		"InsetBorderRight" }) do
		w.NavBar[key] = w.NavBar:CreateTexture(nil, "BORDER")
	end
	w.NavBar.bg = w.NavBar:CreateTexture(nil, "BACKGROUND") -- NavBarTemplate's tiled background (no key in the game)
	w.NavBar.overlay = CreateFrame("Frame", nil, w.NavBar)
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
	T.near(w:GetWidth(), 701 + D.IN_L + D.IN_R, TOL, "the canvas 701 wide")
	T.near(w:GetHeight(), 467.33 + D.SPACER + D.IN_B, TOL, "and 467.33 high")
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

T.test("the settings window's scale in combat: the locked map waits, then fits the new scale once combat ends", function()
	local ns, w = dockOpen()
	local D = ns.MapDock
	local before = D.size[1]
	w.IsProtected = function()
		return true
	end
	WOW.EnterCombat()
	ns.SetScale(110)
	T.eq(D.size[1], before, "untouched in combat")
	T.ok(D.stale, "marked for after")
	WOW.NextFrame()
	T.eq(D.size[1], before, "still waiting")
	WOW.LeaveCombat()
	WOW.NextFrame()
	T.ok(not D.stale, "fitted after")
	T.near(w:GetWidth(), D.size[1], 1e-6)
	T.ok(math.abs(D.size[1] - before) > 1, "to the new scale")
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
	T.near(w:GetWidth(), 701 + D.IN_L + D.IN_R + 333, TOL, "the canvas still 701 wide, the panel's gap past it")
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
	T.near(w:GetWidth(), 701 + D.IN_L + D.IN_R, TOL)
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
