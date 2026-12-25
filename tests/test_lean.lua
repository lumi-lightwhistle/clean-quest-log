-- lean: what a show and a render skip when nothing they draw changed (lean-down SP3): the model kept over an unchanged
-- log (L3), the XP bar drawn only when an input moves (L4), the chain pane's rows and map context kept on an unchanged
-- show (IG5). Each skip is checked against a forced full draw (the goldens' frame tree, tests/test_golden.lua), and each
-- input that must redraw is changed alone. SP5: the model signs itself, an XP tick reads the player only, one layering
-- walk at login, atlases asked once.

T.Borrow("test_golden.lua") -- the goldens' dump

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
	local a = GOLDEN.Dump()
	fullDraw(ns)
	local b = GOLDEN.Dump()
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
-- a show that keeps the model drops the XP gained while shut
T.catches("\telseif S.missed then\n\t\ttakeXP(player())\n", "")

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
	moved("the scale", function()
		ns.KeepSettings({ scale = 90 })
	end)
	moved("the fill box", function()
		ns.Layout.foot.w = ns.Layout.foot.w - 10
	end)
	moved("the hover", function()
		Y.hover = true
	end)
	Y.hover = false
	ns.RenderXPF()
	T.eq(Y.text:IsShown(), false, "off the bar: the text hidden again")
end)
-- the XP bar's key misses the XP
T.catches("({ p.level, p.xp, p.", "({ p.level, p.")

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
	T.eq(ns.S.panel.jump, nil, "the jump taken")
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
	-- the scroll alone draws no row: a show puts your step back in view, the rows as they were
	local show = reopen(ns)
	ns.ScrollDrawer(-1000)
	fill[1] = 0
	show()
	T.eq(fill[1], 0, "the scroll moved: no row drawn")
	sameAsFull(ns, "the scroll moved")
	redraws("a pick", function()
		S.panel.pick = 2
	end)
	redraws("the party", function()
		ns.Party.fake = 2
	end)
	redraws("the step line setting", function()
		ns.KeepSettings({ chainLine = ns.Setting("chainLine") == "where" and "todo" or "where" })
	end)
	redraws("the rows setting", function()
		ns.KeepSettings({ chainRows = "all" })
	end)
	redraws("the rows setting, one pick to another", function()
		ns.KeepSettings({ chainRows = "open" })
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
-- the rows' key misses the picked step
T.catches("chain), tostring(S.panel.pick), tostring(S.", "chain), tostring(S.")
-- the rows' key misses the party
T.catches("W.h, L.k, party, M", "W.h, L.k, M")
-- the settings print misses the values
T.catches(' .. "=" .. tostring(v)', "")
-- a show reuses the map context after a pick
T.catches("and ctxKey() == F.mapCtxKey ", "")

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
	T.eq(ns.F.mapCtx.q, ns.M.byId[id], "the map context has the new record of its quest")
end)
-- a show reuses the map context of a quest that is another now
T.catches(" old.q == ns.MapQuest() and", "")

----------------------------------------
-- SP5: the log read once (L1), an XP tick reads the player only (I2), one layering walk at login (L2), atlases asked
-- once (L13). The no-Questie warm-up (L9): tests/test_window.lua.
----------------------------------------
-- Counts calls to the game's log reads from now on; the returned function puts them back and gives the count.
local function logReads()
	local names, real, n = { "GetNumQuestLogEntries", "GetInfo", "GetQuestObjectives" }, {}, { 0 }
	for _, name in ipairs(names) do
		real[name] = C_QuestLog[name]
		C_QuestLog[name] = function(...)
			n[1] = n[1] + 1
			return real[name](...)
		end
	end
	return function()
		for _, name in ipairs(names) do
			C_QuestLog[name] = real[name]
		end
		return n[1]
	end
end

-- The model says what the log read from nothing says, every field of it.
local function asAfresh(ns, what)
	local M = ns.M
	ns.M = nil
	local afresh = ns.Snapshot.Build()
	ns.M, afresh.player.since = M, M.player.since
	T.same(M, afresh, what)
end

-- A quest of the model with a goal short of done, other than the selected one.
local function goalQuest(ns)
	for _, q in ipairs(ns.M.quests) do
		local o = WOW.quests[q.id].objectives
		if o and o[1] and o[1][2] < o[1][3] - 1 and q.id ~= ns.S.sel then
			return q.id, o[1]
		end
	end
