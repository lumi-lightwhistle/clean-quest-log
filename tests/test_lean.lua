-- lean: what a show and a render skip when nothing they draw changed (lean-down SP3): the model kept over an unchanged
-- log (L3), the XP bar drawn only when an input moves (L4), the chain pane's rows and map context kept on an unchanged
-- show (IG5). Each skip is checked against a forced full draw (the goldens' frame tree, tests/test_golden.lua), and each
-- input that must redraw is changed alone.

-- The goldens' dump, without their tests.
local order, tests = T.order, T.tests
T.order, T.tests = {}, {}
dofile(CQL_ROOT .. "/tests/test_golden.lua")
T.order, T.tests = order, tests

local function open(sel)
	T.MockLog()
	T.FakeQuestie()
	WOW.mapInfo = { [28] = { name = "Western Plaguelands" }, [16] = { name = "Azshara" } }
	local ns = T.Load({ cdb = { selected = sel or 3509, drawerWant = true } })
	ns.Show()
	WOW.RunTimers()
	WOW.Advance(1)
	return ns
end

-- Counts calls to t[name] from now on (looked up at call time).
local function counter(t, name)
	local n, real = { 0 }, t[name]
	t[name] = function(...)
		n[1] = n[1] + 1
		return real(...)
	end
	return n
end

local function reopen(ns)
	ns.Hide()
	WOW.NextFrame()
	return function()
		ns.Show()
		WOW.NextFrame()
	end
end

-- Every skip forgotten, then everything drawn as a full show would: the tree a skip must have left.
local function fullDraw(ns)
	local F = ns.F
	F.chainRowsKey, F.mapCtxKey = nil, nil
	if F.xpf then
		F.xpf.drawn = nil
	end
	ns.RenderAll()
end

local function sameAsFull(ns, what)
	local a = GOLDEN.Dump("lean")
	fullDraw(ns)
	local b = GOLDEN.Dump("lean")
	if a ~= b then
		local i = 1
		while a:sub(i, i) == b:sub(i, i) do
			i = i + 1
		end
		T.fail(what .. ": the skipped draw differs from a full one near: " .. a:sub(math.max(1, i - 200), i + 100))
	end
end

----------------------------------------
-- L3: the model
----------------------------------------
T.test("a show after an unchanged log update keeps the model, the rows' memo and the chain", function()
	local ns = open()
	local M, chain = ns.M, ns.Questie.Chain(ns.S.sel)
	T.ok(chain, "fixture: 3509 has a chain")
	local show = reopen(ns)
	WOW.Fire("QUEST_LOG_UPDATE")
	WOW.NextFrame()
	T.eq(ns.Snapshot.dirty, true, "marked dirty while shut")
	local reset = counter(ns.Questie, "Reset")
	show()
	T.eq(ns.Snapshot.dirty, false, "clean after the show")
	T.eq(ns.M, M, "the same model")
	T.eq(reset[1], 0, "the chain cache kept")
	T.eq(ns.Questie.Chain(ns.S.sel), chain, "the same chain")
	T.eq(ns.Snapshot.lastSig, ns.Snapshot.Signature(), "the watchdog's signature follows")
	sameAsFull(ns, "unchanged show")
end)

T.test("a show after a real change while shut rebuilds: progress, a quest gone, a level", function()
	local ns = open()
	local id
	for _, q in ipairs(ns.M.quests) do
		local o = WOW.quests[q.id].objectives
		if o and o[1] and q.id ~= ns.S.sel then
			id = q.id
			break
		end
	end
	T.ok(id, "fixture: a quest with a goal")
	local M, show = ns.M, reopen(ns)
	local o = WOW.quests[id].objectives[1]
	o[2] = math.min((o[2] or 0) + 1, o[3] or 1)
	WOW.Fire("QUEST_LOG_UPDATE")
	show()
	T.ok(ns.M ~= M, "a new model")
	T.eq(ns.M.byId[id].goals[1].have, o[2], "the new count")
	sameAsFull(ns, "after progress")
	M, show = ns.M, reopen(ns)
	WOW.RemoveQuest(id)
	WOW.Fire("QUEST_REMOVED", id)
	show()
	T.ok(ns.M ~= M and not ns.M.byId[id], "rebuilt without it")
	T.ok(not T.rowFor(ns, id), "its row gone")
	M, show = ns.M, reopen(ns)
	WOW.player.level = WOW.player.level + 1
	WOW.Fire("PLAYER_LEVEL_UP", WOW.player.level)
	show()
	T.ok(ns.M ~= M, "a level: rebuilt (the rows colour by it)")
	T.eq(ns.M.player.level, WOW.player.level)
end)

T.test("XP gained while shut: the model kept, the player's XP and the bar follow", function()
	local ns = open()
	local M, show = ns.M, reopen(ns)
	WOW.player.xp = WOW.player.xp + 321
	WOW.Fire("PLAYER_XP_UPDATE", "player")
	show()
	T.eq(ns.M, M, "the same model")
	T.eq(ns.M.player.xp, WOW.player.xp, "the new XP")
	T.ok(ns.F.xpf.text:GetText():find(ns.Logic.Fmt(WOW.player.xp), 1, true), "the bar's numbers")
	sameAsFull(ns, "after XP")
end)

----------------------------------------
-- L4: the XP bar
----------------------------------------
T.test("the XP bar draws only when an input changes, and then as a fresh draw would", function()
	local ns = open()
	local Y = ns.F.xpf
	local place = counter(ns, "Place")
	ns.RenderXPF()
	T.eq(place[1], 0, "nothing changed: nothing placed")
	T.eq(Y.hit.spansMoved, true, "the hover still picks its part again")
	local function moved(what, change)
		local was = Y.drawn
		change()
		ns.RenderXPF()
		T.ok(Y.drawn ~= was, what .. ": drawn")
		sameAsFull(ns, what)
	end
	moved("XP", function()
		WOW.player.xp = WOW.player.xp + 500
		WOW.Fire("PLAYER_XP_UPDATE", "player")
		WOW.Advance(1)
	end)
	moved("a quest ready", function()
		for _, q in ipairs(ns.M.quests) do
			if not q.ready and WOW.quests[q.id] then
				WOW.quests[q.id].complete = true
				break
			end
		end
		WOW.Fire("QUEST_LOG_UPDATE")
		WOW.Advance(1)
	end)
	moved("the dividers", function()
		ns.SetXPDividers(ns.XPDividers() == "lines" and "posts" or "lines")
	end)
	moved("the scale", function()
		ns.SetScale(90)
	end)
	moved("the fill box", function()
		ns.Layout.xpf.fill.bw = ns.Layout.xpf.fill.bw - 10
	end)
	moved("the hover", function()
		Y.hover = true
	end)
	Y.hover = false
	ns.RenderXPF()
	T.eq(Y.text:IsShown(), false, "off the bar: the text hidden again")
end)

----------------------------------------
-- IG5: the chain pane on a show
----------------------------------------
T.test("an unchanged show keeps the chain's rows and map context; the docked map still opens", function()
	local ns = open()
	local F = ns.F
	T.ok(F.chainRowsKey, "a full draw recorded its key")
	local ctx, show = F.mapCtx, reopen(ns)
	local fill, dock = counter(ns.DrawerKit, "FillRow"), counter(ns.MapDock, "Render")
	local mctx = counter(ns, "MapContext")
	show()
	T.eq(fill[1], 0, "no row filled")
	T.eq(mctx[1], 0, "no map context read")
	T.ok(dock[1] > 0, "the docked map's render still runs")
	T.eq(F.mapCtx, ctx, "the same context")
	T.eq(F.chainJump, nil, "the jump taken")
	sameAsFull(ns, "unchanged show")
	fill[1] = 0
	ns.RenderDrawer()
	T.ok(fill[1] > 0, "outside a show every draw is a full one")
end)

T.test("the chain's rows are drawn again on a show when anything they read changed while shut", function()
	local ns = open()
	local F, S = ns.F, ns.S
	local fill = counter(ns.DrawerKit, "FillRow")
	local function redraws(what, change)
		local show = reopen(ns)
		change()
		fill[1] = 0
		show()
		T.ok(fill[1] > 0, what .. ": rows drawn")
		sameAsFull(ns, what)
	end
	redraws("the scroll moved away from the current step", function()
		ns.ScrollDrawer(-1000)
	end)
	redraws("a pick", function()
		S.pick = 2
	end)
	redraws("the party", function()
		ns.Party.fake = 2
	end)
	redraws("the step line setting", function()
		ns.SetChainLine(ns.ChainLine() == "where" and "todo" or "where")
	end)
	redraws("the rows setting", function()
		ns.SetChainRows("all")
	end)
	redraws("an idea", function()
		ns.SetIdea("path", not ns.Idea("path"))
	end)
	redraws("the chain itself (the cache dropped)", function()
		ns.Questie.Reset()
	end)
	redraws("the pane's width", function()
		ns.Layout.wing.w = ns.Layout.wing.w - 6
	end)
	redraws("another quest", function()
		ns.SelectQuest(3566)
	end)
	T.ok(F.chainRowsKey, "keyed again after the draw")
end)

T.test("a shut drawer forgets the rows' key", function()
	local ns = open()
	ns.SetDrawer(false)
	T.eq(ns.F.chainRowsKey, nil, "no key while the rows aren't drawn")
	ns.SetDrawer(true)
	T.ok(ns.F.chainRowsKey, "drawn and keyed again")
end)

T.test("a quest with no chain: a show after a rebuild reads its map context from the new model", function()
	local ns = open()
	local id
	for _, q in ipairs(ns.M.quests) do
		if not ns.Questie.Chain(q.id) then
			id = q.id
			break
		end
	end
	T.ok(id, "fixture: a quest with no chain")
	ns.SelectQuest(id)
	local show = reopen(ns)
	WOW.player.level = WOW.player.level + 1 -- a rebuild: a new model, the same (no) chain
	WOW.Fire("PLAYER_LEVEL_UP", WOW.player.level)
	show()
	T.eq(ns.F.mapCtxM, ns.M, "the map context read from the new model")
	T.eq(ns.F.mapCtx.q, ns.M.byId[id], "its quest record the new one")
end)
