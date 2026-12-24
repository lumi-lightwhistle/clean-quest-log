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

T.test("the same rows through Questie's internal module (old QuestieDB, or a contract we no longer fit)", function()
	for _, opts in ipairs({ { api = "internal" }, { contract = 4 }, { minContract = 6, contract = 6 } }) do
		T.FakeQuestie(opts)
		local ns = T.Load()
		T.eq(ns.Questie.Source(), "internal")
		T.eq(checkAll(ns), OBJECT_ROWS)
		T.ok(T.reads.public == 0 and T.reads.internal > 0, "every read through the internal module")
	end
end)

T.test("public API only (Questie's internals changed): the same rows; nothing at all: no chain", function()
	T.FakeQuestie({ api = "public" })
	local ns = T.Load()
	T.eq(ns.Questie.Source(), "public")
	T.eq(checkAll(ns), OBJECT_ROWS)
	LibQuestieDB, QuestieLoader = nil, nil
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

T.test("faction masks: Horde drops the Alliance-only step, unknown filters nothing", function()
	T.FakeQuestie({ quests = graph() })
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
	T.eq(ally.total, 3, "dense renumbering")
	T.eq(none.total, 4)
	WOW.player.faction = "Horde"
	T.eq(titles(ns.Questie.Chain(40)), "One,Two,Four", "the player's own faction")
end)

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
	g[20].preQuestSingle, g[30].requiredClasses = { 11, 12, 13 }, 1024
	T.FakeQuestie({ quests = g })
	local ns = T.Load()
	local Logic, db = ns.Logic, ns.Questie.accessor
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
	T.eq(rows(12, 5), "1:11 1:12 2:20 3:40 of 3", "the quest itself stays, whatever Questie says of its class")
	T.eq(Logic.ChainXP(Logic.Chain(20, db, nil, 5)), 300, "the experience is yours alone")
	UnitClass = function()
		return "Priest", "PRIEST", 5
	end
	local ok, c = pcall(ns.Questie.Chain, 20)
	UnitClass = nil
	T.ok(ok, c)
	T.eq(#c.rows, 3, "the player's own class")
end)

T.test("a quest's versions are one row (24 Dec 2026): yours, else the one done, else the first; one name alone isn't a version", function()
	-- 30 has two more versions (31, 32: Questie marks them "only one of these", 32 from its own side alone); 33 has its name, unmarked
	local g = graph()
	for _, r in pairs(g) do
		r.requiredRaces = 0
	end
	for id, not_with in pairs({ [31] = { 30, 32 }, [32] = { 30, 31 }, [33] = false }) do
		g[id] = { name = "Three", questLevel = 10, requiredLevel = 5, preQuestSingle = { 20 }, exclusiveTo = not_with or nil,
			startedBy = { { 900 } }, finishedBy = { { 900 } }, zoneOrSort = 12, xp = 100 }
	end
	g[30].exclusiveTo, g[20].childQuests = { 31 }, { 31, 32, 33 }
	T.FakeQuestie({ quests = g })
	local ns = T.Load()
	local Logic, db, had = ns.Logic, {}, {}
	for k, v in pairs(ns.Questie.accessor) do
		db[k] = v
	end
	db.had = function(id)
		return had[id]
	end
	local function rows(qid)
		local c, t = Logic.Chain(qid, db), {}
		for i, r in ipairs(c.rows) do
			t[i] = r.step .. ":" .. r.id
		end
		return table.concat(t, " ") .. " of " .. c.total, c
	end
	local got, c = rows(20)
	T.eq(got, "1:10 2:20 3:30 3:33 4:40 of 4", "the first, when you've had none; quests of their own")
	T.eq(Logic.ChainXP(c), 500, "the experience is counted once")
	had[31] = 1
	T.eq(rows(40), "1:10 2:20 3:31 3:33 4:40 of 4", "the one you have done")
	had[32] = 2
	T.eq(rows(40), "1:10 2:20 3:32 3:33 4:40 of 4", "the one in your log before it")
	T.eq(rows(30), "1:10 2:20 3:30 3:33 4:40 of 4", "yours before one you have done")
end)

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

T.test("a same-step sibling ordered before the current quest is marked next", function()
	local g = graph()
	for _, r in pairs(g) do
		r.requiredRaces = 0
	end
	-- Quest 25 is a sibling of 30 (both follow 20), so it shares step 3 and sorts before 30 by ID (gen_data.py 82-84).
	g[25] = { name = "Sibling", questLevel = 10, requiredLevel = 5, requiredRaces = 0, preQuestSingle = { 20 },
		startedBy = { { 900 } }, finishedBy = { { 900 } }, zoneOrSort = 12, xp = 50 }
	g[20].childQuests = { 25 }
	T.FakeQuestie({ quests = g })
	local ns = T.Load()
	local c = ns.Logic.Chain(30, ns.Questie.accessor, nil)
	local states = {}
	for i, r in ipairs(c.rows) do
		states[i] = r.title .. ":" .. r.state
	end
	T.eq(table.concat(states, ","), "One:done,Two:done,Sibling:next,Three:current,Four:future")
end)

T.test("same-titled steps stay apart: a row per quest (Crown of the Earth is 8 rows, not one 4-11)", function()
	local g = graph()
	for _, r in pairs(g) do
		r.requiredRaces = 0
	end
	g[20].name, g[30].name = "Crown", "Crown" -- two steps with one title, the current one the first
	T.FakeQuestie({ quests = g })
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
	local real, failing, reads = ns.Logic.Chain, true, 0
	ns.Logic.Chain = function(id, ...)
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
	ns.Snapshot.Rebuild() -- the next change to the quest log
	T.eq(mark(), true, "read again: the mark is back")
	T.eq(reads, 2, "read twice")
end)

T.test("a failed chain read met again in the cache is still a failure: the list's mark comes back after a rebuild",
	function()
		T.ExpectErrors() -- the failed read, kept as "chain"
		T.MockLog()
		T.FakeQuestie()
		local ns = T.Load({ cdb = { selected = 2741 } })
		local Q = ns.Questie
		local real, failing = ns.Logic.Chain, true
		ns.Logic.Chain = function(id, ...)
			if id == 3509 and failing then
				error("Questie still loading")
			end
			return real(id, ...)
		end
		T.ok(Q.Ready(), "Questie ready: reads are cached")
		Q.BecameReady() -- long past in game (the first draw once Questie is ready drops every cache, once)
		T.eq(Q.Chain(3509), nil, "the chain's own read fails first (the pane, the page)")
		T.eq(Q.HasChain(3509), false, "then the list's, from the cache")
		failing = false
		ns.Snapshot.Rebuild() -- the next change to the quest log
		ns.Show()
		T.eq(T.rowFor(ns, 3509).chain:IsShown(), true, "the failure wasn't kept: the mark is back")
	end)
