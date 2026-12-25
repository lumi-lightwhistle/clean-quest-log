-- chain: our Lua builds a row per quest; merged here the way the mock merged same-titled steps, they are exactly the
-- mock's chain rows (range, title, levels, req, summed XP, zone, start, end, state, count), current and total for
-- every chained quest in the approved data.js, from the QuestieDB graph in tests/fixtures/chains.lua, as an Alliance
-- player. Also the default step, total XP, the faction masks, a same-step branch and same-titled steps kept apart.
local MOCK = dofile(CQL_ROOT .. "/tests/fixtures/mockdata.lua")

local function place(a, b, what)
	if a == nil or b == nil then
		T.eq(a == nil, b == nil, what .. " present")
		return
	end
	T.eq(a.name, b.name, what .. ".name")
	T.eq(a.zone, b.zone, what .. ".zone")
	T.eq(a.x, b.x, what .. ".x")
	T.eq(a.y, b.y, what .. ".y")
end

-- The mock's rows (gen_data.chain_rows): consecutive same-titled quests merged into one row. The add-on keeps a row
-- per quest since 12 Dec 2026 (the user's ask); this is the old merge, kept here only to check against the mock.
local function mockRows(c)
	local groups = {}
	for _, r in ipairs(c.rows) do
		local g = groups[#groups]
		if g and g.title == r.title then
			g.ms[#g.ms + 1] = r
		else
			groups[#groups + 1] = { title = r.title, ms = { r } }
		end
	end
	local rows = {}
	for _, g in ipairs(groups) do
		local first, last = g.ms[1], g.ms[#g.ms]
		local lo, hi, xp, cur, obj, lvLo, lvHi = first.step, last.step, nil, false, nil, nil, nil
		for _, x in ipairs(g.ms) do
			if x.level then
				lvLo, lvHi = math.min(lvLo or x.level, x.level), math.max(lvHi or x.level, x.level)
			end
			xp = x.xp and (xp or 0) + x.xp or xp
			cur = cur or x.state == "current"
			obj = obj or x.obj
		end
		rows[#rows + 1] = { range = lo == hi and tostring(lo) or (lo .. "-" .. hi), lo = lo, hi = hi, title = g.title,
			level = lvLo, levelHi = lvHi, req = first.req, xp = xp, zone = first.zone, obj = obj, count = #g.ms,
			state = cur and "current" or (hi < c.current and "done" or "future"), start = first.start,
			["end"] = last["end"], first = first, last = last }
	end
	for _, r in ipairs(rows) do
		if r.state == "future" then
			r.state = "next"
			break
		end
	end
	return { total = c.total, current = c.current, rows = rows }
end

local function chainOf(ns, id)
	local c = ns.Questie.Chain(id)
	return c and mockRows(c)
end

-- The New Frontier's first step has versions from two other givers, whose XP the mock counted too: one you didn't take isn't listed
-- (the user, 25 Dec 2026).
for _, q in ipairs(MOCK.quests) do
	if q.id == 1015 then
		local r = q.chain.rows[1]
		r.count, r.xp = r.count - 2, r.xp - 1120
	end
end

local FIELDS = { "range", "lo", "hi", "title", "level", "levelHi", "req", "xp", "zone", "obj", "state", "count" }

-- The object a step starts or ends at when it has no NPC (startedBy / finishedBy = { npcs, objects, items }), or nil.
local function objectOf(by)
	if type(by) ~= "table" or (by[1] and by[1][1]) then
		return nil
	end
	return by[2] and by[2][1]
end

-- The place we expect: the mock's; but the mock (gen_data.py) read NPCs only, and the user chose on 9 Dec 2026 to show
-- an object giver or turn-in when a step has none, so where the mock has no place and the step has an object, the
-- object's (fixture values, zone and coordinates rounded as Questie.Place does).
local function expected(want, by, objects)
	local oid = want == nil and objectOf(by)
	local o = oid and objects[oid]
	if not o then
		return want, false
	end
	local zid = o.zoneID
	local pt = o.spawns[zid][1]
	local function r1(v)
		return tonumber(("%.1f"):format(v))
	end
	return { name = o.name, zone = T.chains.zones[zid], x = r1(pt[1]), y = r1(pt[2]) }, true
end

local function checkAll(ns)
	local n, objects = 0, {}
	for _, q in ipairs(MOCK.quests) do
		local got = chainOf(ns, q.id)
		if q.chain then
			n = n + 1
			T.ok(got, "a chain for " .. q.id)
			T.eq(got.total, q.chain.total, q.id .. " total")
			T.eq(got.current, q.chain.current, q.id .. " current")
			T.eq(#got.rows, #q.chain.rows, q.id .. " row count")
			for i, want in ipairs(q.chain.rows) do
				local row = got.rows[i]
				for _, f in ipairs(FIELDS) do
					T.eq(row[f], want[f], ("%d row %d %s"):format(q.id, i, f))
				end
				local s, so = expected(want.start, row.first.rec.startedBy, T.chains.objects)
				local e, eo = expected(want["end"], row.last.rec.finishedBy, T.chains.objects)
				place(row.start, s, ("%d row %d start"):format(q.id, i))
				place(row["end"], e, ("%d row %d end"):format(q.id, i))
				if so then
					objects[#objects + 1] = ("%d %s starts at %s"):format(q.id, row.title, s.name)
				end
				if eo then
					objects[#objects + 1] = ("%d %s ends at %s"):format(q.id, row.title, e.name)
				end
			end
		else
			T.eq(got, nil, q.id .. " has no chain in the mock")
		end
	end
	T.eq(n, #T.chains.chained, "every chained quest checked")
	return table.concat(objects, "; ")
end

-- Rows whose giver or turn-in is an object (the mock shows none there). Suntara Stones (3368) starts at the Singed
-- Letter, but its row starts at the first merged step's NPC, so it isn't one.
local OBJECT_ROWS = "3509 Heroes of Old ends at Spectral Lockbox; 3566 Release Them ends at Altar of Suntara"

T.test("every chained quest in data.js (objects where the mock has no NPC)", function()
	T.FakeQuestie()
	local ns = T.Load()
	T.eq(ns.Questie.Source(), "public", "QuestieDB's public API is used when present")
	T.eq(checkAll(ns), OBJECT_ROWS, "object places shown where the mock has none")
	T.ok(T.reads.public > 0 and T.reads.internal == 0, "every read through the public API")
end)

-- Egg Freezing beside Tinkee Steamboil, which names it as its next, for all that it doesn't ask for it
T.catches("on[n][#on[n] + 1] = { id }", "on[n] = on[n]")

T.test("the same rows through Questie's internal module (old QuestieDB, or a contract we no longer fit)", function()
	for _, opts in ipairs({ { api = "internal" }, { contract = 4 }, { minContract = 6 }, { contract = 4, old = true } }) do
		T.FakeQuestie(opts)
		local ns = T.Load()
		T.eq(ns.Questie.Source(), "internal")
		T.eq(checkAll(ns), OBJECT_ROWS)
		T.ok(T.reads.public == 0 and T.reads.internal > 0, "every read through the internal module")
	end
end)

T.test("QuestieDB is asked by our name; one too old for that by its global; one without the global all the same", function()
	for _, opts in ipairs({ {}, { gone = true }, { old = true } }) do
		local F = T.FakeQuestie(opts)
		local ns = T.Load()
		T.eq(ns.Questie.Source(), "public")
		T.ok(ns.Questie.Quest(6184).name, "a quest read")
		T.eq(F.asked[1], not opts.old and "CleanQuestLog 5" or nil)
		T.eq(ns.Questie.refusal, nil)
		local n = #F.asked
		for _, id in ipairs({ 6184, 3509, 2741 }) do
			ns.Questie.Chain(id)
		end
		T.eq(#F.asked, n, "its answer kept")
	end
end)
-- the old global asked first, which QuestieDB tells the player off for
T.catches('if type(by) == "function" then', 'if type(by) == "function" and not old then')

T.test("a QuestieDB that refuses us is asked once, not at each read, and /cql check says why", function()
	for _, old in ipairs({ false, true }) do
		local F = T.FakeQuestie({ contract = 4, old = old })
		local ns = T.Load()
		local asked, real = 0, F.lib.RequireContract
		F.lib.RequireContract = function(...)
			asked = asked + 1
			return real(...)
		end
		ns.Questie.Reset(true)
		for _, id in ipairs({ 6184, 3509, 2741 }) do
			ns.Questie.Quest(id)
		end
		T.eq(asked, 1)
		T.MockLog()
		ns.Show()
		local text = table.concat(ns.CheckLines(), "\n")
		T.ok(text:find("QuestieDB: contract mismatch: 5 wanted, 1 to 4 here", 1, true), text)
	end
end)
-- a refusal asked for again at every field read
T.catches("api, Q.refusal = lib, lib", "api, Q.refusal = lib or nil, lib")

T.test("public API only (Questie's internals changed): the same rows; nothing at all: no chain", function()
	T.FakeQuestie({ api = "public" })
	local ns = T.Load()
	T.eq(ns.Questie.Source(), "public")
	T.eq(checkAll(ns), OBJECT_ROWS)
	GetLibQuestieDB, LibQuestieDB, QuestieLoader = nil, nil, nil
	ns.Questie.Reset(true)
	T.eq(ns.Questie.Source(), nil)
	T.eq(ns.Questie.Ready(), false)
	T.eq(ns.Questie.Chain(MOCK.quests[1].id), nil)
end)

T.test("default step and total XP", function()
	T.FakeQuestie()
	local ns = T.Load()
	local Logic = ns.Logic
	for _, q in ipairs(MOCK.quests) do
		if q.chain then
			local c = chainOf(ns, q.id)
			local want
			for i, r in ipairs(q.chain.rows) do
				if r.state == "next" then
					want = want or i
				end
			end
			if not want then
				for i, r in ipairs(q.chain.rows) do
					if r.state == "current" then
						want = want or i
					end
				end
			end
			T.eq(Logic.DefaultStep(c), want, q.id .. " default step")
			local sum = 0
			for _, r in ipairs(q.chain.rows) do
				sum = sum + (r.xp or 0)
			end
			T.eq(Logic.ChainXP(c), sum, q.id .. " chain XP")
		end
	end
end)

-- A small graph: 10 -> 20 -> 30 -> 40, step 30 Alliance only (races 77), step 20 Horde only (178).
local function graph()
	local function q(name, races, pre, nxt)
		return { name = name, questLevel = 10, requiredLevel = 5, requiredRaces = races, preQuestSingle = pre,
			nextQuestInChain = nxt, startedBy = { { 900 } }, finishedBy = { { 900 } }, zoneOrSort = 12, xp = 100 }
	end
	return {
		[10] = q("One", 0, nil, 20),
		[20] = q("Two", 178, { 10 }, 30),
		[30] = q("Three", 77, { 20 }, 40),
		[40] = q("Four", 0, { 30 }, nil),
	}
end

T.test("faction masks: the other side's step is left out, unknown filters nothing", function()
	local g = graph() -- 30 can be had after 10 too, 40 after 20 or 30
	g[30].preQuestSingle, g[40].preQuestSingle = { 10, 20 }, { 20, 30 }
	T.FakeQuestie({ quests = g, done = { 10, 20, 30 } })
	local ns = T.Load()
	local Logic = ns.Logic
	local db = ns.Questie.accessor
	local ally = Logic.Chain(40, db, Logic.FACTION_MASK.Alliance)
	local horde = Logic.Chain(40, db, Logic.FACTION_MASK.Horde)
	local none = Logic.Chain(40, db, nil)
	local function titles(c)
		local t = {}
		for i, r in ipairs(c.rows) do
			t[i] = r.title
		end
		return table.concat(t, ",")
	end
	T.eq(titles(ally), "One,Three,Four")
	T.eq(titles(horde), "One,Two,Four")
	T.eq(titles(none), "One,Two,Three,Four")
	T.eq(ally.total, 3, "dense numbering")
	T.eq(none.total, 4)
	WOW.player.faction = "Horde"
	T.eq(titles(ns.Questie.Chain(40)), "One,Two,Four", "the player's own faction")
end)

-- "1d:10 2c:20 3n:30 4f:40 of 4": each row's step, state and quest.
local function steps(c)
	local t = {}
	for i, r in ipairs(c and c.rows or {}) do
		t[i] = r.step .. r.state:sub(1, 1) .. ":" .. r.id
	end
	return c and table.concat(t, " ") .. " of " .. c.total or "none"
end

-- The village (Elwynn Forest) and the jungle (Stranglethorn Vale) as QuestieDB has them, in small. 1 leads to the kobolds (2, 3, 4) and
-- to the thieves (5), whom 6 follows; 7 names 6 as its next, 6 doesn't ask for it. 10 leads to 20, whose parts are 11 to 14,
-- and 20 to 21. 42 needs both 40 and 41 (which 39 leads to), 45 either of 46 and 47.
local function stories()
	local g = {}
	for id, r in pairs({ [1] = { nextQuestInChain = 2 }, [2] = { preQuestSingle = { 1 }, nextQuestInChain = 3 },
		[3] = { preQuestSingle = { 2 }, nextQuestInChain = 4 }, [4] = { preQuestSingle = { 3 } }, [5] = { preQuestSingle = { 1 } },
		[6] = { preQuestSingle = { 5 } }, [7] = { nextQuestInChain = 6 }, [10] = {},
		[20] = { preQuestSingle = { 10 }, childQuests = { 11, 12, 13, 14 } }, [11] = { parentQuest = 20 }, [12] = { parentQuest = 20 },
		[13] = { parentQuest = 20 }, [14] = { parentQuest = 20 }, [21] = { preQuestSingle = { 20 } },
		[39] = {}, [40] = { nextQuestInChain = 42 }, [41] = { preQuestSingle = { 39 } }, [42] = { preQuestGroup = { 40, 41 }, nextQuestInChain = 45 },
		[45] = { preQuestSingle = { 46, 47 } }, [46] = {}, [47] = {} }) do
		r.name, r.questLevel, r.requiredLevel, r.zoneOrSort, r.xp = "Quest " .. id, 10, 5, 12, 100
		g[id] = r
	end
	return g
end

T.test("the quests you did, yours, what comes next (the user, 25 Dec 2026: \"keep it simple\"): done is what you did, no other branch", function()
	local function list(id, done, links)
		T.FakeQuestie({ quests = stories(), done = done, links = links })
		local ns = T.Load()
		ns.Questie.Chain(id)
		WOW.NextFrame() -- (the links read)
		local c = ns.Questie.Chain(id)
		T.eq(ns.Questie.HasChain(id), c ~= nil, "the list's mark")
		return steps(c), ns, c
	end
	for _, case in ipairs({
		{ 6, { 1, 5 }, "1d:1 2d:5 3c:6 of 3", "the kobolds never done: not listed, not green" },
		{ 6, { 1, 2, 3, 4, 5 }, "1d:1 2d:5 3c:6 of 3", "done: another story all the same" },
		{ 4, { 1, 2, 3 }, "1d:1 2d:2 3d:3 4c:4 of 4", "the very last step, the thieves skipped" },
		{ 2, { 1 }, "1d:1 2c:2 3n:3 4f:4 of 4", "what comes next" },
		{ 1, {}, "1c:1 2n:2 3f:3 4f:4 of 4", "at the fork: the way it names" },
		{ 13, { 10, 12, 14 }, "1d:10 2d:12 2d:14 3c:13 4n:11 5f:20 of 5", "a part: those done before it, the quest they are parts of last" },
		{ 20, { 10, 11, 12, 13, 14 }, "1d:10 2d:11 2d:12 2d:13 2d:14 3c:20 of 3", "that quest: its parts before it" },
		{ 20, { 10, 12 }, "1d:10 2d:12 3c:20 4n:11 4f:13 4f:14 of 4", "its parts still to do after it" },
		{ 21, { 10, 11, 12, 13, 14, 20 }, "1d:10 2d:11 2d:12 2d:13 2d:14 3d:20 4c:21 of 4", "after that quest: its parts are listed still" },
		{ 40, {}, "1c:40 2n:39 2f:46 3f:41 4f:42 5f:45 of 5", "what comes next needs others too: any one of them, or all" },
		{ 40, { 47 }, "1d:47 2c:40 3n:39 4f:41 5f:42 6f:45 of 6", "the one of them you did, not the other" },
		{ 40, { 41, 47 }, "1d:41 1d:47 2c:40 3n:42 4f:45 of 4", "one you did needs nothing more" },
		{ 45, {}, "none", "nor does yours" },
		{ 6, { 1, 5, 7 }, "1d:1 1d:7 2d:5 3c:6 of 3", "one that leads to yours, which yours doesn't name", true },
		{ 5, { 1 }, "1d:1 2c:5 3n:6 of 3", "names no next one, one quest asks for it: that comes next", true },
		{ 5, { 1 }, "1d:1 2c:5 of 2", "not known without Questie's whole list" },
		{ 10, {}, "none", "several ask for it: none is the next", true },
	}) do
		T.eq(list(case[1], case[2], case[5]), case[3], case[4])
	end
	local _, ns, c = list(13, { 10, 12, 14 })
	T.eq(ns.Logic.XPLeft(c), 300, "still to earn: yours and those to come")
end)
-- a step counted as done by its place in the chain
T.catches("local to = had(id) == 1 and done or ahead", "local to = done")
T.catches("if had(p) == 1 then\n\t\t\t\t\tdone[", "if true then\n\t\t\t\t\tdone[")
-- a quest's parts listed after it
T.catches("\t\teach(L.parts(id), add)\n\t\teach(ids(rec(id).parentQuest), own)", "\t\teach(ids(rec(id).parentQuest), own)")
-- a quest you did still asking for what comes before it
T.catches("if all or had(p) == 1 then", "if true then")
-- what comes next, without what it needs
T.catches("\t\t\tneed(L.all(id))\n", "")
T.catches("\t\t\tneed({ one })\n", "")
-- at a fork that names no next one, the first is taken for it
T.catches("if not nxt[1] and not L.lone(queue[at])[2] then", "if not nxt[1] then")

T.test("one you can no longer do is left out: Questie's \"only one of these\", said by either", function()
	local g = stories()
	g[30] = { name = "Thirty", preQuestSingle = { 4 } }
	g[31] = { name = "Thirty-one", preQuestGroup = { 30 }, exclusiveTo = { 5 } }
	g[4].nextQuestInChain, g[30].nextQuestInChain = 30, 31
	T.FakeQuestie({ quests = g, done = { 1, 2 } })
	local Q = T.Load().Questie
	T.eq(steps(Q.Chain(3)), "1d:1 2d:2 3c:3 4n:4 5f:30 6f:31 of 6")
	WOW.done[5] = true
	Q.Reset()
	T.eq(steps(Q.Chain(3)), "1d:1 2d:2 3c:3 4n:4 5f:30 of 5", "you did the other")
	g[31].exclusiveTo, g[2].exclusiveTo = nil, { 31 }
	Q.Reset(true)
	T.eq(steps(Q.Chain(3)), "1d:1 2d:2 3c:3 4n:4 5f:30 of 5", "one you did says so")
end)
T.catches("if x == qid or had(x) then", "if x == qid then")
T.catches("if has(ids(L.rec(x).exclusiveTo), id) then", "if false then")

T.test("what comes after a quest is read once for each build of QuestieDB, a slice a frame; the chains are drawn again", function()
	local function login(db)
		T.FakeQuestie({ quests = stories(), done = { 1 }, links = true })
		WOW.addonMeta.QuestieDB = { Version = "1.1.16", ["X-BUILD-COMMIT"] = "a1" }
		local ns, told = T.Load({ db = db or {} }), 0
		local real = ns.DataChanged
		ns.DataChanged = function(what, ...)
			told = told + (what == "questie" and 1 or 0)
			return real(what, ...)
		end
		local first = steps(ns.Questie.Chain(5))
		WOW.NextFrame()
		return first, steps(ns.Questie.Chain(5)), told, CleanQuestLogDB, ns
	end
	local first, then_, told, db, ns = login()
	T.eq(first .. " / " .. then_ .. " / " .. told, "1d:1 2c:5 of 2 / 1d:1 2c:5 3n:6 of 3 / 1")
	T.eq(ns.Questie.LinksState(), "ready")
	first, then_, told = login(db)
	T.eq(first .. " / " .. told, "1d:1 2c:5 3n:6 of 3 / 0", "the next login: from the save, at once")
end)
-- the chains made before the links were read stay
T.catches("told = function()\n\t\tQ.Reset()", "told = function()")

T.test("other classes' quests are left out (24 Dec 2026): your version alone; for several classes, for all; never the quest itself", function()
	-- 10 has a priest's (11), a mage's (12) and a mage's or warlock's (13) version, all leading to 20; 30 is the druid's alone
	local g = graph()
	for _, r in pairs(g) do
		r.requiredRaces = 0
	end
	g[10] = nil
	for id, classes in pairs({ [11] = 16, [12] = 128, [13] = 384 }) do
		g[id] = { name = "Version", questLevel = 10, requiredLevel = 5, requiredClasses = classes, nextQuestInChain = 20,
			startedBy = { { 900 } }, finishedBy = { { 900 } }, zoneOrSort = 12, xp = 100 }
	end
	g[20].preQuestSingle, g[30].requiredClasses, g[40].preQuestSingle = { 11, 12, 13 }, 1024, { 20, 30 }
	T.FakeQuestie({ quests = g, done = { 11, 12, 13 }, links = true })
	local ns = T.Load()
	local Logic, db = ns.Logic, ns.Questie.accessor
	ns.Questie.Chain(20)
	WOW.NextFrame() -- (the links read)
	local function rows(qid, class)
		local c, t = Logic.Chain(qid, db, nil, class), {}
		for i, r in ipairs(c and c.rows or {}) do
			t[i] = r.step .. ":" .. r.id
		end
		return table.concat(t, " ") .. (c and " of " .. c.total or "none")
	end
	T.eq(rows(20, 5), "1:11 2:20 3:40 of 3", "a priest's own, the steps counted without the druid's")
	T.eq(rows(20, 9), "1:13 2:20 3:40 of 3", "one for two classes, a warlock's too")
	T.eq(rows(20, 11), "1:20 2:30 3:40 of 3", "a druid's")
	T.eq(rows(20), "1:11 1:12 1:13 2:20 3:30 4:40 of 4", "class unknown: all")
	T.eq(Logic.ChainXP(Logic.Chain(20, db, nil, 5)), 300, "the experience is yours alone")
	local done = WOW.done
	WOW.done = {}
	T.eq(rows(12, 5), "1:12 2:20 3:40 of 3", "the quest itself stays, whatever Questie says of its class")
	WOW.done = done
	UnitClass = function()
		return "Priest", "PRIEST", 5
	end
	local ok, c = pcall(ns.Questie.Chain, 20)
	UnitClass = nil
	T.ok(ok, c)
	T.eq(#c.rows, 3, "the player's own class")
end)
-- a quest Questie calls another class's drops out of its own chain
T.catches("return id == qid or next(r) ~= nil and", "return next(r) ~= nil and")
-- other classes' quests in the chain
T.catches("FactionOK(r, mask) and Logic.ClassOK(r, class)", "FactionOK(r, mask)")

T.test("a quest's versions are one row (24 Dec 2026): the one done, else the first; one name alone isn't a version", function()
	-- 30 has two more versions (31, 32: Questie marks them "only one of these", 32 from its own side alone); 33 has its name, unmarked
	local g = graph()
	for _, r in pairs(g) do
		r.requiredRaces = 0
	end
	for id, not_with in pairs({ [31] = { 30, 32 }, [32] = { 30, 31 }, [33] = false }) do
		g[id] = { name = "Three", questLevel = 10, requiredLevel = 5, preQuestSingle = { 20 }, exclusiveTo = not_with or nil,
			startedBy = { { 900 } }, finishedBy = { { 900 } }, zoneOrSort = 12, xp = 100 }
	end
	g[30].exclusiveTo, g[40].preQuestSingle, g[40].childQuests = { 31 }, { 20 }, { 30, 31, 32, 33 }
	for id = 30, 33 do
		g[id].parentQuest = 40
	end
	T.FakeQuestie({ quests = g, done = { 10 } })
	local ns = T.Load()
	local function rows(qid)
		ns.Questie.Reset()
		return steps(ns.Questie.Chain(qid))
	end
	g[20].nextQuestInChain = 40
	T.eq(rows(20), "1d:10 2c:20 3n:30 3f:33 4f:40 of 4", "the first, when you've had none; quests of their own")
	T.eq(ns.Logic.ChainXP(ns.Questie.Chain(20)), 500, "the experience is counted once")
	WOW.done[20], WOW.done[31] = true, true
	T.eq(rows(40), "1d:10 2d:20 3d:31 4c:40 5n:33 of 5", "the one you have done")
	T.eq(rows(33), "1d:10 2d:20 3d:31 4c:33 5n:40 of 5", "from beside it")
end)
-- a quest's versions each a row
T.catches("add(oneVersion(inOrder(ahead, L, stepOf)), ", "add(inOrder(ahead, L, stepOf), ")
-- quests of one name taken for versions
T.catches(" and (marks(o, s) or marks(s, o))", "")

T.test("the game says which version you've had: in your log, done, neither", function()
	T.FakeQuestie({ quests = graph() })
	local ns = T.Load()
	local had, log, done = ns.Questie.accessor.had, C_QuestLog.IsOnQuest, C_QuestLog.IsQuestFlaggedCompleted
	C_QuestLog.IsOnQuest = function(id)
		return id == 10
	end
	C_QuestLog.IsQuestFlaggedCompleted = function(id)
		return id <= 20
	end
	local ok, a, b, c = pcall(function()
		return had(10), had(20), had(30)
	end)
	C_QuestLog.IsOnQuest, C_QuestLog.IsQuestFlaggedCompleted = log, done
	T.ok(ok, a)
	T.eq(a, 2, "in your log")
	T.eq(b, 1, "done")
	T.eq(c, nil, "neither")
end)

T.test("same-titled steps stay apart: a row per quest (Crown of the Earth is 8 rows, not one 4-11)", function()
	local g = graph()
	for _, r in pairs(g) do
		r.requiredRaces = 0
	end
	g[20].name, g[30].name = "Crown", "Crown" -- two steps with one title, the current one the first
	T.FakeQuestie({ quests = g, done = { 10 } })
	local ns = T.Load()
	local t = {}
	for i, r in ipairs(ns.Questie.Chain(20).rows) do
		t[i] = r.range .. " " .. r.title .. ":" .. r.state .. ":" .. r.id
	end
	T.eq(table.concat(t, ","), "1 One:done:10,2 Crown:current:20,3 Crown:next:30,4 Four:future:40")
end)

T.test("a chain Questie can't read at first is read again: the list's chain mark comes back at the next rebuild", function()
	T.ExpectErrors() -- the failed read, kept as "chain"
	T.MockLog()
	T.FakeQuestie()
	local ns = T.Load({ cdb = { selected = 2741 } })
	local real, failing, reads = ns.Logic.IsChain, true, 0
	ns.Logic.IsChain = function(id, ...)
		if id == 3509 then
			reads = reads + 1
			if failing then
				error("Questie still loading")
			end
		end
		return real(id, ...)
	end
	ns.Show()
	local function mark()
		return T.rowFor(ns, 3509).chain:IsShown()
	end
	T.eq(mark(), false, "the read failed: no mark yet")
	failing = false
	WOW.quests[6184].title = "Renamed" -- the next change to the quest log
	ns.Snapshot.Refresh()
	T.eq(mark(), true, "read again: the mark is back")
	T.eq(reads, 2, "read twice")
end)
-- a chain read that failed is kept as no chain
T.catches("\t\tif ok then\n\t\t\thasCache[id] = h", "\t\tif true then\n\t\t\thasCache[id] = h")

T.test("the list's mark: as the chain itself says, for every quest, and nothing of its rows is asked for", function()
	T.MockLog()
	T.FakeQuestie()
	local ns = T.Load({ cdb = { selected = 2741 } })
	ns.Show()
	local Q, n, chains = ns.Questie, 0, 0
	Q.Reset(true)
	for _, name in ipairs({ "xp", "place", "zoneName" }) do
		local real = Q.accessor[name]
		Q.accessor[name] = function(...)
			n = n + 1
			return real(...)
		end
	end
	local has = {}
	for _, q in ipairs(ns.M.quests) do
		has[q.id] = Q.HasChain(q.id)
	end
	T.eq(n, 0, "no XP, no place, no zone's name")
	for id, is in pairs(has) do
		T.eq(is, Q.Chain(id) ~= nil, id)
		chains = chains + (is and 1 or 0)
	end
	T.ok(chains > 1 and chains < #ns.M.quests and n > 0, "fixture")
end)
-- the whole chain built for the mark
T.catches("read(Logic.IsChain, id)", "read(Logic.Chain, id)")
