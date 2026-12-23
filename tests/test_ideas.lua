-- ideas: the switches (PLAN.md 4.10, without the mock's Drop shadow, which the user had removed, and without Tidy
-- toolbar and Ready badge, gone with the toolbar and the badge in build 1, Wax seal, gone with the drawer's tab in
-- build 2, End caps and Shimmer, gone with the old XP bar in the cleanup, Spark, dropped with the XP bar's new look,
-- 14 Dec 2026, Title knots, which Map mode's plain title never drew, 16 Dec 2026, and 11 more in the settings review,
-- 17 Dec 2026, docs/decisions/settings.md: Drop cap is the one left). Drop cap on by default; the settings window's
-- rows, each saved and redrawn at once (the cog's old menu went 16 Dec 2026), and Reset to defaults; a switch
-- re-applies only what it touches; and what the retired ideas drew is always on (index.html 234-328).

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
T.test("the ideas: Drop cap alone, on by default; a bad saved value falls back to on; retired ones dropped",
	function()
		local ns = open(6184, { ideas = { dropcap = "yes", search = false, spark = false, gone = false } })
		local got = {}
		for _, idea in ipairs(ns.IDEAS) do
			got[#got + 1] = idea.key .. ":" .. idea.group .. ":" .. idea.label
			T.ok(ns.IDEA_APPLY[idea.key], "an applier for " .. idea.key)
		end
		T.eq(table.concat(got, " | "), "dropcap:in:Drop cap")
		T.eq(ns.IDEA_APPLY.spark, nil, "a saved switch for the dropped spark is ignored")
		T.eq(CleanQuestLogDB.ideas.dropcap, true, "a saved non-boolean falls back to on")
		T.eq(CleanQuestLogDB.ideas.search, nil, "a retired idea's saved switch dropped")
		T.eq(CleanQuestLogDB.schema, 2)
		ns = open(6184, { ideas = { dropcap = false } })
		T.eq(ns.Idea("dropcap"), false, "a saved false stays")
	end)

----------------------------------------
-- The settings window's rows (UI/Options/; the cog opens it), driven as the user does (tests/harness.lua's
-- T.Setting and T.Choice): each saved, and its part of the log redrawn at once.
T.test("the settings window's rows: saved, their part redrawn at once; the ideas keep their switches", function()
	local ns = open()
	-- an idea (Quest page > Drop cap): its row and its switch flip it, saved; the page follows at once
	local cap = ns.F.pageBlocks.cap
	T.ok(cap:IsShown(), "drop cap on")
	local dc = T.Setting(ns, "Drop cap")
	dc:Click()
	T.eq(ns.Idea("dropcap"), false)
	T.eq(CleanQuestLogDB.ideas.dropcap, false, "saved")
	T.eq(cap:IsShown(), false, "drop cap gone at once")
	dc.sw:Click()
	T.eq(ns.Idea("dropcap"), true)
	T.ok(cap:IsShown(), "drop cap back")
	-- XP bar > Dividers: db.xpDividers "posts" / "lines" (unset), the bar redrawn at once
	local div = T.Setting(ns, "Dividers")
	T.eq(#div.segs, 2)
	local posts, lines = T.Choice(div, "Bronze posts"), T.Choice(div, "Hairlines")
	T.ok(lines.fill:IsShown() and not posts.fill:IsShown(), "hairlines by default")
	T.eq(ns.db.xpDividers, nil, "nothing saved yet")
	local Y = ns.F.xpf
	T.ok(Y.lines[1][1]:IsShown(), "hairlines")
	posts:Click()
	T.eq(ns.db.xpDividers, "posts", "saved")
	T.ok(posts.fill:IsShown() and not lines.fill:IsShown(), "bronze posts picked")
	T.ok(Y.posts[1]:IsShown() and not Y.lines[1][1]:IsShown(), "posts at once")
	ns.db.xpDividers = "bogus"
	T.eq(ns.XPDividers(), "lines", "a bad saved value: hairlines")
	lines:Click()
	T.eq(ns.db.xpDividers, "lines")
	T.ok(Y.lines[1][1]:IsShown() and not Y.posts[1]:IsShown(), "hairlines again")
	-- Quest chain > XP on each step: off by default, saved
	local cxp = T.Setting(ns, "XP on each step")
	T.eq(cxp.spec.get(), false, "step XP off by default")
	cxp:Click()
	T.eq(cxp.spec.get(), true)
	T.eq(CleanQuestLogDB.chainXP, true, "saved")
	cxp:Click()
	T.eq(CleanQuestLogDB.chainXP, false)
	-- Quest chain > Step detail (db.chainLine todo / where) and Show it on (db.chainRows mine / open / all)
	local detail = T.Setting(ns, "Step detail")
	T.ok(T.Choice(detail, "What to do").fill:IsShown(), "what to do by default")
	T.Choice(detail, "Where"):Click()
	T.eq(CleanQuestLogDB.chainLine, "where")
	local rows = T.Setting(ns, "Show it on")
	T.ok(T.Choice(rows, "Your step").fill:IsShown(), "your step and the picked one by default")
	T.Choice(rows, "Unfinished"):Click()
	T.eq(CleanQuestLogDB.chainRows, "open")
	T.Choice(rows, "Every step"):Click()
	T.eq(CleanQuestLogDB.chainRows, "all")
end)

T.test("the settings rows keep the saved values: quest areas; the choices too", function()
	local ns = open()
	-- Map > Show quest areas with: db.mapAreas "questie" (the default with Questie, unset) / "bz" / "both"
	local areas = T.Setting(ns, "Show quest areas with")
	T.eq(#areas.segs, 3)
	T.ok(T.Choice(areas, "Questie").fill:IsShown(), "Questie by default")
	T.eq(CleanQuestLogDB.mapAreas, nil, "unset until picked")
	for i, key in ipairs({ "bz", "both", "questie" }) do
		local s = areas.segs[i % 3 + 1]
		s:Click()
		T.eq(CleanQuestLogDB.mapAreas, key)
		T.ok(s.fill:IsShown(), key .. " lit")
	end
	-- the list's side and the chain's place re-lay the window out
	local side = T.Setting(ns, "List side")
	T.ok(T.Choice(side, "Right").fill:IsShown(), "the log on the right by default")
	T.Choice(side, "Left"):Click()
	T.eq(CleanQuestLogDB.mapSide, "left")
	T.Choice(T.Setting(ns, "Where it opens"), "Far side"):Click()
	T.eq(CleanQuestLogDB.mapChain, "far")
end)

T.test("the settings window without Questie: quest areas greyed, Blizzard's lit, none pickable; no error", function()
	local ns = open()
	Questie = nil -- its database alone doesn't count
	local areas = T.Setting(ns, "Show quest areas with")
	T.ok(areas.blocker:IsShown() and math.abs(areas:GetAlpha() - 0.4) < 1e-6, "greyed")
	T.ok(T.Choice(areas, "Blizzard").fill:IsShown(), "Blizzard's lit")
	T.ok(T.Choice(areas, "Questie").na and T.Choice(areas, "Both").na, "Questie and Both need Questie")
	T.Choice(areas, "Both"):Click()
	T.eq(CleanQuestLogDB.mapAreas, nil, "nothing picked")
	T.eq(ns.MapAreas(), "bz")
	T.eq(ns.lastError, nil)
end)

----------------------------------------
local APPLIERS = { "RenderXP", "RenderList", "RenderPage", "RenderDrawer", "RenderToolbar",
	"DrawRows", "RenderButtons", "RenderAll", "Reveal" }
-- What an applier calls itself.
local IMPLIED = { RenderList = { "DrawRows", "RenderToolbar" } }

local function counting(ns)
	local calls = {}
	for _, name in ipairs(APPLIERS) do
		local fn = ns[name]
		ns[name] = function(...)
			calls[name] = (calls[name] or 0) + 1
			return fn(...)
		end
	end
	return calls
end

T.test("each switch re-applies only what it touches; no change, no work; a hidden window waits for its show",
	function()
		local ns = open(6184, nil, function()
			WOW.quests[6184].desc = ("A long paragraph.\n\n"):rep(30) -- a page that scrolls
		end)
		local calls = counting(ns)
		for _, idea in ipairs(ns.IDEAS) do
			for _, on in ipairs({ false, true }) do
				for k in pairs(calls) do
					calls[k] = nil
				end
				ns.SetIdea(idea.key, on)
				local allowed = {}
				for _, name in ipairs(ns.IDEA_APPLY[idea.key]) do
					T.eq(calls[name], 1, idea.key .. " -> " .. name .. " once")
					allowed[name] = true
					for _, sub in ipairs(IMPLIED[name] or {}) do
						allowed[sub] = true
					end
				end
				for name in pairs(calls) do
					T.ok(allowed[name], idea.key .. " also ran " .. name)
				end
			end
		end
		-- the page keeps its scroll and doesn't fade
		T.ok(ns.F.pageHeight > ns.Layout.ps.h + 60, "the page scrolls")
		ns.ScrollPage(60)
		ns.SetIdea("dropcap", false)
		T.ok(ns.S.pageOff > 0, "scroll kept")
		T.eq(ns.F.pageFade:IsPlaying(), false, "no fade")
		-- the same value again: nothing runs
		for k in pairs(calls) do
			calls[k] = nil
		end
		ns.SetIdea("dropcap", false)
		T.eq(next(calls), nil)
		-- hidden: saved, nothing drawn until the window shows
		ns.Hide()
		ns.SetIdea("dropcap", true)
		T.eq(next(calls), nil)
		T.eq(CleanQuestLogDB.ideas.dropcap, true)
		ns.Show()
		T.ok(ns.F.pageBlocks.cap:IsShown(), "drop cap back on show")
	end)

----------------------------------------
-- Always on (their switches went 17 Dec 2026)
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
		ns.SelectQuest(3509)
		T.ok(ns.F.pageFade:IsPlaying(), "the page fades on a new quest")
	end)

T.test("Type icons: a dungeon row has its letter, no icon or word; the page's line its icon and word", function()
	local ns = open(92069)
	local row = rowFor(ns, 92069)
	T.ok(row.level:GetText():find("^%[%d+D%]$"), "the level's D (the instance icon's place)")
	T.eq(row.right:GetText(), "", "no word")
	T.ok(hidden(row.types), "no dungeon icon (the letter replaces it)")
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
	local mid, px = box(ns, F.searchWell), ns.XPPixel()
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

T.test("all off, then Reset to defaults: every idea back, the page redrawn in one pass", function()
	local ns = open(6184)
	for _, idea in ipairs(ns.IDEAS) do
		ns.SetIdea(idea.key, false)
	end
	local F = ns.F
	T.ok(not F.pageBlocks.cap:IsShown(), "all off")
	ns.F.cog:Click() -- the settings window; Reset to defaults at its foot asks once
	local reset = ns.F.options.reset
	reset:Click()
	local calls = counting(ns)
	reset:Click()
	for _, idea in ipairs(ns.IDEAS) do
		T.eq(ns.Idea(idea.key), true, idea.key)
	end
	for _, name in ipairs({ "RenderList", "RenderPage", "RenderDrawer", "RenderToolbar" }) do
		T.ok(calls[name] and calls[name] >= 1, name)
	end
	T.eq(calls.RenderAll, 1, "one pass for every setting (ns.ApplyAllSettings), not one an idea")
	T.ok(F.pageBlocks.rule.line:IsShown() and F.pageBlocks.cap:IsShown(), "all on")
end)
