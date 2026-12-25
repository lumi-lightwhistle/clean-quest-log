-- ideas: what was once the player's to switch off (PLAN.md 4.10) and is there for everyone: the row light, the type marks, the
-- frame's gild and the page's edges, the search, the header's buttons. The last switches went 17 Dec 2026 and in round 66
-- (docs/decisions/settings.md).

local function open(sel, db, prep)
	T.MockLog()
	if prep then
		prep()
	end
	T.FakeQuestie()
	local ns = T.Load({ db = db, cdb = { selected = sel or 6184, drawerWant = true } })
	ns.Show()
	WOW.Advance(0.3)
	return ns
end

local function box(ns, region)
	local wl, wt = WOW.AbsRect(ns.frame)
	local l, t, r, b = WOW.AbsRect(region)
	return { x = l - wl, y = wt - t, w = r - l, h = t - b }
end

local function shown(list)
	for _, t in ipairs(list) do
		if not t:IsShown() then
			return false
		end
	end
	return true
end

local function hidden(list)
	for _, t in ipairs(list) do
		if t:IsShown() then
			return false
		end
	end
	return true
end

local rowFor = T.rowFor

local function zoneRow(ns)
	for _, row in ipairs(ns.F.rows) do
		if row:IsShown() and row.data and row.data.kind == "zone" then
			return row
		end
	end
end

local function rgb(region, getter)
	local r, g, b = region[getter or "GetVertexColor"](region)
	return ("%.3f,%.3f,%.3f"):format(r, g, b)
end

----------------------------------------
-- On the window
----------------------------------------
T.test("Row light: the picked quest softly lit in its own colour; brighter words on hover; the page fades",
	function()
		local ns = open(92069)
		local row = rowFor(ns, 92069)
		local qc = ("%.3f,%.3f,%.3f"):format(ns.QuestRGB(row.data.q.level))
		T.ok(row.sel:IsShown(), "the picked quest's light")
		T.eq(rgb(row.title, "GetTextColor"), qc, "its title in its own colour (round 44)")
		T.eq(rgb(row.level, "GetTextColor"), qc, "its level too")
		-- hover: a brighter title; zone names turn white
		local other = rowFor(ns, 3509)
		local oc = { ns.QuestRGB(other.data.q.level) }
		other:GetScript("OnEnter")(other)
		WOW.Advance(0.3) -- the light comes and goes softly (test_list.lua)
		T.eq(rgb(other.title, "GetTextColor"), ("%.3f,%.3f,%.3f"):format(math.min(1, oc[1] * 1.25),
			math.min(1, oc[2] * 1.25), math.min(1, oc[3] * 1.25)), "brighter title")
		other:GetScript("OnLeave")(other)
		WOW.Advance(0.3)
		T.eq(rgb(other.title, "GetTextColor"), ("%.3f,%.3f,%.3f"):format(oc[1], oc[2], oc[3]), "colour back")
		local zone = zoneRow(ns)
		zone:GetScript("OnEnter")(zone)
		WOW.Advance(0.3)
		T.eq(rgb(zone.name, "GetTextColor"), "1.000,1.000,1.000", "zone name white")
		zone:GetScript("OnLeave")(zone)
		ns.OpenSwap()
		WOW.Advance(1)
		ns.SelectQuest(3509)
		T.ok(ns.F.pageFade:IsPlaying(), "the page fades on a new quest")
	end)

T.test("Type icons: a dungeon row has its letter, no icon or word; the page's line its icon and word", function()
	local ns = open(92069)
	local row = rowFor(ns, 92069)
	T.ok(row.level:GetText():find("^%[%d+D%]$"), "the level's D (the instance icon's place)")
	T.eq(row.right:GetText(), "", "no word")
	T.ok(hidden(row.types), "no dungeon icon (the letter replaces it)")
	ns.OpenSwap()
	local B = ns.F.pageBlocks
	T.eq(B.levelKind:GetText(), "Dungeon", "the page's line says so, not which")
	T.ok(B.levelIcon:IsShown() and B.levelIcon:GetAtlas() == "Dungeon", "with the game's swirl")
end)

T.test("always shown: the frame's gild, the page's burn and corner guards, the panes' inner lines", function()
	local ns = open()
	local F = ns.F
	T.ok(shown(F.gild) and F.pageBurn:IsShown() and shown(F.corners), "always shown")
	T.ok(F.pageLine[1]:IsShown() and shown(F.listLine), "inner lines")
	T.eq(F.pageLine[2]:IsShown(), false, "none at the page's foot: the button bar meets the rewards' plate (round 39)")
	T.ok(not F.pageLine[3]:IsShown() and not F.pageLine[4]:IsShown(), "none at the paper's sides: the gold line meets it")
end)

