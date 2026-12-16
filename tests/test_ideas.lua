-- ideas: the 13 switches (PLAN.md 4.10, without the mock's Drop shadow, which the user had removed, and without Tidy
-- toolbar and Ready badge, gone with the toolbar and the badge in build 1, Wax seal, gone with the drawer's tab in
-- build 2, End caps and Shimmer, gone with the old XP bar in the cleanup, and Spark, dropped with the XP bar's new look,
-- 14 Dec 2026): the mock's chip
-- names, groups and order, all on by default; the settings window's rows, each saved and redrawn at once (the cog's
-- old menu went 16 Dec 2026), and Reset to defaults; every switch re-applies only what
-- it touches; and each idea's off state looks like the mock with that chip off (index.html 234-328).

local IN = { "light", "icons", "rules", "dropcap", "burn", "path", "trim" }
local FR = { "search", "warm", "shade", "edges", "gild", "knots" }
-- The mock's chip labels (index.html 393-457).
local LABELS = { light = "Row light", icons = "Type icons",
	rules = "Ink rules", dropcap = "Drop cap", burn = "Edge burn", path = "Chain path",
	trim = "Panel trim", search = "Search box", warm = "Warm stone",
	shade = "Top light", edges = "Dark edges", gild = "Polished frame", knots = "Title knots" }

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
T.test("the 13 ideas: the mock's chips in its order and groups, all on by default; bad saved values fall back to on",
	function()
		local ns = open(6184, { ideas = { search = false, light = "yes", spark = false, gone = false } })
		local want = {}
		for _, k in ipairs(IN) do
			want[#want + 1] = k .. ":in:" .. LABELS[k]
		end
		for _, k in ipairs(FR) do
			want[#want + 1] = k .. ":fr:" .. LABELS[k]
		end
		local got = {}
		for _, idea in ipairs(ns.IDEAS) do
			got[#got + 1] = idea.key .. ":" .. idea.group .. ":" .. idea.label
			T.ok(ns.IDEA_APPLY[idea.key], "an applier for " .. idea.key)
		end
		T.eq(table.concat(got, " | "), table.concat(want, " | "))
		T.eq(ns.Idea("search"), false, "a saved false stays")
		T.eq(ns.IDEA_APPLY.spark, nil, "a saved switch for the dropped spark is ignored")
		T.eq(CleanQuestLogDB.ideas.light, true, "a saved non-boolean falls back to on")
		for _, k in ipairs(FR) do
			if k ~= "search" then
				T.eq(CleanQuestLogDB.ideas[k], true, k .. " defaults on")
			end
		end
		T.eq(CleanQuestLogDB.schema, 1)
	end)

----------------------------------------
-- The settings window's rows (UI/Options/; the cog opens it), driven as the user does (tests/harness.lua's
-- T.Setting and T.Choice): each saved, and its part of the log redrawn at once.
T.test("the settings window's rows: saved, their part redrawn at once; the ideas keep their switches", function()
	local ns = open()
	-- an idea (Quest list > Search): its row and its switch flip it, saved; the search box follows at once
	local sb = ns.F.search
	T.ok(sb:IsShown(), "search box on")
	local search = T.Setting(ns, "Search")
	search:Click()
	T.eq(ns.Idea("search"), false)
	T.eq(CleanQuestLogDB.ideas.search, false, "saved")
	T.eq(sb:IsShown(), false, "search box hidden at once")
	search.sw:Click()
	T.eq(ns.Idea("search"), true)
	T.ok(sb:IsShown(), "search box back")
	-- XP bar > Dividers: db.xpDividers "posts" (unset) / "lines", the bar redrawn at once
	local div = T.Setting(ns, "Dividers")
	T.eq(#div.segs, 2)
	local posts, lines = T.Choice(div, "Bronze posts"), T.Choice(div, "Hairlines")
	T.ok(posts.fill:IsShown() and not lines.fill:IsShown(), "bronze posts by default")
	T.eq(ns.db.xpDividers, nil, "nothing saved yet")
	local Y = ns.F.xpf
	T.ok(Y.posts[1]:IsShown(), "posts")
	lines:Click()
	T.eq(ns.db.xpDividers, "lines", "saved")
	T.ok(lines.fill:IsShown() and not posts.fill:IsShown(), "hairlines picked")
	T.ok(Y.lines[1][1]:IsShown() and not Y.posts[1]:IsShown(), "hairlines at once")
	ns.db.xpDividers = "bogus"
	T.eq(ns.XPDividers(), "posts", "a bad saved value: posts")
	posts:Click()
	T.eq(ns.db.xpDividers, "posts")
	T.ok(Y.posts[1]:IsShown() and not Y.lines[1][1]:IsShown(), "posts again")
	-- Quest chain > XP on each step: on by default, saved
	local cxp = T.Setting(ns, "XP on each step")
	T.eq(cxp.spec.get(), true, "step XP on by default")
	cxp:Click()
	T.eq(cxp.spec.get(), false)
	T.eq(CleanQuestLogDB.chainXP, false, "saved")
	cxp:Click()
	T.eq(CleanQuestLogDB.chainXP, true)
	-- Quest chain > Markers: plain by default, saved (the beads round, 13 Dec 2026)
	local beads = T.Setting(ns, "Markers")
	local num, plain = T.Choice(beads, "Numbered"), T.Choice(beads, "Plain")
	T.ok(plain.fill:IsShown() and not num.fill:IsShown(), "plain by default")
	num:Click()
	T.ok(num.fill:IsShown(), "numbered picked")
	T.eq(CleanQuestLogDB.chainBeads, "num", "saved")
	plain:Click()
	T.eq(CleanQuestLogDB.chainBeads, "flat")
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
	-- Quest list > XP on quests ready to hand in: off by default, saved, not an idea
	local lxp = T.Setting(ns, "XP on quests ready to hand in")
	T.eq(lxp.spec.get(), false, "list XP off by default")
	T.eq(CleanQuestLogDB.listXP, false, "saved as false")
	lxp:Click()
	T.eq(lxp.spec.get(), true)
	T.eq(CleanQuestLogDB.listXP, true, "saved")
	lxp:Click()
	T.eq(CleanQuestLogDB.listXP, false)
end)

T.test("the settings rows keep the saved values: Keep in view, quest areas, the hover mark; the choices too", function()
	local ns = open()
	-- Quest page > Keep in view: db.mapRwPin "pin" (unset, the default since 14 Dec 2026) / "flow"; ours and
	-- Blizzard's block alike
	local pin = T.Setting(ns, "Keep in view")
	T.eq(pin.spec.get(), true, "pinned by default")
	T.eq(pin.blocker, nil, "never greyed")
	pin:Click()
	T.eq(CleanQuestLogDB.mapRwPin, "flow", "off = flow")
	T.eq(pin.spec.get(), false)
	pin:Click()
	T.eq(CleanQuestLogDB.mapRwPin, "pin", "on = pin")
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
	-- Map > Mark the quest you point at: db.mapHover "on" / "off"
	local hov = T.Setting(ns, "Mark the quest you point at")
	T.eq(hov.spec.get(), true)
	hov:Click()
	T.eq(CleanQuestLogDB.mapHover, "off")
	hov:Click()
	T.eq(CleanQuestLogDB.mapHover, "on")
	-- the styles: "Clean" = "cql", "Blizzard" = "bz"
	local page = T.Setting(ns, "Page style")
	T.Choice(page, "Blizzard"):Click()
	T.eq(CleanQuestLogDB.mapPage, "bz")
	T.Choice(page, "Clean"):Click()
	T.eq(CleanQuestLogDB.mapPage, "cql")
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
	"ApplyFrameIdeas", "ApplyListIdeas", "ApplyPageIdeas", "DrawRows", "RenderButtons", "RenderAll", "Reveal" }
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
		ns.SetIdea("rules", false)
		T.ok(ns.S.pageOff > 0, "scroll kept")
		T.eq(ns.F.pageFade:IsPlaying(), false, "no fade")
		-- the same value again: nothing runs
		for k in pairs(calls) do
			calls[k] = nil
		end
		ns.SetIdea("rules", false)
		T.eq(next(calls), nil)
		-- hidden: saved, nothing drawn until the window shows
		ns.Hide()
		ns.SetIdea("knots", false)
		T.eq(next(calls), nil)
		T.eq(CleanQuestLogDB.ideas.knots, false)
		ns.Show()
		T.ok(hidden(ns.F.knots), "knots hidden on show")
	end)

----------------------------------------
-- Off states
----------------------------------------
T.test("Row light: the selected band orange and its title in the quest's colour; white 7 % hover; no page fade",
	function()
		local ns = open(92069)
		local row = rowFor(ns, 92069)
		local qc = ("%.3f,%.3f,%.3f"):format(ns.QuestRGB(row.data.q.level))
		T.eq(rgb(row.sel), qc, "on: the band in the quest's colour")
		T.eq(rgb(row.title, "GetTextColor"), "1.000,1.000,1.000", "on: white title")
		-- hover on: the quest's colour and a brighter title; zone names turn white
		local other = rowFor(ns, 3509)
		local oc = { ns.QuestRGB(other.data.q.level) }
		other:GetScript("OnEnter")(other)
		T.eq(rgb(other.title, "GetTextColor"), ("%.3f,%.3f,%.3f"):format(math.min(1, oc[1] * 1.25),
			math.min(1, oc[2] * 1.25), math.min(1, oc[3] * 1.25)), "brighter title")
		other:GetScript("OnLeave")(other)
		T.eq(rgb(other.title, "GetTextColor"), ("%.3f,%.3f,%.3f"):format(oc[1], oc[2], oc[3]), "colour back")
		local zone = zoneRow(ns)
		zone:GetScript("OnEnter")(zone)
		T.eq(rgb(zone.name, "GetTextColor"), "1.000,1.000,1.000", "zone name white")
		zone:GetScript("OnLeave")(zone)

		ns.SetIdea("light", false)
		row = rowFor(ns, 92069)
		T.eq(rgb(row.sel), "1.000,0.500,0.250", "off: the band as the log draws an orange quest")
		T.eq(rgb(row.title, "GetTextColor"), qc, "off: the title keeps its colour")
		other = rowFor(ns, 3509)
		other:GetScript("OnEnter")(other)
		T.eq(other.hover._colorTex[4], 0.07, "white 7 %")
		T.eq(rgb(other.title, "GetTextColor"), ("%.3f,%.3f,%.3f"):format(oc[1], oc[2], oc[3]), "title unchanged")
		other:GetScript("OnLeave")(other)
		zone:GetScript("OnEnter")(zone)
		T.eq(rgb(zone.name, "GetTextColor"), ("%.3f,%.3f,%.3f"):format(unpack(ns.C.zone)), "zone name unchanged")
		zone:GetScript("OnLeave")(zone)
		ns.SelectQuest(3509)
		T.eq(ns.F.pageFade:IsPlaying(), false, "no fade on a new quest")
		ns.SetIdea("light", true)
		ns.SelectQuest(92069)
		T.ok(ns.F.pageFade:IsPlaying(), "fade with light")
	end)

T.test("Type icons: a dungeon row has its letter, no icon or word; no type icon in the chip or before the link",
	function()
	local ns = open(92069)
	local row = rowFor(ns, 92069)
	T.ok(row.title:GetText():find("^%[%d+D%] "), "the level's D (the instance icon's place)")
	T.eq(row.right:GetText(), "", "on: no word")
	T.ok(hidden(row.types), "on: no dungeon icon (the letter replaces it)")
	local chip
	for _, c in ipairs(ns.F.pageBlocks.chips) do
		if c.text:IsShown() and c.text:GetText() == "Dungeon" then
			chip = c
		end
	end
	T.ok(chip and chip.icon:IsShown(), "on: the chip's icon")
	ns.SetIdea("icons", false)
	row = rowFor(ns, 92069)
	T.eq(row.right:GetText(), "", "off: no word either")
	T.ok(hidden(row.types), "off: no icons")
	T.eq(chip.icon:IsShown(), false, "off: no chip icon")
	ns.SelectQuest(6184)
	T.ok(ns.F.pageBlocks.link:IsShown(), "a chain link")
	T.eq(ns.F.pageBlocks.link.icon:IsShown(), false, "off: no link icon")
	ns.SetIdea("icons", true)
	T.ok(ns.F.pageBlocks.link.icon:IsShown(), "on: the link icon")
end)

T.test("Edge burn and Panel trim: gone, the panes' own inner lines stay", function()
	local ns = open()
	local F = ns.F
	T.ok(F.pageBurn:IsShown() and shown(F.pageTrim) and shown(F.listTrim) and shown(F.corners), "on")
	ns.SetIdea("burn", false)
	T.eq(F.pageBurn:IsShown(), false)
	ns.SetIdea("trim", false)
	T.ok(hidden(F.pageTrim) and hidden(F.listTrim) and hidden(F.corners), "no rings, no corner guards")
	T.ok(shown(F.pageLine) and shown(F.listLine), "inner lines stay")
end)

T.test("Chain path: the threads between the beads; off, none (Wax seal went with the tab, build 2)", function()
	local ns = open(6184)
	local F = ns.F
	local function threads()
		local n = 0
		for _, row in ipairs(F.chainRows) do
			if row:IsShown() and row.thread and row.thread:IsShown() then
				n = n + 1
			end
		end
		return n
	end
	T.eq(threads(), 5, "on: a thread under every bead but the last")
	ns.SetIdea("path", false)
	T.eq(threads(), 0, "off: no threads")
	T.eq(ns.IDEA_APPLY.seal, nil, "no Wax seal idea")
end)

T.test("Search: a glass at the header's left that grows into a well over the tabs; off, no search and no filter",
	function()
	local ns = open()
	local F, L = ns.F, ns.Layout
	-- shut: the glass, head.ctl square, past the book's ring; the tabs shown at the right, no well, no band
	local fold, g, rd = box(ns, F.fold), box(ns, F.searchBtn), box(ns, F.ready)
	T.near(g.x, L.listHead.tabX, 0.01, "the glass at the header's left")
	T.near(g.w, L.head.ctl, 0.01)
	T.near(rd.x + rd.w, fold.x - L.listHead.foldGap, 0.01, "the tabs end before the fold button")
	T.ok(not F.searchWell:IsShown() and F.all:IsShown() and F.ready:IsShown(), "shut: the tabs, no well")
	T.ok(not F.searchBand:IsShown(), "no band")
	-- the glass clicked: the well grows from it over the tabs, which fade and slip right; focus in the box
	F.searchBtn:Click()
	T.ok(ns.SearchOpen() and F.search:HasFocus(), "open, typing")
	T.ok(not F.searchBtn:IsShown(), "the glass gives way to the well")
	WOW.Advance(L.search.dur / 4)
	local mid = box(ns, F.searchWell)
	T.ok(mid.w > g.w and mid.w < fold.x - L.listHead.foldGap - g.x, "growing")
	T.ok(box(ns, F.ready).x > rd.x, "the tabs slipping right")
	WOW.Advance(L.search.dur + 0.05)
	local w = box(ns, F.searchWell)
	T.near(w.x, g.x, 0.01, "the well from the glass")
	T.near(w.x + w.w, rd.x + rd.w, 0.01, "to the tabs' end")
	T.ok(not F.all:IsShown() and not F.ready:IsShown(), "the tabs faded away under it")
	T.ok(F.searchBand:IsShown() and F.searchBand:GetAlpha() == 1, "the header dark behind it")
	-- typing filters and counts; Enter keeps the filter, the well resting
	F.search:SetText("azshara")
	T.eq(ns.S.q, "azshara")
	T.ok(F.search.clearButton:IsShown(), "the X")
	local n = 0
	for _, r in ipairs(ns.rows) do
		n = n + (r.kind == "quest" and 1 or 0)
	end
	T.eq(F.searchWell.count:GetText(), n .. "/" .. ns.M.count, "the count: shown of the log")
	WOW.RunScript(F.search, "OnEnterPressed")
	T.ok(not F.search:HasFocus() and ns.SearchOpen(), "Enter: the filter kept, the well stays")
	T.eq(ns.S.q, "azshara")
	-- the X: cleared and shut back to the glass, the tabs back
	F.search.clearButton:Click()
	WOW.Advance(L.search.dur + 0.05)
	T.ok(not ns.SearchOpen() and not F.searchWell:IsShown() and F.searchBtn:IsShown(), "shut to the glass")
	T.ok(F.all:IsShown() and F.ready:IsShown(), "the tabs back")
	T.near(box(ns, F.ready).x, rd.x, 0.01, "at their places")
	T.ok(not F.searchBand:IsShown(), "the band gone")
	T.eq(ns.S.q, "")
	-- focused and left empty: shuts by itself
	F.search:SetFocus()
	F.search:ClearFocus()
	WOW.Advance(L.search.dur + 0.05)
	T.ok(not ns.SearchOpen() and F.searchBtn:IsShown(), "left empty: shut")
	-- search off while filtering: the box hides, the filter goes, focus goes
	F.search:SetFocus()
	F.search:SetText("azshara")
	T.eq(ns.S.q, "azshara")
	ns.SetIdea("search", false)
	T.eq(F.search:IsShown(), false)
	T.eq(F.search:GetText(), "")
	T.eq(ns.S.q, "", "filter cleared")
	T.eq(F.search:HasFocus(), false, "no focus")
	ns.SetIdea("search", true)
	T.ok(F.search:IsShown(), "box back")
end)

T.test("Stone and metal: warm, top light, dark edges, polished frame; the title knots stay hidden", function()
	local ns = open()
	local F, C = ns.F, ns.C
	local grads = {}
	F.rock.SetGradient = function(_, _, bottom, top)
		grads[#grads + 1] = ("%.3f,%.3f,%.3f>%.3f,%.3f,%.3f"):format(top.r or top[1], top.g or top[2], top.b or top[3],
			bottom.r or bottom[1], bottom.g or bottom[2], bottom.b or bottom[3])
	end
	local function last()
		return grads[#grads]
	end
	local w = C.warm
	ns.SetIdea("edges", false) -- touches the stone's other textures only
	ns.SetIdea("edges", true)
	T.eq(last(), ("%.3f,%.3f,%.3f>%.3f,%.3f,%.3f"):format(w[1], w[2], w[3], w[1] * .55, w[2] * .55, w[3] * .55),
		"warm and lit from above")
	ns.SetIdea("warm", false)
	T.eq(last(), "1.000,1.000,1.000>0.550,0.550,0.550", "grey, lit from above")
	ns.SetIdea("shade", false)
	T.eq(last(), "1.000,1.000,1.000>1.000,1.000,1.000", "flat")
	T.eq(rgb(F.rock), "1.000,1.000,1.000")
	ns.SetIdea("warm", true)
	T.eq(rgb(F.rock), ("%.3f,%.3f,%.3f"):format(w[1], w[2], w[3]), "warm, flat")
	T.ok(F.edges:IsShown() and shown(F.gild), "on")
	T.ok(hidden(F.knots), "no title knots: Map mode has Blizzard's plain title")
	for _, k in ipairs({ "edges", "gild", "knots" }) do
		ns.SetIdea(k, false)
	end
	T.ok(not F.edges:IsShown() and hidden(F.gild) and hidden(F.knots), "off")
end)

T.test("all off, then Reset to defaults: every idea back, each part they touch redrawn in one pass", function()
	local ns = open(6184)
	for _, idea in ipairs(ns.IDEAS) do
		ns.SetIdea(idea.key, false)
	end
	local F = ns.F
	T.ok(not F.search:IsShown() and hidden(F.knots)
		and not F.pageBlocks.rule.line:IsShown() and not F.pageBlocks.cap:IsShown(), "all off")
	ns.F.cog:Click() -- the settings window; Reset to defaults at its foot asks once
	local reset = ns.F.options.reset
	reset:Click()
	local calls = counting(ns)
	reset:Click()
	for _, idea in ipairs(ns.IDEAS) do
		T.eq(ns.Idea(idea.key), true, idea.key)
	end
	for _, name in ipairs({ "RenderList", "RenderPage", "RenderDrawer", "RenderToolbar",
		"ApplyFrameIdeas", "ApplyListIdeas", "ApplyPageIdeas" }) do
		T.ok(calls[name] and calls[name] >= 1, name)
	end
	T.eq(calls.RenderAll, 1, "one pass for every setting (ns.ApplyAllSettings), not one an idea")
	T.ok(F.search:IsShown() and hidden(F.knots)
		and F.pageBlocks.rule.line:IsShown() and F.pageBlocks.cap:IsShown(), "all on")
end)
