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
	elseif q.id == 7805 then -- three donations at once, one step in the mock: each counts
		q.chain.total, q.chain.current = 5, 4
		for i, r in ipairs(q.chain.rows) do
			r.lo, r.hi, r.range = i, i, tostring(i)
		end
	elseif q.id == 6501 then -- both versions of The Great Masquerade done, as only the mock can: two numbers (28 Dec 2026)
		local c = q.chain
		c.total, c.current = c.total + 1, c.current + 1
		for i, r in ipairs(c.rows) do
			if r.hi >= 14 then
				r.lo, r.hi = r.lo + (r.lo > 14 and 1 or 0), r.hi + 1
				r.range = r.lo == r.hi and tostring(r.lo) or r.lo .. "-" .. r.hi
			end
		end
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
			c.steps = c.rows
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

-- "1d:10 +f:15 2c:20 3n:30 4f:40 of 4": each row's step, state and quest; o: opened by the last step, x: one of several; +: a side quest.
local function steps(c)
	local t = {}
	for i, r in ipairs(c and c.rows or {}) do
		t[i] = (r.under and "+" or r.step) .. (r.fork and "o" or r.choice and "x" or r.state:sub(1, 1)) .. ":" .. r.id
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
		{ 6, { 1, 5 }, "1d:1 +f:2 +f:3 +f:4 2d:5 3c:6 of 3", "the kobolds never done: no steps, not green" },
		{ 6, { 1, 2, 3, 4, 5 }, "1d:1 +d:2 +d:3 +d:4 2d:5 3c:6 of 3", "done: another story all the same" },
		{ 4, { 1, 2, 3 }, "1d:1 2d:2 3d:3 4c:4 of 4", "the very last step, the thieves skipped" },
		{ 2, { 1 }, "1d:1 2c:2 3n:3 4f:4 of 4", "what comes next" },
		{ 1, {}, "1c:1 2n:2 3f:3 4f:4 of 4", "at the fork: the way it names" },
		{ 13, { 10, 12, 14 }, "1d:10 2d:12 3d:14 4c:13 5n:11 6f:20 of 6", "a part: those done before it, the quest they are parts of last" },
		{ 20, { 10, 11, 12, 13, 14 }, "1d:10 2d:11 3d:12 4d:13 5d:14 6c:20 of 6", "that quest: its parts before it" },
		{ 20, { 10, 12 }, "1d:10 2d:12 3c:20 4n:11 5f:13 6f:14 of 6", "its parts still to do after it" },
		{ 21, { 10, 11, 12, 13, 14, 20 }, "1d:10 2d:11 3d:12 4d:13 5d:14 6d:20 7c:21 of 7", "after that quest: its parts are listed still" },
		{ 40, {}, "1c:40 2n:39 3f:46 4f:41 5f:42 6f:45 of 6", "what comes next needs others too: any one of them, or all" },
		{ 40, { 47 }, "1d:47 2c:40 3n:39 4f:41 5f:42 6f:45 of 6", "the one of them you did, not the other" },
		{ 40, { 41, 47 }, "1d:41 2d:47 3c:40 4n:42 5f:45 of 5", "one you did needs nothing more" },
		{ 45, {}, "none", "nor does yours" },
		{ 6, { 1, 5, 7 }, "1d:1 +f:2 +f:3 +f:4 2d:7 3d:5 4c:6 of 4", "one that leads to yours, which yours doesn't name", true },
		{ 5, { 1 }, "1d:1 +f:2 +f:3 +f:4 2c:5 3n:6 of 3", "names no next one, one quest asks for it: that comes next", true },
		{ 5, { 1 }, "1d:1 +f:2 +f:3 +f:4 2c:5 of 2", "not known without Questie's whole list" },
		{ 10, {}, "1c:10 2n:11 3f:12 4f:13 5f:14 6f:20 7f:21 of 7", "the one that asks for it has parts: it is still the one that comes next", true },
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

-- Quests 1 and up; each r: its fields.
local function made(list)
	for id, r in pairs(list) do
		r.name, r.questLevel, r.requiredLevel, r.zoneOrSort, r.xp = r.name or "Quest " .. id, r.questLevel or 10, 5, 12, 100
	end
	return list
end