end

T.test("the model says what the game does after every change, unchanged update, show and XP tick", function()
	local ns = open()
	local real, rebuilds = ns.OnModel, 0
	ns.OnModel = function(...)
		rebuilds = rebuilds + 1
		real(...)
		asAfresh(ns, "change " .. rebuilds)
	end
	asAfresh(ns, "the first open")
	local id, o = goalQuest(ns)
	T.ok(id, "fixture: a quest with a goal")
	o[2] = o[2] + 1
	WOW.Fire("QUEST_LOG_UPDATE")
	WOW.Advance(0.6)
	asAfresh(ns, "progress")
	WOW.quests[id].complete = true
	WOW.Fire("QUEST_LOG_UPDATE")
	WOW.Advance(0.6)
	asAfresh(ns, "ready")
	WOW.Fire("QUEST_LOG_UPDATE")
	WOW.Advance(0.6)
	asAfresh(ns, "an unchanged update (the gate keeps the model)")
	WOW.player.xp = WOW.player.xp + 77
	WOW.Fire("PLAYER_XP_UPDATE", "player")
	WOW.NextFrame()
	asAfresh(ns, "an XP tick")
	WOW.RemoveQuest(id)
	WOW.Fire("QUEST_REMOVED", id)
	WOW.NextFrame()
	asAfresh(ns, "a quest gone")
	local show = reopen(ns)
	WOW.player.xp = WOW.player.xp + 5
	WOW.Fire("PLAYER_XP_UPDATE", "player")
	show()
	asAfresh(ns, "a show keeping the model")
	show = reopen(ns)
	WOW.player.level, WOW.player.xp = WOW.player.level + 1, 3
	WOW.Fire("PLAYER_LEVEL_UP", WOW.player.level)
	show()
	asAfresh(ns, "a show after a level")
	T.ok(rebuilds >= 4, "the rebuilds were checked: " .. rebuilds)
	WOW.SetLog({})
	ns.Snapshot.Refresh()
	asAfresh(ns, "an empty log")
end)
-- a quest that changed keeps the table it had
T.catches("return was and same(was, q) and was or q", "return was or q")

T.test("a count the game hides reads 0 each time, so the watchdog finds nothing new", function()
	local ns = open()
	local id, o = goalQuest(ns)
	o[2] = 7777
	local secret = issecretvalue
	issecretvalue = function(v)
		return v == 7777
	end
	WOW.Fire("QUEST_LOG_UPDATE")
	WOW.Advance(0.6)
	T.eq(ns.M.byId[id].goals[1].have, 0, "the model's 0")
	asAfresh(ns, "a hidden count")
	local drawn = counter(ns, "OnModel")
	WOW.Advance(ns.Input.WATCH_EVERY * 2 + 0.1)
	issecretvalue = secret
	T.eq(drawn[1], 0, "the watchdog found nothing new")
end)
-- a hidden count taken as it is
T.catches("local have, need = public(o.numFulfilled) or 0,", "local have, need = o.numFulfilled,")

T.test("an XP tick reads the player only: the model kept, the bar and the tray follow, no log read", function()
	local ns = open()
	local M, drawn, bar = ns.M, counter(ns, "OnModel"), counter(ns, "RenderXP")
	local done = logReads()
	WOW.player.xp = WOW.player.xp + 250
	WOW.Fire("PLAYER_XP_UPDATE", "player")
	T.eq(bar[1], 0, "nothing before the frame's pass, as before")
	WOW.NextFrame()
	T.eq(done(), 0, "no log read")
	T.eq(ns.M, M, "the same model")
	T.eq(ns.M.player.xp, WOW.player.xp, "its XP follows")
	T.eq(drawn[1], 0, "no full redraw")
	T.eq(bar[1], 1, "the bar once")
	T.ok(ns.F.xpf.text:GetText():find(ns.Logic.Fmt(WOW.player.xp), 1, true), "the bar's numbers")
	asAfresh(ns, "after the tick")
	sameAsFull(ns, "an XP tick")
	bar = counter(ns, "RenderXP")
	done = logReads()
	WOW.Fire("PLAYER_XP_UPDATE", "player")
	WOW.NextFrame()
	T.eq(done(), 0, "an XP tick that moved nothing: no log read")
	T.eq(bar[1], 0, "and no draw")
end)
-- an XP tick reads the whole log
T.catches("if S.dirty or pl and pl.level ~= ns.M.player.level then", "if S.dirty or pl then")
-- an XP tick draws at the event, before the frame's pass
T.catches("\t\tids[id] = true\n\tend\n\tqueue()", "\t\tids[id] = true\n\tend\n\tpass()")

