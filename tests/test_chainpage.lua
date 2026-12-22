-- chainpage (round 44 part 2, the approved picture, docs/decisions/chain-panel.md): the quest page's chain header (the
-- notched bar, "Step 3 of 6", the arrow, one band with the panel's title) and a chain step on the page in your quest's
-- place, on the chain 6184 (Flint Shadowmore, 6 steps, you on 3). Sizes in the picture's pixels (1.8 a unit).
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

-- The shape a rounded fill covers.
local function span(ns, s)
	local x0, x1
	for _, t in ipairs(s.parts or s) do
		if t:IsShown() then
			local b = px(ns, t)
			x0, x1 = math.min(x0 or b.x, b.x), math.max(x1 or 0, b.x + b.w)
		end
	end
	return x0, x1
end

----------------------------------------
-- The header
----------------------------------------
T.test("the chain header: 46 high across the page under the Back strip's line; the words; the text starts under it", function()
	local ns = open()
	local F = ns.F
	local b = F.chainBar
	T.ok(b:IsVisible())
	local at, page = px(ns, b, ns.frame), px(ns, F.page, ns.frame)
	T.near(at.x, page.x, TOL, "from the page's edge")
	T.near(at.w, page.w, TOL, "to the other")
	T.near(at.y, page.y, TOL, "right under the header")
	T.near(at.h, 46, TOL)
	T.eq(plain(b.word), "Step 3 of 6")
	T.near(px(ns, F.pageArea, ns.frame).y, page.y + 46, TOL, "the text scrolls under it")
	T.near(F.pageStack[1].top * X, 17, TOL, "17 under it")
	-- the frame's line between the header row and the page stays, over the bar
	local line = F.pageLine and F.pageLine[1]
	T.ok(line and line:IsShown(), "the frame line above it")
	T.ok(px(ns, line, ns.frame).y <= at.y + TOL, "above the bar, not under it")
	-- a quest with no chain, or the Chain tab: none, the text at the page's top
	ns.SelectQuest(92069)
	T.eq(b:IsShown(), false, "no chain")
	T.near(px(ns, F.pageArea, ns.frame).y, px(ns, F.page, ns.frame).y, TOL)
	ns.SelectQuest(6184)
	T.ok(b:IsShown())
	ns.SetMapChain("tab")
	T.eq(b:IsShown(), false, "the Chain tab says it")
	ns.SetMapChain("near")
	T.ok(b:IsShown())
end)

-- The bar for the quest on the page: its left end, its width, how many notches show; each is checked at its step's end,
-- two screen pixels wide.
local function bar(ns, total)
	local b = ns.F.chainBar
	local x0, x1 = span(ns, b.track)
	T.near(x1, px(ns, b).w - 61, TOL, "to 61 from the right")
	T.near(x0, px(ns, b.word).x + px(ns, b.word).w + 11, 0.02, "11 after the words")
	T.near(px(ns, b.icon).x - px(ns, b).x, ns.Layout.wing.sub.padR * X, TOL,
		"the icon as far from the border as the panel's levels on its other side")
	local n, w, p = 0, x1 - x0, X * ns.XPPixel()
	for i, t in ipairs(b.notches) do
		if t:IsShown() then
			n = n + 1
			T.near(px(ns, t).x + px(ns, t).w, x0 + w * i / total, p, "notch " .. i)
			T.near(px(ns, t).w, 2 * p, TOL, "two screen pixels wide")
		end
	end
	return x0, w, n, p
end

