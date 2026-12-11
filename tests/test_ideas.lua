-- ideas: the 19 switches (PLAN.md 4.10, without the mock's Drop shadow, which the user had removed): the mock's chip
-- names, groups and order, all on by default; the cog's menu
-- (title, the two groups, a divider, Turn all on), whose ticks switch an idea live; every switch re-applies only what
-- it touches; and each idea's off state looks like the mock with that chip off (index.html 234-328).

local IN = { "spark", "caps", "shimmer", "light", "icons", "rules", "dropcap", "burn", "path", "seal", "trim" }
local FR = { "tidy", "search", "badge", "warm", "shade", "edges", "gild", "knots" }
-- The mock's chip labels (index.html 393-457).
local LABELS = { spark = "Spark", caps = "End caps", shimmer = "Shimmer", light = "Row light", icons = "Type icons",
	rules = "Ink rules", dropcap = "Drop cap", burn = "Edge burn", path = "Chain path", seal = "Wax seal",
	trim = "Panel trim", tidy = "Tidy toolbar", search = "Search box", badge = "Ready badge", warm = "Warm stone",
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
T.test("the 19 ideas: the mock's chips in its order and groups, all on by default; bad saved values fall back to on",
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

T.test("the cog's menu: title, the two groups, Turn all on, then the Frame group; ticks switch live", function()
	local log = fakeMenu()
	local ns = open()
	ns.F.cog:GetScript("OnClick")(ns.F.cog)
	T.eq(log.opened, 1)
	T.eq(log.owner, ns.F.cog)
	local shape = {}
	for _, it in ipairs(log.items) do
		shape[#shape + 1] = it.kind == "divider" and "--" or (it.kind:sub(1, 1) .. ":" .. it.text)
	end
	local want = { "t:Clean Quest Log", "t:Inside the window" }
	for _, k in ipairs(IN) do
		want[#want + 1] = "c:" .. LABELS[k]
	end
	want[#want + 1] = "--"
	want[#want + 1] = "t:Frame and toolbar"
	for _, k in ipairs(FR) do
		want[#want + 1] = "c:" .. LABELS[k]
	end
	want[#want + 1] = "--"
	want[#want + 1] = "b:Turn all on"
	for _, w in ipairs({ "--", "t:Frame", "r:Classic", "r:Default", "r:Full detail", "r:Trimmed" }) do
		want[#want + 1] = w
	end
	T.eq(table.concat(shape, " | "), table.concat(want, " | "))
	-- a tick reads the setting, switches it live and keeps the menu open
	local spark = log.items[3]
	T.eq(spark.text, "Spark")
	T.eq(spark.isSel(), true)
	T.ok(ns.F.xp.spark:IsShown(), "spark on")
	T.eq(spark.setSel(), MenuResponse.Refresh)
	T.eq(spark.isSel(), false)
	T.eq(CleanQuestLogDB.ideas.spark, false, "saved")
	T.eq(ns.F.xp.spark:IsShown(), false, "spark hidden at once")
	spark.setSel()
	T.eq(ns.Idea("spark"), true)
	T.ok(ns.F.xp.spark:IsShown(), "spark back")
	-- Turn all on
	ns.SetIdea("knots", false)
	ns.SetIdea("rules", false)
	local byText = {}
	for _, it in ipairs(log.items) do
		byText[it.text or ""] = it
	end
	T.eq(byText["Turn all on"].fn(), MenuResponse.Refresh)
	for _, idea in ipairs(ns.IDEAS) do
		T.eq(ns.Idea(idea.key), true, idea.key)
	end
	T.ok(shown(ns.F.knots) and ns.F.pageBlocks.rule.knot:IsShown(), "knots and rules back")
	-- the Frame group: a theme is a radio; the detail rows are greyed while Classic is picked
	local classic, default, full, trimmed = byText.Classic, byText.Default, byText["Full detail"], byText.Trimmed
	T.eq(classic.isSel(), true, "classic is the default")
	T.eq(default.isSel(), false)
	T.eq(full.isSel(), true, "full is the default detail")
	T.eq(trimmed.isSel(), false)
	T.eq(full.enabled(), false, "detail greyed in classic")
	T.eq(default.setSel(), MenuResponse.Refresh)
	T.eq(CleanQuestLogDB.theme, "default", "saved")
	T.eq(default.isSel(), true)
	T.eq(classic.isSel(), false)
	T.eq(trimmed.enabled(), true, "detail live in a painted theme")
	T.ok(ns.F.themeArt:IsShown(), "the art shows at once")
	T.eq(trimmed.setSel(), MenuResponse.Refresh)
	T.eq(CleanQuestLogDB.themeDetail, "trimmed")
	T.eq(trimmed.isSel(), true)
	T.eq(full.isSel(), false)
	classic.setSel()
	T.eq(ns.F.themeArt:IsShown(), false, "classic hides it again")
	T.eq(trimmed.isSel(), true, "the detail is kept for next time")
	-- no MenuUtil in the client: nothing opens, nothing breaks
	MenuUtil = nil
	T.eq(ns.OpenIdeaMenu(ns.F.cog), false)
end)

------------------------------------------------------------------------------------------------------------------------
local APPLIERS = { "RenderXP", "RenderList", "RenderPage", "RenderDrawer", "RenderToolbar", "RenderBadge",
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
T.test("XP bar: spark, end caps, shimmer", function()
	local ns = open()
	local X = ns.F.xp
	T.ok(X.spark:IsShown() and shown(X.caps) and X.clip:IsShown() and X.anim:IsPlaying(), "all on")
	ns.SetIdea("spark", false)
	T.eq(X.spark:IsShown(), false)
	ns.SetIdea("caps", false)
	T.ok(hidden(X.caps), "caps hidden")
	ns.SetIdea("shimmer", false)
	T.eq(X.clip:IsShown(), false, "no streak")
	T.eq(X.anim:IsPlaying(), false, "no motion")
	T.eq(X.glow:GetAlpha(), 0, "no flash")
	ns.SetAllIdeas(true)
	T.ok(X.spark:IsShown() and shown(X.caps) and X.clip:IsShown() and X.anim:IsPlaying(), "all back")
end)

T.test("XP bar at max level: End caps still switch off and on", function()
	local ns = open(nil, nil, function()
		WOW.player.level, WOW.player.xp, WOW.player.max = 60, 0, 0
	end)
	local X = ns.F.xp
	T.eq(X.d.capped, true, "at max level")
	T.ok(shown(X.caps), "caps on")
	ns.SetIdea("caps", false)
	T.ok(hidden(X.caps), "caps hidden at max level")
	ns.SetIdea("caps", true)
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

T.test("Type icons: words in rows, no type icon in the chip or before the chain link", function()
	local ns = open(92069)
	local row = rowFor(ns, 92069)
	T.eq(row.right:GetText(), "", "on: the word is iconed")
	T.ok(row.types[1]:IsShown(), "on: the dungeon icon")
	local chip
	for _, c in ipairs(ns.F.pageBlocks.chips) do
		if c.text:IsShown() and c.text:GetText() == "Dungeon" then
			chip = c
		end
	end
	T.ok(chip and chip.icon:IsShown(), "on: the chip's icon")
	ns.SetIdea("icons", false)
	row = rowFor(ns, 92069)
	T.eq(row.right:GetText(), "Dungeon", "off: the word")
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

T.test("Chain path and Wax seal: no path or rings; no seal and no stamp", function()
	local ns = open(6184)
	local F = ns.F
	local function anyPath()
		for _, row in ipairs(F.chainRows) do
			if row:IsShown() and (row.up:IsShown() or row.down:IsShown()) then
				return true
			end
		end
		return F.chainDetail:IsShown() and F.chainDetail.path:IsShown()
	end
	local function rings()
		local n = 0
		for _, row in ipairs(F.chainRows) do
			if row:IsShown() and row.icon:IsShown() and row.icon:GetTexture() == ns.MEDIA .. "PathRing" then
				n = n + 1
			end
		end
		return n
	end
	T.ok(anyPath(), "on: path pieces")
	T.ok(rings() > 0, "on: rings for later steps")
	ns.SetIdea("path", false)
	T.eq(anyPath(), false, "off: no path")
	T.eq(rings(), 0, "off: no rings")
	T.ok(F.tab.seal:IsShown(), "on: the seal")
	ns.SetIdea("seal", false)
	T.eq(F.tab.seal:IsShown(), false, "off: no seal")
	F.tab.stamp:Stop()
	ns.SelectQuest(3509)
	T.eq(F.tab.stamp:IsPlaying(), false, "off: no stamp")
	ns.SetIdea("seal", true)
	ns.SelectQuest(6184)
	T.ok(F.tab.stamp:IsPlaying(), "on: stamps on a chained quest")
end)

T.test("Tidy toolbar, Search box, Ready badge: Kerzo's pill and box places, no box and no filter, no badge",
	function()
		local ns = open()
		local F, L = ns.F, ns.Layout
		local M = ns.M
		-- on: the pill beside the cog, no ready part (the badge has it); the box at the mock's tidy place
		T.near(box(ns, F.pill).x + box(ns, F.pill).w, 836 - L.pill.right, 0.01, "pill right")
		T.eq(F.pill.text:GetText(), "|cffffd100Quests|r " .. M.count .. "/" .. M.max)
		T.ok(F.badge:IsShown(), "badge")
		T.near(box(ns, F.search).x - L.search.artL, L.search.x, 0.01, "box x")
		-- badge off: the pill's ready part comes back
		ns.SetIdea("badge", false)
		T.eq(F.badge:IsShown(), false)
		T.ok(F.pill.readyIcon:IsShown() and F.pill.readyText:GetText() == tostring(M.readyN), "ready part")
		-- tidy off: Kerzo's place, centred, plain key, " · N ready" in ice
		ns.SetIdea("tidy", false)
		local p = box(ns, F.pill)
		T.near(p.x, L.pillOld.x, 0.01)
		T.near(p.w, L.pillOld.w, 0.01)
		T.eq(F.pill.text:GetText(), "Quests " .. M.count .. "/" .. M.max .. " \194\183 |cff62d3ef" .. M.readyN ..
			" ready|r")
		T.eq(F.pill.readyIcon:IsShown(), false)
		T.near(box(ns, F.search).x - L.search.artL, L.search.xOld, 0.01, "box at Kerzo's place")
		ns.SetIdea("badge", true)
		T.eq(F.pill.text:GetText(), "Quests " .. M.count .. "/" .. M.max, "badge on: no ready part")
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
	T.eq(rgb(F.drawerRock), ("%.3f,%.3f,%.3f"):format(w[1] * .8, w[2] * .8, w[3] * .8), "drawer warm x 0.8")
	ns.SetIdea("warm", false)
	T.eq(last(), "1.000,1.000,1.000>0.550,0.550,0.550", "grey, lit from above")
	T.eq(rgb(F.drawerRock), "0.800,0.800,0.800")
	ns.SetIdea("shade", false)
	T.eq(last(), "1.000,1.000,1.000>1.000,1.000,1.000", "flat")
	T.eq(rgb(F.rock), "1.000,1.000,1.000")
	T.eq(rgb(F.drawerRock), "1.000,1.000,1.000")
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
	T.ok(not F.xp.spark:IsShown() and not F.badge:IsShown() and not F.search:IsShown() and hidden(F.knots)
		and not F.pageBlocks.rule.knot:IsShown() and not F.pageBlocks.cap:IsShown(), "all off")
	local calls = counting(ns)
	ns.SetAllIdeas(true)
	for _, name in ipairs({ "RenderXP", "RenderList", "RenderPage", "RenderDrawer", "RenderToolbar", "RenderBadge",
		"ApplyFrameIdeas", "ApplyListIdeas", "ApplyPageIdeas" }) do
		T.ok(calls[name] and calls[name] >= 1, name)
	end
	T.eq(calls.RenderPage, 1, "the page once")
	T.eq(calls.ApplyFrameIdeas, 1, "the frame once")
	T.eq(calls.RenderAll, nil)
	T.ok(F.xp.spark:IsShown() and F.badge:IsShown() and F.search:IsShown() and shown(F.knots)
		and F.pageBlocks.rule.knot:IsShown() and F.pageBlocks.cap:IsShown(), "all on")
end)