T.test("an XP tick with a log change in the same frame: one rebuild, which takes the XP too", function()
	local ns = open()
	local id, o = goalQuest(ns)
	local drawn, bar = counter(ns, "OnModel"), counter(ns, "RenderXP")
	WOW.player.xp = WOW.player.xp + 40
	WOW.Fire("PLAYER_XP_UPDATE", "player")
	o[2] = o[2] + 1
	WOW.Fire("QUEST_LOG_UPDATE")
	WOW.NextFrame()
	T.eq(drawn[1], 1, "one full redraw")
	T.eq(bar[1], 1, "the bar drawn once, by it")
	T.eq(ns.M.byId[id].goals[1].have, o[2], "the new count")
	T.eq(ns.M.player.xp, WOW.player.xp, "the new XP")
	asAfresh(ns, "XP and a count")
end)
-- an XP tick's check stands in for a log event's rebuild
T.catches("local pl = all.xp and not S.dirty and player()\n\t\tif S.dirty or", "local pl = all.xp and player()\n\t\tif S.dirty and not pl or")

T.test("an XP tick, then the window shut before the frame's pass: the next show has the XP", function()
	local ns = open()
	WOW.player.xp = WOW.player.xp + 60
	WOW.Fire("PLAYER_XP_UPDATE", "player")
	ns.Hide()
	WOW.NextFrame()
	T.eq(ns.Snapshot.missed, true, "noted for the next show")
	ns.Show()
	WOW.NextFrame()
	T.eq(ns.M.player.xp, WOW.player.xp, "the show took the XP")
	T.ok(ns.F.xpf.text:GetText():find(ns.Logic.Fmt(WOW.player.xp), 1, true), "the bar's numbers")
end)
-- an XP tick lost when the window shuts before the pass
T.catches("\tif not shown() then\n\t\tS.missed = true\n\t\treturn\n\tend\n\tns.AsOne", "\tif not shown() then\n\t\treturn\n\tend\n\tns.AsOne")

-- Every frame's level, in creation order.
local function levels()
	local out = {}
	for i, f in ipairs(WOW.frames) do
		out[i] = f.GetFrameLevel and f:GetFrameLevel() or "-"
	end
	return table.concat(out, ",")
end

T.test("login walks the window's layers once, and a second walk would change nothing", function()
	T.MockLog()
	T.FakeQuestie()
	local ns = T.Load({ cdb = { selected = 3509, drawerWant = true }, noLogin = true })
	local walks = counter(ns, "ApplyLevels")
	WOW.Fire("PLAYER_LOGIN")
	T.ok(ns.frame, "built")
	T.eq(walks[1], 1, "one walk (Map mode's build, UI/Frame/Mode.lua)")
	local before = levels()
	ns.ApplyLevels()
	T.eq(levels(), before, "the levels one walk left are the two walks' levels")
end)
-- login walks the layers twice
T.catches("ns.BuildMapMode() -- the", "ns.ApplyLevels() ns.BuildMapMode() -- the")

T.test("an atlas is asked of the client once per name, with the same answers", function()
	local ns = open()
	local real, asked = C_Texture.GetAtlasInfo, 0
	C_Texture.GetAtlasInfo = function(...)
		asked = asked + 1
		return real(...)
	end
	WOW.missingAtlas["sp5-missing"] = true
	local a = { ns.HasAtlas("sp5-present"), ns.HasAtlas("sp5-missing"), ns.HasAtlas("sp5-present"),
		ns.HasAtlas("sp5-missing") }
	C_Texture.GetAtlasInfo = real
	T.same(a, { true, false, true, false }, "the client's answers")
	T.eq(asked, 2, "asked once each")
	T.eq(ns.HasAtlas(nil), false, "no name: no atlas, as before")
end)
-- every atlas check asks the client
T.catches("atlasKnown[name] = has", "atlasKnown[name] = nil")
