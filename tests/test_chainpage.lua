-- chainpage (round 49, the approved pictures, docs/decisions/chain-panel.md): the quest page's chain header ("Step 3 of 6",
-- what comes next, every step in one groove, the band it shares with the panel's strip) and a chain step on the page in your
-- quest's place, on the chain 6184 (Flint Shadowmore, 6 steps, you on 3). Sizes in the picture's pixels (1.8 a unit).
local X = 1.8
local TOL = 0.01

local function open(opts)
	opts = opts or {}
	T.MockLog()
	T.FakeQuestie(opts.questie)
	WOW.mapInfo = { [28] = { name = "Western Plaguelands" }, [16] = { name = "Azshara" } }
	local ns = T.Load({ db = opts.db, cdb = { selected = opts.sel or 6184, drawerWant = opts.shut ~= true } })
	ns.Show()
	ns.OpenSwap()
	WOW.Advance(1)
	return ns
end

-- A screen pixel `of` as big as the picture's (1: as on the user's screen).
local function screen(ns, of)
	function GetPhysicalScreenSize()
		return 2560, 768 * X / (of * ns.Layout.k * ns.frame:GetEffectiveScale())
	end
	WOW.Say("DISPLAY_SIZE_CHANGED")
end

local function px(ns, r, of)
	local b = T.box(ns, r, of or ns.F.chainBar)
	return { x = b.x * X, y = b.y * X, w = b.w * X, h = b.h * X }
end

local function rgb(fs, want, what)
	local r, g, b = fs:GetTextColor()
	T.near(r, want[1], 1e-6, what)
	T.near(g, want[2], 1e-6, what)
	T.near(b, want[3], 1e-6, what)
end

