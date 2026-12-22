-- chainpanel (round 44 part 2, the approved picture, docs/decisions/chain-panel.md): the chain panel's Rewards view and
-- its foot, the final reward: their pure rules (where a step takes you, the rewards a step at a time, your XP line, the
-- standings), then both drawn on the chain 6184 (Flint Shadowmore, 6 steps, you on 3): items a step at a time, a choice,
-- the XP at a level and at the maximum, the factions, the tabs, the item index built a slice a frame, names that come
-- late, and the game's modified clicks. Sizes in the picture's pixels (1.8 a unit).
local NDASH = "\226\128\147"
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
	T.eq(Logic.StepRange({ 3 }), "Step 3")
	T.eq(Logic.StepRange({ 3, 4, 5 }), "Steps 3" .. NDASH .. "5")
	T.eq(Logic.StepRange({ 3, 5, 9 }), "Steps 3, 5, 9")
	T.same(Logic.ChainLevels({ rows = { { level = 30 }, {}, { level = 28 }, { level = 38 } } }), { 28, 38 })
	T.eq(Logic.ChainLevels({ rows = { {} } }), nil, "no level known")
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
	local chain = { total = 5, rows = { { id = 1, step = 1 }, { id = 2, step = 2, title = "Two" }, { id = 3, step = 3 },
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
	T.eq(Logic.XPLeft({ current = 2, rows = { { step = 1, xp = 100 }, { step = 2, xp = 50 }, { step = 3 },
		{ step = 4, xp = 7 } } }), 57)
end)

T.test("Logic.StandAfter / RepLeft / StandRows: a better standing first, then the biggest gain; every faction", function()
	local Logic = T.Load().Logic
	T.same({ Logic.StandAfter(5, 5900, 200) }, { 6, 100 }, "Friendly 5900 + 200: Honored 100")
	T.same({ Logic.StandAfter(4, 100, -300) }, { 3, 2800 }, "a loss can drop you")
	T.same({ Logic.StandAfter(8, 990, 50) }, { 8, 1000 }, "Exalted stays")
	local chain = { current = 2, rows = { { id = 1, step = 1 }, { id = 2, step = 2 }, { id = 3, step = 3 } } }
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
	GetFactionInfoByID = nil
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
	local ns = T.Load({ db = { chainRows = "open", chainXP = false },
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

T.test("the final reward: on the panel's foot under the steps, only when the last step gives an item; one, or a choice", function()
	local ns = open()
	local F, C = ns.F, ns.C
	T.eq(F.tray:IsShown(), false, "nothing known of the end: no foot")
	local h0 = T.box(ns, F.drawer).h
	final(ns, 6185, { it(1, "Along the way") })
	ns.RenderTray()
	T.eq(F.tray:IsShown(), false, "an item on the way isn't the end's")
	final(ns, 6187, { it(2, "Shadowmore's Ring", 3) })
	ns.RenderTray()
	T.ok(F.tray:IsShown())
	local b = px(ns, F.tray, F.drawer)
	T.near(b.h, 68, 0.01)
	T.near(b.y + b.h, px(ns, F.drawer, F.drawer).h, 0.01, "on the panel's foot")
	T.near(T.box(ns, F.drawer).h, h0 + 68 / X, 0.01, "the panel that much taller")
	T.near(px(ns, F.drawerArea, F.drawer).y + px(ns, F.drawerArea, F.drawer).h, b.y, 0.01, "the steps scroll over it")
	local p = F.trayPool
	T.same(texts(p), { "Shadowmore's Ring", "Final reward" })
	rgb(textFs(p, "Shadowmore's Ring"), C.itemName[3] or C.trayText, "in its quality's colour")
	local ib = px(ns, used(p, "item")[1], F.tray)
	T.near(ib.x, 22, 0.01)
	T.near(ib.w, 48, 0.01)
	T.near(px(ns, textFs(p, "Final reward"), F.tray).x, 83, 0.01)
	final(ns, 6187, {}, { it(2, "A"), it(3, "B"), it(4, "C") })
	ns.RenderTray()
	T.same(texts(p), { "Choose 1 of 3", "Final reward" })
	T.eq(#used(p, "item"), 3)
	T.ok(px(ns, used(p, "item")[3], F.tray).x + 48 < px(ns, textFs(p, "Choose 1 of 3"), F.tray).x, "beside the icons")
	final(ns, 6187, { it(9, "Extra") }, { it(2, "A"), it(3, "B") })
	ns.RenderTray()
	T.eq(texts(p)[1], "Choose 1 of 2, plus 1")
	local many = {}
	for i = 1, 6 do
		many[i] = it(10 + i, "Item " .. i)
	end
	final(ns, 6187, {}, many)
	ns.RenderTray()
	T.eq(texts(p)[1], "Choose 1 of 6")
	T.ok(#used(p, "item") <= ns.Layout.tray.max, "as many icons as fit, the words say how many")
	ns.SetChainView("rewards")
	T.eq(F.tray:IsShown(), false, "the Rewards view lists it")
	ns.SetChainView("steps")
	T.ok(F.tray:IsShown())
end)

T.test("Steps | Rewards: the tabs' look, a click, their hover; another quest starts on Steps; a picked step let go", function()
	local ns = open()
	local F, C = ns.F, ns.C
	local steps, rewards = F.chainTabs.tabs[1], F.chainTabs.tabs[2]
	rgb(steps.label, C.chainTabOn)
	rgb(rewards.label, C.chainTab)
	WOW.RunScript(rewards, "OnEnter")
	rgb(rewards.label, C.white, "lit under the pointer")
	WOW.RunScript(rewards, "OnLeave")
	local h = T.box(ns, F.drawer).h
	F.chainRows[4]:Click()
	T.eq(ns.S.pick, 4)
	rewards:Click()
	T.eq(ns.S.pick, nil, "the step on the page goes: your quest is back on it")
	rgb(rewards.label, C.chainTabOn)
	T.ok(rewards.line:IsShown() and not steps.line:IsShown())
	T.ok(F.tabArea:IsShown() and not F.drawerArea:IsShown())
	T.ok(T.box(ns, F.drawer).h >= h - 0.01, "the panel doesn't collapse under the pointer")
	ns.SelectQuest(3509)
	T.eq(ns.S.chainView, "steps")
	T.ok(F.drawerArea:IsShown() and not F.tabArea:IsShown())
	final(ns, F.drawerChain.rows[#F.drawerChain.rows].id, { it(1, "The end") })
	ns.RenderTray()
	ns.ScrollDrawer(10000)
	local off = ns.S.drawerOff
	T.ok(off > 0 and F.trayLift > 0, "a long chain at its end, the final reward under it")
	rewards:Click()
	steps:Click()
	T.eq(ns.S.drawerOff, off, "the steps stand where you left them (22 Dec 2026)")
end)

T.test("Rewards: the items a step at a time, with their choice; what you have had is dimmed; headings; the scroll", function()
	local ns = open()
	local F, C = ns.F, ns.C
	ns.SetChainView("rewards")
	local p = F.tabPool
	T.eq(texts(p)[1], "No items from this chain")
	final(ns, 6182, { it(20, "Old Cloak") })
	final(ns, 6184, { it(40, "Your Boots") })
	final(ns, 6187, {}, { it(1, "A"), it(2, "B"), it(3, "C") })
	ns.RenderTray()
	local t = table.concat(texts(p), " | ")
	T.ok(t:find("Items | Yours | Step 1 | The First and the Last | Old Cloak | This step | Step 3 | Flint Shadowmore | "
		.. "Your Boots | Step 6 | Order Must Be Restored | Choose 1 of 3 | A | B | C | ", 1, true) == 1, t)
	rgb(textFs(p, "Step 1"), C.rowTitle.done, "a done step green")
	rgb(textFs(p, "Step 3"), C.chainTabOn, "yours gold")
	rgb(textFs(p, "Step 6"), C.rwStep)
	rgb(textFs(p, "Yours"), C.rwYours)
	local items = used(p, "item")
	T.eq(#items, 5)
	T.near(items[1]:GetAlpha(), 0.62, 1e-6, "earned: dim")
	T.eq(items[2]:GetAlpha(), 1)
	T.near(px(ns, items[1]).x, 22, 0.01)
	T.near(px(ns, items[1]).w, 36, 0.01)
	T.near(px(ns, items[4]).y - px(ns, items[3]).y, 41, 0.01, "41 apart")
	T.near(px(ns, textFs(p, "Your Boots")).x, 69, 0.01, "its name beside it")
	T.near(px(ns, used(p, "line")[1][1]).y, 6 + 17, 0.01, "the heading's line on its middle")
	local view = ns.DrawerKit.GainsView
	T.ok(view.total > ns.DrawerKit.ChainAreaH() or not F.tabThumb:IsShown(), "a bar only when it overflows")
	WOW.RunScript(F.drawerBody, "OnMouseWheel", -1)
	WOW.Advance(1)
	T.near(ns.S.tabOff, math.min(ns.Layout.chainGains.wheel, math.max(0, view.total - ns.DrawerKit.ChainAreaH())), 0.01,
		"the wheel moves this view")
end)

T.test("Experience: your level and bar with what the chain still brings; its hover; up a level", function()
	local ns = open()
	WOW.player.level, WOW.player.xp, WOW.player.max = 58, 100000, 197800
	ns.Snapshot.Refresh()
	ns.SetChainView("rewards")
	local F, C, p = ns.F, ns.C, ns.F.tabPool
	T.ok(textFs(p, "31,120 in all"), "the whole chain")
	local lab, white = ns.DrawerKit.Code(C.trayLabel), ns.DrawerKit.Code(C.white)
	T.ok(textFs(p, lab .. "Level 58, 51% to " .. white .. "66%|r|r"))
	T.ok(textFs(p, "29,800 to come"), "from your step on")
	local w = ns.Layout.wing.w * X - 42
	local found = {}
	for _, s in ipairs(used(p, "solid")) do
		found[#found + 1] = ("%.1f"):format(px(ns, s).w)
	end
	local list = " " .. table.concat(found, " ") .. " "
	T.ok(list:find((" %.1f "):format(w * 100000 / 197800), 1, true), "your fill: " .. list)
	T.ok(list:find((" %.1f "):format(w * 29800 / 197800), 1, true), "the chain's part on it")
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
	ns.RenderTray()
	T.ok(texts(p)[4]:find("Level 58 to ", 1, true) or table.concat(texts(p), "|"):find("Level 58 to ", 1, true), "up a level")
end)

T.test("Experience at the maximum level: the window's bar's grey stone, full; no percentage, nothing to come", function()
	local ns = open()
	ns.SetChainView("rewards")
	local F, C, p = ns.F, ns.C, ns.F.tabPool
	for _, max in ipairs({ 197800, 0 }) do -- the game may still give a bar at the maximum level
		WOW.player.level, WOW.player.xp, WOW.player.max = 60, max / 2, max
		ns.Snapshot.Refresh()
		ns.RenderTray()
		T.ok(textFs(p, ns.DrawerKit.Code(C.trayLabel) .. "Maximum level|r"))
		local all = table.concat(texts(p), " | ")
		T.eq(all:find("%%") or all:find("to come"), nil, all)
		local stone = used(p, "stone")
		T.eq(#stone, 1)
		T.eq(stone[1]:GetTexture(), F.xpf.stone:GetTexture(), "the window's stone")
		T.near(px(ns, stone[1]).w, ns.Layout.wing.w * X - 42, 0.01, "the whole bar")
		WOW.RunScript(used(p, "hit")[1], "OnEnter")
		T.eq(WOW.tooltip.lines[3].text, "Maximum level: none of it is yours")
		WOW.RunScript(used(p, "hit")[1], "OnLeave")
	end
	WOW.player.level, WOW.player.xp, WOW.player.max = 59, 100000, 197800
	ns.Snapshot.Refresh()
	ns.RenderTray()
	T.eq(p.list.stone[1]:IsShown(), false, "a level under it: no stone")
end)

T.test("Reputation: every faction with your standing, a better one first, a loss in red, what is earned dim; hovers", function()
	STAND[47] = { reaction = 5, currentReactionThreshold = 3000, nextReactionThreshold = 9000, currentStanding = 8950 }
	local ns = open()
	ns.SetChainView("rewards")
	local C, p = ns.C, ns.F.tabPool
	local code = ns.DrawerKit.Code
	local iron, storm = textFs(p, "Ironforge " .. code(C.standing[5]) .. "Friendly|r"),
		textFs(p, "Stormwind " .. code(C.standing[4]) .. "Neutral|r")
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
	ns.SelectQuest(6184)
	STAND[47] = nil
end)

T.test("a chain with none of it: no Experience, no Reputation, no foot, no levels; nothing left over from the last quest", function()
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
	ns.RenderTray()
	T.same(texts(p), { "No items from this chain" })
	T.ok(before > 1)
	for i = 2, #p.list.text do
		T.eq(p.list.text[i]:IsShown(), false, "text " .. i .. " hidden")
	end
	T.eq(p.list.line[1][1]:IsShown(), false, "its lines too")
	T.eq(ns.F.chainSub.levels:GetText(), "")
	ns.SetChainView("steps")
	T.eq(ns.F.tray:IsShown(), false)
end)

----------------------------------------
-- The items: the index, late names, the game's clicks
----------------------------------------
-- Counts calls to ns[name] from now on (the add-on looks its ns functions up at call time).
local function counter(ns, name)
	local n, real = { 0 }, ns[name]
	ns[name] = function(...)
		n[1] = n[1] + 1
		return real(...)
	end
	return n
end

local INDEX = { [5001] = { questRewards = { 6187 } }, [5002] = { questRewards = { 6187, 6186 } } }

T.test("the item index built, or an item's name come, while the window is shut: no redraw; shown: the panel", function()
	local ns = open({ items = INDEX })
	local shown = counter(ns, "RenderTray")
	WOW.NextFrame()
	T.ok(shown[1] > 0, "the index built while shown: the panel again")
	T.ok(ns.F.tray:IsShown(), "with its final reward")
	ns = open({ items = INDEX })
	T.eq(ns.Questie.ItemsState(), "building")
	T.eq(ns.F.tray:IsShown(), false, "the index is building: no reward yet")
	ns.Hide()
	local tray = counter(ns, "RenderTray")
	WOW.NextFrame()
	T.eq(ns.Questie.ItemsState(), "ready")
	T.eq(tray[1], 0, "the index built while shut: no panel drawn")
	ns.Show()
	ns.RenderTray()
	T.eq(texts(ns.F.trayPool)[1], "One or more of 2", "the index can't tell a choice (the user, 13 Dec 2026)")
	ns.Hide()
	local n = tray[1]
	WOW.LoadItem(5001)
	T.eq(tray[1], n, "an item's name while shut: no panel drawn")
	ns.Show()
	n = tray[1]
	WOW.LoadItem(5002)
	T.ok(tray[1] > n, "an item's name while shown: the panel again")
end)

T.test("an item not named yet: its icon at once, its name and quality when the game has them, on both views", function()
	local ns = open({ items = { [5001] = { questRewards = { 6187 } } } })
	WOW.NextFrame()
	ns.RenderTray()
	local p = ns.F.trayPool
	local b = used(p, "item")[1]
	T.eq(texts(p)[1], "?")
	T.ok(b.icon:GetTexture() ~= nil, "an icon before the name arrives")
	WOW.items[5001] = { name = "Shadowmore's Ring", quality = 3, icon = 133345 }
	WOW.LoadItem(5001)
	T.eq(texts(p)[1], "Shadowmore's Ring")
	T.eq(b.icon:GetTexture(), 133345)
	T.eq(b.border:GetTexture(), "Interface\\Common\\WhiteIconFrame")
	T.near(({ b.border:GetVertexColor() })[1], ITEM_QUALITY_COLORS[3].r, 1e-6, "the quality border")
	WOW.RunScript(b, "OnEnter")
	T.ok(GameTooltip:IsOwned(b), "the game's item tooltip on hover")
	WOW.RunScript(b, "OnLeave")
	ns.SetChainView("rewards")
	T.ok(textFs(ns.F.tabPool, "Shadowmore's Ring"))
end)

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
		ns.RenderTray()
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
		ns.RenderTray()
		WOW.RunScript(used(ns.F.tabPool, "item")[1], "OnClick", "LeftButton")
		WOW.LoadItem(9003)
		T.eq(#got, 2, "a plain click on an unloaded item asks for nothing")
	end)
	HandleModifiedItemClick, IsModifierKeyDown = nil, nil
	assert(ok, err)
end)

T.test("the game's swirl by a dungeon's place and a raid's, 1.4 x its box; the page's tag; the group icon for an elite", function()
	local ns = open()
	local K, L = ns.DrawerKit, ns.Layout
	local b = K.MakeHead(ns.F.drawerContent)
	local function part(k)
		return { name = "Blackrock Spire", k = k, z = 1583, state = "ahead", steps = { 1 }, first = 1, last = 1 }
	end
	for k, atlas in ipairs({ "Dungeon", "Raid" }) do
		K.FillHead(b, part(k), ns.F.drawerContent, 0, 0, 200, L.chainPlace.h)
		T.ok(b.swirl:IsShown())
		T.eq(b.swirl:GetAtlas(), atlas)
		T.near(px(ns, b.swirl).w, L.chainPlace.swirl * L.swirl * X, 0.01, "its art past its box")
		T.near(px(ns, b.name).x, L.chainPlace.dx * X, 0.01, "the name past it")
	end
	K.FillHead(b, part(0), ns.F.drawerContent, 0, 0, 200, L.chainPlace.h)
	T.eq(b.swirl:IsShown(), false, "a place outdoors: none")
	T.near(px(ns, b.name).x, L.chainPlace.x * X, 0.01, "its name over the steps' titles")
	T.eq(ns.PageChips({ tag = "Dungeon" })[1].icon, "Dungeon")
	local tex = ns.frame:CreateTexture()
	T.eq(ns.SetIcon(tex, "EliteIcon"), false, "the group icon: no swirl")
	T.eq(tex:GetAtlas(), "questlog-questtypeicon-group", "the game's group icon")
	WOW.missingAtlas["questlog-questtypeicon-group"] = true
	local tex2 = ns.frame:CreateTexture()
	ns.SetIcon(tex2, "EliteIcon")
	T.eq(tex2:GetTexture(), nil, "no atlas: no icon (no file of our own)")
	WOW.missingAtlas["questlog-questtypeicon-group"] = nil
	WOW.missingAtlas.Raid = true
	ns.SetIcon(tex, "Raid")
	T.eq(tex:GetTexture(), "Interface\\Minimap\\Raid", "no atlas: the minimap's file")
	WOW.missingAtlas.Raid = nil
end)
