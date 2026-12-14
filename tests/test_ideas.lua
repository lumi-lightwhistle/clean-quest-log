-- ideas: the 14 switches (PLAN.md 4.10, without the mock's Drop shadow, which the user had removed, and without Tidy
-- toolbar and Ready badge, gone with the toolbar and the badge in build 1, Wax seal, gone with the drawer's tab in
-- build 2, and End caps and Shimmer, gone with the old XP bar in the cleanup): the mock's chip
-- names, groups and order, all on by default; the cog's menu
-- (Layout, Look, Quest chain, Map, Questie, Quest list, 14 Dec 2026; the idea groups and Turn all on left it, 13 Dec); every switch re-applies only what
-- it touches; and each idea's off state looks like the mock with that chip off (index.html 234-328).

local IN = { "spark", "light", "icons", "rules", "dropcap", "burn", "path", "trim" }
local FR = { "search", "warm", "shade", "edges", "gild", "knots" }
-- The mock's chip labels (index.html 393-457).
local LABELS = { spark = "Spark", light = "Row light", icons = "Type icons",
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

local function rowFor(ns, id)
	for _, row in ipairs(ns.F.rows) do
		if row:IsShown() and row.data and row.data.kind == "quest" and row.data.q.id == id then
			return row
		end
	end
end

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
T.test("the 14 ideas: the mock's chips in its order and groups, all on by default; bad saved values fall back to on",
	function()
		local ns = open(6184, { ideas = { spark = false, light = "yes", gone = false } })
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
		T.eq(ns.Idea("spark"), false, "a saved false stays")
		T.eq(CleanQuestLogDB.ideas.light, true, "a saved non-boolean falls back to on")
		for _, k in ipairs(FR) do
			T.eq(CleanQuestLogDB.ideas[k], true, k .. " defaults on")
		end
		T.eq(CleanQuestLogDB.schema, 1)
	end)

----------------------------------------
-- The cog's menu (the user, 14 Dec): Layout, Look, Quest chain, Map, Questie (with Questie only), Quest list.
-- tests/harness.lua's T.FakeMenu records it.
local TREE = {
	Layout = "r:Quest log on the left | r:Quest log on the right | t:Picking a quest | r:Split list and quest"
		.. " | r:Swap (like Blizzard)",
	Look = "t:Quest list | r:Clean | r:Blizzard | t:Quest page | r:Clean | r:Blizzard | t:Rewards | r:Clean"
		.. " | r:Blizzard | r:Blizzard + chain's end | c:Pin rewards to the bottom | b:(Blizzard's rewards only)",
	["Quest chain"] = "t:Show it | r:By the list | r:Far side of the map | r:As a tab on the quest | t:Step text"
		.. " | r:What to do | r:Where | t:Show step text on | r:Your step and the one picked | r:Unfinished steps"
		.. " | r:Every step | t:Step markers | r:Numbered | r:Plain | c:XP on each step",
	Map = "c:Show the picked quest's area | c:Hovering a quest in the list shows it on the map"
		.. " | b:The game's map can't be zoomed by add-ons",
	Questie = "c:Glow where to go when hovering a quest | c:Skip our glow when Questie already glows it",
	["Quest list"] = "c:Show quest XP",
}

T.test("the cog's menu: six groups, plain labels; no idea entries, no Frame group; ticks switch live", function()
	local m = T.FakeMenu()
	local ns = open()
	ns.F.cog:GetScript("OnClick")(ns.F.cog)
	T.eq(m.opened, 1)
	T.eq(m.owner, ns.F.cog)
	T.eq(m.Shape(m.items), "t:Clean Quest Log | b:Layout | b:Look | b:Quest chain | b:Map | b:Questie | b:Quest list")
	for name, want in pairs(TREE) do
		T.eq(m.Shape(m.Find(m.items, name).items), want, name)
	end
	-- the notes are greyed (disabled buttons with nothing under them)
	local zoom = m.Find(m.items, "Map", "The game's map can't be zoomed by add-ons")
	T.eq(zoom.enabled, false, "the zoom note greyed")
	T.eq(#zoom.items, 0)
	T.eq(m.Find(m.items, "Look", "(Blizzard's rewards only)").enabled, false)
	-- the ideas left the menu (13 Dec 2026) but keep their switches
	T.eq(m.Find(m.items, "Spark"), nil)
	T.eq(m.Find(m.items, "Turn all on"), nil)
	local sp = ns.F.xpf.sparkL -- the XP bar FINAL's spark (every theme since F6)
	T.ok(sp:IsShown(), "spark on")
	ns.SetIdea("spark", false)
	T.eq(ns.Idea("spark"), false)
	T.eq(CleanQuestLogDB.ideas.spark, false, "saved")
	T.eq(sp:IsShown(), false, "spark hidden at once")
	ns.SetAllIdeas(true)
	T.eq(ns.Idea("spark"), true)
	T.ok(sp:IsShown(), "spark back")
	-- Quest chain: "XP on each step", on by default, saved
	local cxp = m.Find(m.items, "Quest chain", "XP on each step")
	T.eq(cxp.isSel(), true, "step XP on by default")
	T.eq(cxp.setSel(), MenuResponse.Refresh)
	T.eq(cxp.isSel(), false)
	T.eq(CleanQuestLogDB.chainXP, false, "saved")
	cxp.setSel()
	T.eq(CleanQuestLogDB.chainXP, true)
	-- Quest chain: "Step markers", plain by default, saved (the beads round, 13 Dec 2026)
	local chain = m.Find(m.items, "Quest chain").items
	local beads = m.Block(chain, "Step markers")
	local num, plain = beads[1], beads[2]
	T.eq(plain.isSel(), true, "plain by default")
	T.eq(num.isSel(), false)
	T.eq(num.setSel(), MenuResponse.Refresh)
	T.eq(num.isSel(), true)
	T.eq(CleanQuestLogDB.chainBeads, "num", "saved")
	plain.setSel()
	T.eq(CleanQuestLogDB.chainBeads, "flat")
	-- Quest chain: "Step text" (db.chainLine todo / where) and "Show step text on" (db.chainRows mine / open / all)
	local lines = m.Block(chain, "Step text")
	T.eq(lines[1].isSel(), true, "what to do by default")
	T.eq(lines[2].setSel(), MenuResponse.Refresh)
	T.eq(CleanQuestLogDB.chainLine, "where")
	local rows = m.Block(chain, "Show step text on")
	T.eq(rows[1].isSel(), true, "your step and the picked one by default")
	T.eq(rows[2].setSel(), MenuResponse.Refresh)
	T.eq(CleanQuestLogDB.chainRows, "open")
	T.eq(rows[3].setSel(), MenuResponse.Refresh)
	T.eq(CleanQuestLogDB.chainRows, "all")
	-- Quest list: "Show quest XP", off by default, saved, not an idea
	local lxp = m.Find(m.items, "Quest list", "Show quest XP")
	T.eq(lxp.isSel(), false, "list XP off by default")
	T.eq(CleanQuestLogDB.listXP, false, "saved as false")
	T.eq(lxp.setSel(), MenuResponse.Refresh)
	T.eq(lxp.isSel(), true)
	T.eq(CleanQuestLogDB.listXP, true, "saved")
	lxp.setSel()
	T.eq(CleanQuestLogDB.listXP, false)
	-- no Frame group: the painted theme went (13 Dec 2026)
	T.eq(m.Find(m.items, "Classic"), nil)
	T.eq(m.Find(m.items, "Trimmed"), nil)
	-- no MenuUtil in the client: nothing opens, nothing breaks
	MenuUtil = nil
	T.eq(ns.OpenIdeaMenu(ns.F.cog), false)
end)

T.test("the cog's checkboxes keep the old saved values: rewards pin, the pick's area, hover; the radios too", function()
	local m = T.FakeMenu()
	local ns = open()
	ns.F.cog:GetScript("OnClick")(ns.F.cog)
	-- Look > Pin rewards to the bottom: db.mapRwPin "pin" / "flow" (unset), greyed while the rewards are ours
	local pin = m.Find(m.items, "Look", "Pin rewards to the bottom")
	T.eq(pin.isSel(), false, "flow by default")
	T.eq(type(pin.enabled), "function", "greyed by a function the menu polls")
	T.eq(pin.enabled(), false, "grey with our rewards")
	T.eq(m.Block(m.Find(m.items, "Look").items, "Rewards")[2].setSel(), MenuResponse.Refresh)
	T.eq(CleanQuestLogDB.mapRewards, "bz")
	T.eq(pin.enabled(), true, "live with Blizzard's block")
	T.eq(pin.setSel(), MenuResponse.Refresh)
	T.eq(CleanQuestLogDB.mapRwPin, "pin", "on = pin")
	T.eq(pin.isSel(), true)
	pin.setSel()
	T.eq(CleanQuestLogDB.mapRwPin, "flow", "off = flow")
	-- Map > Show the picked quest's area: db.mapShows "blob" (on, unset) / "pins" (off)
	local area = m.Find(m.items, "Map", "Show the picked quest's area")
	T.eq(area.isSel(), true, "on by default")
	T.eq(area.setSel(), MenuResponse.Refresh)
	T.eq(CleanQuestLogDB.mapShows, "pins", "off = pins")
	area.setSel()
	T.eq(CleanQuestLogDB.mapShows, "blob", "on = blob")
	-- Map > Hovering a quest...: db.mapHover "on" / "off"
	local hov = m.Find(m.items, "Map", "Hovering a quest in the list shows it on the map")
	T.eq(hov.isSel(), true)
	T.eq(hov.setSel(), MenuResponse.Refresh)
	T.eq(CleanQuestLogDB.mapHover, "off")
	hov.setSel()
	T.eq(CleanQuestLogDB.mapHover, "on")
	-- Look's lists: "Clean" = "cql", "Blizzard" = "bz"
	local look = m.Find(m.items, "Look").items
	T.eq(m.Block(look, "Quest page")[2].setSel(), MenuResponse.Refresh)
	T.eq(CleanQuestLogDB.mapPage, "bz")
	m.Block(look, "Quest page")[1].setSel()
	T.eq(CleanQuestLogDB.mapPage, "cql")
	-- Layout and the chain's place re-lay the window out: they shut the menu
	local lay = m.Find(m.items, "Layout").items
	T.eq(lay[2].isSel(), true, "the log on the right by default")
	T.eq(lay[1].setSel(), MenuResponse.CloseAll)
	T.eq(CleanQuestLogDB.mapSide, "left")
	T.eq(m.Block(m.Find(m.items, "Quest chain").items, "Show it")[2].setSel(), MenuResponse.CloseAll)
	T.eq(CleanQuestLogDB.mapChain, "far")
end)

T.test("the cog's Questie section: only with Questie loaded; its two ticks saved only when off, greyed in turn", function()
	local m = T.FakeMenu()
	local ns = open()
	ns.F.cog:GetScript("OnClick")(ns.F.cog)
	local glow = m.Find(m.items, "Questie", "Glow where to go when hovering a quest")
	local skip = m.Find(m.items, "Questie", "Skip our glow when Questie already glows it")
	T.eq(glow.isSel(), true, "the glow on by default")
	T.eq(skip.isSel(), true, "the skip on by default")
	T.eq(CleanQuestLogDB.mapHoverGlow, nil, "the default not saved")
	T.eq(skip.enabled(), true)
	T.eq(glow.setSel(), MenuResponse.Refresh)
	T.eq(CleanQuestLogDB.mapHoverGlow, false, "off saved")
	T.eq(skip.enabled(), false, "the skip greyed without the glow")
	glow.setSel()
	T.eq(CleanQuestLogDB.mapHoverGlow, nil, "on again: unset")
	T.eq(skip.setSel(), MenuResponse.Refresh)
	T.eq(CleanQuestLogDB.mapGlowSkip, false)
	ns.SetMapHover("off")
	T.eq(glow.enabled(), false, "the glow greyed while hovering shows nothing")
	-- saved values at load: only false kept
	ns = T.Load({ db = { mapHoverGlow = false, mapGlowSkip = "yes" } })
	T.eq(CleanQuestLogDB.mapHoverGlow, false)
	T.eq(CleanQuestLogDB.mapGlowSkip, nil, "anything but false dropped")
	T.eq(ns.MapHoverGlow(), false)
	T.eq(ns.MapGlowSkip(), true)
	-- no Questie (its database alone doesn't count): no section, nothing breaks
	m = T.FakeMenu()
	ns = open(nil, nil, nil)
	Questie = nil
	ns.F.cog:GetScript("OnClick")(ns.F.cog)
	T.eq(m.Find(m.items, "Questie"), nil, "no Questie section")
	T.eq(m.Shape(m.items), "t:Clean Quest Log | b:Layout | b:Look | b:Quest chain | b:Map | b:Quest list")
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
T.test("XP bar: spark", function()
	local ns = open()
	T.ok(ns.F.xpf.sparkL:IsShown(), "the bar's spark on")
	ns.SetIdea("spark", false)
	T.eq(ns.F.xpf.sparkL:IsShown(), false, "the bar's spark off")
	ns.SetAllIdeas(true)
	T.ok(ns.F.xpf.sparkL:IsShown(), "back on")
end)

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

T.test("all off, then Turn all on: every idea back, each part re-applied once", function()
	local ns = open(6184)
	ns.SetAllIdeas(false)
	local F = ns.F
	T.ok(not F.xpf.sparkL:IsShown() and not F.search:IsShown() and hidden(F.knots)
		and not F.pageBlocks.rule.knot:IsShown() and not F.pageBlocks.cap:IsShown(), "all off")
	local calls = counting(ns)
	ns.SetAllIdeas(true)
	for _, name in ipairs({ "RenderXP", "RenderList", "RenderPage", "RenderDrawer", "RenderToolbar",
		"ApplyFrameIdeas", "ApplyListIdeas", "ApplyPageIdeas" }) do
		T.ok(calls[name] and calls[name] >= 1, name)
	end
	T.eq(calls.RenderPage, 1, "the page once")
	T.eq(calls.ApplyFrameIdeas, 1, "the frame once")
	T.eq(calls.RenderAll, nil)
	T.ok(F.xpf.sparkL:IsShown() and F.search:IsShown() and hidden(F.knots)
		and F.pageBlocks.rule.knot:IsShown() and F.pageBlocks.cap:IsShown(), "all on")
end)