T.test("the header's bar: green behind you, gold yours until handed in, a notch at each step's end; long chains none", function()
	local ns = open({ sel = 3509 }) -- step 11 of 19, in hand
	local b = ns.F.chainBar
	T.eq(plain(b.word), "Step 11 of 19")
	local x0, w, n, p = bar(ns, 19)
	T.eq(n, 18, "none at the ends")
	local g0, g1 = span(ns, b.past)
	T.near(g0, x0, TOL)
	T.near(g1, x0 + w * 10 / 19, p, "ten done")
	local y0, y1 = span(ns, b.now)
	T.near(y0, g1, TOL, "yours from there")
	T.near(y1, x0 + w * 11 / 19, p)
	T.eq(b.pick[1]:IsShown(), false, "nothing outlined")
	ns.SelectQuest(6184) -- step 3 of 6, ready to turn in: yours still, as in the list
	x0, w, n, p = bar(ns, 6)
	T.eq(n, 5)
	local r0, r1 = span(ns, b.past)
	T.near(r0, x0, TOL)
	T.near(r1, x0 + w * 2 / 6, p, "two done")
	T.near(select(2, span(ns, b.now)), x0 + w * 3 / 6, p, "yours stays gold until it is handed in")
	local G = ns.Layout.chainBar.bar
	G.wide = w / 6 / X + 1 -- as a long chain's steps
	ns.SetLook("slate")
	T.near(px(ns, b.notches[1]).w, p, TOL, "narrow steps: a thin notch")
	G.least = w / 6 / X + 1 -- as a chain of too many steps
	ns.SetLook("copper")
	T.eq(b.notches[1]:IsShown(), false, "too narrow a step: no notches")
end)

T.test("the header and the panel's title: one band; pointing at either lights both edge to edge; dimmer while pressed", function()
	local ns = open()
	local F, C, B = ns.F, ns.C, ns.Layout.chainBar
	local b, t = F.chainBar, F.chainSub
	T.ok(ns.MapChainOpen())
	T.near(px(ns, t, ns.frame).y, px(ns, b, ns.frame).y, TOL, "on one line")
	T.near(px(ns, t, ns.frame).h, px(ns, b, ns.frame).h, TOL)
	T.eq(b.band.open, true)
	T.eq(t.band.open, true, "one ground")
	for _, on in ipairs({ b, t }) do
		over(on)
		WOW.Advance(1)
		for what, x in pairs({ header = b, title = t }) do
			T.ok(x.band.light:IsShown(), what .. " lit")
			T.near(x.band.light:GetAlpha(), 1, 1e-6)
			local l, whole = px(ns, x.band.light, x), px(ns, x, x)
			T.near(l.x, 0, TOL, what .. ": from its edge")
			T.near(l.w, whole.w, TOL, what .. ": to the other")
			T.near(l.y, 0, TOL)
			T.near(l.h, whole.h - 2, TOL, what .. ": down to its foot line")
		end
		WOW.RunScript(on, "OnMouseDown", "LeftButton")
		WOW.Advance(1)
		T.near(b.band.light:GetAlpha(), B.press, 1e-6, "pressed")
		WOW.RunScript(on, "OnMouseUp", "LeftButton")
		off(on)
		WOW.Advance(1)
		T.eq(b.band.light:IsShown(), false, "off again")
	end
	local r = b.arrow:GetVertexColor()
	T.near(r, C.chainWord[1], 1e-6, "the arrow at rest")
	over(b)
	T.near((b.arrow:GetVertexColor()), C.chainInk[1], 1e-6, "lit with the bar")
	off(b)
end)

T.test("a click anywhere on the header shows the chain, then hides it: the arrow turns, the tooltip says which", function()
	local ns = open({ shut = true })
	local b = ns.F.chainBar
	T.eq(ns.DrawerIsOpen(), false)
	T.eq(b.turn, 0, "pointing at the map")
	T.eq(b.band.open, false)
	over(b)
	T.eq(WOW.tooltip.lines[2].text, "Show the chain over the map")
	b:Click()
	T.ok(ns.DrawerIsOpen())
	T.eq(CleanQuestLogCharDB.drawerWant, true, "the wish saved")
	T.eq(WOW.tooltip.lines[2].text, "Hide the chain over the map", "the tooltip follows")
	T.eq(b.band.open, true)
	T.eq(b.turn, 0, "it turns from where it stood")
	WOW.Advance(0.05)
	T.ok(b.turn > 0 and b.turn < 1, "turning")
	WOW.Advance(1)
	T.eq(b.turn, 1)
	T.eq(b:GetScript("OnUpdate"), nil)
	b:Click()
	T.eq(ns.DrawerIsOpen(), false)
	T.eq(CleanQuestLogCharDB.drawerWant, false)
	off(b)
	WOW.Advance(1)
	-- opened elsewhere (the row menu): it follows; another quest: at once, nothing turns
	ns.ShowChain()
	WOW.Advance(1)
	T.eq(b.turn, 1)
	ns.SelectQuest(3509)
	T.eq(b:GetScript("OnUpdate"), nil, "a new quest: as it is, no turn")
	ns.Hide()
	ns.HideChain()
	ns.Show()
	T.eq(b:GetScript("OnUpdate"), nil, "changed while shut: no motion")
end)

