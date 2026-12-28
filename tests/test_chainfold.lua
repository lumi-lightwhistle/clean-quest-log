-- chainfold (round 49, the user's pick "64 From above", 23 Dec 2026, docs/decisions/chain-panel.md): the finished steps of a
-- chain longer than the map is high, folded into one line under the strip: when, what it says, how it opens and shuts, who of
-- the party is on them; and a chain done all in one place. On 3509 (The Name of the Beast, 19 steps, you on 11), 6184 (6
-- steps) and 7003 (2 steps in Feralas). Sizes in the picture's pixels (1.8 a unit).
local X = 1.8

local function open(sel)
	T.MockLog()
	T.FakeQuestie()
	if sel == 7003 then
		WOW.SetLog({ { name = "Feralas", { id = 7003, title = "Zapped Giants", level = 48, objectives = {}, obj = "Zap 15 giants.",
			complete = false } } })
	end
	local ns = T.Load({ cdb = { selected = sel, drawerWant = true }, db = {} })
	ns.Show()
	WOW.Advance(1)
	return ns
end

local function px(ns, r)
	local b = T.box(ns, r, ns.F.drawer)
	return { x = b.x * X, y = b.y * X, w = b.w * X, h = b.h * X }
end

local function shown(list)
	local n = 0
	for _, r in ipairs(list) do
		n = n + (r:IsShown() and 1 or 0)
	end
	return n
end

-- The rows drawn: how many, and the first one's index.
local function rows(ns)
	local n, first = 0, nil
	for i, row in ipairs(ns.F.chainRows) do
		if row:IsShown() then
			n, first = n + 1, first or i
		end
	end
	return n, first
end


T.test("a chain that fits has no line of finished steps; a longer one opens with the places behind you folded in one", function()
	local ns = open(6184)
	local fold = ns.F.chainFold
	T.eq(fold.row:IsShown(), false, "six steps fit")
	T.eq((rows(ns)), 6)
	ns = open(3509)
	fold = ns.F.chainFold
	local row, chain = fold.row, ns.SelectedChain()
	T.ok(row:IsShown(), "nineteen do not")
	local n, first = rows(ns)
	T.ok(first > 1 and first <= chain.current, "from the place you are in on")
	T.eq(n, #chain.rows - first + 1, "and every step after it")
	T.eq(ns.ChainPart(chain, chain.rows[first]).state, "cur")
	local folded, places, seen = {}, 0, {}
	for i = 1, first - 1 do
		T.eq(chain.rows[i].state, "done", "only finished ones")
		folded[chain.rows[i].step] = true
		local name = ns.ChainPart(chain, chain.rows[i]).name
		places = places + (seen[name] and 0 or 1)
		seen[name] = true
	end
	local steps = 0
	for _ in pairs(folded) do
		steps = steps + 1
	end
	T.eq(row.label:GetText(), steps .. " steps done")
	T.eq(row.where:GetText(), places == 1 and next(seen) or "in " .. places .. " places")
	local b = px(ns, row)
	T.near(b.y, 52, 0.01, "right under the strip")
	T.near(b.h, 36, 0.01)
	T.near(b.w, px(ns, ns.F.drawerBody).w, 0.01, "edge to edge")
	T.near(px(ns, row.label).x, 45, 0.01, "over the steps'")
	local a, words, ink = px(ns, row.arrow), px(ns, row.label), ns.Layout.head.ink * ns.Type.body * X
	T.near(words.y + words.h / 2 - ink, b.y + 17, 0.1, "its words half way between the two lines: 10 px of air each side in the game")
	T.near(px(ns, row.where).y + px(ns, row.where).h / 2 - ink, b.y + 17, 0.1, "the places level with them")
	T.near(a.y + a.h / 2, b.y + 18, 0.1, "the arrow at the small letters' middle")
	T.near(px(ns, ns.F.drawerArea).y, 88, 0.01, "the steps under it")
	T.near(px(ns, ns.F.chainHeads[1]).y, 88, 0.01, "your place straight after")
	-- a bar to each place still shown, none in the line
	local rim = px(ns, ns.F.chainLine.slots[1].rim[1])
	T.near(a.x + a.w / 2, rim.x + rim.w / 2, 1, "the arrow over the bars")
	T.ok(rim.y > px(ns, ns.F.chainHeads[1].name).y, "the first bar under your place's name")
	local function bars()
		local slots = 0
		for _, g in ipairs(ns.F.chainLine.slots) do
			slots = slots + (g.rim[2]:IsShown() and 1 or 0)
		end
		return slots
	end
	local few = shown(ns.F.chainHeads)
	T.eq(bars(), few, "as many as places")
	ns.TurnChainFold()
	WOW.Advance(1)
	T.ok(shown(ns.F.chainHeads) > few and bars() == shown(ns.F.chainHeads), "the finished ones' too once they are out")
	ns.TurnChainFold()
	WOW.Advance(1)
	T.eq(bars(), few, "as many as places again once they are in")
	ns.SetChainView("rewards")
	T.eq(row:IsShown(), false, "not on Rewards")
end)
-- a finished place's bar left standing once it is folded away
T.catches("for i = n + 1, #bar.slots", "for i = n + 2, #bar.slots")
-- the finished steps' line on the Rewards view
T.catches("not K.OnRewards() and ", "")
-- a chain that fits folds its finished steps too
T.catches("total <= L.mmBox.map.h", "total <= 0")

T.test("a click slides the finished steps out from above in a quarter second, the rest down; another back; all of it lights", function()
	local ns = open(3509)
	local F, S = ns.F, ns.S
	local fold, chain = F.chainFold, ns.SelectedChain()
	local row = fold.row
	local shut, first = rows(ns)
	local turn = row.arrow._calls.SetRotation[1]
	T.ok(turn ~= 0, "the arrow points right")
	local c = ns.C.rowTitle.done
	WOW.RunScript(row, "OnEnter")
	T.ok(row.light:IsShown(), "lit")
	T.near(px(ns, row.light).w, px(ns, row).w, 0.01, "all of it")
	T.near((row.label:GetTextColor()), math.min(1, c[1] * ns.Layout.chainRow.lit), 1e-6)
	WOW.RunScript(row, "OnLeave")
	T.eq(row.light:IsShown(), false)
	local y0 = px(ns, F.chainRows[first]).y
	row:Click()
	T.eq((rows(ns)), #chain.rows, "all laid out")
	T.near(px(ns, F.chainRows[first]).y, y0, ns.Pixel() / 2 + 0.05, "yours still where it was, to the nearest pixel")
	T.eq(row.arrow._calls.SetRotation[1], 0, "the arrow points down")
	WOW.Advance(0.05)
	local y1 = px(ns, F.chainRows[first]).y
	T.ok(y1 > y0, "sliding down")
	WOW.Advance(0.3)
	T.near(px(ns, F.chainRows[1]).y, 82 + 8 + 34 + 6, 8.05, "the first step at the top")
	T.eq(S.panel.off, 0)
	T.eq(fold.run, nil, "done")
	T.eq(row.where:IsShown(), false, "the places are there to see")
	-- it stays while the steps scroll under it
	ns.ScrollDrawer(100)
	T.near(px(ns, row).y, 52, 0.01)
	ns.ScrollDrawer(-100)
	row:Click()
	WOW.Advance(1)
	T.eq((rows(ns)), shut, "folded again")
	T.near(px(ns, F.chainRows[first]).y, y0, 0.05)
	T.eq(row.arrow._calls.SetRotation[1], turn)
	-- scrolled past them already: shut at once
	row:Click()
	WOW.Advance(1)
	S.panel.off = F.chainPlan.high + 20 -- (a chain with that much after yours)
	row:Click()
	T.eq(fold.run, nil, "nothing to slide")
	T.eq((rows(ns)), shut)
end)
-- a slide shut ends open
T.catches("ns.S.panel.fold, ns.S.panel.off = run.open, run", "ns.S.panel.off = run")

T.test("it starts shut each time the chain opens and on another quest; a redraw in mid-slide ends it", function()
	local ns = open(3509)
	local fold = ns.F.chainFold
	local shut = rows(ns)
	fold.row:Click()
	WOW.Advance(1)
	T.eq(ns.S.panel.fold, true)
	ns.RenderDrawer()
	T.eq(ns.S.panel.fold, true, "a redraw leaves it")
	ns.SetDrawer(false)
	ns.SetDrawer(true)
	T.eq(ns.S.panel.fold, false, "the chain opened again")
	T.eq((rows(ns)), shut)
	fold.row:Click()
	WOW.Advance(1)
	ns.SelectQuest(6184)
	T.eq(fold.row:IsShown(), false)
	ns.SelectQuest(3509)
	T.eq(ns.S.panel.fold, false, "another quest and back")
	fold.row:Click()
	WOW.Advance(0.05)
	T.ok(fold.run, "fixture: sliding")
	ns.F.chainRowsKey = nil
	ns.RenderChainPanel()
	T.eq(fold.run, nil)
	T.eq(ns.S.panel.fold, true, "where it was going")
	T.eq(ns.S.panel.off, 0)
end)
-- the finished steps still out when the chain opens again
T.catches("ns.S.panel.jump = true\n\tns.DrawerKit.ShutFold()\n", "ns.S.panel.jump = true\n")

T.test("an XP gain in mid-slide leaves the slide going: what the chain gives is drawn, not its steps", function()
	local ns = open(3509)
	local fold = ns.F.chainFold
	fold.row:Click()
	WOW.Advance(0.05)
	T.ok(fold.run, "fixture: sliding")
	WOW.player.xp = WOW.player.xp + 100
	WOW.Say("PLAYER_XP_UPDATE", "player")
	WOW.Say("UPDATE_FACTION")
	T.ok(fold.run, "sliding still")
	WOW.Advance(1)
	T.eq(fold.run, nil, "there by itself")
	T.eq(ns.S.panel.fold, true)
end)
-- an XP gain cuts the slide short
T.catches("if foot ~= p.foot or all and", "if true or all and")

T.test("one pill for everyone of your party on the folded steps, each once; gone while they are out", function()
	local ns = open(3509)
	local row, chain = ns.F.chainFold.row, ns.SelectedChain()
	T.eq(row.pill, nil, "nobody: nothing made")
	local on = { [chain.rows[1].id] = { "Ana", "Bo" }, [chain.rows[2].id] = { "Bo", "Cy" } }
	WOW.inGroup = true
	ns.Party.Who = function(r)
		local out = {}
		for i, name in ipairs(on[r.id] or {}) do
			out[i] = { name = name }
		end
		return out, 4
	end
	ns.CheckChainParty()
	T.ok(row.pill:IsShown())
	T.eq(row.pill.label:GetText(), "3", "Bo once")
	T.near(px(ns, row.pill).x + px(ns, row.pill).w, px(ns, row).w - 20, 0.05, "in the steps' column")
	T.ok(px(ns, row.where).x + px(ns, row.where).w < px(ns, row.pill).x, "the places before it")
	WOW.RunScript(row.pill, "OnEnter")
	T.eq(WOW.tooltip.lines[1].text, "On these steps")
	T.eq(#WOW.tooltip.lines, 5, "the three names and how many: no progress for more than one quest")
	T.ok(row.light:IsShown(), "the line stays lit under it")
	WOW.RunScript(row.pill, "OnLeave")
	row.pill:Click()
	WOW.Advance(1)
	T.eq(ns.S.panel.fold, true, "a click there is the line's")
	T.eq(row.pill:IsShown(), false, "each step says its own")
	T.ok(ns.F.chainRows[1].party:IsShown())
end)
-- one member on two folded steps counted twice
T.catches("if not met[m.name] then", "if true then")
-- the folded line promises a progress it can't show
T.catches("\t\telseif progress then", "\t\telse")

T.test("a chain in one place: its heading straight under the strip, its steps a little apart", function()
	local ns = open(7003)
	local F = ns.F
	T.eq((rows(ns)), 2, "fixture: two steps")
	T.eq(F.chainHeads[2] and F.chainHeads[2]:IsShown() or false, false, "both in Feralas")
	T.near(px(ns, F.chainHeads[1]).y, 52, 0.01, "no gap over it")
	T.near(px(ns, F.chainRows[1]).y, 52 + 34 + 6, 0.05, "as far under its name as in any other")
	T.near(px(ns, F.chainRows[2]).h, 33, 0.05, "3 more a step")
	ns = open(6184)
	T.near(px(ns, ns.F.chainRows[1]).y, 52 + 34 + 6, 0.05, "three places")
	T.near(px(ns, ns.F.chainRows[2]).h, 30, 0.05)
end)
-- a chain in one place drawn as any other
T.catches("local one = #all == 1", "local one = false")
