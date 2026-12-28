-- chainpanel (round 49, the approved pictures, docs/decisions/chain-panel.md): the chain panel's Rewards view and
-- its foot, the final reward: their pure rules (where a step takes you, the rewards a step at a time, your XP line, the
-- standings), then both drawn on the chain 6184 (Flint Shadowmore, 6 steps, you on 3): items a step at a time, a choice,
-- the XP at a level and at the maximum, the factions, the tabs, the item index built a slice a frame, names that come
-- late, and the game's modified clicks. Sizes in the picture's pixels (1.8 a unit).
local X = 1.8

T.test("Logic.StepAt / TopZone: objectives' zone, then the dungeon it's filed under, the hand-in, the pick-up, the filed zone", function()
	local Logic = T.Load().Logic
	T.eq(Logic.StepAt({ obj = "A", inst = "B", to = "C", from = "D", filed = "E" }), "A")
	T.eq(Logic.StepAt({ inst = "B", to = "C", from = "D", filed = "E" }), "B")
	T.eq(Logic.StepAt({ to = "C", from = "D", filed = "E" }), "C", "a speak-to step goes where you hand it in")
	T.eq(Logic.StepAt({ from = "D", filed = "E" }), "D")
	T.eq(Logic.StepAt({ filed = "E" }), "E", "the filed zone only as a fallback")
	T.eq(Logic.TopZone({ [10] = 2, [40] = 3 }, { 10, 40 }), 40, "most weight")
	T.eq(Logic.TopZone({ [10] = 2, [40] = 2 }, { 40, 10 }), 40, "a tie: the first seen")
	T.eq(Logic.TopZone({}, {}), nil)
end)

