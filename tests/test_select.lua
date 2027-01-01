-- select: Up / Down, the picked row revealed, row and header clicks, the wheel, OpenQuest true / false (its zone
-- opened), and the search dropped as the log shuts, a quest opens or Back is taken (22 Dec 2026).
local function open(sel, cdb)
	T.MockLog()
	cdb = cdb or {}
	cdb.selected = sel or 6184
	local ns = T.Load({ db = { sortReady = "mixed" }, cdb = cdb })
	ns.Show()
	return ns
end

-- The quest IDs drawn in the pooled rows, top to bottom, and the row showing a quest.
local function drawn(ns)
	local out = {}
	for _, row in ipairs(ns.F.rows) do
		if row:IsShown() and row.data.kind == "quest" then
			out[#out + 1] = row.data.q.id
		end
	end
	return out
end

local rowFor = T.rowFor

local function zoneRow(ns, zone)
	for _, row in ipairs(ns.F.rows) do
		if row:IsShown() and row.data.kind == "zone" and row.data.zone == zone then
			return row
		end
	end
end

local function visible(ns, id)
	local L = ns.Layout
	for n, r in ipairs(ns.rows) do
		if r.kind == "quest" and r.q.id == id then
			local top = ns.ListKit.tops[n] - ns.S.listPos
			return top >= 0 and top + L.row.h <= L.ls.h
		end
	end
	return false
end

-- The furthest the list scrolls: its last row, the room under it, less what shows.
local function lastPos(ns)
	return ns.ListKit.foot + ns.Layout.listPad.foot - ns.Layout.ls.h
end

T.test("Up and Down step through quest rows, skipping headers, and stop at the ends", function()
	local ns = open(7261)
	ns.MoveSelection(1)
	T.eq(ns.S.sel, 6804, "Alterac Valley's only quest, then Azshara's first (the header is skipped)")
	ns.MoveSelection(1)
	T.eq(ns.S.sel, 6805)
	ns.MoveSelection(-1)
	ns.MoveSelection(-1)
	T.eq(ns.S.sel, 7261)
	ns.MoveSelection(-1)
	T.eq(ns.S.sel, 7261, "stays on the first quest")
	T.eq(ns.cdb.selected, 7261, "the selection is saved per character")
	local last = ns.M.quests[#ns.M.quests].id
	ns.SelectQuest(last)
	ns.MoveSelection(1)
	T.eq(ns.S.sel, last, "stays on the last quest")
end)

T.test("moves keep the selected row in view", function()
	local ns = open(7261)
	T.eq(ns.S.listPos, 0)
	for _ = 1, 40 do
		ns.MoveSelection(1)
		T.ok(visible(ns, ns.S.sel), "the selected row is in view")
		T.ok(rowFor(ns, ns.S.sel) ~= nil, "and drawn")
	end
	T.ok(ns.S.listPos > 0, "the list scrolled")
	T.near(ns.S.listPos, lastPos(ns), 1e-6, "the last quest puts the list at its end")
	for _ = 1, 40 do
		ns.MoveSelection(-1)
		T.ok(visible(ns, ns.S.sel))
	end
	T.eq(ns.S.sel, 7261)
	T.near(ns.S.listPos, 0, 1e-6, "the first quest clear of the top fade: the list at its top, its header with it")
end)

-- A zone's heading is taller than a quest's row and has room over it (round 44 part 4) and under it (23 Dec): the rows are placed by
-- Logic.RowTops, checked here on their own by adding up what is over each. The pool is a ring (C8): a row draws
-- rows[its index], wherever it sits in F.rows.
T.test("the drawn rows each at its place, every one in view drawn; the wheel glides three quest rows and clamps", function()
	local ns = open(7261)
	local L, area, S = ns.Layout, ns.F.list, ns.S
	local function placed(what)
		local by = {}
		for _, row in ipairs(ns.F.rows) do
			if row:IsShown() then
				T.ok(row.data == ns.rows[row.idx], what .. ": a shown row draws rows[its index]")
				by[row.idx] = row
			end
		end
		local _, top = WOW.AbsRect(ns.F.listArea)
		local y, zones = L.listPad.top, 0
		for n, r in ipairs(ns.rows) do
			local zone = r.kind == "zone"
			if zone then
				zones = zones + 1
				y = y + (n == 1 and 0 or ns.rows[n - 1].kind == "zone" and L.zone.above or L.zone.after)
			end
			local h = zone and L.zone.h or L.row.h
			if not zone and n > 1 and ns.rows[n - 1].kind == "zone" then
				y = y + L.zone.below
			end
			local row = by[n]
			if y + h > S.listPos and y < S.listPos + L.ls.h then
				T.ok(row, what .. ": row " .. n .. " in view, drawn")
			end
			if row then
				local _, t, _, b = WOW.AbsRect(row)
				T.near(t, top - ns.U(y - ns.Whole(S.listPos)), 0.001, what .. ": row " .. n .. " at its place")
				T.near(t - b, ns.U(h), 0.001, what .. ": as high as its kind")
			end
			y = y + h
		end
		T.ok(zones > 3, "fixture: headings among them")
	end
	placed("at the top")
	WOW.RunScript(area, "OnMouseWheel", -1)
	WOW.NextFrame()
	WOW.NextFrame()
	T.ok(S.listPos > 0 and S.listPos < 54, "a frame into the glide")
	placed("gliding")
	WOW.Advance(1)
	T.near(S.listPos, 54, 1e-9, "three quest rows")
	placed("a notch down")
	for _ = 1, 50 do
		WOW.RunScript(area, "OnMouseWheel", -1)
		WOW.Advance(0.05)
		placed("on the way")
	end
	WOW.Advance(1)
	T.near(S.listPos, lastPos(ns), 1e-6, "clamped at the end")
	placed("at the end")
	for _ = 1, 50 do
		WOW.RunScript(area, "OnMouseWheel", 1)
	end
	WOW.Advance(1)
	T.eq(S.listPos, 0)
	WOW.RunScript(area, "OnMouseWheel", -1)
	WOW.NextFrame()
	ns.Redraw({ list = "reveal" })
	WOW.Advance(1)
	T.eq(S.listPos, 0, "another move (a reveal) ends the glide")
	T.eq(S.sel, 7261, "the wheel never changes the selection")
end)

-- Seen in game, 27 Dec 2026: between two pixels each icon glided on while its name hopped, one row's before the next's.
T.test("the list moves by whole pixels of the screen, on its way and at rest: no icon leaves its name", function()
	local ns = open(7261)
	local K, px = ns.ListKit, ns.U(ns.Pixel())
	local moved = 0
	local function whole(what)
		for _, row in ipairs(ns.F.rows) do
			if row:IsShown() then
				local _, _, _, _, y = row:GetPoint(1)
				local by = (y + ns.U(K.heldH + K.tops[row.idx])) / px -- how far from its place in a list at its top
				T.near(by, math.floor(by + 0.5), 1e-6, what .. ": row " .. row.idx)
				T.near(by * px, ns.U(ns.S.listPos), px / 2 + 1e-6, what .. ": where the list is, to the nearest pixel")
				moved = math.max(moved, by)
			end
		end
	end
	for i = 1, 12 do
		WOW.RunScript(ns.F.list, "OnMouseWheel", -1)
		WOW.Advance(0.03)
		whole("on its way, " .. i)
	end
	WOW.Advance(1)
	whole("at rest")
	K.SetListPos(40.1)
	whole("dragged")
	T.ok(moved > 100, "fixture: the list moved")
end)
T.catches("local drawn = ns.Whole(pos)", "local drawn = pos")

T.test("the wheel's glide takes 0.2 s, eased out, and notches during it add up (CQT's wheel)", function()
	local ns = open(7261)
	local area = ns.F.list
	WOW.RunScript(area, "OnMouseWheel", -1)
	WOW.Advance(0.1)
	T.near(ns.S.listPos, 54 * (1 - 0.5 ^ 3), 0.01, "half the time: 7/8 of the way (1 - (1 - t)^3)")
	WOW.RunScript(area, "OnMouseWheel", -1)
	WOW.Advance(0.1)
	T.ok(ns.S.listPos < 108, "a new run from where it was to the combined target")
	WOW.Advance(0.1)
	T.near(ns.S.listPos, 108, 1e-9, "two notches: six rows")
end)

T.test("the page and the chain pane glide as the list does: 0.2 s, eased out (the user, 13 Dec 2026)", function()
	T.MockLog()
	T.FakeQuestie()
	WOW.quests[6184].desc = ("A long paragraph.\n\n"):rep(30) -- a page that scrolls
	local ns = T.Load({ cdb = { selected = 4726, drawerWant = true } })
	T.ShowPage(ns)
	WOW.Advance(0.3)
	ns.SelectQuest(6184)
	WOW.Advance(0.3)
	local S = ns.S
	T.eq(S.pageOff, 0)
	WOW.RunScript(ns.F.page, "OnMouseWheel", -1)
	WOW.Advance(0.1)
	local notch = 3 * ns.Type.adv.reading -- three reading lines a notch
	T.near(S.pageOff, notch * (1 - 0.5 ^ 3), 0.01, "the page: half the time, 7/8 of the way")
	WOW.Advance(0.1)
	T.near(S.pageOff, notch, 1e-9, "the page: at rest after 0.2 s")
	ns.SelectQuest(3509) -- the long chain overflows the drawer with its finished steps slid out, here scrolled to its end
	WOW.Advance(0.3)
	ns.TurnChainFold()
	WOW.Advance(0.3)
	ns.ScrollDrawer(10000)
	local hi = math.max(0, ns.DrawerKit.StepsView.total - ns.DrawerKit.ChainAreaH())
	T.ok(hi > 0, "the chain scrolls")
	local off0 = S.panel.off
	T.ok(off0 > 0, "scrolled down")
	local step = math.min(62, off0)
	WOW.RunScript(ns.F.drawerBody, "OnMouseWheel", 1)
	WOW.Advance(0.1)
	T.near(S.panel.off, off0 - step * (1 - 0.5 ^ 3), 0.01, "the chain: half the time, 7/8 of the way")
	WOW.Advance(0.1)
	T.near(S.panel.off, off0 - step, 1e-6, "the chain: at rest after 0.2 s")
end)

T.test("the thumb drags: the list follows the pointer directly, clamped; the drag ends a glide", function()
	local ns = open(7261)
	local F, S = ns.F, ns.S
	local grip = F.listGrip
	T.ok(grip:IsShown() and grip:IsMouseEnabled(), "a grip that takes the mouse under the thumb")
	T.ok(F.listThumb.grip == grip, "laid over the thumb")
	T.eq(grip:GetFrameLevel(), F.listArea:GetFrameLevel() + 4, "above the rows (area + 1)")
	local H = ns.Layout.ls.h
	local total = lastPos(ns) + H
	local top, run = ns.ListKit.Track() -- the bar's own, shorter than the pane
	T.ok(run < H, "room over and under it")
	local th = ns.BarLength(run, H / total)
	local scale = F.listArea:GetEffectiveScale()
	local function pointer(units)
		WOW.cursorY = 1000 - ns.U(units) * scale
	end
	-- a glide under way, then the drag
	WOW.RunScript(ns.F.list, "OnMouseWheel", -1)
	WOW.NextFrame()
	local at = S.listPos
	pointer(0)
	WOW.RunScript(grip, "OnMouseDown", "LeftButton")
	WOW.Advance(0.3)
	T.near(S.listPos, at, 0.001, "the drag holds the list: the glide is over")
	pointer(10)
	WOW.NextFrame()
	T.near(S.listPos, at + 10 * (total - H) / (run - th), 0.001, "10 down the track")
	T.near(grip:GetTop(), F.listArea:GetTop() - ns.U(top + 10 + at / (total - H) * (run - th)), 0.001,
		"the thumb stays under the pointer")
	pointer(10000)
	WOW.NextFrame()
	T.near(S.listPos, total - H, 1e-6, "clamped at the end")
	pointer(-10000)
	WOW.NextFrame()
	T.eq(S.listPos, 0, "and at the top")
	WOW.RunScript(grip, "OnMouseUp", "LeftButton")
	pointer(50)
	WOW.NextFrame()
	T.eq(S.listPos, 0, "released: the pointer no longer moves it")
	T.eq(S.sel, 7261, "the drag never changes the selection")
end)
-- a drag that takes the bar's track for the pane's height
T.catches("visibleH(), maxPos(), run", "visibleH(), maxPos()")

T.test("the list's thumb: slim, dim, and bright while the pointer is on the list or the thumb is dragged (as the page's)", function()
	local ns = open(7261)
	local F = ns.F
	T.ok(F.listThumb:IsShown(), "a thumb: the list overflows")
	local L = ns.Layout
	local tl, _, tr = WOW.AbsRect(F.listThumb)
	T.near((tr - tl) / L.k, L.lbar.w, 0.01, "slim: as wide as the page's bar")
	T.near((select(3, WOW.AbsRect(F.list)) - tr) / L.k, L.thumb.r, 0.01, "its own room to the list's side")
	local rowR = select(3, WOW.AbsRect(F.rows[1]))
	T.near((tl - rowR) / L.k, L.thumb.w - L.thumb.r - L.lbar.w, 0.01, "in the lane the rows leave")
	T.ok((tl - rowR) / L.k > L.lbar.gap - 0.01, "its grip never over them")
	-- the grip's wider hit rect (SetHitRectInsets: -lbar.gap toward the rows, -lbar.hit outside) is in the golden trees
	WOW.Advance(0.1)
	local dim = L.barFade.dim
	T.eq(F.listThumb:GetAlpha(), dim, "there, dim, with the pointer elsewhere")
	T.ok(F.listGrip:IsShown() and F.listGrip:IsMouseEnabled(), "its grip still takes a drag")
	WOW.mouseOver[F.list] = true
	WOW.Advance(1)
	T.eq(F.listThumb:GetAlpha(), 1, "bright with the pointer on the list")
	WOW.mouseOver[F.list] = nil
	WOW.Advance(1)
	T.eq(F.listThumb:GetAlpha(), dim, "dim again when it leaves")
	WOW.RunScript(F.listGrip, "OnMouseDown", "LeftButton")
	WOW.Advance(1)
	T.eq(F.listThumb:GetAlpha(), 1, "kept while dragged")
	WOW.RunScript(F.listGrip, "OnMouseUp", "LeftButton")
	WOW.Advance(1)
	T.eq(F.listThumb:GetAlpha(), dim, "dim when the drag ends off the list")
	-- the log shut under the pointer, and opened again with it elsewhere
	WOW.mouseOver[F.list] = true
	WOW.Advance(1.02)
	ns.Hide()
	WOW.mouseOver[F.list] = nil
	ns.Show()
	WOW.NextFrame()
	T.eq(F.listThumb:GetAlpha(), dim, "not bright for a moment as the log opens")
end)
-- a scroll bar still bright for a moment as its pane comes back
T.catches("acc = first and HOVER_EVERY or acc + dt", "acc = acc + dt")
-- the list's bar against the frame
T.catches("contentH(), H, L.thumb.r,", "contentH(), H, 0,")

T.test("a quest row click selects it; a header click shuts and opens its zone for this character", function()
	local ns = open(6184)
	rowFor(ns, 6804):Click()
	T.eq(ns.S.sel, 6804)
	ns.SwapBack()
	T.ok(rowFor(ns, 6804).sel:IsShown(), "the selection band on the clicked row")
	T.ok(not rowFor(ns, 6805).sel:IsShown(), "and on no other")
	zoneRow(ns, "Azshara"):Click()
	T.eq(ns.cdb.closed["Azshara"], true)
	T.eq(rowFor(ns, 6805), nil, "Azshara's quests are gone")
	T.eq(zoneRow(ns, "Azshara").data.count, 3, "the header keeps its count")
	T.eq(ns.S.sel, 6804, "a shut zone keeps the selection")
	zoneRow(ns, "Azshara"):Click()
	T.eq(ns.cdb.closed["Azshara"], nil)
	T.ok(rowFor(ns, 6805) ~= nil)
end)

T.test("OpenQuest: false for a quest not in the log (or no number), true and shown for one in it", function()
	local ns = open(6184)
	ns.Hide()
	T.eq(ns.OpenQuest(123456), false)
	T.eq(ns.OpenQuest("nope"), false)
	T.eq(ns.OpenQuest(nil), false)
	T.ok(not ns.frame:IsShown(), "a refused quest leaves the window shut")
	T.eq(ns.OpenQuest(4866), true)
	T.ok(ns.frame:IsShown())
	T.eq(ns.S.sel, 4866)
	ns.SwapBack()
	T.ok(visible(ns, 4866), "revealed")
	T.eq(ns.OpenQuest("4729"), true, "a numeric string works")
	T.eq(ns.S.sel, 4729)
	T.eq(_G.CleanQuestLog.OpenQuest(6184), true, "the public entry point")
	T.eq(ns.S.sel, 6184)
end)

T.test("OpenQuest from a shut window: the quest picked first, so the window's first draw is its (one page draw)", function()
	local ns = open(6184)
	ns.Hide()
	local pages, render = {}, ns.RenderPage
	ns.RenderPage = function(...)
		pages[#pages + 1] = ns.S.sel
		return render(...)
	end
	local lists, list = 0, ns.RenderList
	ns.RenderList = function(...)
		lists = lists + 1
		return list(...)
	end
	T.eq(ns.OpenQuest(4866), true)
	T.eq(lists, 0, "nor the list, under the page")
	ns.RenderPage = render
	T.eq(ns.Snapshot.Details.current, 4866)
	T.eq(table.concat(pages, " "), "4866", "one draw, of the quest asked for")
	ns.SwapBack()
	T.ok(visible(ns, 4866), "its row revealed")
end)
-- OpenQuest shows a shut window before the pick: the last quest drawn first
T.catches("ns.RevealZone(ns.M.byId", "ns.Show()\n\tns.RevealZone(ns.M.byId")

T.test("OpenQuest on a quest the game has but the list leaves out (hidden): false, the window stays shut", function()
	local ns = open(6184)
	ns.Hide()
	WOW.quests[4866].hidden = true
	WOW.Fire("QUEST_LOG_UPDATE")
	T.ok(C_QuestLog.IsOnQuest(4866), "the game says it is on the quest")
	T.eq(ns.OpenQuest(4866), false)
	T.ok(not ns.frame:IsShown(), "no other quest shown in its place")
	T.eq(ns.S.sel, 6184, "the selection kept")
end)

T.test("OpenQuest opens a zone the player shut and reveals the row", function()
	local ns = open(7261, { closed = { ["Blackrock Spire"] = true } })
	T.eq(rowFor(ns, 4866), nil)
	T.eq(ns.OpenQuest(4866), true)
	T.eq(ns.cdb.closed["Blackrock Spire"], nil, "the zone is open again")
	ns.SwapBack()
	T.ok(rowFor(ns, 4866) ~= nil and visible(ns, 4866))
	T.ok(rowFor(ns, 4866).sel:IsShown())
end)

-- A search as the user makes one: the glass clicked, typed, Enter (resting) unless `typing`; the well full open.
local function search(ns, text, typing)
	local F = ns.F
	F.searchBtn:Click()
	F.search:SetText(text)
	if not typing then
		WOW.RunScript(F.search, "OnEnterPressed")
	end
	WOW.Advance(ns.Layout.search.open.dur + 0.05)
	T.eq(ns.S.q, text:lower(), "searching")
	T.ok(ns.SearchOpen() and F.searchWell:IsShown(), "in the well")
end

-- No search left, in the list or the header: every quest listed (as it opens: a shut log isn't drawn), the plain header with its
-- glass, nothing moving.
local function noSearch(ns, what)
	local S, F = ns.S, ns.F
	T.eq(S.q .. S.qRaw, "", what .. ": no filter")
	T.eq(next(S.qShut), nil, what .. ": no zone shut for it")
	T.eq(F.search:GetText(), "", what .. ": the box empty")
	T.ok(not F.search:HasFocus(), what .. ": not typing")
	T.ok(not ns.SearchOpen() and not F.searchWell:IsShown(), what .. ": the well gone")
	T.eq(F.searchBtn._shown, true, what .. ": the glass back")
	T.ok(F.listTabs._shown and F.listTabs:GetAlpha() == 1, what .. ": All and Ready back")
	T.ok(not F.search.clearButton._shown and not F.searchWell.count._shown, what .. ": no X, no count")
	if not ns.frame:IsShown() then
		return
	end
	ns.DrawUnseen(true) -- (under the page)
	local n, all = 0, 0
	for _, r in ipairs(ns.rows) do
		n = n + (r.kind == "quest" and 1 or 0)
	end
	for _, q in ipairs(ns.M.quests) do
		all = all + (ns.cdb.closed[q.zone] and 0 or 1)
	end
	T.eq(n, all, what .. ": every quest listed, but a folded zone's")
end

T.test("shutting the log drops the search, by every route", function()
	local ns = open(6184)
	local routes = {
		{ "L", function() WOW.PressKey("L") end },
		{ "Esc", function() WOW.PressEscape() end },
		{ "the X", function() ns.F.close:Click() end },
		{ "/cql", function() SlashCmdList.CLEANQUESTLOG("") end },
		{ "Alt+Z", function() UIParent:Hide() UIParent:Show() end },
	}
	for _, r in ipairs(routes) do
		for _, typing in ipairs({ false, true }) do
			ns.Show()
			ns.SetFilter("ready")
			ns.SetFilter("all")
			search(ns, "azshara", typing)
			ns.ToggleAll() -- a zone shut for the search
			r[2]()
			T.ok(not ns.frame:IsShown(), r[1] .. ": shut")
			noSearch(ns, r[1])
			ns.Show()
			noSearch(ns, r[1] .. ", open again")
			T.ok(visible(ns, 6184), "the selected quest in view")
		end
	end
end)
-- the log shut keeps its search
T.catches('try("search dropped", ns.DropSearch)', "-- search kept")

T.test("a well still closing as the log shuts is put at its end: nothing moves on the next open", function()
	local ns = open(6184)
	search(ns, "azshara")
	ns.F.search.clearButton:Click()
	WOW.Advance(ns.Layout.search.shut.dur / 4)
	T.ok(ns.F.searchWell:IsShown(), "still closing")
	ns.Hide()
	noSearch(ns, "shut mid-close")
end)
-- a well still closing as the log shuts stays part open
T.catches("\tmoving:Stop()\n\tatRest()\n\ttoGlass()\n", "")

T.test("a quest opened from a search: the row clicked opens, the search goes with the list out of sight", function()
	for _, motion in ipairs({ "slide", "fade", "instant" }) do
		local ns = open(7261, { closed = { Azshara = true } })
		ns.KeepSettings({ swapMotion = motion })
		WOW.Advance(0.2)
		search(ns, "azshara")
		local row = rowFor(ns, 6804)
		row:Click()
		T.eq(ns.S.sel, 6804, "the clicked row's quest, not the one the full list has there")
		T.ok(ns.SwapOpen(), "its page")
		if motion ~= "instant" then
			T.eq(row.data.q.id, 6804, "the rows stay as clicked while the list leaves")
			T.ok(ns.F.searchWell:IsShown(), "and the header as it stood")
			WOW.Advance(1)
		end
		T.eq(ns.SwapMoving(), nil)
		noSearch(ns, motion .. ": opened")
		T.eq(ns.S.sel, 6804, "still its page")
		T.eq(ns.cdb.closed.Azshara, true, "a folded zone stays folded")
		ns.SwapBack()
		WOW.Advance(1)
		noSearch(ns, motion .. ": back")
	end
end)
-- a quest opened with the motion keeps the search
T.catches('ns.Try("search dropped", ns.DropSearch)', "-- search kept")
-- a quest opened at once keeps the search
T.catches("if not ns.SwapMoving() then\n\t\tns.DropSearch()\n", "if not ns.SwapMoving() then\n")
-- the search dropped before the pick: the row under the click is another quest's
T.catches("ns.PickQuest(r.q.id)", "ns.DropSearch()\n\t\tns.PickQuest(row.data.q.id)")

T.test("Back as the page still comes: the whole list, the opened quest in view", function()
	local ns = open(7261)
	WOW.Advance(0.2)
	search(ns, "flint")
	rowFor(ns, 6184):Click()
	WOW.Advance(0.05)
	T.eq(ns.SwapMoving(), "page")
	ns.SwapBack()
	noSearch(ns, "back mid-motion")
	WOW.Advance(1)
	noSearch(ns, "settled")
	T.ok(visible(ns, 6184), "the quest just left in view")
end)
-- Back as the page still comes keeps the search
T.catches("ns.DropSearch() -- one", "-- one")

T.test("Up and Down in a search: the next match, then the search goes", function()
	local ns = open(7261)
	search(ns, "azshara")
	ns.SetFilter("all")
	ns.MoveSelection(1)
	T.eq(ns.S.sel, 6804, "the search's first quest")
	WOW.Advance(1)
	noSearch(ns, "Down")
	T.ok(visible(ns, 6804), "the quest in view")
end)
-- Up / Down keeps the search
T.catches("\t\t\tns.CloseSearch()\n\t\tend)", "\t\tend)")

T.test("OpenQuest drops a search, whether it hides the quest or shows it", function()
	local ns = open(7261, { closed = { ["Western Plaguelands"] = true } })
	for _, text in ipairs({ "azshara", "Flint" }) do
		ns.SwapBack()
		WOW.Advance(1)
		search(ns, text)
		T.eq(ns.OpenQuest(6184), true)
		T.eq(ns.S.sel, 6184)
		WOW.Advance(1)
		noSearch(ns, text)
		T.eq(ns.cdb.closed["Western Plaguelands"], nil, "its zone open, as without a search")
		T.ok(rowFor(ns, 6184) ~= nil and visible(ns, 6184), "its row in view")
	end
end)

T.test("OpenQuest on a quest under a header the game has collapsed", function()
	local ns = open(7261)
	WOW.Collapse("Blackrock Spire", true)
	WOW.Fire("QUEST_LOG_UPDATE")
	WOW.RunTimers()
	T.ok(ns.M.byId[4866] ~= nil, "still in our model")
	T.eq(ns.OpenQuest(4866), true)
	T.ok(rowFor(ns, 4866) ~= nil and visible(ns, 4866))
end)

T.test("search: the list goes to the top; clearing it reveals the selection", function()
	local ns = open(7261)
	ns.SelectQuest(5082)
	T.ok(ns.S.listPos > 0)
	ns.F.search:SetText("the")
	T.eq(ns.S.listPos, 0, "a search starts at the top")
	ns.F.search:SetText("")
	T.ok(visible(ns, 5082), "no search: the selected row is revealed")
	T.eq(#drawn(ns) > 0, true)
end)

T.test("draw order: every row and the thumb's area sit above the list art after ApplyLevels", function()
	local ns = open(6184)
	ns.ApplyLevels()
	local art = ns.F.listHolder:GetFrameLevel()
	T.ok(ns.F.listArea:GetFrameLevel() > art, "the scroll area above the art's frame")
	for _, row in ipairs(ns.F.rows) do
		T.ok(row:GetFrameLevel() > art, "each row above the art's frame")
	end
	T.ok(ns.F.pageContent:GetFrameLevel() > ns.F.page:GetFrameLevel(), "the page text above the parchment")
end)

T.test("the list header's tabs: Ready selects the first ready quest when the selected one isn't; All shows all again",
	function()
		local ns = open(6184)
		local M, F = ns.M, ns.F
		local notReady
		for _, q in ipairs(M.quests) do
			notReady = notReady or (not q.ready and q.id)
		end
		ns.SelectQuest(notReady)
		T.ok(F.all.on and not F.ready.on, "All chosen")
		T.eq(F.all.count:GetText(), M.count .. "/" .. M.max)
		T.eq(F.ready.count:GetText(), tostring(M.readyN))
		F.ready:Click()
		T.eq(ns.S.flt, "ready")
		T.ok(F.ready.on and not F.all.on, "Ready chosen")
		local first
		for _, z in ipairs(M.zones) do
			for _, q in ipairs(M.byZone[z]) do
				first = first or (q.ready and q.id)
			end
		end
		T.eq(ns.S.sel, first, "the first ready quest in log order")
		for _, id in ipairs(drawn(ns)) do
			T.ok(M.byId[id].ready, "only ready rows")
		end
		T.ok(rowFor(ns, first), "and it shows")
		-- a ready quest picked under Ready stays picked when going back to All
		F.all:Click()
		T.eq(ns.S.flt, "all")
		T.eq(ns.S.sel, first)
		local notReady = false
		for _, r in ipairs(ns.rows) do
			notReady = notReady or (r.kind == "quest" and not r.q.ready)
		end
		T.ok(notReady, "all rows back")
		-- the selected quest already ready: Ready keeps it
		F.ready:Click()
		T.eq(ns.S.sel, first)
	end)

T.test("the list header's row: the search glass, then All and Ready, the zone switch, the sort button, the fold button at the right end", function()
	local ns = open(6184)
	local F, L = ns.F, ns.Layout
	local function x0(r)
		local wl = WOW.AbsRect(ns.frame)
		local l, _, r2 = WOW.AbsRect(r)
		return l - wl, r2 - wl
	end
	local a0, a1 = x0(F.all)
	local r0, r1 = x0(F.ready)
	local s0, s1 = x0(F.searchBtn)
	local f0, f1 = x0(F.fold)
	T.near(s0, L.listHead.tabX, 1e-6, "the glass first, past the book's ring")
	T.near(s1 - s0, L.head.ctl, 1e-6)
	T.ok(a0 > s1, "All right of the glass")
	T.near(r0, a1, 1e-6, "Ready joined to it")
	local w0, w1 = x0(F.hereSwitch)
	T.near(w0, r1 + L.listHead.foldGap, 1e-6, "your zone first's switch 3.3 after Ready (rounds 41, 60)")
	local o0, o1 = x0(F.sortButton)
	T.near(o0, w1 + L.listHead.foldGap, 1e-6, "the sort button 3.3 after it (round 54)")
	T.near(o1, f0 - L.listHead.foldGap, 1e-6, "and 3.3 before the fold button")
	-- under the close box (Map mode, map left): sharing its right edge; as big and drawn as the others (the user, 23 Dec 2026)
	local X = L.close
	T.near(f1, X.x + X.w, 1e-6, "the fold button's right edge is the close box's")
	T.near(f1 - f0, o1 - o0, 1e-6, "as big as the sort button")
	T.ok(F.fold.well and F.fold.lights and not F.fold.lights[1]:IsShown(), "in its dark well, not lit")
	T.near(F.fold.glyph._calls.SetDesaturation[1], L.here.btn.off.grey, 1e-6, "its sign greyed as an unlit one's")
	-- the fold button: minus while every zone is open, plus once one is shut; its tip follows, under the mouse too
	T.eq(F.fold.glyph:GetTexture(), ns.MEDIA .. "GlyphMinus")
	F.fold:GetScript("OnEnter")(F.fold)
	T.eq(WOW.tooltip.lines[1].text, "Collapse all")
	T.eq(F.fold.glyph._calls.SetDesaturation[1], 0, "gold under the pointer")
	F.fold:Click()
	T.eq(F.fold.glyph:GetTexture(), ns.MEDIA .. "GlyphPlus", "all shut: it opens them")
	T.ok(GameTooltip:IsOwned(F.fold), "the tip stays")
	T.eq(WOW.tooltip.lines[1].text, "Expand all", "and says what a click does now")
	F.fold:Click()
	T.eq(F.fold.glyph:GetTexture(), ns.MEDIA .. "GlyphMinus")
	T.eq(WOW.tooltip.lines[1].text, "Collapse all")
	F.fold:GetScript("OnLeave")(F.fold)
end)
-- the fold button lit as if it were on
T.catches("if A.PaintSquare(b, false, fresh) then\n\t\tA.PaintIcon(b, b.glyph)",
	"if A.PaintSquare(b, true, fresh) then\n\t\tA.PaintIcon(b, b.glyph)")

----------------------------------------
-- The row menu (right-click), the chat-link click and the shift-click (the game's quest log's own clicks)
----------------------------------------
-- A MenuUtil stand-in that records the items (Blizzard_Menu's root description; SetEnabled on the proxy).
local function fakeMenu()
	local log = { opened = 0 }
	MenuUtil = { CreateContextMenu = function(owner, gen)
		log.opened = log.opened + 1
		log.owner = owner
		local items, root = {}, {}
		local function add(it)
			items[#items + 1] = it
			return { SetEnabled = function(_, e)
				it.enabled = e
			end }
		end
		function root:CreateTitle(text)
			return add({ text = text })
		end
		function root:CreateDivider()
			return add({ divider = true })
		end
		function root:CreateButton(text, fn)
			return add({ text = text, fn = fn })
		end
		gen(owner, root)
		log.items = items
	end }
	return log
end

local function shape(log)
	local out = {}
	for _, it in ipairs(log.items) do
		out[#out + 1] = it.divider and "--" or (it.text .. (it.enabled == false and " (off)" or ""))
	end
	return table.concat(out, " | ")
end

local function pick(log, text)
	for _, it in ipairs(log.items) do
		if it.text == text then
			return it.fn()
		end
	end
	error("no menu item " .. text)
end

T.test("right-click on a quest row: the game's menu for that quest; Track flips; Abandon opens our popup", function()
	local log = fakeMenu()
	local ns = open(6184)
	local q = ns.M.quests[2]
	local row = rowFor(ns, q.id)
	WOW.RunScript(row, "OnClick", "RightButton")
	T.eq(log.opened, 1)
	T.eq(log.owner, row)
	T.eq(ns.S.sel, 6184, "a right-click doesn't select")
	local track = ns.IsTracked(q.id) and "Untrack" or "Track"
	T.eq(shape(log), q.title .. " | " .. track .. " | Focus | Share quest (off) | Abandon | Link in chat | -- | Show on map (off)"
		.. " | -- | Collapse this zone", "solo: Share greyed; no Questie: no map")
	pick(log, track)
	T.eq(ns.IsTracked(q.id), track == "Track")
	WOW.RunScript(row, "OnClick", "RightButton")
	T.ok(shape(log):find(track == "Track" and "| Untrack |" or "| Track |", 1, true), "the label follows")
	pick(log, "Abandon")
	T.eq(ns.S.sel, q.id, "Abandon selects the quest it names")
	T.eq(ns.Abandon.id, q.id)
	T.ok(ns.F.popup:IsShown(), "our own popup")
	ns.Abandon.Close()
	WOW.RunScript(rowFor(ns, q.id), "OnClick", "RightButton")
	pick(log, "Collapse this zone")
	T.eq(rowFor(ns, q.id), nil, "its zone shut")
	T.eq(ns.cdb.closed[q.zone], true)
end)

T.test("Track at the game's watch limit: nothing added and the game's own red line", function()
	local ns = open(6184)
	WOW.watches = {}
	Constants.QuestWatchConsts.MAX_QUEST_WATCHES = 0
	ns.F.track:Click()
	T.eq(ns.IsTracked(6184), false)
	T.same(WOW.redLines, { { OBJECTIVES_WATCH_TOO_MANY, 1, 0.1, 0.1 } }, "as the game's own log says it")
	Constants.QuestWatchConsts.MAX_QUEST_WATCHES = 1
	ns.F.track:Click()
	T.eq(ns.IsTracked(6184), true, "under the limit it tracks")
	T.eq(#WOW.redLines, 1, "and says nothing")
end)
-- one quest past the game's limit
T.catches("GetNumQuestWatches() >= ", "GetNumQuestWatches() > ")

T.test("right-click on a zone header: this zone, then Collapse all / Expand all (greyed when nothing to do)", function()
	local log = fakeMenu()
	local ns = open(6184)
	ns.SelectQuest(ns.M.quests[1].id) -- the list's top in view (Map mode's list is short)
	local z = ns.M.quests[1].zone
	WOW.RunScript(zoneRow(ns, z), "OnClick", "RightButton")
	T.eq(shape(log), z .. " | Collapse | Track all | Untrack all (off) | -- | Collapse all | Expand all (off)")
	pick(log, "Collapse")
	T.eq(ns.cdb.closed[z], true)
	WOW.RunScript(zoneRow(ns, z), "OnClick", "RightButton")
	T.eq(shape(log), z .. " | Expand | Track all | Untrack all (off) | -- | Collapse all | Expand all", "some shut: both")
	pick(log, "Collapse all")
	for _, r in ipairs(ns.rows) do
		T.ok(r.kind ~= "zone" or not r.open, "every zone shut, the one shut before too")
	end
	WOW.RunScript(zoneRow(ns, z), "OnClick", "RightButton")
	T.eq(shape(log), z .. " | Expand | Track all | Untrack all (off) | -- | Collapse all (off) | Expand all")
	pick(log, "Expand all")
	for _, r in ipairs(ns.rows) do
		T.ok(r.kind ~= "zone" or r.open, "every zone open")
	end
end)

T.test("no Questie: Show on map where the quest's heading is a zone; no chain offered", function()
	local log = fakeMenu()
	local ns = open(6184)
	local q = ns.M.quests[2]
	ns.HeadPlace = function()
		return { ui = 1422 }
	end
	WOW.RunScript(rowFor(ns, q.id), "OnClick", "RightButton")
	T.ok(shape(log):find("| Show on map | -- | Collapse this zone", 1, true), shape(log))
end)
-- Show on map off without Questie
T.catches("ready or ns.PlaceReady() and (ns.HeadPlace(q.zone) or {}).ui ~= nil", "ready")

T.test("Show on map selects the quest; Show quest chain also opens its chain", function()
	local log = fakeMenu()
	T.MockLog()
	T.FakeQuestie()
	local ns = T.Load({ db = { autoChain = false }, cdb = { selected = 6184, drawerWant = false } })
	ns.Show()
	ns.SelectQuest(6184)
	ns.S.listPos = 0 -- the list's top (Map mode's list is short)
	ns.RenderList()
	local id
	for _, row in ipairs(ns.F.rows) do
		local q = row:IsShown() and row.data.kind == "quest" and row.data.q
		if not id and q and q.id ~= 6184 and ns.Questie.HasChain(q.id) then
			id = q.id
		end
	end
	T.ok(id, "a chained quest's row in view")
	WOW.RunScript(rowFor(ns, id), "OnClick", "RightButton")
	T.ok(shape(log):find("| Show on map | Show quest chain |", 1, true), "Questie ready, a chain: both")
	pick(log, "Show on map")
	T.eq(ns.S.sel, id)
	T.eq(ns.S.want, false, "the chain's wish untouched")
	WOW.RunScript(rowFor(ns, id), "OnClick", "RightButton")
	pick(log, "Show quest chain")
	T.eq(ns.S.want, true, "the chain wished open")
	T.ok(ns.DrawerIsOpen(), "the drawer over the map")
end)

T.test("Link in chat; the chat-link click links with the chat box open; a shift-click only tracks", function()
	local log = fakeMenu()
	local ns = open(6184)
	local id = ns.M.quests[2].id
	local box, put, opened
	GetQuestLink = function(q)
		return "[link " .. q .. "]"
	end
	ChatFrameUtil = {
		GetActiveWindow = function()
			return box
		end,
		InsertLink = function(text)
			put = text
			return true
		end,
		OpenChat = function(text)
			opened = text
		end,
	}
	WOW.RunScript(rowFor(ns, id), "OnClick", "RightButton")
	pick(log, "Link in chat")
	T.eq(opened, "[link " .. id .. "]", "no chat box open: a new one opened with the link")
	box = {}
	T.eq(ns.LinkQuest(id), true)
	T.eq(put, "[link " .. id .. "]", "a chat box open: into it")
	put = nil
	local modified = IsModifiedClick
	IsModifiedClick = function(k)
		return k == "CHATLINK"
	end
	WOW.RunScript(rowFor(ns, id), "OnClick", "LeftButton")
	T.eq(put, "[link " .. id .. "]", "the chat-link click links")
	T.eq(ns.S.sel, 6184, "and doesn't select")
	box = nil
	IsModifiedClick = modified
	local shift = IsShiftKeyDown
	IsShiftKeyDown = function()
		return true
	end
	WOW.watches = {}
	WOW.RunScript(rowFor(ns, id), "OnClick", "LeftButton")
	T.eq(ns.IsTracked(id), true, "shift-click tracks")
	T.eq(ns.S.sel, 6184, "and doesn't select (Forever's Blizzard log)")
	IsShiftKeyDown = shift
	IsModifiedClick = function(k)
		return k == "QUESTWATCHTOGGLE"
	end
	WOW.RunScript(rowFor(ns, id), "OnClick", "LeftButton")
	T.eq(ns.IsTracked(id), false, "the game's quest-watch click (rebindable) untracks")
end)

T.test("Share quest in a quest row's menu shares that row's quest, not the selected one; greyed in combat", function()
	local log = fakeMenu()
	local ns = open(6184)
	local id = ns.M.quests[2].id
	WOW.quests[id].pushable = true
	WOW.inGroup = true
	WOW.RunScript(rowFor(ns, id), "OnClick", "RightButton")
	T.ok(shape(log):find("| Share quest |", 1, true), "in a group, a quest that can be shared: Share on")
	pick(log, "Share quest")
	T.eq(WOW.shared, id, "the row's quest shared")
	T.eq(ns.S.sel, 6184, "the selection kept")
	WOW.lockdown = true
	WOW.RunScript(rowFor(ns, id), "OnClick", "RightButton")
	T.ok(shape(log):find("| Share quest (off) |", 1, true), "in combat: greyed")
	WOW.lockdown = false
end)
-- Share quest in a row's menu shares the selected quest, not the row's
T.catches("QuestUtil.ShareQuest, id", "QuestUtil.ShareQuest, ns.S.sel")