T.test("Search: a glass at the header's left that grows into a field up to the pin; Enter keeps the filter, X clears",
	function()
	local ns = open()
	local F, L, C = ns.F, ns.Layout, ns.C
	local S, gap = L.search, L.listHead.foldGap
	local function gold() -- how strong the field's gold line and glow are
		local lit = F.searchWell:GetChildren()
		return lit:IsShown() and lit:GetAlpha() or 0
	end
	-- shut: the glass, head.ctl square, past the book's ring; All and Ready 3.3 before the pin, no field
	local g, rd, pin = box(ns, F.searchBtn), box(ns, F.ready), box(ns, F.hereSwitch)
	T.near(g.x, L.listHead.tabX, 0.01, "the glass at the header's left")
	T.near(g.w, L.head.ctl, 0.01)
	T.near(rd.x + rd.w, pin.x - gap, 0.01, "All and Ready end before the pin")
	T.ok(not F.searchWell:IsShown() and F.all:IsVisible() and F.ready:IsVisible(), "shut: the tabs, no field")
	-- the glass clicked: the field grows from it, its right end on whole pixels; All and Ready fade where they stand
	F.searchBtn:Click()
	T.ok(ns.SearchOpen() and F.search:HasFocus(), "open, typing")
	T.ok(not F.searchBtn:IsShown(), "the glass gives way to the field")
	T.eq(gold(), 0, "its line bronze yet")
	WOW.Advance(0.06)
	local mid, px = box(ns, F.searchWell), ns.Pixel()
	T.ok(mid.w > g.w and mid.w < pin.x - gap - g.x, "growing")
	T.near(mid.w / px, math.floor(mid.w / px + 0.5), 0.01, "a whole number of pixels wide")
	T.near(mid.x, g.x, 0.01, "only its right end moves")
	T.near(gold(), 1, 0.01, "gold within 60 ms")
	T.ok(F.listTabs:GetAlpha() < 0.3 and F.listTabs:GetAlpha() > 0, "All and Ready fading")
	T.near(box(ns, F.ready).x, rd.x, 0.01, "where they stand")
	WOW.Advance(S.open.dur + 0.05)
	local w = box(ns, F.searchWell)
	T.near(w.x, g.x, 0.01, "the field from the glass")
	T.near(w.x + w.w, pin.x - gap, 0.01, "to the pin's gap")
	T.ok(not F.all:IsVisible() and not F.ready:IsVisible(), "All and Ready gone under it")
	T.ok(F.hereSwitch:IsVisible() and F.sortButton:IsVisible() and F.fold:IsVisible(), "the pin, the sort and the fold button stay")
	-- typing filters and counts; Enter keeps the filter, the gold quiet
	F.search:SetText("azshara")
	T.eq(ns.S.q, "azshara")
	T.ok(F.search.clearButton:IsShown(), "the X")
	local n = 0
	for _, r in ipairs(ns.rows) do
		n = n + (r.kind == "quest" and 1 or 0)
	end
	T.eq(F.searchWell.count:GetText(), n .. "/" .. ns.M.count, "the count: shown of the log")
	T.near((F.searchWell.count:GetTextColor()), C.headSec[1], 0.001)
	F.search:SetText("zzzz")
	T.near((F.searchWell.count:GetTextColor()), C.searchNone[1], 0.001, "red when nothing matches")
	F.search:SetText("azshara")
	WOW.RunScript(F.search, "OnEnterPressed")
	T.ok(not F.search:HasFocus() and ns.SearchOpen(), "Enter: the filter kept, the field stays")
	T.eq(ns.S.q, "azshara")
	T.eq(gold(), 0, "its line bronze")
	T.near((F.search:GetTextColor()), C.searchRest[1], 0.001, "its words too")
	F.search:SetFocus()
	T.eq(gold(), 1, "typing again: gold")
	-- the X: the filter goes at once, the words fade; shut back to the glass, All and Ready back
	F.search.clearButton:Click()
	T.eq(ns.S.q, "", "no filter at once")
	T.ok(not F.searchBtn:IsShown(), "the glass not there under it yet")
	T.ok(F.searchWell.count:IsVisible(), "the count still fading")
	T.eq(F.searchWell.count:GetText(), n .. "/" .. ns.M.count, "as it stood")
	WOW.Advance(0.06)
	T.ok(not F.searchWell.count:IsVisible(), "gone within 50 ms")
	WOW.Advance(S.shut.dur + 0.05)
	T.ok(not ns.SearchOpen() and not F.searchWell:IsShown() and F.searchBtn:IsShown(), "shut to the glass")
	T.ok(F.all:IsVisible() and F.ready:IsVisible() and F.listTabs:GetAlpha() == 1, "All and Ready back")
	-- opened again while still shutting: it goes on from there, and ends open
	F.search:SetFocus()
	WOW.Advance(1)
	F.search:ClearFocus()
	WOW.Advance(S.shut.dur / 2)
	local part = box(ns, F.searchWell).w
	F.search:SetFocus()
	T.near(box(ns, F.searchWell).w, part, px + 0.01, "from where it was")
	WOW.Advance(1)
	T.near(box(ns, F.searchWell).w, w.w, 0.01, "open")
	-- focused and left empty: shuts by itself
	F.search:ClearFocus()
	WOW.Advance(S.shut.dur + 0.05)
	T.ok(not ns.SearchOpen() and F.searchBtn:IsShown(), "left empty: shut")
end)
-- the list's header shows the glass under a field still closing
T.catches("\tns.PlaceSearch()\n\tns.PaintHereSwitch()", "\tF.searchBtn:SetShown(not ns.SearchOpen())\n\tns.PlaceSearch()\n\tns.PaintHereSwitch()")
-- the search field's right end between two pixels as it moves
T.catches("t < T.dur and ns.Whole(from.w + (way.w - from.w) * ns.SwapCurve(t / T.dur)) or way.w", "from.w + (way.w - from.w) * ns.SwapCurve(t / T.dur)")
-- the count and the X gone at once as the search shuts
T.catches("open then -- shutting, they fade as they stood", "true then")