T.test("every quest counts, and a split's roads are followed to where they meet (the user, 28 Dec 2026: 18 quests said \"14\", their end unseen)", function()
	-- The Pact's roads, in small: 1 opens 2, 3, 4 and 5; 6 follows 3; 7 needs 2, 6 and 4; 5 leads nowhere; 8 follows 7
	local g = made({ {}, { preQuestSingle = { 1 } }, { preQuestSingle = { 1 } }, { preQuestSingle = { 1 } }, { preQuestSingle = { 1 } }, { preQuestSingle = { 3 } },
		{ preQuestGroup = { 2, 6, 4 } }, { preQuestSingle = { 7 } } })
	local function list(id, done)
		T.FakeQuestie({ quests = g, done = done, links = true })
		local ns = T.Load()
		ns.Questie.Chain(id)
		WOW.NextFrame() -- (the links read)
		return steps(ns.Questie.Chain(id)), ns
	end
	local got, ns = list(1, {})
	T.eq(got, "1c:1 +f:5 2n:2 3f:3 4f:4 5f:6 6f:7 7f:8 of 7", "at the split: on to the end, the one that leads nowhere beside it")
	T.eq((ns.Logic.StepAfter(ns.Questie.Chain(1), 2)), "Quest 3", "after one of them, the next listed")
	T.eq((list(3, { 1 })), "1d:1 +f:5 2c:3 3n:2 4f:4 5f:6 6f:7 7f:8 of 7", "on one of its roads")
	T.eq((list(6, { 1, 2, 3 })), "1d:1 +f:5 2d:2 3d:3 4c:6 5n:4 6f:7 7f:8 of 7", "deep in one")
	T.eq((list(8, { 1, 2, 3, 4, 6, 7 })), "1d:1 +f:5 2d:2 3d:3 4d:4 5d:6 6d:7 7c:8 of 7", "the last: as many")
	g[7].preQuestGroup, g[7].preQuestSingle = nil, { 2, 6, 4 }
	T.eq((list(1, {})), "1c:1 2o:2 2o:3 2o:4 2o:5 of 1", "any one of them is enough: they needn't meet")
end)
-- quests side by side counted as one
T.catches("if not (r.choice and rows[i - 1].choice and r.step == far) then", "if r.step ~= far then")
-- a split always ends the list
T.catches("if not meet[1] or tries > TRIES then", "if true then")
-- what one road alone leads to taken for where they meet
T.catches("if not alone and (not best or on < best) then", "if not best or on < best then")

