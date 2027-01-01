-- chainrows (round 49, the approved pictures, docs/decisions/chain-panel.md): the chain panel's steps by place: where the
-- strip, places, rows and the line go, their colours and hovers, the second line, the party and XP, the settings for them,
-- picking a step or a place, and scrolling. The folded steps: test_chainfold.lua. Sizes in the picture's pixels (1.8 a unit).
local X = 1.8 -- the picture's pixels a unit

-- before(ns): what to change before it is shown.
local function open(sel, db, before)
	T.MockLog()
	T.FakeQuestie()
	WOW.mapInfo = { [28] = { name = "Western Plaguelands" }, [16] = { name = "Azshara" } }
	local ns = T.Load({ cdb = { selected = sel, drawerWant = true }, db = db or { chainRows = "open" } })
	if before then
		before(ns)
	end
	ns.Show()
	return ns
end

-- A region's box in window units: x, y (down), w, h.
local box = T.box

-- A region's box in the picture's pixels, from the panel's corner.
local function px(ns, r)
	local b = box(ns, r, ns.F.drawer)
	return { x = b.x * X, y = b.y * X, w = b.w * X, h = b.h * X }
end

local function rgb(fs)
	local r, g, b = fs:GetTextColor()
	return { r, g, b }
end

local function sameRGB(got, want, what)
	for i = 1, 3 do
		T.near(got[i], want[i], 1e-6, what)
	end
end