local function plain(fs)
	return (fs:GetText():gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end

local function over(f)
	WOW.RunScript(f, "OnEnter")
end

local function off(f)
	WOW.RunScript(f, "OnLeave")
end

-- What piece i of the header's bar covers: its left and right ends (its art has 1 clear round it).
local function piece(ns, i)
	local x0, x1
	for _, t in ipairs(ns.F.chainBar.bar.steps[i] or {}) do
		if t:IsShown() then
			local b = px(ns, t)
			x0, x1 = math.min(x0 or b.x, b.x), math.max(x1 or 0, b.x + b.w)
		end
	end
	return x0 and x0 + 1, x1 and x1 - 1
end

-- The colour piece i is drawn in, and how strong: the middle of its light.
local function colour(ns, i)
	local g = ns.F.chainBar.bar.steps[i][2]._calls.SetGradient
	return { (g[2].r + g[3].r) / 2, (g[2].g + g[3].g) / 2, (g[2].b + g[3].b) / 2 }, g[2].a
end

local function same(a, c)
	local off = 0
	for k = 1, 3 do
		off = off + math.abs(a[k] - (math.min(1, c[k] * 1.24) + c[k] * 0.76) / 2)
	end
	return off < 0.12
end

----------------------------------------
-- The header
----------------------------------------
T.test("the chain header: 52 high across the page under the Back strip's line; the words; the text starts under it", function()
	local ns = open()
	local F = ns.F
	local b = F.chainBar
	T.ok(b:IsVisible())
	local at, page = px(ns, b, ns.frame), px(ns, F.page, ns.frame)
	T.near(at.x, page.x, TOL, "from the page's edge")
	T.near(at.w, page.w, TOL, "to the other")
	T.near(at.y, page.y, TOL, "right under the header")
	T.near(at.h, 52, TOL, "as the row over it")
	T.eq(plain(b.word), "Step 3 of 6")
	T.near(px(ns, F.pageArea, ns.frame).y, page.y + 52, TOL, "the text scrolls under it")
	T.near(F.pageStack[1].top * X, 17, TOL, "17 under it")
	T.near(px(ns, b.word).x, ns.Layout.ps.padL * X, TOL, "the words from where the page's start")
	screen(ns, 1)
	local N, slot = ns.Layout.chainBar.next, px(ns, b.bar.rim[1])
	local mid = slot.y + slot.h / 2
	T.near(mid, 36, 0.5, "the bar's middle, on a whole pixel of the screen")
	T.near((N.y - 0.3 * N.font) * X, 8.8, 0.1, "the air over the words' capitals (0.6 of the size), then as much:")
	T.near(mid - 6 - (N.y + 0.3 * N.font) * X, 10, 1, "from them to the slot, 12 high")
	T.near(52 - 2 - mid - 6, 8, 0.5, "under it, as over the words")
	-- the frame's line between the header row and the page stays, over the bar
	local line = F.pageLine and F.pageLine[1]
	T.ok(line and line:IsShown(), "the frame line above it")
	T.ok(px(ns, line, ns.frame).y <= at.y + TOL, "above the bar, not under it")
	-- a quest with no chain: none, the text at the page's top
	ns.SelectQuest(92069)
	T.eq(b:IsShown(), false, "no chain")
	T.near(px(ns, F.pageArea, ns.frame).y, px(ns, F.page, ns.frame).y, TOL)
	ns.SelectQuest(6184)
	T.ok(b:IsShown())
end)

-- The bar's `total` pieces, yours at `cur`: from one to the next `gap` apart, yours 54 / 34 of another, all in whole screen pixels;
-- ends where the page's words do. Returns how wide it is with its slot's ends, and one piece.
local function bar(ns, total, cur, gap)
	local b = ns.F.chainBar
	T.eq(b.bar.n, total, "a piece for each step")
	local w = px(ns, b).w
	local first, one = piece(ns, cur == 1 and 2 or 1)
	one = one - first
	local at
	for i = 1, total do
		local x0, x1 = piece(ns, i)
		T.near(x1 - x0, i == cur and math.floor(one * 54 / 34 + 0.5) or one, 0.02, "step " .. i .. "'s length")
		if at then
			T.near(x0 - at, gap, 0.02, "the gap before step " .. i)
		end
		at = x1
	end
	T.near(at, w - 28.8 - 3, 0.5, "to 28.8 from the right, the slot's end past it")
	T.near(one, math.floor(one + 0.5), 0.02, "a whole number of pixels")
	return at - piece(ns, 1) + 6, one
end

T.test("the header's bar: a piece a step, yours longer; it grows with the chain, never past the most the name takes", function()
	local ns = open() -- step 3 of 6, ready to turn in: yours still, as in the list
	local C = ns.C
	screen(ns, 1)
	local w, one = bar(ns, 6, 3, 3)
	T.near(one, 34, 0.02)
	T.near(w, 5 * 37 + 54 + 6, 0.05)
	for i = 1, 6 do
		local c, a = colour(ns, i)
		T.ok(same(c, i < 3 and C.chainDone or i == 3 and C.chainYou or { 0, 0, 0 }), "step " .. i .. "'s colour")
		T.near(a, i > 3 and ns.Layout.chainLine.ahead or 1, 1e-6, "step " .. i .. ": to come, as dark as on the open chain's line")
	end
	local b = ns.F.chainBar
	T.ok(b.bar.light:IsShown(), "yours softly lit")
	local l, x0, x1 = px(ns, b.bar.light), piece(ns, 3)
	T.near(l.x + l.w / 2, (x0 + x1) / 2, TOL, "round its middle")
	ns.SelectQuest(3509) -- step 11 of 19
	T.eq(plain(b.word), "Step 11 of 19")
	w, one = bar(ns, 19, 11, 2)
	T.ok(w <= 262 and w > 262 - 19, "no longer than the name's most: " .. w)
	T.ok(one < 34, "its steps shorter")
	T.ok(same(colour(ns, 10), C.chainDone) and same(colour(ns, 11), C.chainYou), "ten done, then yours")
	ns.SelectQuest(6184)
	T.eq(b.bar.n, 6)
	T.eq(piece(ns, 7), nil, "the long chain's other pieces gone")
end)
-- your own step green on the bar before it is handed in
T.catches("local c = i < cur and", "local c = i <= cur and")
-- the steps to come lighter in the header than down the open chain
T.catches("i == shown and C.chainEmpty or BLACK", "C.chainEmpty")
-- a short chain's bar as wide as a long one's
T.catches("local one = math.min", "local one = math.max")

T.test("the header's steps on another screen: every one and every gap as long as the next, in whole pixels", function()
	local ns = open({ sel = 3509 })
	local left, top = ns.F.chainBar:GetLeft() * X, ns.F.chainBar:GetTop() * X
	for _, of in ipairs({ 0.7, 0.96, 1.4 }) do
		screen(ns, of)
		local one, gap, at
		for i = 1, 19 do
			local x0, x1 = 1e9, 0
			for _, t in ipairs(ns.F.chainBar.bar.steps[i]) do
				local b = px(ns, t)
				x0, x1 = math.min(x0, b.x), math.max(x1, b.x + b.w)
				for what, v in pairs({ across = (left + b.x) / of, down = (top - b.y) / of, foot = (top - b.y - b.h) / of }) do
					T.near(v - math.floor(v + 0.5), 0, 1e-3, what .. ": on a whole pixel of the screen, step " .. i .. " at " .. of)
				end
			end
			if i ~= 11 then
				one = one or x1 - x0
				T.near(x1 - x0, one, 1e-3, "step " .. i .. " at " .. of)
			end
			if at then
				gap = gap or x0 - at
				T.near(x0 - at, gap, 1e-3, "the gap before step " .. i .. " at " .. of)
			end
			at = x1
		end
	end
end)
-- steps a part of a screen pixel long: no two drawn alike
T.catches("\tone = px * math.max(1, math.floor(one / px + 0.01))\n", "")
-- a groove on the window's pixels, not the screen's: smeared
T.catches("return math.floor((v + at) / px + 0.5) * px - at", "return math.floor(v / px + 0.5) * px")

T.test("what comes next: its name at the bar's right end, cut to its room; two at once; after the last step, that", function()
	local ns = open()
	local b, Logic = ns.F.chainBar, ns.Logic
	T.eq(plain(b.next) .. ": " .. plain(b.name), "Next: The Eastern Plagues")
	local n, x, w = px(ns, b.name), px(ns, b.next), px(ns, b).w
	T.near(n.x + n.w, w - 28.8, 0.2, "ends with the bar")
	T.near(n.x - x.x - x.w, 9, 0.2, "9 after the word")
	rgb(b.next, ns.C.chainNext)
	-- another step on the page: what follows that one, its piece of the bar brighter
	ns.F.chainRows[5]:Click()
	T.eq(plain(b.word) .. ": " .. plain(b.name), "Step 5 of 6: Order Must Be Restored")
	T.near(select(2, colour(ns, 5)), 0.6, 1e-6, "the step shown")
	T.near(select(2, colour(ns, 6)), ns.Layout.chainLine.ahead, 1e-6)
	ns.F.chainRows[6]:Click()
	T.eq(plain(b.name), "The last step")
	T.eq(b.next:IsShown(), false)
	-- too long a name: cut, the two together no wider than the bar can be
	local chain = ns.SelectedChain()
	local was = chain.rows[4].title
	chain.rows[4].title = "The Very Long Name of a Quest Nobody Could Fit in This"
	ns.F.chainRows[3]:Click()
	b.key = nil
	ns.PageKit.PlaceBar()
	T.ok(plain(b.name):find("^The Very Long.*%.%.%.$"), plain(b.name))
	n, x = px(ns, b.name), px(ns, b.next)
	T.ok(n.x + n.w - x.x <= 262.3, "in 262 together, not " .. (n.x + n.w - x.x))
	chain.rows[4].title = was
	-- pure: the first of the step, and how many more come with it
	local function row(step, title)
		return { step = step, title = title }
	end
	local fork = { rows = { row(1, "A"), row(2, "B"), row(2, "C"), row(2, "D"), row(3, "E") } }
	T.same({ Logic.StepAfter(fork, 1) }, { "B", 2 })
	T.same({ Logic.StepAfter(fork, 2) }, { "E", 0 })
	T.eq(Logic.StepAfter(fork, 3), nil, "nothing after the last")
	local rows = ns.SelectedChain().rows
	local extra = { step = 4, title = "Another of Step Four", state = "ahead", id = 1 }
	rows[#rows + 1] = extra
	b.key = nil
	ns.PageKit.PlaceBar()
	T.eq(plain(b.name), "The Eastern Plagues +1", "two at once")
	rows[#rows] = nil
end)
-- a long next quest's name runs over the bar's most
T.catches("b.name:GetStringWidth() / L.k > room", "false")

T.test("the header over the step's own map; a map with no pictures: the stone alone", function()
	local w = T.FakeMap()
	local ns = open()
	w.deliver()
	local b = ns.F.chainBar
	local function maps() -- the pieces of a map in it, and how far right they come from
		local n, from = 0, 1e9
		for i = 1, b.band.s.n do
			local t = b.band.s.pool[i]
			if t._texture == "MAP:28" then
				n, from = n + 1, math.min(from, px(ns, t).x)
			end
		end
		return n, from
	end
	local function grey() -- how much of the map's colour is gone
		for _, p in ipairs(b.band.s.lights) do
			if p.t._texture == "MAP:28" then
				return p.t.grey
			end
		end
	end
	T.eq(ns.ChainPlace(ns.ChainPart(ns.SelectedChain(), 3)).ui, 28, "the Western Plaguelands")
	T.eq(maps(), 0, "the client has no pictures of it")
	WOW.mapArt[28] = { layer = { layerWidth = 1004, layerHeight = 669, tileWidth = 1004, tileHeight = 669 }, tiles = { "MAP:28" } }
	WOW.Fire("MAP_EXPLORATION_UPDATED")
	ns.RenderPage()
	local n, from = maps()
	T.ok(n > 0, "it has now")
	T.near(from, 0.2 * px(ns, b).w, TOL, "from behind the words on")
	T.eq(grey(), 0, "all of its colour")
end)

T.test("the header and the panel's strip: one band; the pointer lights the one it is on edge to edge, dimmer while pressed", function()
	local ns = open()
	local F, L = ns.F, ns.Layout
	local b, tabs = F.chainBar, F.chainTabs.tabs
	T.ok(ns.MapChainOpen())
	for i, t in ipairs(tabs) do
		T.near(px(ns, t, ns.frame).y, px(ns, b, ns.frame).y, TOL, "on one line " .. i)
		T.near(px(ns, t, ns.frame).h, px(ns, b, ns.frame).h, TOL)
	end
	T.near(px(ns, tabs[1]).w, px(ns, tabs[2]).w, TOL, "two even halves")
	for what, on in pairs({ header = b, steps = tabs[1], rewards = tabs[2] }) do
		over(on)
		WOW.Advance(1)
		for other, x in pairs({ header = b, steps = tabs[1], rewards = tabs[2] }) do
			T.near(x.band.at, other == what and 1 or 0, 1e-6, other .. " with the pointer on " .. what)
		end
		local x0, x1 = 1e9, 0
		for i = 1, on.band.s.n do
			local q = px(ns, on.band.s.pool[i], on)
			x0, x1 = math.min(x0, q.x), math.max(x1, q.x + q.w)
		end
		T.near(x0, 0, TOL, what .. ": from its edge")
		T.near(x1, px(ns, on, on).w, TOL, what .. ": to the other")
		WOW.RunScript(on, "OnMouseDown", "LeftButton")
		WOW.Advance(1)
		T.near(on.band.at, L.chainBand.press, 1e-6, "pressed")
		WOW.RunScript(on, "OnMouseUp", "LeftButton")
		off(on)
		WOW.Advance(1)
		T.near(on.band.at, 0, 1e-6, "off again")
	end
end)

T.test("a click anywhere on the header shows the chain, then hides it: a little brighter while open, the tooltip says which", function()
	local ns = open({ shut = true })
	local b, B = ns.F.chainBar, ns.Layout.chainBar
	T.eq(ns.DrawerIsOpen(), false)
	T.eq(b.band.lit, 1)
	over(b)
	T.eq(WOW.tooltip.lines[2].text, "Show the chain over the map")
	b:Click()
	T.ok(ns.DrawerIsOpen())
	T.eq(CleanQuestLogCharDB.drawerWant, true, "the wish saved")
	T.eq(WOW.tooltip.lines[2].text, "Hide the chain over the map", "the tooltip follows")
	T.eq(b.band.lit, B.open)
	b:Click()
	T.eq(ns.DrawerIsOpen(), false)
	T.eq(CleanQuestLogCharDB.drawerWant, false)
	T.eq(b.band.lit, 1)
	off(b)
	-- opened elsewhere (the row menu): it follows
	ns.ShowChain()
	T.eq(b.band.lit, B.open)
end)

T.test("the header redraws only what changed; in a new look all of it is made again", function()
	local ns = open()
	local b = ns.F.chainBar
	local n, real = 0, b.word.SetText
	b.word.SetText = function(...)
		n = n + 1
		return real(...)
	end
	ns.RenderDrawer()
	T.eq(n, 0, "nothing changed")
	ns.SetLook("midnight")
	T.ok(n > 0, "a new look")
	b.word.SetText = real
end)

T.test("the header at a fork (the user, 27 Dec 2026): how many the last step opens, their names under the pointer; on one of them, what it comes after", function()
	local ns = open()
	local b, F = ns.F.chainBar, ns.F
	local function fork(...)
		ns.Questie.Reset()
		local c = T.Fork(ns.SelectedChain(), ...)
		ns.Questie.AddNeeds(c)
		ns.Redraw({ chain = true })
	end
	local function says()
		return plain(b.word) .. " | " .. (b.next:IsShown() and plain(b.next) .. " " or "") .. plain(b.name)
	end
	fork("Opens 2 quests")
	T.eq(says(), "Step 3 of 6 | Next " .. ns.SelectedChain().rows[4].title, "yours is not the last")
	F.chainRows[6]:Click()
	T.eq(says(), "Step 6 | Opens 2 quests", "the last isn't the end")
	local real, red = GameTooltip.AddDoubleLine, nil
	GameTooltip.AddDoubleLine = function(self, ...)
		red = select(7, ...)
		return real(self, ...)
	end
	over(b)
	GameTooltip.AddDoubleLine = real
	local t = WOW.tooltip.lines
	T.eq(t[1].text, "Opens 2 quests")
	T.eq(t[2].text, "[60] One Way")
	T.eq(t[3].text .. " " .. t[3].right, "[60] Another Way Needs level 99")
	T.near(red, ns.C.note.failed[2], 1e-6, "in red")
	T.eq(t[4].text, "Hide the chain over the map")
	off(b)
	F.chainRows[8]:Click()
	T.eq(says(), "Opens next | After Order Must Be Rest...", "the step it comes after")
	T.eq(T.StateWord(F.pageBlocks.levelState), "Needs level 99", "its page says it too")
	-- its page: what you have in green; a need too long for the line whole under it, what follows below that
	local B, last = F.pageBlocks, ns.SelectedChain().rows[8]
	local function page(need, have)
		last.need, last.have = need, have
		ns.Redraw({ page = true })
		return B.levelUnder:IsShown() and B.levelUnder or B.levelState
	end
	local good = "|cff" .. ns.PageKit.Hex(ns.C.stepDone)
	local function objective()
		return T.box(ns, B.capLines[1], F.pageContent).y
	end
	local was = objective()
	T.eq(T.StateWord(page("Needs level 99", "and Fishing")), "Needs level 99 " .. good .. "and Fishing|r")
	T.eq(B.levelState:IsShown(), true, "beside the level")
	local long = "Needs level 60 and Friendly with Gelkis Clan Centaur and Leatherworking 225"
	T.eq(page(long):GetText(), long)
	T.eq(B.levelUnder:IsShown() and not B.levelState:IsShown(), true, "under it")
	T.eq(B.level:GetText():find("Level 60", 1, true) ~= nil, true, "the level still said")
	T.ok(objective() >= was + B.levelUnder:GetStringHeight() - 0.5, "the text goes down with it")
	T.ok(B.levelUnder:GetStringHeight() > 20, "fixture: on two lines")
	page("Needs level 99")
	T.near(objective(), was, 0.01, "and back")
	fork("Choose 1 of 2", true)
	F.chainRows[6]:Click()
	T.eq(says(), "Step 6 of 7 | Choose 1 of 2")
	F.chainRows[7]:Click()
	T.eq(says(), "Step 7 of 7 | The last step", "one of them")
end)
T.catches('chain.opens and at == chain.total and "Step %d" or', "")
T.catches('word, name, more, id = "After", Logic.StepAfter(chain, chain.total - 1)', "name = nil")
T.catches('state = done and "Done" or need or', 'state = done and "Done" or')
T.catches("under = l.whole and stop <", "under = false and stop <")
T.catches("h = h + fs:GetStringHeight() / L.k", "")
T.catches("vr, vg, vb = unpack(ns.C.note.failed)", "vr, vg, vb = 1, 1, 1")

----------------------------------------
-- A step on the page
----------------------------------------
local function heading(ns, s)
	for _, h in ipairs(ns.F.pageBlocks.heads or {}) do
		if h:IsShown() and h:GetText() == s then
			return h
		end
	end
end

T.test("a clicked step stands on the page: its title and level, whether it's done, what to do, who gives it", function()
	local ns = open()
	local F, C = ns.F, ns.C
	local B, r = F.pageBlocks, ns.SelectedChain().rows[4]
	T.eq(F.pageStep, nil)
	F.chainRows[4]:Click()
	T.eq(ns.StepOnPage(), r)
	T.eq(B.title:GetText(), r.title)
	T.ok(B.level:IsShown())
	T.ok(B.level:GetText():find("^Level " .. r.level), B.level:GetText())
	T.eq(T.StateWord(B.levelState), "Not yet")
	rgb(B.levelState, C.stepNotYet)
	local s, w = px(ns, B.levelState, F.pageContent), px(ns, B.levelKind:IsShown() and B.levelKind or B.level, F.pageContent)
	T.near(s.x, w.x + w.w, TOL, "straight after its words")
	T.eq(plain(F.chainBar.word), "Step 4 of 6", "the header says that step")
	T.near(select(2, colour(ns, 4)), ns.Layout.chainBar.bar.shown, 1e-6, "its piece of the bar brighter")
	T.ok(same(colour(ns, 4), C.chainEmpty), "and bronze again")
	-- a paler page
	T.near(F.pageArt._calls.SetDesaturation[1], ns.Layout.chainStep.pale, 1e-9)
	T.near((F.pageArt:GetVertexColor()), ns.Layout.chainStep.bright, 1e-6)
	-- none of your quest's story, no abandon; one button
	T.eq(F.stepBack:IsShown(), true)
	for _, b in ipairs({ F.abandon, F.track, F.share }) do
		T.eq(b:IsShown(), false)
	end
	-- a done one
	F.chainRows[1]:Click()
	T.eq(T.StateWord(B.levelState), "Done")
	rgb(B.levelState, C.stepDone)
	-- where it takes you: its kind, never its name
	local at
	ns.Questie.StepPlaces = function()
		return { at = at }
	end
	local function kind(k, z)
		at = { name = "Somewhere", k = k, z = z }
		ns.RenderPage()
		T.eq((B.level:GetText() .. tostring(B.levelKind:GetText())):find("Somewhere"), nil)
		return B.levelKind:IsShown() and B.levelKind:GetText() or ""
	end
	T.eq(kind(0, 618), "", "outdoors")
	T.eq(kind(1, 1584), "Dungeon")
	T.eq(kind(1, 2597), "PvP", "a battleground, which Questie calls a dungeon")
	-- your own step: your quest's page back
	F.chainRows[3]:Click()
	T.eq(ns.StepOnPage(), nil)
	T.eq(B.title:GetText(), "Flint Shadowmore")
	T.eq(T.StateWord(B.levelState), "Complete", "and its own word: this one can be handed in")
	T.eq(F.pageArt._calls.SetDesaturation[1], 0, "the paper its own")
	T.near((F.pageArt:GetVertexColor()), 1, 1e-6)
	T.eq(F.stepBack:IsShown(), false)
	T.ok(F.abandon:IsShown() and F.track:IsShown() and F.share:IsShown())
	T.eq(plain(F.chainBar.word), "Step 3 of 6")
end)
-- a battleground's step says it is a dungeon
T.catches("KINDS[pic and pic.k or ", "KINDS[")
-- your quest's buttons under another step
T.catches("b:SetShown(not step)", "b:Show()")

T.test("what lets a step go: the button, Back, a right-click, itself again, the panel shut, the Rewards view, another quest", function()
	local ns = open()
	local F = ns.F
	local function pick()
		if ns.SwapView() == "list" then
			ns.OpenSwap()
			WOW.Advance(1)
		end
		ns.ShowChain()
		ns.SetChainView("steps")
		F.chainRows[5]:Click()
		T.eq(F.pageStep, ns.SelectedChain().rows[5].id, "on the page")
	end
	local ways = {
		{ "the button", function() F.stepBack:Click() end },
		{ "Back", function() F.swapBack:Click() end },
		{ "a right-click", function()
			WOW.mouseOver[F.page] = true
			WOW.RunScript(F.page, "OnMouseDown", "RightButton")
			WOW.RunScript(F.page, "OnMouseUp", "RightButton")
			WOW.mouseOver[F.page] = nil
		end },
		{ "itself again", function() F.chainRows[5]:Click() end },
		{ "the header: the panel shut", function() F.chainBar:Click() end },
		{ "the Rewards view", function() ns.SetChainView("rewards") end },
	}
	for _, way in ipairs(ways) do
		pick()
		way[2]()
		WOW.Advance(1)
		T.eq(F.pageStep, nil, way[1] .. ": your quest's page")
		T.eq(ns.SwapView(), "page", way[1] .. ": still the page, not the list")
		T.eq(F.pageBlocks.title:GetText(), "Flint Shadowmore", way[1])
	end
	pick()
	ns.SelectQuest(3509)
	T.eq(F.pageStep, nil, "another quest")
	T.eq(ns.S.panel.pick, nil)
	-- from the list: the page opens on the step
	ns.SelectQuest(6184)
	F.swapBack:Click()
	WOW.Advance(1)
	T.eq(ns.SwapView(), "list")
	ns.ShowChain()
	F.chainRows[4]:Click()
	WOW.Advance(1)
	T.eq(ns.SwapView(), "page")
	T.eq(F.pageBlocks.title:GetText(), ns.SelectedChain().rows[4].title)
end)
-- Back from a step leaves the quest's page too
T.catches("swapOpen or ns.LeaveStep() ", "swapOpen ")

T.test("a step's people: who gives it and who takes it are links to them on the map; the step and the chain stay", function()
	local w = T.FakeMap()
	local ns = open({ questie = { zones = { ui = { [28] = 22, [8] = 1435 } } } })
	w.deliver()
	local F, B = ns.F, ns.F.pageBlocks
	local at
	for i, r in ipairs(ns.SelectedChain().rows) do
		if r.state ~= "current" and r.start and r.start.name and ns.ZoneMap(r.start.zoneID) then
			at = at or i
		end
	end
	T.ok(at, "a step with someone who gives it")
	F.chainRows[at]:Click()
	local r = ns.SelectedChain().rows[at]
	T.ok(B.giverBtn:IsShown(), "Given by")
	B.giverBtn:Click()
	T.eq(ns.MapLight.go and ns.MapLight.go.p.who, "from")
	T.eq(ns.S.panel.mapZ, r.start.zoneID)
	T.eq(ns.S.panel.pick, at, "the step stays")
	T.ok(ns.DrawerIsOpen(), "the chain too")
	T.eq(F.pageStep, r.id)
	if B.metaBtn:IsShown() and ns.ZoneMap(r["end"].zoneID) then
		B.metaBtn:Click()
		T.eq(ns.MapLight.go and ns.MapLight.go.p.who, "to")
		T.eq(ns.S.panel.mapZ, r["end"].zoneID)
	end
	F.chainRows[3]:Click()
	T.eq(B.giverBtn:IsShown(), false, "your quest's page says who takes it")
end)
-- a step's person lets the step go
T.catches("not mine and S.panel.pick or nil", "nil")

T.test("a step's rewards: its XP and items; a choice, or \"One or more\" when the database can't tell; names that come late", function()
	local items = { [5001] = { questRewards = { 6187 } }, [5002] = { questRewards = { 6187 } } }
	local ns = open({ questie = { items = items } })
	WOW.NextFrame()
	local F = ns.F
	F.chainRows[6]:Click()
	T.ok(F.pageEntry, "its details")
	T.eq(#F.pageEntry.choices, 2)
	T.eq(F.pageEntry.some, "One or more of 2")
	WOW.items[5001] = { name = "Shadowmore's Ring", quality = 3, icon = 133345 }
	WOW.LoadItem(5001)
	T.eq(F.pageEntry.choices[1].name, "Shadowmore's Ring", "the page again when a name comes")
	-- in the game the item's own wait ends before its name can be read: the event after it brings the name
	for _, c in ipairs(WOW.itemCallbacks) do
		c.cb()
	end
	WOW.itemCallbacks = {}
	WOW.NextFrame()
	T.eq(F.pageEntry.choices[2].name, nil, "loaded, its name still to come")
	WOW.items[5002] = { name = "Late Blade", quality = 2, icon = 133346, cached = true }
	WOW.Say("GET_ITEM_INFO_RECEIVED", 5002, true)
	T.eq(F.pageEntry.choices[2].name, "Late Blade", "the page again on the event")
	T.eq(F.rwPin.B.caps[1]:GetText(), "One or more of 2", "no \"1 of 2\" when it may be more")
	ns.Snapshot.Details.cache[6187] = { id = 6187, final = true, rewards = { { itemID = 1, name = "A" } },
		choices = { { itemID = 2, name = "B" }, { itemID = 3, name = "C" } } }
	ns.RenderPage()
	T.eq(F.pageEntry.some, nil, "the log knows: Choose one")
	T.eq(#F.pageEntry.choices .. " " .. #F.pageEntry.rewards, "2 1")
end)

T.test("a step's words fade in fast, a new quest's slower; opening at the page's top; a redraw keeps its scroll", function()
	local ns = open()
	local F, L = ns.F, ns.Layout
	F.chainRows[4]:Click()
	T.ok(F.pageFade:IsPlaying(), "faded in")
	T.near(F.pageFade.alpha._calls.SetDuration[1], L.chainStep.fade, 1e-9)
	ns.S.pageOff = 5
	ns.RenderPage()
	T.eq(ns.S.pageOff, math.min(5, math.max(0, F.pageHeight - ns.PageKit.ViewH())), "a redraw keeps the scroll")
	F.chainRows[5]:Click()
	T.eq(ns.S.pageOff, 0, "another step: from the top")
	ns.SelectQuest(3509)
	T.near(F.pageFade.alpha._calls.SetDuration[1], L.chainStep.quest, 1e-9, "a new quest")
end)
-- a step fades in as slowly as a new quest
T.catches('fade == "step" and L.chainStep.fade or nil', "")