T.test("several quests at once, none named next (the user, 27 Dec 2026): listed as what the last step opens, or the step they are one of", function()
	local lib
	local function list(quests, id, done, opts)
		opts = opts or {}
		opts.quests, opts.done, opts.links = made(quests), done or {}, true
		T.FakeQuestie(opts)
		local ns = T.Load()
		ns.Questie.Chain(id)
		WOW.NextFrame() -- (the links read)
		lib = ns
		local c = ns.Questie.Chain(id)
		T.eq(ns.Questie.HasChain(id), c ~= nil, "the list's mark")
		return steps(c), c
	end
	local function heads(c)
		local t = {}
		for _, r in ipairs(c.rows) do
			t[#t + 1] = r.fork or r.choice
		end
		return table.concat(t, ",")
	end
	local a = { preQuestSingle = { 1 } }
	local function follows(more) -- quest 1's
		local r = { preQuestSingle = { 1 } }
		for k, v in pairs(more or {}) do
			r[k] = v
		end
		return r
	end
	-- a fork
	local got, c = list({ {}, a, follows(), { preQuestSingle = { 2 } } }, 1)
	T.eq(got, "1c:1 2o:2 2o:3 of 1", "both, and nothing of where they go on")
	T.eq(heads(c), "Opens 2 quests,Opens 2 quests")
	T.eq(#c.opened, 2)
	T.eq(lib.Logic.ChainXP(c), 100, "what they give is no part of the chain's")
	T.eq((list({ { nextQuestInChain = 2 }, a, follows() }, 1)), "1c:1 +f:3 2n:2 of 2", "one is named next: that way, the other beside it")
	T.eq((list({ { nextQuestInChain = 2 }, a, { preQuestSingle = { 2 } }, { preQuestSingle = { 2 } } }, 1)), "1c:1 2n:2 3o:3 3o:4 of 2", "a later step opens them")
	T.eq((list({ {}, a, follows() }, 1, { 2 })), "1c:1 +d:2 2n:3 of 2", "you did one: the other is the next")
	T.eq((list({ {}, a, follows({ exclusiveTo = { 9 } }) }, 1, { 9 })), "1c:1 2n:2 of 2", "one is shut out")
	T.eq((list({ {}, follows({ name = "Same", exclusiveTo = { 3 } }), follows({ name = "Same" }) }, 1)), "1c:1 2n:2 of 2", "two versions of one quest: one")
	T.eq((list({ {}, follows({ name = "Same", exclusiveTo = { 3 } }), follows({ name = "Same" }), follows() }, 1)), "1c:1 2o:2 2o:4 of 1", "... beside another")
	local function again(level) -- one you can do again and again
		return follows({ name = "Same", specialFlags = 1, questLevel = level })
	end
	T.eq((list({ {}, again(55), again(55), again(60) }, 1)), "1c:1 2o:2 2o:4 of 1", "the same one handed in at two camps: one")
	-- each needs others too
	got, c = list({ {}, follows({ preQuestGroup = { 1, 4 } }), follows({ preQuestGroup = { 1, 5 } }), {}, {} }, 1, { 5 })
	T.eq(got, "1c:1 2o:2 2o:3 of 1")
	T.eq(c.rows[2].need .. " / " .. tostring(c.rows[3].need), "Needs Quest 4 / nil", "one not done; one done")
	-- 4 asks for 1 as well, but comes after 2 and 3
	T.eq((list({ {}, { preQuestGroup = { 1 } }, { preQuestSingle = { 2 } }, { preQuestGroup = { 1, 3 } } }, 1)), "1c:1 2n:2 3f:3 4f:4 of 4", "one that comes after another isn't opened at once")
	-- a choice: a step, and on to where all of them lead
	got, c = list({ {}, follows({ exclusiveTo = { 3 } }), follows({ exclusiveTo = { 2 } }), { preQuestSingle = { 2, 3 } } }, 1)
	T.eq(got, "1c:1 2x:2 2x:3 3f:4 of 3")
	T.eq(lib.Logic.ChainXP(c) .. " " .. lib.Logic.XPLeft(c), "300 300", "one of the two alone counted")
	T.eq(lib.Logic.GoldSums(c, function()
		return 1
	end).all, 3)
	T.eq(lib.Logic.RepLeft(c, function()
		return { { id = 1, name = "A", amount = 10 } }
	end)[1].amount, 30)
	T.eq(heads(c), "Choose 1 of 2,Choose 1 of 2")
	T.eq((list({ {}, follows({ exclusiveTo = { 3 } }), follows({ exclusiveTo = { 2 } }), { preQuestSingle = { 2 } } }, 1)), "1c:1 2x:2 2x:3 +f:4 of 2", "where only one leads: beside it")
	-- the warlock's orb: the parts are a choice, which settles the last step
	got, c = list({ { childQuests = { 2, 3 } }, { exclusiveTo = { 3 } }, { exclusiveTo = { 2 } }, { preQuestGroup = { 1, 2 }, nextQuestInChain = 5 }, { preQuestSingle = { 4 } },
		{ preQuestGroup = { 5, -2 }, exclusiveTo = { 3 } }, { preQuestGroup = { 5, -3 }, exclusiveTo = { 2 } } }, 1)
	T.eq(got, "1c:1 2x:2 2x:3 3f:4 4f:5 5x:6 5x:7 of 5")
	T.eq(heads(c), "Choose 1 of 2,Choose 1 of 2,Depends on your choice,Depends on your choice")
	-- a quest there only to send you on; one that opens while yours is in the log
	T.eq((list({ { breadcrumbForQuestId = 2 }, {} }, 1)), "1c:1 2n:2 of 2")
	T.eq((list({ { breadcrumbForQuestId = 2 }, {} }, 2, { 1 })), "1d:1 2c:2 of 2")
	got, c = list({ {}, { availableStartingWith = 1 } }, 1)
	T.eq(got .. " " .. tostring(c.rows[2].during), "1c:1 2n:2 of 2 true")
	T.eq((list({ {}, { availableStartingWith = 1 } }, 2, { 1 })), "1d:1 2c:2 of 2")
	-- not in this version of the game
	local gone = { hidden = { [2] = true } }
	T.eq((list({ { nextQuestInChain = 2 }, a }, 1, nil, gone)), "none")
	T.eq((list({ { nextQuestInChain = 2 }, a }, 1, nil, { hidden = { [2] = true }, events = { [2] = true } })), "1c:1 2n:2 of 2", "a world event's comes back")
	T.eq((list({ { nextQuestInChain = 2 }, a, { preQuestSingle = { 2 } } }, 3, { 1, 2 }, gone)), "1d:1 2d:2 3c:3 of 3", "you did it: it is")
end)
-- the quests a step opens taken for steps
T.catches("local several = nxt[2] and not L.after(road[i])[1]", "local several = false")
-- those opened counted among the chain's own
T.catches("steps = steps, opened = opened, rows", "steps = listed(steps, opened, L, row), opened = opened, rows")
-- both of a choice counted
T.catches("until not (steps[i] and steps[i].choice", "until not (false and steps[i].choice")
-- one done listed as opened
T.catches("\t\tif L.had(n) == 1 then\n\t\t\tdid", "\t\tif false then\n\t\t\tdid")
-- two versions of one quest: two quests
T.catches("open[#open + 1] = not twin and n or nil", "open[#open + 1] = n")
-- one that comes later opened at once
T.catches("first[#first + 1] = not later(n, open, L) and n or nil", "first[#first + 1] = n")
-- what an opened quest needs besides kept quiet
T.catches("if not L.met(r.id, p) and not there(r.id, p) then", "if false then")
-- a choice taken for quests you can all have
T.catches("while several and not L.oneOf(nxt) do", "while several do")
-- the way of one of a choice taken for all
T.catches("all = all and has(leads(list[i], L), n)", "all = true")
-- what an earlier choice settles called another choice
T.catches('return "settled"', 'return "choice"')
T.catches('each(ids(rec(id).breadcrumbForQuestId), add)', "")
T.catches("during = state == \"future\" and r.availableStartingWith == qid or nil", "during = nil")
T.catches("and fix.hiddenQuests[id] == true) then", "and false) then")
T.catches("return not (ok and is == true)", "return true")
T.catches("and not (db.hidden and db.hidden(id) and not L.had(id))", "and not (db.hidden and db.hidden(id))")

T.test("your race's quests alone, the Skyborne's too, whose bits are past 2 ^ 32", function()
	local SKY = 4294967296 -- (the Alliance's)
	T.FakeQuestie({ quests = made({ { nextQuestInChain = 2 }, { requiredRaces = SKY + 8, nextQuestInChain = 3 }, { requiredRaces = 8 } }), done = {} })
	local ns = T.Load()
	T.eq(steps(ns.Questie.Chain(1)), "1c:1 2n:2 3f:3 of 3", "the race unknown: your side's")
	local lib = ns.Questie.Lib()
	lib.Enum = { raceMaskById = { [4] = 8, [95] = SKY } }
	local mine
	local real = UnitRace
	UnitRace = function()
		return "", "", mine
	end
	local function as(id)
		mine = id
		ns.Questie.Reset()
		return steps(ns.Questie.Chain(1))
	end
	local ok, elf, sky = pcall(function()
		return as(4), as(95)
	end)
	UnitRace = real
	T.ok(ok, elf)
	T.eq(elf, "1c:1 2n:2 3f:3 of 3", "a night elf's")
	T.eq(sky, "1c:1 2n:2 of 2", "a Skyborne's")
end)
T.catches("a, b = floor(a), floor(b)", "a, b = floor(a) % 4294967296, floor(b) % 4294967296")
T.catches('return type(mine) == "number" and mine or', "return")

T.test("one you can no longer do is left out: Questie's \"only one of these\", said by the one shut out", function()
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
	T.eq(steps(Q.Chain(3)), "1d:1 2d:2 3c:3 4n:4 5f:30 6f:31 of 6", "one you did says so of the other way round: nothing is shut out")
end)
T.catches("if x == qid or L.had(x) then", "if x == qid then")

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
	T.eq(first .. " / " .. then_ .. " / " .. told, "1d:1 +f:2 +f:3 +f:4 2c:5 of 2 / 1d:1 +f:2 +f:3 +f:4 2c:5 3n:6 of 3 / 1")
	T.eq(ns.Questie.LinksState(), "ready")
	first, then_, told = login(db)
	T.eq(first .. " / " .. told, "1d:1 +f:2 +f:3 +f:4 2c:5 3n:6 of 3 / 0", "the next login: from the save, at once")
	db.questLinks.made = "1.1.16 a1"
	first = login(db)
	T.eq(first, "1d:1 +f:2 +f:3 +f:4 2c:5 of 2", "one read as an older version of the add-on did: read again")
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
	T.eq(rows(20), "1:11 2:12 3:13 4:20 5:30 6:40 of 6", "class unknown: all")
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
	T.eq(rows(20), "1d:10 2c:20 3n:30 4f:33 5f:40 of 5", "the first, when you've had none; quests of their own")
	T.eq(ns.Logic.ChainXP(ns.Questie.Chain(20)), 500, "the experience is counted once")
	WOW.done[20], WOW.done[31] = true, true
	T.eq(rows(40), "1d:10 2d:20 3d:31 4c:40 5n:33 of 5", "the one you have done")
	T.eq(rows(33), "1d:10 2d:20 3d:31 4c:33 5n:40 of 5", "from beside it")
end)
-- a quest's versions each a row
T.catches("add(oneVersion(inOrder(ahead, L, stepOf), L), ", "add(inOrder(ahead, L, stepOf), ")
-- quests of one name taken for versions
T.catches("and (again or shuts(a, b) or shuts(b, a))", "")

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