T.test("the header's buttons: a press goes dark with what is in it a pixel lower; the chosen part of All and Ready lit", function()
	local ns = open()
	local F, L = ns.F, ns.Layout
	local function middle(r)
		local b = box(ns, r)
		return b.y + b.h / 2
	end
	for _, b in ipairs({ F.searchBtn, F.hereSwitch, F.sortButton }) do
		local icon = b.glass or b.pin or b.icon
		local rest = middle(icon)
		T.near(rest, middle(b), 0.01, "its icon in its middle")
		WOW.RunScript(b, "OnEnter")
		T.ok(b.lit:IsShown() and not b.dark:IsShown(), "the pointer's light")
		WOW.RunScript(b, "OnMouseDown", "LeftButton")
		T.ok(b.dark:IsShown() and not b.lit:IsShown(), "pressed: dark")
		T.near(middle(icon), rest + L.btnPress, 0.01, "its icon lower")
		WOW.RunScript(b, "OnMouseUp", "LeftButton")
		T.near(middle(icon), rest, 0.01, "back")
		WOW.RunScript(b, "OnMouseDown", "RightButton")
		T.eq(b.dark:IsShown(), b == F.sortButton, "the right button presses only the one it clicks")
		WOW.RunScript(b, "OnLeave")
		T.ok(not b.dark:IsShown() and not b.lit:IsShown(), "neither once the pointer is away")
	end
	local function lit(b, msg)
		local a, c = box(ns, F.listTabs.lit), box(ns, b)
		T.near(a.x, c.x, 0.01, msg)
		T.near(a.w, c.w, 0.01, msg)
	end
	lit(F.all, "All lit")
	local rest = middle(F.ready.label)
	WOW.RunScript(F.ready, "OnMouseDown", "LeftButton")
	T.near(middle(F.ready.label), rest + L.btnPress, 0.01, "its words lower")
	WOW.RunScript(F.ready, "OnMouseUp", "LeftButton")
	F.ready:Click()
	lit(F.ready, "Ready lit at once")
	local a, r, all = box(ns, F.all), box(ns, F.ready), box(ns, F.listTabs)
	T.near(a.x + a.w, r.x, 0.01, "one control in two parts")
	T.near(all.x, a.x, 0.01)
	T.near(all.w, a.w + r.w, 0.01)
end)
-- a pressed header button's icon stays put
T.catches("b.down and -U(L.btnPress) or ", "")
-- the light stays on All with Ready chosen
T.catches(".over = b\n\t\tlit:SetAllPoints(b", ":SetAllPoints(F.all")