T.test("Logic.GiveSplit / RewardGroups / ChoiceWords: one of, one of 2 plus the rest, one or more (the index can't tell)", function()
	local Logic = T.Load().Logic
	local a, b, c = { itemID = 1 }, { itemID = 2 }, { itemID = 3 }
	local function split(it)
		local ch, fx = Logic.GiveSplit(it)
		return #ch .. "+" .. #fx
	end
	T.eq(split({ items = { a, b, c }, choose = true, nChoice = 2 }), "2+1", "the choices, then what it gives besides")
	T.eq(split({ items = { a, b }, choose = true, nChoice = 2 }), "2+0")
	T.eq(split({ items = { a }, choose = true, nChoice = 1 }), "0+1", "a lone choice is simply given")
	T.eq(split({ items = { a, b }, guess = true }), "0+2")
	T.eq(split(nil), "0+0")
	local chain = { total = 5, steps = { { id = 1, step = 1 }, { id = 2, step = 2, title = "Two" }, { id = 3, step = 3 },
		{ id = 4, step = 4 }, { id = 5, step = 5 } } }
	local items = { [1] = { items = {} }, [2] = { items = { a } }, [4] = { items = { a, b }, guess = true },
		[5] = { items = { a, b, c }, choose = true, nChoice = 2 } }
	local gs, count, pending = Logic.RewardGroups(chain, function(id)
		return items[id]
	end, 4)
	T.eq(#gs, 3, "the steps that give items")
	T.eq(count, 6)
	T.eq(pending, true, "step 3 still unknown")
	T.eq(gs[1].title .. " " .. gs[1].state, "Two done")
	T.eq(gs[2].state .. " " .. gs[2].kind, "cur some")
	T.eq(gs[3].state .. " " .. gs[3].kind, "ahead split")
	T.eq(Logic.ChoiceWords(gs[1]), nil, "one item: its name instead")
	T.eq(Logic.ChoiceWords(gs[2]), "One or more of 2", "the database can't tell")
	T.eq(Logic.ChoiceWords(gs[3]), "Choose 1 of 2, plus 1")
	T.eq(Logic.ChoiceWords({ items = { a, b, c }, kind = "one", nChoice = 3 }), "Choose 1 of 3")
	T.eq(Logic.ChoiceWords({ items = { a, b } }), "All 2")
end)

T.test("Logic.XPLine / XPLeft: P% to Q%, or up a level and how far in; the XP from your step on", function()
	local Logic = T.Load().Logic
	local function me(level, xp, max, atMax)
		return { level = level, xp = xp, max = max, atMax = atMax }
	end
	local x = Logic.XPLine(me(33, 20100, 55800), 10950)
	T.eq(x.up, nil)
	T.eq(x.from .. " " .. x.to, "36 56")
	T.near(x.frac, 20100 / 55800, 1e-9)
	T.near(x.ghost, 10950 / 55800, 1e-9)
	x = Logic.XPLine(me(20, 20000, 25200), 8000)
	T.eq(x.up, true)
	T.eq(x.to, math.floor(100 * 2800 / (25200 * 1.1) + 0.5))
	T.same(Logic.XPLine(me(60, 5000, 197800, true), 500), { level = 60, capped = true },
		"the maximum level: no percentages, nothing to come (the user, 21 Dec 2026)")
	T.same(Logic.XPLine(me(60, 0, 0), 500), { level = 60, capped = true }, "no bar: the same")
	T.eq(Logic.XPLine(me(20, 10, 100), 0), nil, "no XP to come")
	T.eq(Logic.XPLeft({ current = 2, steps = { { step = 1, xp = 100 }, { step = 2, xp = 50 }, { step = 3 },
		{ step = 4, xp = 7 } } }), 57)
end)
-- the maximum level promises a percentage
T.catches("if p.atMax or max <=", "if max <=")

T.test("Logic.StandAfter / RepLeft / StandRows: a better standing first, then the biggest gain; every faction", function()
	local Logic = T.Load().Logic
	T.same({ Logic.StandAfter(5, 5900, 200) }, { 6, 100 }, "Friendly 5900 + 200: Honored 100")
	T.same({ Logic.StandAfter(4, 100, -300) }, { 3, 2800 }, "a loss can drop you")
	T.same({ Logic.StandAfter(8, 990, 50) }, { 8, 1000 }, "Exalted stays")
	local chain = { current = 2, steps = { { id = 1, step = 1 }, { id = 2, step = 2 }, { id = 3, step = 3 } } }
	local rep = { [1] = { { id = 9, amount = 500, name = "Old" } }, [2] = { { id = 7, amount = 75, name = "A" } },
		[3] = { { id = 7, amount = 25, name = "A" }, { id = 8, amount = -10, name = "B" } } }
	local left = Logic.RepLeft(chain, function(id)
		return rep[id]
	end)
	T.eq(#left, 2, "step 1's reputation is already yours")
	T.eq(left[1].amount, 100)
	local out = {}
	for i, f in ipairs(Logic.StandRows({ { id = 1, name = "Big", i = 4, v = 0, gain = 300 },
		{ id = 2, name = "Up", i = 5, v = 5950, gain = 100 }, { id = 3, name = "Loss", i = 4, v = 0, gain = -25 },
		{ id = 5, name = "Even", i = 4, v = 0, gain = 0, whole = 10 }, { id = 4, name = "C", i = 4, v = 0, gain = 25 } })) do
		out[i] = f.name .. f.after
	end
	T.eq(table.concat(out, " "), "Up6 Big4 C4 Even4 Loss3")
end)

----------------------------------------
-- Drawn
----------------------------------------
local REP = {
	[6182] = { reputationReward = { { 72, 50 } } },
	[6186] = { reputationReward = { { 72, 25 }, { 47, 10 }, { 469, 12 } } },
	[6187] = { reputationReward = { { 47, 100 }, { 54, -40 } } },
}
local FACTIONS = { [72] = "Stormwind", [47] = "Ironforge", [54] = "Gnomeregan Exiles", [469] = "Alliance" }

-- Forever's reputation API: Neutral 100 / 3000 unless a test says; 469 is a header with no standing of its own.
local STAND = {}
local function stubRep()
	C_Reputation = { GetFactionDataByID = function(id)
		if not FACTIONS[id] then
			return nil
		end
		local d = { factionID = id, name = FACTIONS[id], reaction = 4, currentReactionThreshold = 0,
			nextReactionThreshold = 3000, currentStanding = 100, isHeader = id == 469, isHeaderWithRep = false }
		for k, v in pairs(STAND[id] or {}) do
			d[k] = v
		end
		return d
	end }
end

local function open(opts)
	T.MockLog()
	opts = opts or {}
	opts.extra = opts.extra or REP
	T.FakeQuestie(opts)
	stubRep()
	local ns = T.Load({ db = { chainRows = "open" },
		cdb = { selected = opts.sel or 6184, drawerWant = true } })
	ns.Show()
	return ns
end

-- A quest's rewards as the log gives them: what it gives, what you choose from.
local function final(ns, id, rewards, choices)
	ns.Snapshot.Details.cache[id] = { id = id, final = true, rewards = rewards or {}, choices = choices or {} }
end

local function it(id, name, q)
	return { itemID = id, name = name, texture = id, quality = q or 2 }
end

local function used(pool, kind)
	local out = {}
	for i = 1, pool.n[kind] or 0 do
		out[i] = pool.list[kind][i]
	end
	return out
end

local function texts(pool)
	local out = {}
	for i, fs in ipairs(used(pool, "text")) do
		out[i] = fs:GetText()
	end
	return out
end

local function textFs(pool, s)
	for _, fs in ipairs(used(pool, "text")) do
		if fs:GetText() == s then
			return fs
		end
	end
	error("no text " .. s .. " among: " .. table.concat(texts(pool), " | "), 2)
end

local function px(ns, r, of)
	local b = T.box(ns, r, of or ns.F.tabContent)
	return { x = b.x * X, y = b.y * X, w = b.w * X, h = b.h * X }
end

local function rgb(fs, want, what)
	local r, g, b = fs:GetTextColor()
	T.near(r, want[1], 1e-6, what)
	T.near(g, want[2], 1e-6, what)
	T.near(b, want[3], 1e-6, what)
end

-- The headings drawn, top to bottom.
local function heads(pool)
	local out = {}
	for i, h in ipairs(used(pool, "head")) do
		out[i] = h.name:GetText()
	end
	return table.concat(out, " ")
end

-- The pieces of the pool's n-th bar: { its width, how strong } each (its art has 1 clear at both ends).
local function bar(ns, pool, n)
	local g, out = used(pool, "groove")[n].groove, {}
	for i = 1, g.n do
		local w = 0
		for _, t in ipairs(g.steps[i]) do
			w = w + (t:IsShown() and px(ns, t).w or 0)
		end
		out[i] = { w - 2, g.steps[i][2]._calls.SetGradient[2].a }
	end
	return out
end

-- Counts calls to ns[name] from now on (the add-on looks its ns functions up at call time).
local function counter(ns, name)
	local n, real = { 0 }, ns[name]
	ns[name] = function(...)
		n[1] = n[1] + 1
		return real(...)
	end
	return n
end

T.test("the final reward: on the panel's foot under the steps, only when the last step gives an item; one, or a choice", function()
	local ns = open()
	local F, C = ns.F, ns.C
	local p = F.trayPool
	T.same(texts(p), { "31,120", "experience", "+110", "Ironforge and 1 more" }, "no item at the end: what the chain gives")
	local h0 = T.box(ns, F.drawer).h
	final(ns, 6185, { it(1, "Along the way") })
	ns.RenderChainPanel()
	T.eq(texts(p)[1], "31,120", "an item on the way isn't the end's")
	final(ns, 6187, { it(2, "Shadowmore's Ring", 3) })
	ns.RenderChainPanel()
	T.ok(F.tray:IsShown())
	local b = px(ns, F.tray, F.drawer)
	T.near(b.h, 60, 0.01)
	T.near(b.y + b.h, px(ns, F.drawer, F.drawer).h, 0.01, "on the panel's foot")
	T.near(T.box(ns, F.drawer).h, h0, 0.01, "the panel as tall as with the other")
	T.near(px(ns, F.drawerArea, F.drawer).y + px(ns, F.drawerArea, F.drawer).h, b.y, 0.01, "the steps scroll over it")
	T.same(texts(p), { "Shadowmore's Ring", "Final reward" })
	rgb(textFs(p, "Shadowmore's Ring"), C.itemName[3] or C.trayText, "in its quality's colour")
	local ib = px(ns, used(p, "item")[1], F.tray)
	T.near(ib.x, 20, 0.01)
	T.near(ib.w, 40, 0.01)
	T.near(ib.y, 10, 0.01)
	T.near(px(ns, textFs(p, "Final reward"), F.tray).x, 74, 0.01)
	final(ns, 6187, {}, { it(2, "A"), it(3, "B"), it(4, "C") })
	ns.RenderChainPanel()
	T.same(texts(p), { "Choose 1 of 3", "Final reward" })
	T.eq(#used(p, "item"), 3)
	T.ok(px(ns, used(p, "item")[3], F.tray).x + 40 < px(ns, textFs(p, "Choose 1 of 3"), F.tray).x, "beside the icons")
	final(ns, 6187, { it(9, "Extra") }, { it(2, "A"), it(3, "B") })
	ns.RenderChainPanel()
	T.eq(texts(p)[1], "Choose 1 of 2, plus 1")
	local many = {}
	for i = 1, 6 do
		many[i] = it(10 + i, "Item " .. i)
	end
	final(ns, 6187, {}, many)
	ns.RenderChainPanel()
	T.eq(texts(p)[1], "Choose 1 of 6")
	T.ok(#used(p, "item") <= ns.Layout.tray.max, "as many icons as fit, the words say how many")
	ns.SetChainView("rewards")
	T.eq(F.tray:IsShown(), false, "the Rewards view lists it")
	ns.SetChainView("steps")
	T.ok(F.tray:IsShown())
	-- at the maximum level its experience is none of yours: the reputation alone, in the middle
	final(ns, 6187)
	WOW.player.level, WOW.player.xp, WOW.player.max = 60, 0, 0
	ns.Snapshot.Refresh()
	ns.RenderChainPanel()
	T.same(texts(p), { "+110", "Ironforge and 1 more" })
	local w = px(ns, textFs(p, "+110"), F.tray)
	T.near(w.y + w.h / 2, 30, 2)
end)
-- an item on the way shown as the final reward
T.catches("if g.n == chain.total", "if true")
-- the final reward under the Rewards view too
T.catches("\t\tF.trayLift = 0\n", "")

T.test("the foot at a fork (the user, 27 Dec 2026): what the last step opens is no part of it; a last step of which you do one: one of theirs", function()
	local function foot(what, choice, one, other)
		local ns = open()
		ns.Questie.Reset()
		T.Fork(ns.SelectedChain(), what, choice)
		final(ns, 9001, { one })
		final(ns, 9002, other)
		ns.Redraw({ chain = true })
		return texts(ns.F.trayPool), #used(ns.F.trayPool, "item")
	end
	T.eq(foot("Opens 2 quests", false, it(2, "A"), { it(3, "B") })[1], "31,120", "not theirs")
	local says, n = foot("Choose 1 of 2", true, it(2, "A"), { it(3, "B") })
	T.same(says, { "Choose 1 of 2", "Final reward" })
	T.eq(n, 2, "both to be seen")
	T.eq(foot("Choose 1 of 2", true, it(2, "A"), {})[1], "32,120", "one gives none: what the chain gives")
	T.eq(foot("Choose 1 of 2", true, it(2, "A"), { it(3, "B"), it(4, "C") })[1], "32,120", "one gives several")
end)
T.catches("if not last or of == 0 then", "if true then")
T.catches("return #one.items == of and one or nil", "return one")

T.test("Quest chain | Rewards: the two halves' look, a click, their hover; another quest starts on the steps; a picked step let go", function()
	local ns = open()
	local F, C = ns.F, ns.C
	local steps, rewards = F.chainTabs.tabs[1], F.chainTabs.tabs[2]
	rgb(steps.label, C.chainTabOn)
	rgb(rewards.label, C.chainTab)
	WOW.RunScript(rewards, "OnEnter")
	rgb(rewards.label, C.chainTabOn, "lit under the pointer")
	WOW.RunScript(rewards, "OnLeave")
	rgb(rewards.label, C.chainTab)
	T.ok(steps.band.lit > rewards.band.lit, "the view shown stands brighter")
	local h = T.box(ns, F.drawer).h
	F.chainRows[4]:Click()
	T.eq(ns.S.panel.pick, 4)
	rewards:Click()
	T.eq(ns.S.panel.pick, nil, "the step on the page goes: your quest is back on it")
	rgb(rewards.label, C.chainTabOn)
	T.ok(rewards.band.lit > steps.band.lit)
	T.ok(F.tabArea:IsShown() and not F.drawerArea:IsShown())
	T.ok(T.box(ns, F.drawer).h >= h - 0.01, "the panel doesn't collapse under the pointer")
	ns.SelectQuest(3509)
	T.eq(ns.S.panel.view, "steps")
	T.ok(F.drawerArea:IsShown() and not F.tabArea:IsShown())
	final(ns, F.drawerChain.rows[#F.drawerChain.rows].id, { it(1, "The end") })
	ns.RenderChainPanel()
	ns.ScrollDrawer(10000)
	local off = ns.S.panel.off
	T.ok(off > 0 and F.trayLift > 0, "a long chain at its end, the final reward under it")
	rewards:Click()
	steps:Click()
	T.eq(ns.S.panel.off, off, "the steps stand where you left them (22 Dec 2026)")
end)
-- a look at Rewards cuts the steps' scroll
T.catches("K.SetTotal(K.GainsView, K.GainsView.need, L.chainGains.foot)\n\t\tns.S.panel.kept",
	"K.SetTotal(K.GainsView, K.GainsView.need, L.chainGains.foot)\n\t\tK.SetTotal(K.StepsView, p.total, L.chainRow.foot)\n\t\tns.S.panel.kept")
-- the Rewards view leaves a step on the page
T.catches("ns.S.panel.view = view\n\tns.DropStep()\n", "ns.S.panel.view = view\n")
-- the panel shrinks under the pointer on Rewards
T.catches("math.max(p.steps, K.HeadH() + K.DrawGains(chain))", "K.HeadH() + K.DrawGains(chain)")

T.test("Rewards: the items a step at a time, with their choice; what you have had is dimmed; headings; the scroll", function()
	local ns = open()
	local F, C = ns.F, ns.C
	ns.SetChainView("rewards")
	local p = F.tabPool
	T.eq(heads(p), "Experience Reputation", "no items known of")
	final(ns, 6182, { it(20, "Old Cloak") })
	final(ns, 6184, { it(40, "Your Boots") })
	final(ns, 6187, {}, { it(1, "A"), it(2, "B"), it(3, "C") })
	ns.RenderChainPanel()
	T.eq(heads(p), "Items Experience Reputation")
	local t = table.concat(texts(p), " | ")
	T.ok(t:find("Done | Step 1 | The First and the Last | Old Cloak | This step | Step 3 | Flint Shadowmore | "
		.. "Your Boots | Step 6 | Order Must Be Restored | Choose 1 of 3 | A | B | C | ", 1, true) == 1, t)
	rgb(textFs(p, "Step 1"), C.rowTitle.done, "a done step green")
	rgb(textFs(p, "Done"), C.rowTitle.done)
	for _, s in ipairs({ "Step 1", "Step 3", "Step 6", "Choose 1 of 3", "Level 56, 4% to 20%", "Ironforge" }) do
		T.near(px(ns, textFs(p, s)).x, 20, 0.01, s .. ": from the left edge as far as the words at the right end from theirs")
	end
	local more = px(ns, textFs(p, "Done"))
	T.near(more.x + more.w, ns.Layout.wing.w * X - 20, 0.2)
	T.near(px(ns, used(p, "head")[1].name).x, 20, 0.01, "the headings too")
	for s, size in pairs({ ["Step 1"] = ns.Type.body, Done = ns.Type.body, ["Choose 1 of 3"] = ns.Type.small }) do
		T.eq(select(2, textFs(p, s):GetFont()), size, s .. ": steps and headings a size over the rest, as in the list")
	end
	rgb(textFs(p, "Step 3"), C.chainYou, "yours gold")
	rgb(textFs(p, "Step 6"), C.chainInk)
	local items = used(p, "item")
	T.eq(#items, 5)
	T.near(items[1]:GetAlpha(), 0.55, 1e-6, "earned: dim")
	T.near(textFs(p, "Old Cloak"):GetAlpha(), 0.55, 1e-6)
	T.eq(items[2]:GetAlpha(), 1)
	T.near(px(ns, items[1]).x, 45, 0.01, "set in under them")
	T.near(px(ns, items[1]).w, 31, 0.01)
	T.near(px(ns, items[4]).y - px(ns, items[3]).y, 41, 0.01, "41 apart")
	T.near(px(ns, textFs(p, "Your Boots")).x, 91, 0.01, "its name beside it")
	local head = px(ns, used(p, "head")[1])
	T.near(head.y, 8, 0.01)
	T.near(head.h, 34, 0.01, "as the steps' places")
	local view = ns.DrawerKit.GainsView
	T.ok(view.total > ns.DrawerKit.ChainAreaH() or not F.tabThumb:IsShown(), "a bar only when it overflows")
	WOW.RunScript(F.drawerBody, "OnMouseWheel", -1)
	WOW.Advance(1)
	T.near(ns.S.panel.gainsOff, math.min(ns.Layout.chainGains.wheel, math.max(0, view.total - ns.DrawerKit.ChainAreaH())), 0.01,
		"the wheel moves this view")
end)

T.test("Experience: your level and bar with what the chain still brings; its hover; up a level", function()
	local ns = open()
	WOW.player.level, WOW.player.xp, WOW.player.max = 58, 100000, 197800
	ns.Snapshot.Refresh()
	ns.SetChainView("rewards")
	local F, C, p = ns.F, ns.C, ns.F.tabPool
	T.eq(used(p, "head")[1].name:GetText() .. ": " .. used(p, "head")[1].more:GetText(), "Experience: 31,120 in all", "the whole chain")
	T.ok(textFs(p, "Level 58, 51% to 66%"))
	T.ok(textFs(p, "29,800 to come"), "from your step on")
	local w = ns.Layout.wing.w * X - 20 - 20 - 6
	local b = bar(ns, p, 1)
	T.eq(#b, 2)
	T.near(b[1][1], w * 100000 / 197800, 1, "your own")
	T.near(b[2][1], w * 29800 / 197800, 1, "the chain's part after it")
	T.ok(b[2][2] < b[1][2], "fainter")
	local hit = used(p, "hit")[1]
	WOW.RunScript(hit, "OnEnter")
	local tip = {}
	for i, l in ipairs(WOW.tooltip.lines) do
		tip[i] = l.text .. (l.right and "=" .. l.right or "")
	end
	T.eq(table.concat(tip, " "), "Experience The whole chain=31,120 Earned so far=1,320 Still to come=29,800")
	WOW.RunScript(hit, "OnLeave")
	WOW.player.xp = 190000
	ns.Snapshot.Refresh()
	ns.RenderChainPanel()
	T.ok(table.concat(texts(p), "|"):find("Level 58 to ", 1, true), "up a level")
end)

T.test("Experience at the maximum level: a full, quiet bar; no percentage, nothing to come", function()
	local ns = open()
	ns.SetChainView("rewards")
	local C, p = ns.C, ns.F.tabPool
	for _, max in ipairs({ 197800, 0 }) do -- the game may still give a bar at the maximum level
		WOW.player.level, WOW.player.xp, WOW.player.max = 60, max / 2, max
		ns.Snapshot.Refresh()
		ns.RenderChainPanel()
		T.ok(textFs(p, "Maximum level"))
		local all = table.concat(texts(p), " | ")
		T.eq(all:find("%%") or all:find("to come"), nil, all)
		local b = bar(ns, p, 1)
		T.eq(#b, 1)
		T.near(b[1][1], ns.Layout.wing.w * X - 20 - 20 - 6, 1, "the whole bar")
		T.ok(b[1][2] < 0.5, "quiet")
		T.near(used(p, "groove")[1].groove.steps[1][2]._calls.SetGradient[2].b, C.chainEmpty[3] * 0.68, 0.01, "in no colour of its own")
		WOW.RunScript(used(p, "hit")[1], "OnEnter")
		T.eq(WOW.tooltip.lines[3].text, "Maximum level: none of it is yours")
		WOW.RunScript(used(p, "hit")[1], "OnLeave")
	end
	WOW.player.level, WOW.player.xp, WOW.player.max = 59, 100000, 197800
	ns.Snapshot.Refresh()
	ns.RenderChainPanel()
	T.eq(#bar(ns, p, 1), 2, "a level under it: your own bar")
end)

T.test("Reputation: every faction with your standing, a better one first, a loss in red, what is earned dim; hovers", function()
	STAND[47] = { reaction = 5, currentReactionThreshold = 3000, nextReactionThreshold = 9000, currentStanding = 8950 }
	local ns = open()
	ns.SetChainView("rewards")
	local C, p = ns.C, ns.F.tabPool
	local iron, storm = textFs(p, "Ironforge"), textFs(p, "Stormwind")
	T.ok(textFs(p, "Friendly") and textFs(p, "Neutral"), "with your standing")
	T.ok(px(ns, iron).y < px(ns, storm).y, "the one this takes up a standing first")
	rgb(textFs(p, "+110 to Honored"), C.repGain, "still to come: green")
	rgb(textFs(p, "+75"), C.repGain, "25 of it still to come")
	rgb(textFs(p, "-40"), C.repLoss, "a loss red")
	T.eq(table.concat(texts(p), " "):find("Alliance", 1, true), nil, "a header has no standing: left out")
	local hits = used(p, "hit")
	WOW.RunScript(hits[2], "OnEnter")
	T.eq(WOW.tooltip.lines[1].text, "Ironforge")
	T.eq(WOW.tooltip.lines[2].right, "+110", "the whole chain")
	T.eq(WOW.tooltip.lines[3].right, "Friendly 5,950 / 6,000", "nothing earned yet: no Earned line")
	WOW.RunScript(hits[2], "OnLeave")
	WOW.RunScript(hits[3], "OnEnter")
	T.eq(WOW.tooltip.lines[3].text .. WOW.tooltip.lines[3].right, "Earned so far+50")
	WOW.RunScript(hits[3], "OnLeave")
	-- a standing the game keeps to itself, as it does with numbers in a fight: the panel is whole, that one as if not known
	local secret = issecretvalue
	function issecretvalue(v)
		return v == 8950 or v == 5
	end
	ns.RenderChainPanel()
	T.eq(#ns.errors, 0, "nothing calculated with a secret")
	T.ok(textFs(p, "+110") and textFs(p, "-40"), "every faction there")
	T.eq(table.concat(texts(p), " "):find("Friendly", 1, true), nil, "yours with one not known: Neutral")
	issecretvalue = secret
	ns.SelectQuest(6184)
	STAND[47] = nil
end)
-- a header with no standing of its own listed as a faction
T.catches("\t\t\tif real then", "\t\t\tif true then")
-- a secret standing calculated with
T.catches("local i = d and see(d.reaction)", "local i = d and d.reaction")

T.test("a chain with none of it: no Experience, no Reputation, no foot; nothing left over from the last quest", function()
	local ns = open({ extra = { [6182] = { xp = 0 }, [6183] = { xp = 0 } } })
	final(ns, 6187, { it(2, "Shadowmore's Ring", 3) })
	ns.SetChainView("rewards")
	local p = ns.F.tabPool
	local before = #used(p, "text")
	local chain = ns.SelectedChain()
	for _, r in ipairs(chain.rows) do
		r.xp, r.level = nil, nil
	end
	ns.Snapshot.Details.cache[6187] = { id = 6187, final = true, rewards = {}, choices = {} }
	ns.RenderChainPanel()
	T.same(texts(p), { "Nothing from this chain" })
	T.ok(before > 1)
	for i = 2, #p.list.text do
		T.eq(p.list.text[i]:IsShown(), false, "text " .. i .. " hidden")
	end
	for _, kind in ipairs({ "head", "groove", "item", "hit" }) do
		T.eq(p.list[kind][1]:IsShown(), false, "its " .. kind .. " too")
	end
	ns.SetChainView("steps")
	T.eq(ns.F.tray:IsShown(), false)
end)

----------------------------------------
-- The gold (round 77, 24 Dec 2026)
----------------------------------------
T.test("Logic.GoldSums / GoldLines: the whole chain's and what is to come; the finished steps in one line", function()
	local Logic = T.Load().Logic
	local pays = { [1] = 100, [2] = 50, [3] = 0, [5] = 30, [6] = 7 }
	local function goldOf(id)
		return pays[id]
	end
	local chain = { current = 3, steps = { { id = 1, step = 1, title = "A", state = "done" }, { id = 2, step = 1, title = "B", state = "done" },
		{ id = 3, step = 2, title = "C", state = "done" }, { id = 4, step = 3, title = "D", state = "current" },
		{ id = 5, step = 4, title = "E", state = "next" }, { id = 6, step = 5, title = "F", state = "future" } } }
	T.same(Logic.GoldSums(chain, goldOf), { all = 187, left = 37 }, "an unknown one counts as nothing")
	local function say(short)
		local out = {}
		for i, e in ipairs(Logic.GoldLines(chain, goldOf, short)) do
			out[i] = (e.title or e.done .. " done") .. e.gold
		end
		return table.concat(out, " ")
	end
	T.eq(say(), "A100 B50 E30 F7", "only the quests that pay")
	T.eq(say(true), "2 done150 E30 F7", "two steps, though three quests: as the steps' own fold counts them")
	pays[2] = 0
	T.eq(say(true), "A100 E30 F7", "one that pays: nothing saved, its name stays")
	chain.steps[7] = { id = 1, step = 6, title = "G", state = "future", choice = "Choose 1 of 2" }
	chain.steps[8] = { id = 1, step = 6, title = "H", state = "future", choice = "Choose 1 of 2" }
	T.eq(say(), "A100 E30 F7 Choose 1 of 2100", "of two you do one: one line, as the sum has it")
	T.eq(Logic.GoldSums(chain, goldOf).all, 237)
end)
T.catches("title = r.choice or r.title", "title = r.title")

T.test("the items of a step you do only one quest of: the second is another way to the same step", function()
	local ns = open()
	ns.Questie.Reset()
	T.Fork(ns.SelectedChain(), "Choose 1 of 2", true)
	final(ns, 9001, { it(2, "A") })
	final(ns, 9002, { it(3, "B") })
	ns.SetChainView("rewards")
	ns.Redraw({ chain = true })
	local said = table.concat(texts(ns.F.tabPool), ", ")
	T.ok(said:find("Step 7, One Way, A, Or step 7, Another Way, B", 1, true), said)
end)
T.catches("g.choice and \"Or step \" or", "")

-- The chain 6184's gold as the game gives it once loaded: quest id -> copper (none: 0).
local function pay(ns, list)
	for _, r in ipairs(ns.SelectedChain().rows) do
		WOW.gold[r.id], WOW.rewardData[r.id] = list[r.id] or 0, true
		WOW.QuestData(r.id)
	end
end

-- Coins as words, so a line's width is its letters'.
local function coins(n)
	return ("%dg %ds %dc"):format(n / 10000, n / 100 % 100, n % 100)
end

local function coined(opts)
	C_CurrencyInfo.GetCoinTextureString = coins
	WOW.gold, WOW.rewardData, WOW.loadRequests = {}, {}, {}
	return open(opts)
end

local function max60(ns)
	WOW.player.level, WOW.player.xp, WOW.player.max = 60, 0, 0
	ns.Snapshot.Refresh()
	ns.RenderChainPanel()
end

-- No two of the foot's words lie over each other, and none leaves it.
local function clear(ns, what)
	local list = used(ns.F.trayPool, "text")
	for i, a in ipairs(list) do
		local p = px(ns, a, ns.F.tray)
		T.ok(p.x >= 0 and p.x + p.w <= ns.Layout.wing.w * X - 19.9, what .. ": inside, " .. a:GetText())
		for j = i + 1, #list do
			local q = px(ns, list[j], ns.F.tray)
			T.ok(p.x + p.w <= q.x + 0.1 or q.x + q.w <= p.x + 0.1 or math.abs(p.y - q.y) > 15,
				what .. ": " .. a:GetText() .. " over " .. list[j]:GetText())
		end
	end
end

T.test("the gold is asked for once, all together; the panel drawn once, when the last has come; a quest that never answers", function()
	local ns = coined()
	local rows = ns.SelectedChain().rows
	for _, r in ipairs(rows) do
		T.ok((WOW.loadRequests[r.id] or 0) >= 1, "asked for " .. r.id) -- your own quest by its page too (Data/Details.lua)
	end
	ns.RenderChainPanel()
	T.eq(WOW.loadRequests[rows[1].id], 1, "once")
	T.eq(ns.ChainGold(ns.SelectedChain()), nil, "no total from a part of them")
	final(ns, 6184) -- your own quest's page read: its answer draws nothing of its own
	local tray = counter(ns, "RenderGives")
	pay(ns, { [6182] = 12000, [6187] = 3450 })
	T.eq(tray[1], 1, "drawn once")
	T.eq(textFs(ns.F.trayPool, "1g 54s 50c"):IsShown(), true)
	-- one that never answers: the rest after three seconds, put right if it still comes
	ns = coined()
	local last = rows[#rows].id
	for _, r in ipairs(ns.SelectedChain().rows) do
		WOW.gold[r.id], WOW.rewardData[r.id] = 100, r.id ~= last or nil
		WOW.Fire("QUEST_DATA_LOAD_RESULT", r.id, r.id ~= last)
	end
	T.eq(ns.ChainGold(ns.SelectedChain()), nil)
	WOW.Advance(3.1)
	T.eq(ns.ChainGold(ns.SelectedChain()).all, 100 * (#rows - 1))
	WOW.rewardData[last] = true
	WOW.QuestData(last)
	T.eq(ns.ChainGold(ns.SelectedChain()).all, 100 * #rows)
	T.ok(textFs(ns.F.trayPool, coins(100 * #rows)))
end)
-- a quest the game hasn't loaded taken as paying nothing
T.catches("and (n > 0 or HaveQuestRewardData(id)) ", "")
-- the panel drawn for every quest's gold that comes
T.catches("return pays and (pays.all > 0 or F.pageStep or more) and stepToo()", "return chain and stepToo()")

T.test("a quest Questie has no items for: what the game says it gives, once its data is there (the user, 28 Dec 2026: Work Well Done)", function()
	local function known(n)
		return { name = "Item " .. n, quality = 3, icon = n, cached = true }
	end
	local ns = coined({ items = { [77] = { questRewards = { 6182 } } } })
	local rows = ns.SelectedChain().rows
	local last = rows[#rows].id
	for _, n in ipairs({ 71, 72, 73, 74, 77 }) do
		WOW.items[n] = known(n)
	end
	WOW.gives = { [last] = { choices = { 71, 72, 73 }, rewards = { 74 } }, [6182] = { choices = {}, rewards = {} } }
	WOW.NextFrame()
	WOW.Advance(1)
	local function says(id)
		local g, t = ns.Questie.PanelItems(id), {}
		for i, x in ipairs(g.items) do
			t[i] = x.itemID
		end
		return table.concat(t, " ") .. " / " .. g.nChoice .. " / " .. tostring(g.guess)
	end
	T.eq(says(last), " / 0 / false", "nothing yet: the game hasn't its data")
	local tray = counter(ns, "RenderGives")
	pay(ns, {})
	T.eq(tray[1], 1, "drawn once, though the chain pays nothing")
	T.eq(says(last), "71 72 73 74 / 3 / false", "the choices, then the rest")
	T.eq(says(6182), "77 / 0 / false", "the game has fewer: Questie's")
	T.ok(textFs(ns.F.trayPool, "Choose 1 of 3, plus 1"), "in the foot, drawn as it came")
	WOW.gives[last].choices = { 71, 72, 73, 77 }
	T.eq(says(last), "71 72 73 74 / 3 / false", "asked once")
	WOW.Fire("QUEST_ACCEPTED", 1) -- any quest: the chain on the page is the same
	T.eq(says(last), "71 72 73 77 74 / 4 / false", "one it had left out")
	WOW.NextFrame()
	WOW.Advance(1)
	T.ok(textFs(ns.F.trayPool, "Choose 1 of 4, plus 1"), "in the foot at once")
	WOW.gives[last].rewards = { 74, 77 }
	tray[1] = 0
	WOW.QuestData(last)
	T.eq(says(last), "71 72 73 77 74 77 / 4 / false", "its data come again")
	T.eq(tray[1], 1, "drawn again, though its gold was known")
	WOW.QuestData(last)
	says(last)
	WOW.QuestData(6182)
	T.eq(tray[1], 1, "the same again, and one that gives nothing: nothing to draw")
	WOW.gives = nil
end)
-- Questie's word alone
T.catches("local game = ns.GivesOf(id)\n", "local game\n")
-- the game's, though it leaves some out
T.catches("\tif not ids then\n\t\treturn game,", "\tif game or not ids then\n\t\treturn game,")
-- all of them to have, not one to choose
T.catches("choose = n > 0, nChoice = n,", "choose = false, nChoice = 0,")
-- what it left out at first never seen
T.catches("\twipe(known)\n", "")
-- ... or seen only on the next page
T.catches("\tns.DataChanged(\"given\")\n", "")
-- ... or not when a quest's items come later than its gold
T.catches("\t\t\tnews = true\n\t\t\tns.DataChanged(\"gold\")\n", "\t\t\tnews = true\n")
-- a chain that pays no gold doesn't show what it gives when the game says it
T.catches("or F.pageStep or more) and stepToo()", "or F.pageStep) and stepToo()")
-- ... or is drawn for each quest that comes with nothing new
T.catches('toText(list) ~= (before and toText(before) or "0:")', "true")

T.test("a chain that pays: its foot follows each new word on what its last quest gives, however many come", function()
	for _, n in ipairs({ 71, 72, 73, 74 }) do
		WOW.items[n] = { name = "Item " .. n, quality = 3, icon = n, cached = true }
	end
	local ns = coined({ items = { [77] = { questRewards = { 1 } } } })
	local rows = ns.SelectedChain().rows
	local last = rows[#rows].id
	WOW.gives = { [last] = { choices = { 71 }, rewards = {} } }
	WOW.NextFrame()
	WOW.Advance(1)
	pay(ns, { [last] = 100 })
	for n = 2, 4 do
		table.insert(WOW.gives[last].choices, 70 + n)
		WOW.QuestData(last)
		WOW.Advance(0.2)
		T.ok(textFs(ns.F.trayPool, "Choose 1 of " .. n), "Choose 1 of " .. n)
	end
	WOW.gives = nil
end)
-- the first word kept
T.catches("known[id] = { list, unsure", "known[id] = known[id] or { list, unsure")

T.test("what the game said a quest gives is kept: after the next start it leaves the choices out (seen 28 Dec 2026)", function()
	local function known(n)
		return { name = "Item " .. n, quality = 3, icon = n, cached = true }
	end
	for n = 71, 74 do
		WOW.items[n] = known(n)
	end
	local last
	local function start(gives, db, loaded)
		C_CurrencyInfo.GetCoinTextureString = coins
		WOW.gold, WOW.rewardData, WOW.loadRequests = {}, {}, {}
		T.MockLog()
		T.FakeQuestie({ extra = REP, items = { [77] = { questRewards = { 6182 } } } })
		stubRep()
		local ns = T.Load({ db = db or { chainRows = "open" }, cdb = { selected = 6184, drawerWant = true } })
		ns.Show()
		local rows = ns.SelectedChain().rows
		last = rows[#rows].id
		WOW.gives = { [last] = gives }
		WOW.NextFrame()
		WOW.Advance(1)
		if loaded then
			pay(ns, { [last] = 100 })
		end
		local t = {}
		for i, x in ipairs(ns.Questie.PanelItems(last).items) do
			t[i] = x.itemID .. "x" .. (x.count or "?")
		end
		return table.concat(t, " ") .. " / " .. ns.Questie.PanelItems(last).nChoice, ns.db
	end
	local whole, short = { choices = { 71, 72, 73 }, rewards = { 74 } }, { choices = {}, rewards = { 74 } }
	local got, db = start(whole, nil, true)
	T.eq(got, "71x1 72x1 73x1 74x1 / 3")
	T.eq(db.questGives.lists[last], "3:71,72,73,74")
	T.eq(start(short, db, true), "71x1 72x1 73x1 74x1 / 3", "the choices left out")
	T.eq(db.questGives.lists[last], "3:71,72,73,74", "the longer one stays kept")
	T.eq(start(short, db, false), "71x1 72x1 73x1 74x1 / 3", "before its data is there")
	WOW.build = "65001"
	got, db = start(short, db, true)
	T.eq(got, "74x1 / 0", "another version of the game: what it says now")
	T.eq(db.questGives, nil, "a list without choices is no use kept")
	T.eq(start(short, { chainRows = "open", questGives = { made = "1.16.1 65001", lists = { [last] = 7 } } }, true), "74x1 / 0", "a broken save")
	WOW.build, WOW.gives = nil, nil
end)
-- the choices gone after the next start
T.catches("Logic.WholeGives(kept(id), ours(id))", "Logic.WholeGives(nil, ours(id))")
-- ... and the short list kept over the long one
T.catches("if now and new and (now.n > 0 or older) and", "if now and")
-- another version's list trusted
T.catches("or gives.made ~= ns.GameBuild() then", "then")

T.test("the gold come while the window is shut: nothing drawn; there on the next show", function()
	local ns = coined()
	ns.Hide()
	local tray = counter(ns, "RenderGives")
	pay(ns, { [6187] = 3450 })
	T.eq(tray[1], 0)
	ns.Show()
	T.ok(textFs(ns.F.trayPool, "0g 34s 50c"))
end)
-- gold come while shut not drawn on the next show
T.catches("\t\tif ns.Snapshot.missed then", "\t\tif false then")

T.test("the foot's gold: with experience, with one reputation, with several, alone; its hover", function()
	local ns = coined()
	local p, T_ = ns.F.trayPool, ns.Layout.tray
	pay(ns, { [6182] = 12000, [6187] = 3450 })
	T.same(texts(p), { "31,120", "experience", "+110", "Ironforge and 1 more", "1g 54s 50c" })
	clear(ns, "experience and reputations")
	local g = px(ns, textFs(p, "1g 54s 50c"), ns.F.tray)
	T.near(g.x + g.w, ns.Layout.wing.w * X - 20, 0.2, "ends where the rest does")
	T.near(g.y, px(ns, textFs(p, "31,120"), ns.F.tray).y, 0.01, "on the experience's line")
	WOW.RunScript(used(p, "hit")[1], "OnEnter")
	local tip = {}
	for i, l in ipairs(WOW.tooltip.lines) do
		tip[i] = l.text .. (l.right and "=" .. l.right or "")
	end
	T.eq(table.concat(tip, " "), "Gold The whole chain=1g 54s 50c Earned so far=1g 20s 0c Still to come=0g 34s 50c")
	WOW.RunScript(used(p, "hit")[1], "OnLeave")
	max60(ns)
	T.same(texts(p), { "+110", "Ironforge and 1 more", "1g 54s 50c" })
	clear(ns, "two reputations, room for them")
	local real = ns.Questie.RepOf
	ns.Questie.RepOf = function(id)
		return id == 6187 and { { id = 54, name = "Hydraxian Waterlords of Azshara", amount = 1080 }, { id = 47, name = "Iron", amount = 5 } } or {}
	end
	ns.RenderChainPanel()
	T.same(texts(p), { "+1,080", "Hydraxian Waterlords of Azshara", "and 1 more", "1g 54s 50c" }, "too long for one line: on two")
	clear(ns, "several reputations")
	T.near(px(ns, textFs(p, "1g 54s 50c"), ns.F.tray).y, px(ns, textFs(p, "and 1 more"), ns.F.tray).y, 0.01)
	-- one short reputation: all on one line, half way down
	ns.Questie.RepOf = function(id)
		return id == 6187 and { { id = 47, name = "Iron", amount = 5 } } or {}
	end
	ns.RenderChainPanel()
	T.same(texts(p), { "+5", "Iron", "1g 54s 50c" })
	T.near(px(ns, textFs(p, "Iron"), ns.F.tray).y, px(ns, textFs(p, "1g 54s 50c"), ns.F.tray).y, 0.01)
	clear(ns, "one reputation")
	-- none: the gold alone (there was no foot)
	ns.Questie.RepOf = function()
		return {}
	end
	ns.RenderChainPanel()
	T.ok(ns.F.tray:IsShown())
	T.same(texts(p), { "The whole chain", "1g 54s 50c" })
	T.near(px(ns, textFs(p, "The whole chain"), ns.F.tray).x, T_.x * X, 0.01)
	clear(ns, "gold alone")
	ns.Questie.RepOf = real
end)
-- the foot promises experience at the maximum level
T.catches("not (you and you.atMax) and ", "")

T.test("the foot's gold beside an item: the last quest's own, in the label's place when the two don't fit; it pays none: as before", function()
	local ns = coined()
	local p = ns.F.trayPool
	pay(ns, { [6182] = 12000, [6187] = 3450 })
	final(ns, 6187, { it(2, "Shadowmore's Ring", 3) })
	ns.RenderChainPanel()
	T.same(texts(p), { "Shadowmore's Ring", "Final reward", "0g 34s 50c" }, "not the whole chain's: it stands beside Final reward")
	clear(ns, "one item")
	WOW.RunScript(used(p, "hit")[1], "OnEnter")
	T.eq(WOW.tooltip.lines[2].text .. WOW.tooltip.lines[2].right, "The last quest0g 34s 50c")
	T.eq(WOW.tooltip.lines[3].text .. WOW.tooltip.lines[3].right, "The whole chain1g 54s 50c")
	WOW.RunScript(used(p, "hit")[1], "OnLeave")
	local function items(n)
		local list = {}
		for i = 1, n do
			list[i] = it(10 + i, "Item " .. i)
		end
		final(ns, 6187, {}, list)
		ns.RenderChainPanel()
		return #used(p, "item")
	end
	for n = 2, 6 do
		local icons = items(n)
		clear(ns, n .. " items")
		T.eq(icons, math.min(n, ns.Layout.tray.max), n .. ": no icon lost to the gold")
	end
	T.same(texts(p), { "Choose 1 of 6", "0g 34s 50c" }, "in the label's place")
	T.near(px(ns, textFs(p, "0g 34s 50c"), ns.F.tray).x, px(ns, textFs(p, "Choose 1 of 6"), ns.F.tray).x, 0.01, "under the words")
	ns = coined()
	pay(ns, { [6182] = 12000 })
	final(ns, 6187, { it(2, "Shadowmore's Ring", 3) })
	ns.RenderChainPanel()
	T.same(texts(ns.F.trayPool), { "Shadowmore's Ring", "Final reward" }, "the last quest pays nothing")
end)
-- the whole chain's gold beside Final reward
T.catches("pays and ns.GoldOf(g.id)", "pays and pays.all")
-- the gold off to the right with no label beside it
T.catches(", x > beside and x or nil", "")

T.test("Rewards: Gold after the items, the whole in its heading, a line for each quest that pays; finished steps in one when it won't fit", function()
	local ns = coined()
	ns.SetChainView("rewards")
	local F, C, p = ns.F, ns.C, ns.F.tabPool
	T.eq(heads(p), "Experience Reputation", "nothing known yet")
	pay(ns, { [6182] = 12000, [6183] = 100, [6184] = 200, [6187] = 3450 })
	final(ns, 6187, { it(2, "Shadowmore's Ring", 3) })
	ns.RenderChainPanel()
	T.eq(heads(p), "Items Gold Experience Reputation")
	T.eq(used(p, "head")[2].more:GetText(), "1g 57s 50c in all")
	local first, mine, last = textFs(p, "The First and the Last"), nil, nil
	for _, fs in ipairs(used(p, "text")) do -- the last of each name: the item steps say them first
		mine = fs:GetText() == "Flint Shadowmore" and fs or mine
		last = fs:GetText() == "Order Must Be Restored" and fs or last
	end
	rgb(first, C.rowTitle.done, "finished: green")
	rgb(mine, C.chainYou, "yours: gold")
	rgb(last, C.rowTitle.ahead, "to come: grey")
	T.near(px(ns, first).x, 20, 0.01)
	T.near(px(ns, first).y, px(ns, textFs(p, "1g 20s 0c")).y, 0.01, "its gold on its line")
	local map = ns.Layout.mmBox.map
	local real = map.h
	map.h = 100
	ns.RenderChainPanel()
	local t = table.concat(texts(p), " | ")
	T.ok(t:find("1g 21s 0c | 2 steps done", 1, true), "the finished steps in one line: " .. t)
	T.eq(t:find("The First and the Last", 1, true), nil)
	map.h = real
	T.ok(F.tabArea:IsShown())
end)
-- a long chain's finished steps each a line of gold
T.catches("\t\tlines = Logic.GoldLines(chain, ns.GoldOf, true)\n", "")

T.test("XP gained while the window is shut: the Rewards view has it at the next show", function()
	local ns = open()
	ns.SetChainView("rewards")
	ns.Hide()
	ns.Show() -- drawn by a show: the next one may leave it as it is
	WOW.Advance(4) -- past the wait for what the quests pay
	local function says()
		local all = {}
		ns.DrawAll()
		for i, s in ipairs(texts(ns.F.tabPool)) do
			all[i] = s
		end
		return table.concat(all, ", ")
	end
	local before = says()
	ns.Hide()
	ns.Show()
	ns.Hide()
	WOW.player.xp = WOW.player.xp + 30000
	WOW.Say("PLAYER_XP_UPDATE", "player")
	ns.Show()
	local shown = table.concat(texts(ns.F.tabPool), ", ") -- at once: the watchdog would put it right within five seconds
	T.ok(shown ~= before, "the new percentage")
	T.eq(shown, says(), "as drawn afresh")
end)
-- XP gained while shut not told to the next show
T.catches("S.missed = true\n\t\treturn\n\tend\n\tlocal ids", "return\n\tend\n\tlocal ids")

T.test("another step on the page: its gold beside its experience, once known", function()
	local ns = coined()
	pay(ns, { [6187] = 3450 })
	local rows = ns.SelectedChain().rows
	for i, r in ipairs(rows) do
		if r.id == 6187 then
			ns.PickStep(i)
		end
	end
	T.ok(ns.F.pageStep, "the step's page")
	T.eq(ns.F.pageEntry.money, 3450)
	-- one the last step opens: asked for too, not waited for
	ns.Questie.Reset()
	T.Fork(ns.SelectedChain(), "Opens 2 quests")
	WOW.loadRequests = {}
	T.ok(ns.ChainGold(ns.SelectedChain()), "the chain's known")
	T.eq(WOW.loadRequests[9001], 1)
	ns.Redraw({ chain = true })
	ns.F.chainRows[7]:Click()
	T.eq(ns.StepOnPage().id, 9001)
	WOW.gold[9001], WOW.rewardData[9001] = 777, true
	WOW.QuestData(9001)
	T.eq(ns.F.pageEntry.money, 777, "there when it comes")
end)
-- what an opened quest pays never asked for; the chain's sum waits for it
T.catches("for _, r in ipairs(chain.rows) do\n\t\tif not (ns.GoldOf", "for _, r in ipairs(chain.steps) do\n\t\tif not (ns.GoldOf")
T.catches("for _, r in ipairs(chain.steps) do\n\t\tif not ns.GoldOf", "for _, r in ipairs(chain.rows) do\n\t\tif not ns.GoldOf")

----------------------------------------
-- The items: the index, late names, the game's clicks
----------------------------------------
local INDEX = { [5001] = { questRewards = { 6187 } }, [5002] = { questRewards = { 6187, 6186 } } }

T.test("the item index built, or an item's name come, while the window is shut: no redraw; shown: the panel", function()
	local ns = open({ items = INDEX })
	local shown = counter(ns, "RenderGives")
	WOW.NextFrame()
	WOW.NextFrame()
	T.ok(shown[1] > 0, "the index built while shown: what the chain gives again")
	T.ok(ns.F.tray:IsShown(), "with its final reward")
	ns = open({ items = INDEX })
	T.eq(ns.Questie.ItemsState(), "building")
	T.eq(texts(ns.F.trayPool)[1], "31,120", "the index is building: no reward yet")
	ns.Hide()
	local tray = counter(ns, "RenderGives")
	WOW.NextFrame()
	WOW.NextFrame()
	T.eq(ns.Questie.ItemsState(), "ready")
	T.eq(tray[1], 0, "the index built while shut: nothing drawn")
	ns.Show()
	T.eq(texts(ns.F.trayPool)[1], "One or more of 2", "the index can't tell a choice (the user, 13 Dec 2026)")
	ns.Hide()
	local n = tray[1]
	WOW.LoadItem(5001)
	T.eq(tray[1], n, "an item's name while shut: nothing drawn")
	ns.Show()
	n = tray[1]
	WOW.LoadItem(5002)
	T.ok(tray[1] > n, "an item's name while shown: what the chain gives again")
end)
-- the index's notice draws nothing
T.catches('{ "index", function()', '{ "index of old", function()')
-- the items' notice leaves the chain panel
T.catches("gives = ns.GivesWant(ids) or nil", "gives = nil")

T.test("an item not named yet: its icon at once, its name and quality when the game has them, on both views", function()
	local ns = open({ items = { [5001] = { questRewards = { 6187 } } } })
	WOW.NextFrame()
	ns.RenderChainPanel()
	local p = ns.F.trayPool
	local b = used(p, "item")[1]
	T.eq(texts(p)[1], "?")
	T.ok(b.icon:GetTexture() ~= nil, "an icon before the name arrives")
	WOW.items[5001] = { name = "Shadowmore's Ring", quality = 3, icon = 133345 }
	WOW.LoadItem(5001)
	T.eq(texts(p)[1], "Shadowmore's Ring")
	T.eq(b.icon:GetTexture(), 133345)
	T.eq(b.border:GetTexture(), ns.MEDIA .. "IconRim")
	for i, v in ipairs(ns.C.rwRing[3]) do
		T.near(({ b.border:GetVertexColor() })[i], v, 1e-6, "its edge in its quality's colour, as on the quest's page")
	end
	rgb(textFs(p, "Shadowmore's Ring"), ns.C.itemName[3], "its name says that")
	WOW.RunScript(b, "OnEnter")
	T.ok(GameTooltip:IsOwned(b), "the game's item tooltip on hover")
	WOW.RunScript(b, "OnLeave")
	ns.SetChainView("rewards")
	T.ok(textFs(ns.F.tabPool, "Shadowmore's Ring"))
end)
-- every reward's edge the same colour
T.catches("c = ns.RingColor(it)", "c = ns.C.chainLine")

T.test("the index works through its IDs a few milliseconds per frame", function()
	local items = {}
	for id = 1, 3000 do
		items[100000 + id] = { questRewards = { 6187 } }
	end
	local ns = open({ items = items })
	local calls = 0
	debugprofilestop = function()
		calls = calls + 1
		return calls * 0.1 -- 0.1 ms each time it is read: 2 ms after twenty reads
	end
	WOW.NextFrame()
	T.eq(ns.Questie.ItemsState(), "building", "not done in one frame")
	for _ = 1, 5 do
		WOW.NextFrame()
	end
	T.eq(ns.Questie.ItemsState(), "ready")
	T.eq(#ns.Questie.ItemsFor(6187), 3000)
end)

T.test("Questie's items are read once for each build of its database: the next login reads none of them", function()
	-- a login with QuestieDB build `build` (nil: it doesn't say) and the save `db`: what two quests give, the items read
	local function login(build, db)
		T.MockLog()
		T.FakeQuestie({ items = INDEX, extra = REP })
		WOW.addonMeta.QuestieDB = build and { Version = "1.1.16", ["X-BUILD-COMMIT"] = build }
		local read, get = 0, LibQuestieDB.Item.Get
		LibQuestieDB.Item.Get = function(...)
			read = read + 1
			return get(...)
		end
		local ns = T.Load({ db = db or {} })
		ns.Questie.ItemsFor(6187)
		WOW.NextFrame()
		T.eq(#ns.Questie.ItemsFor(187), 0, "a quest that gives none, its number the end of another's")
		return table.concat(ns.Questie.ItemsFor(6187), " ") .. " / " .. table.concat(ns.Questie.ItemsFor(6186), " "),
			read, CleanQuestLogDB
	end
	local gives, read, db = login("a1")
	T.eq(gives, "5001 5002 / 5002")
	T.eq(read, 2, "each item once")
	gives, read, db = login("a1", db)
	T.eq(gives, "5001 5002 / 5002", "the same answer")
	T.eq(read, 0, "from the save")
	gives, read, db = login("b2", db)
	T.eq(read, 2, "another build: read again")
	db.questItems.text = nil
	gives, read, db = login("b2", db)
	T.eq(gives .. ", " .. read, "5001 5002 / 5002, 2", "a damaged save: read again")
	gives, read, db = login(nil, db)
	T.eq(gives .. ", " .. read, "5001 5002 / 5002, 2", "no telling which build: read at each login")
	T.eq(db.questItems, nil, "and not kept")
end)
-- the last build's answer used for a new one
T.catches("if kept and kept.made == now then", "if kept then")
-- quest 187 given what 6187 gives
T.catches('find(";" .. key .. ":", 1, true)', 'find(key .. ":", 1, true)')

T.test("reward icons take the game's modified click (Shift links, Ctrl tries on); an item not loaded yet is asked for", function()
	local got, held = {}, true
	HandleModifiedItemClick = function(link)
		got[#got + 1] = link
	end
	IsModifierKeyDown = function()
		return held
	end
	local ok, err = pcall(function()
		local ns = open()
		WOW.LoadItem(9001)
		final(ns, 6187, { it(9001, "A") })
		final(ns, 6185, { it(9002, "B") })
		ns.RenderChainPanel()
		WOW.RunScript(used(ns.F.trayPool, "item")[1], "OnClick", "LeftButton")
		T.same(got, { "item:9001" })
		ns.SetChainView("rewards")
		local late = used(ns.F.tabPool, "item")[1]
		T.eq(late.item.itemID, 9002)
		WOW.RunScript(late, "OnClick", "LeftButton")
		T.eq(#got, 1, "no link yet: nothing")
		WOW.LoadItem(9002)
		T.same(got, { "item:9001", "item:9002" }, "the click finished when it loads")
		held = false
		final(ns, 6185, { it(9003, "C") })
		ns.RenderChainPanel()
		WOW.RunScript(used(ns.F.tabPool, "item")[1], "OnClick", "LeftButton")
		WOW.LoadItem(9003)
		T.eq(#got, 2, "a plain click on an unloaded item asks for nothing")
	end)
	HandleModifiedItemClick, IsModifierKeyDown = nil, nil
	assert(ok, err)
end)

T.test("a dungeon's place, a raid's and a battleground's: as in the quest list, their colour's lines and their kind's icon", function()
	local ns = open()
	local K, L = ns.DrawerKit, ns.Layout
	local w = L.wing.w
	local b = K.MakeHead(ns.F.drawerContent)
	local function part(k)
		return { name = "Somewhere", k = k, state = "ahead", steps = { 1 }, first = 1, last = 1 }
	end
	-- the last drawn thin lines' colour
	local function lines()
		local n, c = 0, nil
		for i = 1, b.rule.n do
			local t = b.rule.pool[i]
			if px(ns, t, b).h < 2 then
				n, c = n + 1, t._calls.SetGradient and t._calls.SetGradient[2] or c
			end
		end
		return n > 0 and c
	end
	for k, atlas in ipairs({ "questlog-questtypeicon-dungeon", "questlog-questtypeicon-raid" }) do
		K.FillHead(b, part(k), ns.F.drawerContent, 100, w, 100)
		T.ok(b.icon:IsShown())
		T.ok(tostring(b.icon:GetAtlas()):find(atlas, 1, true), tostring(b.icon:GetAtlas()))
		local i = px(ns, b.icon, b)
		T.near(i.x + i.w / 2, w * X - 35, 0.01, "its edge 20 from the right")
		T.near(i.w, 30, 0.01)
		T.near(lines().b, L.headPlace.line[k][3], 1e-6, "its line in the list's colour")
		T.near(px(ns, b.name, b).x, 20, 0.01, "its name with the others")
	end
	K.FillHead(b, part(0), ns.F.drawerContent, 100, w, 100)
	T.eq(b.icon:IsShown(), false, "a place outdoors: none")
	T.near(lines().b, ns.C.chainLine[3], 1e-6, "bronze")
end)
-- a dungeon's place with the raid's icon
T.catches('MARK = { "DungeonMark', 'MARK = { "RaidMark')

T.test("ns.SetIcon: the gold dragon for an elite is the game's own, no swirl; no atlas: the minimap's file", function()
	local ns = open()
	local tex = ns.frame:CreateTexture()
	T.eq(ns.SetIcon(tex, "EliteIcon"), false, "the dragon: no swirl")
	T.eq(tex:GetAtlas(), "nameplates-icon-elite-gold", "its name plates' gold dragon")
	WOW.missingAtlas["nameplates-icon-elite-gold"] = true
	local tex2 = ns.frame:CreateTexture()
	ns.SetIcon(tex2, "EliteIcon")
	T.eq(tex2:GetTexture(), nil, "no atlas: no icon (no file of our own)")
	WOW.missingAtlas.Raid = true
	ns.SetIcon(tex, "Raid")
	T.eq(tex:GetTexture(), "Interface\\Minimap\\Raid", "no atlas: the minimap's file")
end)
-- the elite icon a Media file, not the game's atlas
T.catches('Atlas(tex, "nameplates-icon-elite-gold"', "Media(tex, name")
-- the group icon drawn as a swirl
T.catches("tex:SetTexture(nil)\n\t\tend\n\t\treturn false", "tex:SetTexture(nil)\n\t\tend\n\t\treturn true")
