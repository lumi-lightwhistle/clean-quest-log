-- ideas: the 16 switches (PLAN.md 4.10, without the mock's Drop shadow, which the user had removed, and without Tidy
-- toolbar and Ready badge, gone with the toolbar and the badge in build 1, and Wax seal, gone with the drawer's tab in
-- build 2): the mock's chip
-- names, groups and order, all on by default; the cog's menu
-- (title, Quest list, Quest chain, Frame; the idea groups and Turn all on left it, 13 Dec 2026); every switch re-applies only what
-- it touches; and each idea's off state looks like the mock with that chip off (index.html 234-328).

local IN = { "spark", "caps", "shimmer", "light", "icons", "rules", "dropcap", "burn", "path", "trim" }
local FR = { "search", "warm", "shade", "edges", "gild", "knots" }
-- The mock's chip labels (index.html 393-457).
local LABELS = { spark = "Spark", caps = "End caps", shimmer = "Shimmer", light = "Row light", icons = "Type icons",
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

------------------------------------------------------------------------------------------------------------------------
T.test("the 16 ideas: the mock's chips in its order and groups, all on by default; bad saved values fall back to on",
	function()
		local ns = open(6184, { ideas = { spark = false, caps = "yes", gone = false } })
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
		T.eq(CleanQuestLogDB.ideas.caps, true, "a saved non-boolean falls back to on")
		for _, k in ipairs(FR) do
			T.eq(CleanQuestLogDB.ideas[k], true, k .. " defaults on")
		end
		T.eq(CleanQuestLogDB.schema, 1)
	end)

------------------------------------------------------------------------------------------------------------------------
-- A MenuUtil stand-in that records the menu the generator builds (Blizzard_Menu's root description).
local function fakeMenu()
	local log = { opened = 0 }
	MenuResponse = { Open = 1, Refresh = 2, Close = 3, CloseAll = 4 }
	MenuUtil = { CreateContextMenu = function(owner, gen)
		log.opened = log.opened + 1
		log.owner = owner
		local items = {}
		local root = {}
		function root:CreateTitle(text)
			items[#items + 1] = { kind = "title", text = text }
		end
		function root:CreateCheckbox(text, isSel, setSel)
			items[#items + 1] = { kind = "checkbox", text = text, isSel = isSel, setSel = setSel }
		end
		function root:CreateDivider()
			items[#items + 1] = { kind = "divider" }
		end
		function root:CreateButton(text, fn)
			items[#items + 1] = { kind = "button", text = text, fn = fn }
		end
		function root:CreateRadio(text, isSel, setSel, data)
			local it = { kind = "radio", text = text, isSel = isSel, setSel = setSel, data = data }
			items[#items + 1] = it
			-- Blizzard_Menu's proxy: SetEnabled takes a boolean or a function it polls (Menu.lua, forever)
			return { SetEnabled = function(_, e)
				it.enabled = e
			end }
		end
		gen(owner, root)
		log.items = items
		return {}
	end }
	return log
end

T.test("the cog's menu: title, Quest list, Quest chain (no idea groups, no Frame group); ticks switch live", function()
	local log = fakeMenu()
	local ns = open()
	ns.F.cog:GetScript("OnClick")(ns.F.cog)
	T.eq(log.opened, 1)
	T.eq(log.owner, ns.F.cog)
	local shape = {}
	for _, it in ipairs(log.items) do
		shape[#shape + 1] = it.kind == "divider" and "--" or (it.kind:sub(1, 1) .. ":" .. it.text)
	end
	local want = { "t:Clean Quest Log", "t:Quest list", "c:Show quest XP in the list", "--", "t:Quest chain",
		"c:Show quest XP on each step", "--", "r:Step beads: numbered", "r:Step beads: plain", "--", "r:Step line: what to do", "r:Step line: where", "--",
		"r:On your step and the picked one", "r:On steps not completed", "r:On every step" }
	T.eq(table.concat(shape, " | "), table.concat(want, " | "))
	local byText = {}
	for _, it in ipairs(log.items) do
		byText[it.text or ""] = it
	end
	-- the ideas left the menu (13 Dec 2026) but keep their switches
	T.eq(byText.Spark, nil)
	T.eq(byText["Turn all on"], nil)
	local sp = ns.F.xpf.sparkL -- the XP bar FINAL's spark (every theme since F6)
	T.ok(sp:IsShown(), "spark on")
	ns.SetIdea("spark", false)
	T.eq(ns.Idea("spark"), false)
	T.eq(CleanQuestLogDB.ideas.spark, false, "saved")
	T.eq(sp:IsShown(), false, "spark hidden at once")
	ns.SetAllIdeas(true)
	T.eq(ns.Idea("spark"), true)
	T.ok(sp:IsShown(), "spark back")
	-- Quest chain: "Show quest XP on each step", on by default, saved
	local cxp = byText["Show quest XP on each step"]
	T.eq(cxp.isSel(), true, "step XP on by default")
	T.eq(cxp.setSel(), MenuResponse.Refresh)
	T.eq(cxp.isSel(), false)
	T.eq(CleanQuestLogDB.chainXP, false, "saved")
	cxp.setSel()
	T.eq(CleanQuestLogDB.chainXP, true)
	-- Quest chain: "Step beads", plain by default, saved (the beads round, 13 Dec 2026)
	local num, plain = byText["Step beads: numbered"], byText["Step beads: plain"]
	T.eq(plain.isSel(), true, "plain by default")
	T.eq(num.isSel(), false)
	T.eq(num.setSel(), MenuResponse.Refresh)
	T.eq(num.isSel(), true)
	T.eq(CleanQuestLogDB.chainBeads, "num", "saved")
	plain.setSel()
	T.eq(CleanQuestLogDB.chainBeads, "flat")
	-- Quest list: "Show quest XP in the list", off by default, saved, not an idea
	local lxp = byText["Show quest XP in the list"]
	T.eq(lxp.isSel(), false, "list XP off by default")
	T.eq(CleanQuestLogDB.listXP, false, "saved as false")
	T.eq(lxp.setSel(), MenuResponse.Refresh)
	T.eq(lxp.isSel(), true)
	T.eq(CleanQuestLogDB.listXP, true, "saved")
	lxp.setSel()
	T.eq(CleanQuestLogDB.listXP, false)
	-- no Frame group: the painted theme went (13 Dec 2026)
	T.eq(byText.Classic, nil)
	T.eq(byText.Trimmed, nil)
	-- no MenuUtil in the client: nothing opens, nothing breaks
	MenuUtil = nil
	T.eq(ns.OpenIdeaMenu(ns.F.cog), false)
end)

------------------------------------------------------------------------------------------------------------------------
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

------------------------------------------------------------------------------------------------------------------------
-- Off states
------------------------------------------------------------------------------------------------------------------------
-- Classic's old bar is not shown since F6; End caps and Shimmer are its ideas, so ns.RenderXPClassic draws it here.
T.test("XP bar: spark, end caps, shimmer", function()
	local ns = open()
	local X = ns.F.xp
	local R = ns.RenderXPClassic
	R()
	T.ok(X.spark:IsShown() and shown(X.caps) and X.clip:IsShown() and X.anim:IsPlaying(), "all on")
	T.ok(ns.F.xpf.sparkL:IsShown(), "the inlaid bar's spark on")
	ns.SetIdea("spark", false)
	T.eq(ns.F.xpf.sparkL:IsShown(), false, "the inlaid bar's spark off")
	R()
	T.eq(X.spark:IsShown(), false)
	ns.SetIdea("caps", false)
	R()
	T.ok(hidden(X.caps), "caps hidden")
	ns.SetIdea("shimmer", false)
	R()
	T.eq(X.clip:IsShown(), false, "no streak")
	T.eq(X.anim:IsPlaying(), false, "no motion")
	T.eq(X.glow:GetAlpha(), 0, "no flash")
	ns.SetAllIdeas(true)
	R()
	T.ok(X.spark:IsShown() and shown(X.caps) and X.clip:IsShown() and X.anim:IsPlaying(), "all back")
end)

T.test("XP bar at max level: End caps still switch off and on", function()
	local ns = open(nil, nil, function()
		WOW.player.level, WOW.player.xp, WOW.player.max = 60, 0, 0
	end)
	local X = ns.F.xp
	ns.RenderXPClassic()
	T.eq(X.d.capped, true, "at max level")
	T.ok(shown(X.caps), "caps on")
	ns.SetIdea("caps", false)
	ns.RenderXPClassic()
	T.ok(hidden(X.caps), "caps hidden at max level")
	ns.SetIdea("caps", true)
	ns.RenderXPClassic()
	T.ok(shown(X.caps), "caps back")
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

T.test("Stone and metal: warm, top light, dark edges, polished frame, title knots", function()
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
	T.ok(F.edges:IsShown() and shown(F.gild) and shown(F.knots), "on")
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
	T.ok(F.xp.spark:IsShown() and F.search:IsShown() and shown(F.knots)
		and F.pageBlocks.rule.knot:IsShown() and F.pageBlocks.cap:IsShown(), "all on")
end)