local function rows(ns)
	local out = {}
	for _, row in ipairs(ns.F.chainRows) do
		if row:IsShown() then
			out[#out + 1] = row
		end
	end
	return out
end

local function shown(list)
	local n = 0
	for _, r in ipairs(list) do
		n = n + (r:IsShown() and 1 or 0)
	end
	return n
end

T.test("the panel as drawn in the approved picture: Quest chain | Rewards, places edge to edge, rows, all names one size", function()
	local ns = open(6184)
	local F, C = ns.F, ns.C
	local W = px(ns, F.drawerBody).w
	local steps, rewards = F.chainTabs.tabs[1], F.chainTabs.tabs[2]
	T.near(px(ns, steps).y, 0, 0.01)
	T.near(px(ns, steps).h, 52, 0.01, "the strip as high as the page's chain header")
	T.near(px(ns, steps).w, W / 2, 0.01, "two even halves")
	T.near(px(ns, rewards).x, W / 2, 0.01, "that meet: no dead gap")
	T.eq(steps.label:GetText() .. " | " .. rewards.label:GetText(), "Quest chain | Rewards")
	local mid = px(ns, steps.label)
	T.near(mid.x + mid.w / 2, W / 4, 0.6, "the words in the middle of their half")
	sameRGB(rgb(steps.label), C.chainTabOn, "the view shown")
	sameRGB(rgb(rewards.label), C.chainTab, "the other")
	local list, heads = rows(ns), F.chainHeads
	T.eq(#list, 6, "the whole chain")
	T.eq(shown(heads), 3, "three stretches: Stormwind City, Western Plaguelands, Stormwind City")
	T.eq(heads[2].name:GetText(), "Western Plaguelands")
	for i, w in ipairs({ { 52, "done" }, { 160, "cur" }, { 314, "ahead" } }) do
		local h = px(ns, heads[i])
		T.near(h.y, w[1], 0.05, "place " .. i)
		T.near(h.h, 34, 0.01)
		T.near(h.x, 0, 0.01)
		T.near(h.w, W, 0.01, "edge to edge")
		local name = px(ns, heads[i].name)
		T.near(name.x, 20, 0.01, "its name at the left, as on Rewards (the user, 23 Dec 2026: \"unindent the zone names\")")
		T.eq(select(2, heads[i].name:GetFont()), ns.Type.heading, "a size over them (round 59, \"1A, bigger names\")")
		-- its capitals are 17 px high in the game, a step's 15 (its middle 15 down its row): as much air over the name as under it
		local at = name.y + name.h / 2 - ns.Layout.head.ink * ns.Type.heading * X - h.y
		T.near(at, 23, 0.6, "its middle")
		local over, under = at - 17 / 2, 34 + 6 + 15 - 15 / 2 - (at + 17 / 2)
		T.near(over + 1.5, under, 0.7, "half way between the line over it and its first step's words") -- (words stand 1.5 low)
		sameRGB(rgb(heads[i].name), C.placeName[w[2]], "place " .. i .. "'s name")
	end
	local want = { -- y, height, the step's title, its second line
		{ 92, 30, "[60] The First and the Last" },
		{ 122, 30, "[60] Honor the Dead" },
		{ 200, 53, "[60] Flint Shadowmore", true },
		{ 253, 53, "[60] The Eastern Plagues", true },
		{ 354, 53, "[60] The Blightcaller Cometh", true },
		{ 407, 53, "[60] Order Must Be Restored", true },
	}
	for k, w in ipairs(want) do
		local row = list[k]
		local b = px(ns, row)
		T.near(b.x, 0, 0.01, "row " .. k)
		T.near(b.w, W, 0.01, "edge to edge")
		T.near(b.y, w[1], 0.05, "row " .. k .. " y")
		T.near(b.h, w[2], 0.05, "row " .. k .. " height")
		T.eq((row.title:GetText():gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")), w[3])
		T.eq(row.sub:IsShown(), w[4] == true, "row " .. k .. ": a second line until it is done")
		T.near(px(ns, row.title).x, 45, 0.01)
		local state = k < 3 and "done" or k == 3 and "current" or "ahead"
		sameRGB(rgb(row.title), C.rowTitle[state], "row " .. k .. "'s title")
		T.eq(row.title:GetText():sub(1, 10), ns.DrawerKit.Code(C.rowLevel[state]), "its level quieter")
		local _, size = row.title:GetFont()
		T.eq(size, ns.Type.body, "every step a size over its second line, yours too (the user, 23 Dec 2026: \"A\")")
		T.eq(select(2, row.sub:GetFont()), ns.Type.small)
	end
	T.eq(list[3].sub:GetText(), "Ready to turn in", "your step, its goals met")
	sameRGB(rgb(list[3].sub), C.done, "in the turn-in green")
	T.near(px(ns, F.drawer).h, 407 + 53 + 10 + 60, 0.1, "the panel as tall as its content, with its foot")
	sameRGB(rgb(list[3].title), C.chainYou, "yours in the gold of its piece of the line")
	sameRGB(rgb(heads[2].name), C.chainYou, "and so is its place's name")
end)
-- your step's name white again, with no light behind it
T.catches('current = hex("ffd128")', "current = { 1, 1, 1 }")
-- more air under a place's name than over it
T.catches("mid = px(23), after", "mid = px(17), after")
-- the steps' names as small as what is under them
T.catches("title = ns.Text(row, R.", "title = ns.Text(row, R.sub.")

T.test("Highlight current zone switched: your place's name in the chain at once", function()
	local ns = open(6184)
	local head = ns.F.chainHeads[2]
	T.eq(head.state, "cur", "fixture: your place")
	sameRGB(rgb(head.name), ns.C.placeName.cur, "highlighted")
	ns.KeepSettings({ zoneHigh = false })
	sameRGB(rgb(head.name), ns.C.zone, "as a zone's in the list")
	ns.KeepSettings({ zoneHigh = true })
	sameRGB(rgb(head.name), ns.C.placeName.cur, "highlighted again")
end)
-- the switch waits for the next change of the heading
T.catches("tostring(kind), tostring(own) }", "tostring(kind) }")

T.test("what to do stands under its step, from the level's bracket on, whatever the level (round 73); no light behind any step", function()
	local ns = open(6184)
	local W, list = px(ns, ns.F.drawerBody).w, rows(ns)
	ns.F.drawerChain.rows[4].level = 8
	ns.RenderChainPanel()
	for k = 3, 6 do
		local sub = px(ns, list[k].sub)
		T.near(sub.x, px(ns, list[k].title).x, 0.05, "row " .. k .. ": in line with the level")
		T.near(sub.x, 45, 0.05, "row " .. k .. ": where every step starts")
	end
	T.near(list[4].sub:GetWidth() * X / ns.Layout.k, W - 45 - 20, 0.05, "to the same right edge")
	for k, r in ipairs(list) do -- (the user, 23 Dec 2026: "get rid of the highlight of the current quest … that white highlight")
		for _, t in ipairs({ r:GetRegions() }) do
			T.ok(not t:IsShown() or t:GetObjectType() == "FontString", "row " .. k .. " at rest: words only")
		end
	end
end)
-- what to do under the name again, not the level
T.catches('TOPLEFT", row, "TOPLEFT", U(startOf(row.data)', 'TOPLEFT", row, "TOPLEFT", U(28 + startOf(row.data)')
-- a light behind your step again
T.catches("or row.picked or false", 'or row.picked or row.data.state == "current"')

T.test("one light under the pointer, edge to edge, gone with it; the step on the page lit between two lines", function()
	local ns = open(6184)
	local C, R = ns.C, ns.Layout.chainRow
	local list = rows(ns)
	local function look(row)
		local n = 0
		for _, t in ipairs(row.edges) do
			n = n + (t:IsShown() and 1 or 0)
		end
		return (row.light:IsShown() and tostring(row.light._colorTex[4]) or "-") .. " " .. n
	end
	local function lit(c)
		return { math.min(1, c[1] * R.lit), math.min(1, c[2] * R.lit), math.min(1, c[3] * R.lit) }
	end
	for k, row in ipairs(list) do
		T.eq(look(row), "- 0", "row " .. k .. " at rest")
	end
	local paler = {} -- yours: a gold as bright as it goes, towards white
	for i, v in ipairs(C.rowTitle.current) do
		paler[i] = v + (1 - v) * (R.lit - 1)
	end
	for _, k in ipairs({ 1, 3, 4 }) do -- yours too
		WOW.RunScript(list[k], "OnEnter")
		T.eq(look(list[k]), R.hot .. " 0", "row " .. k .. " under the pointer")
		T.near(px(ns, list[k].light).w, px(ns, list[k]).w, 0.01, "all of it")
		sameRGB(rgb(list[k].title), k == 3 and paler or lit(C.rowTitle[k == 1 and "done" or "ahead"]), "its words light up")
		WOW.RunScript(list[k], "OnLeave")
		T.eq(look(list[k]), "- 0")
		sameRGB(rgb(list[k].title), C.rowTitle[k == 1 and "done" or k == 3 and "current" or "ahead"], "and go back")
	end
	list[5]:Click()
	WOW.Advance(1)
	list = rows(ns)
	T.eq(look(list[5]), R.pick .. " 2", "the step on the page")
	T.eq(look(list[3]), "- 0", "yours as it is: the line marks it")
	sameRGB(rgb(list[5].title), lit(C.rowTitle.ahead), "the picked title")
	list[5]:Click()
	T.eq(look(rows(ns)[5]), "- 0", "let go")
end)
-- your step does not light under the pointer
T.catches("row.over or row.picked or false", '(row.over or row.picked) and row.data.state ~= "current"')

T.test("a step is green once finished, gold while it is yours, off-white to come, whatever the quest names wear (the user, 25 Dec 2026)", function()
	local ns = open(6184)
	local function inks()
		local out = {}
		for k, row in ipairs(rows(ns)) do
			out[k] = ("%.3f %.3f %.3f "):format(row.title:GetTextColor()) .. row.title:GetText():sub(1, 10)
		end
		return table.concat(out, ", ")
	end
	local list = rows(ns)
	local green, gold, grey = rgb(list[1].title), rgb(list[3].title), rgb(list[4].title)
	T.ok(green[2] > green[1] + 0.2 and green[2] > green[3] + 0.2, "finished: green")
	T.ok(gold[1] > 0.95 and gold[2] > 0.75 and gold[3] < 0.3, "yours: gold")
	T.ok(math.min(unpack(grey)) > 0.5 and math.max(unpack(grey)) - math.min(unpack(grey)) < 0.15, "to come: off-white")
	local was = inks()
	for _, c in ipairs(ns.Logic.QUEST_NAMES) do
		ns.SetColor("names", c[1])
		WOW.Advance(1)
		T.eq(inks(), was, c[2])
	end
	for _, k in ipairs(ns.Logic.QUEST_KINDS) do
		ns.SetColor(k.title, "6aa9ee")
		ns.SetColor(k.no, "6aa9ee")
	end
	WOW.Advance(1)
	T.eq(inks(), was, "the player's own for every kind")
	T.eq(#ns.errors, 0)
end)
-- a step in its quest's colour
T.catches("local name, level = C.rowTitle[s], C.rowLevel[s]", "local name, level = { ns.QuestTitleRGB(r) }, C.rowLevel[s]")

-- The pieces of bar g: { top, foot } each, in the picture's pixels, from the top down (each art has 1 clear round
-- it).
local function pieces(ns, g)
	local out = {}
	for i = 1, g.n do
		local y0, y1
		for _, t in ipairs(g.steps[i]) do
			if t:IsShown() then
				local b = px(ns, t)
				y0, y1 = math.min(y0 or b.y, b.y), math.max(y1 or 0, b.y + b.h)
			end
		end
		out[i] = { y0 + 1, y1 - 1, g.steps[i][2]._calls.SetGradient }
	end
	table.sort(out, function(a, b)
		return a[1] < b[1]
	end)
	return out
end

-- A gradient's middle is colour c's, lit `gloss` to one side.
local function drawnIn(g, c, gloss, what)
	for i, k in ipairs({ "r", "g", "b" }) do
		T.near(g[2][k] + g[3][k], math.min(1, c[i] * (1 + gloss)) + c[i] * (1 - gloss), 0.08, what)
	end
end

-- The bars shown: the slots, one a place, from the top down.
local function slots(ns)
	local out = {}
	for _, g in ipairs(ns.F.chainLine.slots) do
		if g.n > 0 then
			out[#out + 1] = g
		end
	end
	return out
end

-- The chain in hand drawn again with its rows' states (and steps) as `set` makes them; back(): as they were.
local function restate(ns, set)
	local was = {}
	for k, row in ipairs(rows(ns)) do
		local r = row.data
		was[k] = { r, r.state, r.step }
		set(r, k)
	end
	ns.F.chainRowsKey = nil
	ns.RenderChainPanel()
	return function()
		for _, o in ipairs(was) do
			o[1].state, o[1].step = o[2], o[3]
		end
	end
end

T.test("a bar to each place, beside its steps only, a piece a step: green behind you, yours gold, softly lit, black to come", function()
	local ns = open(6184)
	local F, C, N, G = ns.F, ns.C, ns.Layout.chainLine, ns.Layout.groove
	local list, bars, k = rows(ns), slots(ns), 0
	T.eq(#bars, 3, "a bar a place")
	for i, g in ipairs(bars) do
		local p, rim, foot, name = pieces(ns, g), px(ns, g.rim[1]), px(ns, g.rim[3]), px(ns, F.chainHeads[i].name)
		T.eq(#p, 2, "a piece for each of its two steps")
		for n, piece in ipairs(p) do
			k = k + 1
			local row, state = px(ns, list[k]), list[k].data.state
			local done, mine = state == "done", state == "current"
			T.near(piece[1], row.y + 2.5, 0.6, "piece " .. k .. " as high as its step")
			T.near(piece[2], row.y + row.h - 0.5, 0.6, "what to do under its name too")
			T.near(n == 2 and piece[1] - p[1][2] or 3, 3, 0.6, "3 between two, as in the header's")
			drawnIn(piece[3], done and C.chainDone or mine and C.chainYou or { 0, 0, 0 }, k > 3 and 0 or G.gloss, "piece " .. k)
			T.near(piece[3][2].a, k > 3 and N.ahead or 1, 1e-6, "black to come, nearly all of it")
			if row.h < 40 then -- the words stand 1.5 low
				T.near((piece[1] + piece[2]) / 2, row.y + 15 + 1.5, 1, "its middle level with its step's words")
			end
		end
		T.eq(g.lights[1]:IsShown(), i == 2, "the light at yours alone")
		-- the slot's edge is 4 inside its art's
		T.near(rim.x + 4, name.x, 1, "its left edge under the name's")
		T.ok(rim.x + rim.w - 4 < px(ns, list[k].title).x - 10, "clear of its steps' words")
		T.ok(rim.y + 4 > name.y + name.h / 2 + 17 / 2, "from under the name")
		if i < 3 then
			T.ok(foot.y + foot.h - 4 < px(ns, F.chainHeads[i + 1]).y, "to over the next place")
		end
	end
	-- none in hand (the last step handed in elsewhere); on the first; two quests in one step
	local back = restate(ns, function(r, n)
		r.state = n < 5 and "done" or "next"
	end)
	bars = slots(ns)
	T.eq(bars[2].lights[1]:IsShown(), false, "none of it yours: no light")
	drawnIn(pieces(ns, bars[2])[1][3], C.chainDone, G.gloss, "nor gold")
	back()
	back = restate(ns, function(r, n)
		r.state = n == 1 and "current" or "next"
	end)
	bars = slots(ns)
	T.ok(bars[1].lights[1]:IsShown() and not bars[2].lights[1]:IsShown(), "the light goes with you")
	drawnIn(pieces(ns, bars[1])[1][3], C.chainYou, G.gloss, "yours the first")
	back()
	back = restate(ns, function(r)
		r.step = r.step == 4 and 3 or r.step
		r.state = r.step == 3 and (r.state == "current" and "next" or "current") or r.state
	end)
	local p = pieces(ns, slots(ns)[2])
	T.eq(#p, 1, "two quests of one step: one piece, as in the header's bar")
	T.near(p[1][2] - p[1][1], 53 * 2 - 3, 1, "beside both")
	drawnIn(p[1][3], C.chainYou, G.gloss, "yours, whichever of them is")
	back()
end)
-- no light round your step's piece
T.catches("\t\t\tns.GrooveLight(g, p[1], p[2])\n", "")
-- every step green, done or not
T.catches("main[#main + 1], side = { from, to, r.state }, nil", 'main[#main + 1], side = { from, to, "done" }, nil')
-- two quests of one step as two pieces
T.catches("if r.step == last then", "if false then")
-- the steps to come lit again
T.catches("c and C[c] or BLACK,", "c and C[c] or C.chainEmpty,")

T.test("a fork (the user, 27 Dec 2026): the quests the last step opens under a heading of their own, no bar beside them; what one needs, in red", function()
	local function drawn(what, choice)
		local ns = open(6184, { chainRows = "yours" })
		ns.Questie.Reset() -- (another chain than the one drawn)
		ns.Questie.AddNeeds(T.Fork(ns.SelectedChain(), what, choice))
		ns.Redraw({ chain = true })
		return ns, rows(ns)
	end
	local ns, list = drawn("Opens 2 quests")
	local F, C = ns.F, ns.C
	T.eq(#list, 8, "six steps, two quests")
	T.eq(F.chainHeads[4].name:GetText(), "Opens 2 quests")
	T.ok(px(ns, F.chainHeads[4]).y > px(ns, list[6]).y and px(ns, F.chainHeads[4]).y < px(ns, list[7]).y, "between the steps and the quests")
	T.eq(#slots(ns), 3, "a bar for each place alone")
	T.eq(list[7].sub:IsShown(), false, "one you can take: its name alone")
	T.eq(list[8].sub:GetText(), "Needs level 99", "always said")
	sameRGB(rgb(list[8].sub), C.note.failed, "in red")
	local sums = ns.Logic.GoldSums(ns.SelectedChain(), function()
		return 1
	end)
	T.eq(sums.all, 6, "what they pay is no part of the chain's")
	list[8]:Click()
	T.eq(ns.StepOnPage().title, "Another Way", "a click: its page")
	-- what you have: in green, and said too when nothing is missing
	local last, good = ns.SelectedChain().rows[8], ns.DrawerKit.Code(C.note.past)
	local function says(need, have)
		last.need, last.have = need, have
		ns.Redraw({ chain = true })
		return list[8].sub:GetText(), px(ns, list[8]).h
	end
	local text, h = says("Needs level 99", "and Fishing")
	T.eq(text, "Needs level 99 " .. good .. "and Fishing|r")
	T.eq((says(nil, "Needs Fishing")), good .. "Needs Fishing|r")
	-- too long for one line: the whole of it, the row as much higher
	local _, high = says("Needs level 60 and Honored with the Argent Dawn")
	T.ok(high > h + 10, "a second line")
	T.eq(list[8].sub._calls.SetWordWrap[1], true)
	_, high = says(nil, "Needs Honored with the Argent Dawn and Leatherworking")
	T.eq(high, h, "nothing missing: one line, cut short")
	_, high = says("Needs level 99")
	T.eq(high, h, "and back")
	T.eq(list[8].sub._calls.SetWordWrap[1], false)
	-- one of two: a step like any, its bar with it
	ns, list = drawn("Choose 1 of 2", true)
	T.eq(ns.F.chainHeads[4].name:GetText(), "Choose 1 of 2")
	local bars = slots(ns)
	T.eq(#bars, 4)
	T.eq(#pieces(ns, bars[4]), 1, "one piece beside both")
	-- one that opens while yours is in the log
	ns = open(6184, { chainRows = "yours" })
	ns.SelectedChain().rows[4].during = true
	ns.Redraw({ chain = true })
	T.eq(rows(ns)[4].sub:GetText(), "Opens during this quest")
	sameRGB(rgb(rows(ns)[4].sub), ns.C.rowSub, "nothing wrong with it")
end)
T.catches("\t\t\tif r.fork then\n\t\t\t\tbreak\n\t\t\telseif at then", "\t\t\tif at then")
T.catches('stateOf(r) == "current" or r.need or r.have or r.during or picked', 'stateOf(r) == "current" or picked')
T.catches("need and C.note.failed or C.rowSub", "C.rowSub")
T.catches("if not r.need then", "if not (r.need or r.have) then")
T.catches("two and R.sub.more + R.sub.lh + longer(r)", "two and R.sub.more + R.sub.lh")
T.catches("p = what and { name = what } or", "p =")

-- What is shown on a heading's sheet s, in the picture's pixels under the heading's top: from, to; none: nil.
local function reach(ns, h, s)
	local y0, y1
	for i = 1, s.n do
		local b = box(ns, s.pool[i], h)
		y0, y1 = math.min(y0 or b.y * X, b.y * X), math.max(y1 or 0, (b.y + b.h) * X)
	end
	return y0, y1
end

-- 6184 with a map of the Western Plaguelands (your place); explored: all of it, which the client lays over the bare map.
local function mapped(explored, db, before)
	WOW.mapArt[28] = { layer = { layerWidth = 1004, layerHeight = 669, tileWidth = 1004, tileHeight = 669 }, tiles = { 28 } }
	C_MapExplorationInfo = explored and { GetExploredMapTextures = function(ui)
		return { { textureWidth = 1004, textureHeight = 669, offsetX = 0, offsetY = 0, fileDataIDs = { ui + 9000 } } }
	end } or {}
	local real = C_MapExplorationInfo
	return open(6184, db, before), real
end

-- The pieces shown on sheet s of heading h, in the picture's pixels from its top left: { x, y, w, h, their texture }, left to right.
local function laid(ns, h, s)
	local out = {}
	for i = 1, s.n do
		local b = box(ns, s.pool[i], h)
		out[i] = { b.x * X, b.y * X, b.w * X, b.h * X, s.pool[i] }
	end
	table.sort(out, function(a, b)
		return a[1] < b[1]
	end)
	return out
end

T.test("the name of a zone's place on its map: half way down all its steps, at the right; a long one further in (round 59)", function()
	local real = C_MapExplorationInfo
	for _, c in ipairs({ { nil, 356 }, { 338, 338 } }) do
		local ns = mapped(false, nil, function(ns)
			ns.Layout.headSpots[28] = { 170, 279, 0.5 } -- its name's middle at 600, 300 on the map
			ns.Layout.chainPlace.wide[28] = c[1] and c[1] / X
		end)
		C_MapExplorationInfo = real
		local heads = ns.F.chainHeads
		local p, tall = laid(ns, heads[2], heads[2].sheet)[1], px(ns, heads[3]).y - px(ns, heads[2]).y
		local at = p[5]._calls.SetTexCoord
		T.near(at[1] * 1004 + c[2] - p[1], 600, 0.05, c[1] and "a long name further in" or "across")
		T.near(at[3] * 669 + tall / 2 - p[2], 300, 0.05, "half way down")
	end
end)
-- a zone's place named beside the zone's name
T.catches("mid = tall / 2, dim", "mid = P.mid, dim")
-- a long place's name runs off the panel
T.catches("= P.wide[p.ui] or P.", "= P.")

T.test("a zone's map that starts inside the panel comes in past its torn edge", function()
	local real = C_MapExplorationInfo
	local ns = mapped(false, nil, function(ns)
		ns.Layout.headSpots[28] = { -334, 282, 0.4 } -- its name 96 from the map's left
	end)
	C_MapExplorationInfo = real
	local h = ns.F.chainHeads[2]
	local p = laid(ns, h, h.sheet)
	T.near(p[1][1], 356 - 96 + 24, 0.05, "past the torn edge")
	T.near(p[1][5]._calls.SetGradient[2].a, 0, 1e-6, "from nothing there")
end)
-- a map's torn edge inside the panel
T.catches("if cut.from and o.edge", "if false")

T.test("the shade over a map: soft at both ends, past its longest line; none with no picture (round 59)", function()
	local real = C_MapExplorationInfo
	local ns = mapped(false, { chainRows = "mine" })
	C_MapExplorationInfo = real
	local heads, list, Q = ns.F.chainHeads, rows(ns), ns.Layout.chainPlace.shade
	local h, W, far = heads[2], ns.Layout.wing.w * X, 0
	for _, fs in ipairs({ h.name, list[3].title, list[3].sub, list[4].title }) do
		far = math.max(far, px(ns, fs).x + math.min(px(ns, fs).w, fs:GetStringWidth() * X / ns.Layout.k))
	end
	local p = laid(ns, h, h.shade)
	T.eq(#p, 3, "in, along, out")
	T.near(p[1][1], 0, 0.01, "from the panel's left")
	T.near(p[3][1] + p[3][3], math.min(W, math.max(330, far + 62)), 0.6, "ends past the longest line")
	T.near(p[2][5]._calls.SetGradient[2].a, Q.a, 1e-6, "light where the map is faint")
	T.near(p[2][5]._calls.SetGradient[3].a, Q.full, 1e-6, "stronger where it comes in")
	local ramp = p[3][5]._calls.SetTexCoord
	T.near(ramp[1], 0.75, 1e-6, "whole there")
	T.near(ramp[2], 0.25, 1e-6, "gone at its end")
	T.near(p[2][4], px(ns, heads[3]).y - px(ns, h).y, 0.05, "as far down as the next place")
	T.ok(p[1][5].sub > h.sheet.pool[1].sub, "over the map")
	T.eq(heads[1].shade.n .. " " .. heads[3].shade.n, "0 0", "with no picture: none")
	ns.Party.fake = 4
	ns.RenderDrawer()
	p = laid(ns, h, h.shade)
	T.near(p[3][1] + p[3][3], W, 0.6, "to the end, under the party at the right")
	ns.Party.fake = nil
end)
-- the shade ends under a long step's words
T.catches("max(Q.least, far + Q.past)", "Q.least")
-- no shade under the party at the right
T.catches("return room > 0 and w - R.r or far", "return far")
-- a shade with no picture under it
T.catches("\telseif b.laid then\n", "\telse\n")

T.test("a place's map goes on down behind its steps to the next place, under their light; no black behind a name (round 59)", function()
	local real = C_MapExplorationInfo
	local ns = mapped(false)
	C_MapExplorationInfo = real
	local heads, list = ns.F.chainHeads, rows(ns)
	local h, last, nextY = heads[2], px(ns, list[4]), px(ns, heads[3]).y
	local top, foot = reach(ns, h, h.sheet)
	T.near(top, 0, 0.05, "from its name's top")
	T.near(foot, nextY - px(ns, h).y, 0.05, "to the next place's")
	T.ok(foot + px(ns, h).y > last.y + last.h, "past its last step")
	for i = 1, h.sheet.n do
		T.eq(#(h.sheet.pool[i]._masks or {}), 1, "going out towards there")
	end
	T.ok(h:GetFrameLevel() < list[3]:GetFrameLevel(), "under the steps and their light")
	T.eq(heads[1].sheet.n .. " " .. heads[3].sheet.n, "0 0", "with no map: nothing behind the name, no black either")
	T.eq(heads[1].rule.n, 0, "the first place: the strip's own line is over it")
	for i = 2, 3 do
		local from, to = reach(ns, heads[i], heads[i].rule)
		T.near(from, 0, 0.01, "a thin line over place " .. i)
		T.ok(to < 2.1, "one")
	end
end)
-- a place's map ends under its name
T.catches("(s, p, w, b.tall, b.", "(s, p, w, P.h, b.")
-- a second line under the strip's own
T.catches("if not first then\n\t\tA.Line(b.rule", "if true then\n\t\tA.Line(b.rule")

T.test("another scale of the UI: the chain's thin lines are whole pixels of the screen thick there too, at once", function()
	local ns = open(3509)
	ns.TurnChainFold() -- every place out
	WOW.Advance(1)
	local real, seen = GetPhysicalScreenSize, {}
	for _, of in ipairs({ 1440, 1050, 2160 }) do -- (as many pixels down the same height)
		function GetPhysicalScreenSize()
			return 2560, of
		end
		WOW.Say("UI_SCALE_CHANGED")
		local one = UIParent:GetHeight() * UIParent:GetEffectiveScale() / (ns.Layout.k * ns.frame:GetEffectiveScale() * of)
		local n, thick = 0, math.max(1, math.floor(ns.Layout.chainPlace.line.h / one + 0.5)) * one
		for _, h in ipairs(ns.F.chainHeads) do
			for i = 1, h:IsShown() and h.rule.n or 0 do
				n = n + 1
				T.near(h.rule.pool[i]:GetHeight(), ns.U(thick), 1e-6, "a place's line at " .. of)
			end
		end
		T.ok(n > 0, "fixture: places with a line over them")
		seen[#seen + 1] = thick
	end
	T.ok(seen[1] ~= seen[2] and seen[2] ~= seen[3], "fixture: not one thickness at them all")
	GetPhysicalScreenSize = real
end)
-- the pixel measured once and never again
T.catches("\tns.MeasurePixel()\n\tif now.chain", "\tif now.chain")
-- the lines kept as they were at the old scale
T.catches("{ w, ns.Pixel(), looks, tostring(b.kind)", "{ w, looks, tostring(b.kind)")

T.test("a place's map is as strong where you explored, which lies there twice, as where it lies there once", function()
	local real = C_MapExplorationInfo
	for _, explored in ipairs({ false, true }) do
		local ns = mapped(explored)
		C_MapExplorationInfo = real
		local h, P = ns.F.chainHeads[2], ns.Layout.chainPlace
		for _, at in ipairs({ 0.21, 0.43, 0.67, 0.9 }) do -- (between the pieces' ends)
			local x, clear, n = at * ns.Layout.wing.w, 1, 0
			for i = 1, h.sheet.n do
				local add = h.sheet.pool[i].add -- (what is over its own light)
				local b, g = box(ns, h.sheet.pool[i], h), h.sheet.pool[i]._calls.SetGradient
				if not add and x >= b.x and x < b.x + b.w then
					clear, n = clear * (1 - g[2].a - (g[3].a - g[2].a) * (x - b.x) / b.w), n + 1
				end
			end
			local c, want = P.come, nil
			for i = 2, #c do
				if at >= c[i - 1][1] and at <= c[i][1] then
					want = P.strong.cur * (c[i - 1][2] + (c[i][2] - c[i - 1][2]) * (at - c[i - 1][1]) / (c[i][1] - c[i - 1][1]))
				end
			end
			T.eq(n, explored and 2 or 1, "how often it lies there")
			T.near(1 - clear, want, 0.012, "at " .. at .. " of the panel, " .. n .. " times")
		end
	end
end)
-- a place's map stronger where you explored
T.catches("o.all and Logic.Explored(cut.pieces) and eachOfTwo(stops) or ", "")

T.test("the chain and its header show their zone maps whatever the list's Zone headings are, and how strong (the user, 24 Dec 2026)", function()
	local real = C_MapExplorationInfo
	local ns = mapped(false)
	C_MapExplorationInfo = real
	-- every piece shown behind the places, their shades, and in the header on the page
	local function drawn()
		local out, maps = {}, 0
		local function sheet(on, s)
			for i = 1, s.n do
				local t, g = s.pool[i], s.pool[i]._calls.SetGradient or {}
				local b, c0, c1 = box(ns, t, on), g[2] or {}, g[3] or {}
				maps = maps + (t._texture == 28 and 1 or 0)
				out[#out + 1] = ("%s %.3f %.3f %.3f %.3f %.4f %.4f %.4f %.4f %s"):format(tostring(t._texture), b.x, b.y, b.w, b.h, c0.r or -1,
					c0.a or -1, c1.r or -1, c1.a or -1, tostring(t.grey))
			end
		end
		for _, h in ipairs(ns.F.chainHeads) do
			if h:IsShown() then
				sheet(h, h.sheet)
				sheet(h, h.shade)
			end
		end
		sheet(ns.F.chainBar, ns.F.chainBar.band.s)
		return table.concat(out, "\n"), maps
	end
	ns.OpenSwap()
	local was, maps = drawn()
	T.ok(ns.F.chainBar:IsShown() and maps > 1, "fixture: a map in the panel and in the header")
	for _, c in ipairs(ns.Logic.TEX_HEADS) do
		for _, strong in ipairs({ 10, 100 }) do
			ns.KeepSettings({ texHeads = c[1] })
			ns.KeepSettings({ texHeadsStrong = strong })
			ns.RenderDrawer()
			ns.RenderPage()
			T.eq(drawn(), was, c[2] .. " at " .. strong)
		end
	end
	T.eq(#ns.errors, 0)
end)
-- the chain loses its zone maps with the list's headings
T.catches("pic = ns.ChainPlace(pt)", "pic = ns.HeadPictures() and ns.ChainPlace(pt) or nil")

T.test("a place is a heading only: no click, no light, no tooltip (the user, 23 Dec 2026)", function()
	local ns = open(6184)
	local n = 0
	for _, h in ipairs(ns.F.chainHeads) do
		if h:IsShown() then
			n = n + 1
			T.eq(h:GetObjectType(), "Frame", "no button")
			T.eq(h:IsMouseEnabled(), false, "the pointer goes through it")
			T.eq(h:GetScript("OnEnter"), nil)
		end
	end
	T.eq(n, 3)
end)
-- a place takes the pointer again
T.catches('function K.MakeHead(parent)\n\tlocal b = CreateFrame("Frame",', 'function K.MakeHead(parent)\n\tlocal b = CreateFrame("Button",')

T.test("Logic.ChainParts: a stretch each time the place changes; an unknown place joins the steps before, else after", function()
	local ns = T.Load()
	local function part(rows, places)
		local out = {}
		for i, p in ipairs(ns.Logic.ChainParts(rows, function(r)
			return places[r.id]
		end)) do
			out[i] = ("%s %d-%d %s k%d z%s [%s]"):format(p.name or "-", p.first, p.last, p.state, p.k, tostring(p.z),
				table.concat(p.steps, ","))
		end
		return table.concat(out, " | ")
	end
	local function row(id, step, state, zone)
		return { id = id, step = step, state = state, zone = zone }
	end
	local A, B = { at = { name = "Ashenvale", k = 0, z = 331 } }, { at = { name = "Blackrock Spire", k = 1, z = 1583 } }
	T.eq(part({ row(1, 1, "done"), row(2, 2, "done"), row(3, 3, "current"), row(4, 4, "next"), row(5, 5, "future") },
		{ A, A, B, B, A }), "Ashenvale 1-2 done k0 z331 [1,2] | Blackrock Spire 3-4 cur k1 z1583 [3,4] | "
		.. "Ashenvale 5-5 ahead k0 z331 [5]")
	T.eq(part({ row(1, 1, "done"), row(2, 2, "current"), row(3, 3, "next") }, { {}, A, {} }),
		"Ashenvale 1-3 cur k0 z331 [1,2,3]", "unknown: the first with the next, the last with the one before")
	T.eq(part({ row(1, 1, "current"), row(2, 2, "next") }, {}), "- 1-2 cur k0 znil [1,2]", "nothing known: one, no name")
	T.eq(part({ row(1, 1, "current", "Durotar"), row(2, 2, "next", "Durotar") }, {}),
		"Durotar 1-2 cur k0 znil [1,2]", "the quest's own zone when Questie has no place")
	T.eq(part({ row(1, 4, "done"), row(2, 4, "done"), row(3, 5, "current") }, { A, A, A }),
		"Ashenvale 1-3 cur k0 z331 [4,5]", "two quests on one step count once")
	local rows = { row(1, 1, "current"), row(2, 2, "next"), row(3, 2, "future"), row(4, 3, "future"), row(5, 3, "future") }
	for i = 2, 5 do
		rows[i].choice = "Choose 1 of 2"
	end
	T.eq(part(rows, { A }), "Ashenvale 1-1 cur k0 z331 [1] | Choose 1 of 2 2-3 ahead k0 znil [2] | Choose 1 of 2 4-5 ahead k0 znil [3]",
		"two choices on end: a heading each")
end)
T.catches(" or r.choice and r.step ~= last then", " then")

T.test("the whole chain, scrolled to your step whenever it comes into view; an ordinary redraw leaves the scroll", function()
	local ns = open(3509)
	local F, S = ns.F, ns.S
	local V = ns.DrawerKit.StepsView
	ns.TurnChainFold() -- its finished steps slid out (test_chainfold.lua)
	WOW.Advance(1)
	T.eq(#rows(ns), 19, "all 19 quests of 3509's chain, done ones and same-titled steps too")
	T.ok(F.drawerThumb:IsShown(), "a long chain scrolls")
	local cur
	for k, row in ipairs(rows(ns)) do
		T.eq(row.index, k)
		cur = row.data.state == "current" and k or cur
	end
	ns.SetDrawer(false)
	ns.SetDrawer(true)
	local H = ns.DrawerKit.ChainAreaH()
	local want = math.min(F.chainPlan.rows[cur].y - ns.Layout.wing.jump, V.total - H)
	want = math.max(0, want)
	local function back(what)
		T.near(S.panel.off, want, 1e-6, what)
		ns.ScrollDrawer(5)
		T.ok(S.panel.off ~= want, "fixture: scrolled")
	end
	back("your step in view, the steps before it over it")
	ns.Hide()
	ns.Show()
	back("the window shown again")
	ns.SetDrawer(false)
	ns.SetDrawer(true)
	back("the panel opened again")
	ns.SelectQuest(3566)
	T.ok(S.panel.off <= math.max(0, V.total - ns.DrawerKit.ChainAreaH()) + 1e-6, "a short chain: held at its end")
	ns.SelectQuest(3509)
	back("another quest and back")
	local off = S.panel.off
	ns.RenderDrawer()
	T.eq(S.panel.off, off, "an ordinary redraw leaves your scroll alone")
end)

T.test("scrolling: the panel at the map's height, the slim bar, its drag, the wheel, the soft ends", function()
	local ns = open(3509)
	local F, L = ns.F, ns.Layout
	local V = ns.DrawerKit.StepsView
	ns.TurnChainFold() -- the finished steps out: more than the soft end's height to scroll
	WOW.Advance(1)
	T.near(box(ns, F.drawerBody).h, L.mmBox.map.h, 0.01, "the long chain's panel as tall as the map")
	local grip = F.drawerGrip
	T.ok(F.drawerThumb.grip == grip and grip:IsShown() and grip:IsMouseEnabled(), "a grip over the bar")
	local top, foot = F.chainFades.steps[1], F.chainFades.steps[2]
	ns.ScrollDrawer(-10000)
	T.ok(not top:IsShown() and foot:IsShown(), "at the top: only the foot fades")
	T.eq(foot:GetAlpha(), 1)
	T.ok(box(ns, foot).h > L.chainPlace.h, "it reaches a line of text wherever the view cuts the steps")
	T.ok(foot:GetFrameLevel() > rows(ns)[1]:GetFrameLevel() and foot:GetFrameLevel() > F.chainLine.on:GetFrameLevel(),
		"over the rows and their line")
	do -- the bar drags (ns.ThumbDrag), directly, then goes back to the top
		local H, total = ns.DrawerKit.ChainAreaH(), V.total
		local run = H - L.lbar.top -- its track, clear of the line over it
		local th = ns.BarLength(run, H / total)
		local scale = F.drawerArea:GetEffectiveScale()
		WOW.cursorY = 1000
		WOW.RunScript(grip, "OnMouseDown", "LeftButton")
		WOW.cursorY = 1000 - ns.U(4) * scale
		WOW.NextFrame()
		T.near(ns.S.panel.off, math.min(total - H, 4 * (total - H) / (run - th)), 0.001, "4 down the track")
		WOW.cursorY = 1000
		WOW.NextFrame()
		T.eq(ns.S.panel.off, 0, "back to the top")
		WOW.RunScript(grip, "OnMouseUp", "LeftButton")
	end
	do -- beside their words
		local tb, ab = box(ns, F.drawerThumb), box(ns, F.drawerArea)
		local rr = box(ns, rows(ns)[1])
		T.near(ab.x + ab.w - (tb.x + tb.w), L.lbar.r, 0.01, "lbar.r in from the edge")
		T.ok(rr.x + rr.w - ns.U(L.chainRow.r) <= tb.x + 1e-6, "in the room at the rows' right")
		WOW.Advance(0.1)
		T.eq(F.drawerThumb:GetAlpha(), L.barFade.dim, "there, dim, with the pointer elsewhere")
		WOW.mouseOver[F.drawerBody] = true
		WOW.Advance(1)
		T.eq(F.drawerThumb:GetAlpha(), 1, "bright with the pointer on the chain")
		WOW.mouseOver[F.drawerBody] = nil
		WOW.Advance(1)
		T.eq(F.drawerThumb:GetAlpha(), L.barFade.dim, "dim again when it leaves")
		T.ok(not F.tabThumb:IsVisible() and F.drawerThumb:IsVisible(), "the steps' alone")
		ns.S.panel.view = "rewards"
		ns.DrawerKit.PlaceViews()
		T.ok(not F.drawerThumb:IsVisible(), "gone with its view")
		ns.S.panel.view = "steps"
		ns.DrawerKit.PlaceViews()
	end
	-- text goes on whole pixels of the screen by itself, art doesn't: all of it stands on one, at rest and on the way
	local function between()
		local _, _, _, _, y = F.drawerContent:GetPoint(1)
		local n = y / ns.Pixel()
		T.near(y, ns.S.panel.off, ns.Pixel() / 2 + 1e-6, "where it is scrolled to, to the nearest pixel")
		return math.abs(n - math.floor(n + 0.5))
	end
	WOW.RunScript(F.drawerBody, "OnMouseWheel", -1)
	for _ = 1, 5 do
		WOW.Advance(0.03)
		T.near(between(), 0, 1e-6, "on a whole pixel on its way")
	end
	WOW.Advance(1)
	T.near(ns.S.panel.off, math.min(L.wing.wheel, V.total - ns.DrawerKit.ChainAreaH()), 0.01, "one wheel step")
	T.near(between(), 0, 1e-6, "and at its end")
	T.ok(top:IsShown(), "the top fades too")
	ns.ScrollDrawer(10000)
	T.eq(foot:IsShown(), false, "at the end the foot is clear")
	ns.ScrollDrawer(-L.chainPlace.after - L.chainRow.foot)
	T.eq(foot:IsShown(), false, "clear too with only the empty end left under it")
	ns.ScrollDrawer(-L.chainFade.full)
	T.near(foot:GetAlpha(), 1, 1e-6, "full over a row still to come")
end)
-- the steps left between two pixels: their bars smeared
T.catches("U(ns.Whole(off))", "U(off)")
-- the panel fades as if more were to come over its empty end
T.catches(", v.total - v.air - ", ", v.total - ")

-- The other members of the party: Ana is on 6184 (the current step) by the game's own API; Bo by Questie's sync.
local function party(ns, boOn)
	WOW.inGroup = true
	WOW.party = { { name = "Ana", full = "Ana-Realm", quests = { [6184] = true } },
		{ name = "Bo", full = "Bo-Other", quests = {} } }
	WOW.addons.Questie = true
	local old = QuestieLoader.ImportModule
	local comms = { GetQuest = function(_, id)
		return boOn[id] and { ["Bo-Other"] = {} } or nil
	end }
	QuestieLoader.ImportModule = function(self, name)
		if name == "QuestieComms" then
			return comms
		end
		return old(self, name)
	end
	WOW.Fire("GROUP_ROSTER_UPDATE")
end

T.test("the party on each step: the quest list's pill on its name's line, the names under the pointer", function()
	local ns = open(6184, { chainRows = "open" })
	local F, L = ns.F, ns.Layout
	for _, row in ipairs(rows(ns)) do
		T.eq(row.party, nil, "out of a group: nothing made")
	end
	F.drawerChain.rows[4].title = "The Eastern Plagues, and What Came After Them"
	party(ns, { [F.drawerChain.rows[4].id] = true })
	ns.CheckChainParty() -- the watchdog: the party changed, the panel is drawn again
	local list = rows(ns)
	local cur, nxt = list[3], list[4]
	T.eq(cur.party.label:GetText(), "1", "Ana on your step (the game's API)")
	T.eq(cur.party.icon:GetTexture(), ns.MEDIA .. "PartyIcon")
	T.eq(nxt.party.label:GetText(), "1", "Bo on the next step: Questie's sync sees steps you aren't on")
	T.eq(list[1].party, nil, "nobody on a done step")
	local pb = px(ns, nxt.party)
	T.near(pb.w, 44, 0.05, "as wide as the list's")
	T.near(pb.x + pb.w, px(ns, nxt).w - 20, 0.05, "at the right")
	T.near(pb.y + pb.h / 2, px(ns, nxt).y + 15, 0.05, "on its name's middle")
	T.ok(px(ns, nxt.title).x + px(ns, nxt.title).w <= pb.x - L.chainRow.clear * X + 1e-6, "the title cut short of it")
	local function names(row)
		WOW.RunScript(row.party, "OnEnter")
		local out = {}
		for i, l in ipairs(WOW.tooltip.lines) do
			out[i] = l.text
		end
		return table.concat(out, " | ")
	end
	T.eq(names(cur), "On this step | Ana | 1 of 2 in your party")
	T.ok(cur.over and cur.light:IsShown(), "the row stays lit under it")
	WOW.RunScript(cur.party, "OnLeave")
	T.eq(cur.over, nil)
	-- another member, the same count: the names follow within a second
	WOW.party[1] = { name = "Cid", full = "Cid-Realm", quests = { [6184] = true } }
	WOW.Advance(1.05)
	T.eq(cur.party.label:GetText(), "1")
	T.eq(names(cur), "On this step | Cid | 1 of 2 in your party")
	WOW.party[2].quests[6184] = true
	ns.CheckChainParty()
	T.eq(cur.party.label:GetText(), "2")
	T.eq(names(cur), "On this step | Cid | Bo | The whole party")
	nxt.party:Click()
	T.eq(ns.S.panel.pick, 4, "a click there picks the step")
	WOW.inGroup = false
	ns.CheckChainParty()
	T.eq(rows(ns)[3].party:IsShown(), false, "left the group: gone")
end)
-- the party's signature counts members but not who: another member doesn't redraw
T.catches('.. ":" .. table.concat(names, ",") ', "")
-- a step's title runs under the party's count
T.catches("w - x - R.r - room", "w - x - R.r")

T.test("which rows have the second line (the setting Show what to do), and what it says: what to do, else where", function()
	local ns = open(6184, {})
	local chain = ns.F.drawerChain
	T.eq(ns.Setting("chainRows"), "mine", "yours and the picked one by default")
	local function lines()
		local out = {}
		for k, row in ipairs(rows(ns)) do
			out[k] = (row.sub:IsShown() and "2" or "1") .. chain.rows[k].state:sub(1, 1)
		end
		return table.concat(out, " ")
	end
	T.eq(lines(), "1d 1d 2c 1n 1f 1f")
	rows(ns)[1]:Click()
	T.eq(lines(), "2d 1d 2c 1n 1f 1f", "a picked one has it, done or not")
	T.eq(rows(ns)[1].sub:GetText(), "Speak with Mathias Shaw")
	rows(ns)[1]:Click()
	ns.KeepSettings({ chainRows = "open" })
	T.eq(ns.db.chainRows, "open")
	T.eq(lines(), "1d 1d 2c 2n 2f 2f", "not completed: yours and every step after it")
	T.eq(rows(ns)[4].sub:GetText(), ns.Logic.ShortObjective(chain.rows[4].obj), "what to do")
	ns.KeepSettings({ chainRows = "all" })
	T.eq(lines(), "2d 2d 2c 2n 2f 2f", "every step")
	chain.rows[4].obj = nil
	ns.F.chainRowsKey = nil
	ns.RenderChainPanel()
	T.eq(rows(ns)[4].sub:GetText(), "Western Plaguelands", "nothing known of what to do: where")
	ns.db.chainRows = 7
	ns.LoadSettings()
	T.eq(ns.Setting("chainRows"), "mine", "a bad save: as it comes")
end)
-- a step with nothing known of what to do has an empty line under it
T.catches("return Logic.ShortObjective(r.obj) or Logic.StepWhere(r)", "return Logic.ShortObjective(r.obj)")

T.test("what to do is one line however long, cut short: yours and the picked one's too (round 59); the page has it whole", function()
	local ns = open(6184, {})
	local chain, F = ns.F.drawerChain, ns.F
	local text = "Get 2 Thorium Bars, 1 Golden Rod, 8 Hi-Explosive Bombs, and 8 Unstable Triggers for Smokey LaRue"
	for _, k in ipairs({ 3, 4 }) do
		chain.rows[k].obj = text .. "."
	end
	ns.M.byId[6184].ready = false
	ns.S.panel.pick = 4
	ns.RenderChainPanel()
	local list = rows(ns)
	for _, k in ipairs({ 3, 4 }) do
		local row = list[k]
		T.eq(row.sub:GetText(), text, "row " .. k .. ": all of it given, the client cuts it")
		T.ok(row.sub:GetStringWidth() > row.sub:GetWidth(), "fixture: longer than its room")
		T.eq(row.sub._calls.SetWordWrap[1], false, "on one line, ending in an ellipsis")
		T.near(px(ns, row).h, 53, 0.05, "row " .. k .. " as high as with a short one")
	end
	T.near(px(ns, list[5]).y - px(ns, list[3]).y, 2 * 53 + 8 + 34 + 6, 0.05, "the next place straight after them")
	ns.S.panel.pick = nil
	list[4]:Click()
	WOW.Advance(1)
	T.eq(F.pageStep, chain.rows[4].id, "fixture: a click shows it on the page")
	T.eq(F.pageEntry.obj, text .. ".", "there the whole of it")
end)
-- a long objective runs on to a second line
T.catches("SetMaxLines(1) -- a line break in the text starts no second one", "SetWordWrap(true)")
-- room for two lines of the objective kept under a step
T.catches("two and R.sub.more + ", "two and R.sub.more + 2 * ")

T.test("a pick is kept in view, clear of the soft ends; the same pick drawn again keeps the scroll", function()
	local ns = open(3509)
	local F, L = ns.F, ns.Layout
	ns.ScrollDrawer(-10000)
	local K, H = ns.DrawerKit, ns.DrawerKit.ChainAreaH()
	local k
	for i = #F.chainRows, 1, -1 do -- the first row the foot cuts
		local at = F.chainPlan.rows[i]
		k = at and at.y + at.h > H and i or k
	end
	F.chainRows[k]:Click()
	WOW.Advance(1)
	local at = F.chainPlan.rows[k]
	T.near(ns.S.panel.off, math.min(at.y + at.h + L.chainFade.foot, K.StepsView.total) - K.ChainAreaH(), 0.01,
		"it glides up clear of the foot's fade")
	ns.ScrollDrawer(-10000)
	ns.RenderDrawer() -- the same pick drawn again (a kill credit)
	WOW.Advance(1)
	T.eq(ns.S.panel.off, 0, "the scroll stays where you put it")
	rows(ns)[2]:Click()
	WOW.Advance(1)
	T.eq(ns.S.panel.off, 0, "a pick in view: no scroll")
end)

-- Records ns.SetPick's calls from now on (the pick's one setter, CO5): each { pick, obj, mapZ }.
local function picks(ns)
	local got, set = {}, ns.SetPick
	ns.SetPick = function(pick, obj, mapZ)
		got[#got + 1] = { pick, obj, mapZ }
		return set(pick, obj, mapZ)
	end
	return got
end

T.test("each pick through ns.SetPick: a click lets the zone go; new rows, the step only", function()
	local ns = open(6184)
	local F = ns.F
	local list = rows(ns)
	local got = picks(ns)
	ns.S.panel.obj, ns.S.panel.mapZ = "end", 28 -- a picked place and its zone
	list[4]:Click()
	T.same(got[1], { 4, "end" }, "a row's click: its step; the zone let go, the turn-in's mark kept")
	list[4]:Click()
	T.eq(ns.S.panel.pick, nil, "the same step again: let go")
	list[3]:Click()
	T.eq(ns.S.panel.pick, nil, "your own step is your quest's page")
	list[4]:Click()
	ns.S.panel.obj, ns.S.panel.mapZ = "end", 28
	local n = #got
	ns.S.panel.sig = "the rows before" -- the chain read anew, its rows others (compared by ranges and titles)
	ns.Questie.Reset()
	ns.RenderDrawer()
	T.same(got[n + 1], { nil, "end", 28 }, "new rows: the step goes, the place and zone stay")
	list[5]:Click()
	ns.SelectQuest(3509)
	T.eq(ns.S.panel.pick, nil, "a new selected quest lets the pick go")
end)
-- a row's click keeps the picked zone
T.catches("or nil, ns.S.panel.obj, nil", "or nil, ns.S.panel.obj, ns.S.panel.mapZ")
-- new chain rows let the place go too
T.catches("P.sig = sig\n\t\t\tns.SetPick(nil, P.obj, P.mapZ)", "P.sig = sig\n\t\t\tns.SetPick(nil, nil, nil)")

T.test("ns.SetPick on a redraw: a place or zone gone, or a step out of range, only that goes; a new quest, all", function()
	local ns = open(6184)
	local S, F = ns.S, ns.F
	T.ok(F.mapCtx, "the map's context")
	local got = picks(ns)
	local function redraw(pick, obj, mapZ)
		S.panel.pick, S.panel.obj, S.panel.mapZ = pick, obj, mapZ
		local n = #got
		ns.RenderDrawer()
		return got[n + 1]
	end
	T.same(redraw(4, 99, 28), { 4, nil, 28 }, "a place the quest doesn't have: the step and zone kept")
	T.same(redraw(4, nil, 99999), { 4 }, "a zone the quest doesn't touch: the step kept")
	T.same(redraw(99, "end", 28), { nil, "end", 28 }, "a step the chain doesn't have: the place and zone kept")
	ns.S.panel.sel = nil -- the pane last drew another quest
	T.same(redraw(4, "end", 28), {}, "a new quest: the step, the place and the zone go")
	S.panel.pick, S.panel.obj, S.panel.mapZ = 4, "end", 28
	ns.ResetStep()
	T.same(got[#got], {}, "ResetStep: all three")
end)
-- a place gone lets the step go too
T.catches("ns.SetPick(S.panel.pick, nil", "ns.SetPick(nil, nil")
-- a zone gone lets the step go too
T.catches("ns.SetPick(S.panel.pick, S", "ns.SetPick(nil, S")
-- a step out of range lets the place go too
T.catches("if P.pick and not (chain and chain.rows[P.pick]) then\n\t\tns.SetPick(nil, P.obj, P.mapZ)",
	"if P.pick and not (chain and chain.rows[P.pick]) then\n\t\tns.SetPick(nil, nil, nil)")
-- ResetStep keeps the step
T.catches("function ns.ResetStep()\n\tns.SetPick(nil, nil, nil)", "function ns.ResetStep()\n\tns.SetPick(ns.S.panel.pick, nil, nil)")
-- a new quest keeps the old one's place
T.catches("S.panel = fresh(S.sel)", "S.panel.sel = S.sel")
-- a place gone lets the zone go too
T.catches("(S.panel.pick, nil, S.panel.mapZ", "(S.panel.pick, nil, nil")

T.test("Logic.ShortObjective: the first sentence, up to 'and bring ...', without the giver or an ending place; StepWhere", function()
	local ns = T.Load()
	local Lg = ns.Logic
	local cases = {
		{ "Fill the Jade Phial and bring it back to Corithras Moonrage in Dolanaar.", "Fill the Jade Phial" },
		{ "Bring the Partially Filled Vessel to Corithras Moonrage in Dolanaar.",
			"Bring the Partially Filled Vessel to Corithras Moonrage" },
		{ "Speak with Tenaron Stormgrip atop Aldrassil in Shadowglen.", "Speak with Tenaron Stormgrip" },
		{ "Bring the Drained Vessel to Lariia in the Temple of the Moon in Darnassus.", "Bring the Drained Vessel to Lariia" },
		{ "Bring 10 Webwood Venom Sacs to Gilshalan Windwalker at Aldrassil.",
			"Bring 10 Webwood Venom Sacs to Gilshalan Windwalker" },
		{ "Kill 8 Gnolls, then return to Marshal Dughan.", "Kill 8 Gnolls" },
		{ "Collect 5 gems in a hurry.", "Collect 5 gems in a hurry" },
		{ "In Darnassus, speak to Mathrengyl.", "In Darnassus, speak to Mathrengyl" },
		{ "Scour the Eastern Plaguelands for clues. If you find any, return them to Flint Shadowmore.",
			"Scour the Eastern Plaguelands for clues" },
		-- the giver's lead-in goes, the verb capitalised; "in the <anything>" is a place (the chain panel round, 14 Dec 2026)
		{ "Commander Althea Ebonlocke of Darkshire wants you to kill 8 Skeletal Warriors and 6 Skeletal Mages.",
			"Kill 8 Skeletal Warriors and 6 Skeletal Mages" },
		{ "Commander Althea Ebonlocke of Darkshire wants you to kill 20 Plague Spreaders in the eastern Raven Hill mausoleum.",
			"Kill 20 Plague Spreaders" },
		{ "Mayor Oakley would like you to speak with Smith Ott.", "Speak with Smith Ott" },
		{ "Tell her she wants you to stay.", "Tell her she wants you to stay" },
		{ "Find and speak with Elder Mistpaw and Elder Pinespeaker within Barkskin Burrow.",
			"Find and speak with Elder Mistpaw and Elder Pinespeaker within Barkskin Burrow" },
		{ "Find the map and speak with Elder Mistpaw.", "Find the map" },
		{ "", nil },
	}
	for _, c in ipairs(cases) do
		T.eq(Lg.ShortObjective(c[1]), c[2], c[1])
	end
	T.eq(Lg.ShortObjective(nil), nil)
	T.eq(Lg.StepWhere({ start = { zone = "Teldrassil" }, ["end"] = { zone = "Darnassus" } }), "Teldrassil to Darnassus")
	T.eq(Lg.StepWhere({ zone = "Teldrassil", ["end"] = { zone = "Teldrassil" } }), "Teldrassil")
end)

T.test("the selected quest leaving the log while a step is picked lets the pick go", function()
	local ns = open(6184)
	rows(ns)[4]:Click()
	T.eq(ns.S.panel.pick, 4)
	WOW.RemoveQuest(6184)
	WOW.Advance(1)
	T.ok(ns.S.sel ~= 6184, "another quest is selected")
	T.eq(ns.S.panel.pick, nil, "the pick went with it")
end)

T.test("the chain rebuilt for the same quest keeps the pick when its rows are the same, lets it go when not", function()
	local ns = open(6184)
	rows(ns)[4]:Click()
	T.eq(ns.S.panel.pick, 4)
	ns.Redraw({ chain = true })
	T.eq(ns.S.panel.pick, 4, "the same chain keeps it")
	ns.Questie.Reset(true) -- every model rebuild resets the chain cache (a kill credit, build 3's review)
	ns.Redraw({ chain = true })
	T.eq(ns.S.panel.pick, 4, "a new table with the same rows keeps it")
	local Q = ns.Questie
	local keep = Q.Chain
	Q.Chain = function(id)
		local c = keep(id)
		local out = {}
		for k, v in pairs(c) do
			out[k] = v
		end
		out.rows = {}
		for i, r in ipairs(c.rows) do
			out.rows[i] = r
		end
		table.remove(out.rows, 1)
		return out
	end
	ns.Redraw({ chain = true })
	Q.Chain = keep
	T.eq(ns.S.panel.pick, nil, "rows that differ: the pick goes")
	T.eq(ns.F.pageStep, nil, "and your quest is on the page again")
end)

-- ns.Text draws one line (SetWordWrap(false)): the stub's GetStringHeight wraps a long text, so it counts one high.
local function lineBox(ns, r)
	local b = box(ns, r)
	local calls = rawget(r, "_calls")
	if r:GetObjectType() == "FontString" and calls and calls.SetWordWrap and calls.SetWordWrap[1] == false then
		local _, size = r:GetFont()
		local h = size * 1.15 * r:GetEffectiveScale()
		if not r._points[1][1]:find("^TOP") then -- it hangs by its middle
			b.y = b.y + (b.h - h) / 2
		end
		b.h = h
	end
	return b
end

local PARTS = { "title", "sub", "party" }

-- What overflows or overlaps in the chain pane: rows out of the pane or on the row above, parts out of their row or
-- on one another. Empty: nothing.
local function crowding(ns)
	local pane, prev, out = box(ns, ns.F.drawerBody), nil, {}
	local function inside(b, of)
		return b.x >= of.x - 1e-6 and b.x + b.w <= of.x + of.w + 1e-6 and b.y >= of.y - 1e-6
			and b.y + b.h <= of.y + of.h + 1e-6
	end
	for k, row in ipairs(rows(ns)) do
		local rb = box(ns, row)
		if rb.x < pane.x - 1e-6 or rb.x + rb.w > pane.x + pane.w + 1e-6 then
			out[#out + 1] = "row " .. k .. " out of the pane"
		end
		if prev and prev.y + prev.h > rb.y + 1e-6 then
			out[#out + 1] = "row " .. k .. " on the row above"
		end
		prev = rb
		local parts = {}
		for _, key in ipairs(PARTS) do
			local r = row[key]
			if r and r:IsVisible() and not (r.GetText and (r:GetText() or "") == "") then
				local b = lineBox(ns, r)
				parts[#parts + 1] = { key, b }
				if not inside(b, rb) then
					out[#out + 1] = "row " .. k .. "'s " .. key .. " out of its row"
				end
			end
		end
		for i = 1, #parts do
			for j = i + 1, #parts do
				local a, b = parts[i][2], parts[j][2]
				local pair = parts[i][1] .. " and " .. parts[j][1]
				if math.min(a.x + a.w, b.x + b.w) - math.max(a.x, b.x) > 1e-6
					and math.min(a.y + a.h, b.y + b.h) - math.max(a.y, b.y) > 1e-6 then
					out[#out + 1] = "row " .. k .. "'s " .. pair .. " overlap"
				end
			end
		end
	end
	return table.concat(out, "; ")
end

T.test("at the game's widths the chain pane's rows and words stay in the pane, nothing on anything else", function()
	T.MockLog()
	T.FakeQuestie()
	WOW.mapInfo = { [28] = { name = "Western Plaguelands" }, [16] = { name = "Azshara" } }
	local ns = T.Load({ cdb = { selected = 6184, drawerWant = true } })
	ns.Show()
	T.eq(#rows(ns), 6, "fixture: six steps drawn")
	T.near(box(ns, ns.F.drawerBody).w, ns.Layout.mm.chain.w, 0.01, "the drawer's own width, as at the mock's")
	T.eq(crowding(ns), "", "the second line on yours")
	ns.KeepSettings({ chainRows = "all" })
	WOW.inGroup = true
	WOW.party = { { name = "Ana", full = "Ana-Realm", quests = {} }, { name = "Bo", full = "Bo-Other", quests = {} } }
	for _, r in ipairs(ns.F.drawerChain.rows) do
		WOW.party[1].quests[r.id], WOW.party[2].quests[r.id] = true, true
	end
	ns.CheckChainParty()
	T.eq(rows(ns)[1].party.label:GetText(), "2", "fixture: the party on every step")
	T.eq(crowding(ns), "", "every row two lines, the party's pill on each")
	ns.KeepSettings({ chainRows = "mine" })
	T.eq(crowding(ns), "", "one-line rows: the pill left of the XP")
	ns.KeepSettings({ mapChain = "far" })
	WOW.Advance(0.5)
	T.eq(ns.DrawerIsOpen(), true, "far: the chain shown")
	T.eq(crowding(ns), "", "far")
end)