T.test("the header redraws only what changed; in a new look its fills are made again", function()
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

T.test("a clicked step stands on the page: its title, level and place, whether it's done, what to do, who gives it", function()
	local ns = open()
	local F, C = ns.F, ns.C
	local B, r = F.pageBlocks, ns.SelectedChain().rows[4]
	T.eq(F.pageStep, nil)
	F.chainRows[4]:Click()
	T.eq(ns.StepOnPage(), r)
	T.eq(B.title:GetText(), r.title)
	T.ok(B.level:IsShown())
	T.ok(B.level:GetText():find("^Level " .. r.level), B.level:GetText())
	T.eq(B.levelState:GetText(), "Not yet")
	rgb(B.levelState, C.stepNotYet)
	local s, page = px(ns, B.levelState, F.pageContent), ns.Layout.ps
	T.near(s.x + s.w, (page.padL + page.contentW) * X, TOL, "at the text's right end")
	T.eq(plain(F.chainBar.word), "Step 4 of 6", "the header says that step")
	T.ok(F.chainBar.pick[1]:IsShown(), "and outlines it")
	local x0, x1 = span(ns, F.chainBar.track)
	T.near(px(ns, F.chainBar.pick[3]).x, x0 + (x1 - x0) * 3 / 6, X * ns.XPPixel())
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
	T.eq(B.levelState:GetText(), "Done")
	rgb(B.levelState, C.stepDone)
	-- your own step: your quest's page back
	F.chainRows[3]:Click()
	T.eq(ns.StepOnPage(), nil)
	T.eq(B.title:GetText(), "Flint Shadowmore")
	T.eq(B.levelState:GetText(), "Ready", "and its own word: this one can be handed in")
	T.eq(F.pageArt._calls.SetDesaturation[1], 0, "the paper its own")
	T.near((F.pageArt:GetVertexColor()), 1, 1e-6)
	T.eq(F.stepBack:IsShown(), false)
	T.ok(F.abandon:IsShown() and F.track:IsShown() and F.share:IsShown())
	T.eq(plain(F.chainBar.word), "Step 3 of 6")
end)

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
	T.eq(ns.S.pick, nil)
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
	-- the Chain tab: its click turns to the Quest tab
	ns.SetMapChain("tab")
	ns.ShowChain()
	F.chainRows[5]:Click()
	T.eq(ns.S.mmTab, "quest")
	T.eq(F.pageBlocks.title:GetText(), ns.SelectedChain().rows[5].title)
end)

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
	T.eq(ns.S.mapZ, r.start.zoneID)
	T.eq(ns.S.pick, at, "the step stays")
	T.ok(ns.DrawerIsOpen(), "the chain too")
	T.eq(F.pageStep, r.id)
	if B.metaBtn:IsShown() and ns.ZoneMap(r["end"].zoneID) then
		B.metaBtn:Click()
		T.eq(ns.MapLight.go and ns.MapLight.go.p.who, "to")
		T.eq(ns.S.mapZ, r["end"].zoneID)
	end
	F.chainRows[3]:Click()
	T.eq(B.giverBtn:IsShown(), false, "your quest's page says who takes it")
end)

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
	T.eq(F.pageEntry.choices[2].name, nil, "loaded, its name still to come")
	WOW.items[5002] = { name = "Late Blade", quality = 2, icon = 133346, cached = true }
	WOW.Fire("GET_ITEM_INFO_RECEIVED", 5002, true)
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
