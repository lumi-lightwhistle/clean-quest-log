-- chainsides (the user's pick "E1", 28 Dec 2026, docs/decisions/chain.md): the side quests of a chain, each under the step that opens it:
-- which they are and where (Data/ChainSides.lua), what they say, their bar, many of them shut in, the fold, the page's header.
-- Sizes in the picture's pixels (1.8 a unit).
local X = 1.8

----------------------------------------
-- Which, and where
----------------------------------------
-- quests: { [id] = its fields }. Returns "1c:1 +f:2(1) 2n:3 of 2": the rows, each side quest with the quest that opens it; the chain; ns.
local function list(quests, id, done, opts)
	opts = opts or {}
	for i, r in pairs(quests) do
		r.name, r.questLevel, r.requiredLevel, r.zoneOrSort, r.xp = r.name or "Quest " .. i, r.questLevel or 10, 5, 12, 100
	end
	opts.quests, opts.done, opts.links = quests, done or {}, true
	T.FakeQuestie(opts)
	local ns = T.Load()
	local on = C_QuestLog.IsOnQuest
	C_QuestLog.IsOnQuest = function(q)
		return q == id or ns.Logic.Has(opts.log or {}, q)
	end
	ns.Questie.Chain(id)
	WOW.NextFrame() -- (the links read)
	local c, t = ns.Questie.Chain(id), {}
	C_QuestLog.IsOnQuest = on
	for i, r in ipairs(c and c.rows or {}) do
		t[i] = (r.under and "+" or r.step) .. (r.fork and "o" or r.choice and "x" or r.state:sub(1, 1)) .. ":" .. r.id .. (r.by and "(" .. r.by.id .. ")" or "")
	end
	return c and table.concat(t, " ") .. " of " .. c.total or "none", c, ns
end
-- after(...): a quest any one of these opens; needs(...): one that asks for all of them; to(n, r): it names n as its next.
local function after(...)
	return { preQuestSingle = { ... } }
end
local function needs(...)
	return { preQuestGroup = { ... } }
end
local function to(n, r)
	r = r or {}
	r.nextQuestInChain = n
	return r
end
local function with(r, more)
	for k, v in pairs(more) do
		r[k] = v
	end
	return r
end

T.test("a side quest stands under the step that opens it, whatever is still in its way above it, each once", function()
	local function road() -- 1, 2, 3: each names the next
		return { to(2), to(3, after(1)), after(2) }
	end
	local function case(want, what, more, done, opts)
		local q = road()
		for i, r in pairs(more) do
			q[i] = r
		end
		T.eq((list(q, opts and opts.sel or 2, done or { 1 }, opts)), want, what)
	end
	case("1d:1 2c:2 3n:3 of 3", "none: as it was", {})
	case("1d:1 +f:4(1) 2c:2 3n:3 of 3", "one a finished step opens", { [4] = after(1) })
	case("1d:1 +d:4(1) +f:5(4) 2c:2 3n:3 of 3", "one done, and what it opens after it", { [4] = after(1), [5] = after(4) }, { 1, 4 })
	case("1d:1 +l:4(1) 2c:2 3n:3 of 3", "one in your log", { [4] = after(1) }, nil, { log = { 4 } })
	case("1d:1 2c:2 +f:4(2) 3n:3 of 3", "it needs two steps: under the later", { [4] = needs(1, 2) })
	case("1d:1 2c:2 +f:5(2) +f:4(5) 3n:3 of 3", "it needs a side quest further down: after that one", { [4] = needs(1, 5), [5] = after(2) })
	case("1d:1 +f:4(1) 2c:2 3n:3 of 3", "any one of two steps is enough: under the first", { [4] = after(2, 1) })
	case("1d:1 +f:4(1) +f:5(4) 2c:2 3n:3 of 3", "two that ask for each other end nothing", { [4] = after(1), [5] = after(4, 6), [6] = needs(5, 7), [7] = needs(6) })
	case("1d:1 +f:4(1) +f:5(4) +f:6(4) 2c:2 3n:3 of 3", "its parts after it", { [4] = with(after(1), { childQuests = { 5, 6 } }), [5] = { parentQuest = 4 }, [6] = { parentQuest = 4 } })
	case("1d:1 2d:2 +f:4(2) 3c:3 of 3", "it needs two, both done: where it was before", { [4] = needs(1, 2) }, { 1, 2 }, { sel = 3 })
	case("1d:1 2d:2 +f:4(2) 3c:3 of 3", "... one of them as the one of several", { [4] = with(needs(1), { preQuestSingle = { 2, 9 } }) }, { 1, 2 }, { sel = 3 })
	-- two of which you do one are one step
	local q = { {}, with(after(1), { exclusiveTo = { 3 } }), with(after(1), { exclusiveTo = { 2 } }), after(2, 3), after(2), after(3), after(2, 3) }
	q[4].preQuestSingle, q[2].nextQuestInChain, q[3].nextQuestInChain = { 2, 3 }, 4, 4
	local got, c = list(q, 1)
	T.eq(got, "1c:1 2x:2 2x:3 +f:5(2) +f:7(2) +f:6(3) 3f:4 of 3", "under both of a choice")
	T.eq(c.rows[4].nth .. c.rows[4].of .. " " .. c.rows[6].nth .. c.rows[6].of, "13 33", "one group")
	local whole = {}
	for i = 4, 6 do
		whole[i - 3] = tostring(c.rows[i].whole)
	end
	T.eq(table.concat(whole, " "), "false true false", "which of them opens each: one, either, the other")
	-- the list ends before what comes after those its last step opens
	T.eq((list({ {}, after(1), after(1), needs(1, 2), after(3) }, 1)), "1c:1 2o:2 2o:3 of 1", "a fork: nothing of where they go on")
	T.eq((list({ {}, { availableStartingWith = 1 }, after(1), { preQuestGroup = { 1 }, availableStartingWith = 2 } }, 1, nil, { log = { 2 } })),
		"1c:1 2o:2 2o:3 of 1", "nor with one of them in your log")
	T.eq((list({ {}, after(1), needs(1, -4), { exclusiveTo = { 1 } } }, 1)), "1c:1 2n:2 of 2", "no fork with one that can never be done")
	T.eq((list({ {}, after(1), needs(1, 4), { exclusiveTo = { 1 } } }, 1)), "1c:1 2o:2 2o:3 of 1", "... yours is as good as the one it asks for")
	T.eq((list({ {}, after(1), after(1), needs(2, 3, -5), { exclusiveTo = { 6 } }, {} }, 1, { 6 })), "1c:1 2o:2 2o:3 of 1", "nor roads that meet in one")
end)
-- one that needs a later step under the first that leads to it
T.catches("if x and not (placed[x] and (L.fills(id, p, x) or L.met(id, p))) then", "if x and not placed[x] and not L.met(id, p) then")
-- a quest's parts left out
T.catches("ipairs(L.parts(id)) do\n\t\tif not L.never(x)", "ipairs({}) do\n\t\tif not L.never(x)")
-- each of a choice with a group of its own
T.catches("s.under, s.nth, s.of, s.by, s.whole = first, n, #under[r.step], at[q.by], q.whole", "s.under, s.nth, s.of, s.by, s.whole = first, 1, 1, at[q.by], q.whole")
-- what opens it said to be the step, not the quest
T.catches("{ id = id, by = by, ", "{ id = id, by = step[1], ")
-- either of two said to open what only one does
T.catches("if not opened(x, id) then", "if false then")
-- what comes after an opened quest listed before it
T.catches("	for _, id in ipairs(opens) do\n\t\tlist[#list + 1] = id\n\tend\n", "")
-- one that can't be done, at a fork
T.catches("elseif not L.never(n) then", "elseif not L.locked(n) then")
T.catches("or did and not x then", "or did then")

T.test("no side quest that can never be done: Questie's own rules; one of each quest's versions, the one you have, in whatever order they are read", function()
	local function case(want, what, more, done, opts)
		local q = { to(2), to(3, after(1)), after(2) }
		for i, r in pairs(more) do
			q[i] = r
		end
		for _, backwards in ipairs({ false, true }) do
			local o = { log = opts, backwards = backwards }
			T.eq((list(q, 2, done or { 1 }, o)), want, what .. (backwards and " (read backwards)" or ""))
		end
	end
	local none = "1d:1 2c:2 3n:3 of 3"
	case(none, "one that shuts it out is done", { [4] = with(after(1), { exclusiveTo = { 9 } }), [9] = {} }, { 1, 9 })
	case(none, "what it names as next is yours already", { [4] = to(2, after(1)) })
	case(none, "what it is there to send you to is", { [4] = with(after(1), { breadcrumbForQuestId = 2 }) })
	case(none, "it was there until one you handed in", { [4] = with(after(1), { availableUntilCompleted = 9 }), [9] = {} }, { 1, 9 })
	case(none, "what it is a part of is done", { [4] = with(after(1), { parentQuest = 9 }), [9] = {} }, { 1, 9 })
	case(none, "it needs one that isn't for you", { [4] = needs(1, 9), [9] = { requiredRaces = 8589934770 } })
	case(none, "it needs one shut out", { [4] = needs(1, 9), [9] = to(2) })
	case("1d:1 +f:4(1) 2c:2 3n:3 of 3", "... whose rival you did: as good", { [4] = needs(1, 9), [9] = { exclusiveTo = { 8 } }, [8] = {} }, { 1, 8 })
	case("1d:1 +d:4(1) 2c:2 3n:3 of 3", "you did it: it is there", { [4] = with(after(1), { exclusiveTo = { 9 } }), [9] = {} }, { 1, 4, 9 })
	case("1d:1 +d:4(1) +f:5(4) 2c:2 3n:3 of 3", "it asks for the rival of the one that names it: in the game it comes",
		{ [4] = with(to(5, after(1)), { exclusiveTo = { 9 } }), [5] = after(9), [9] = { exclusiveTo = { 4 } } }, { 1, 4 })
	case("1d:1 +f:4(1) 2c:2 3n:3 of 3", "its next one shut out", { [4] = with(after(1), { childQuests = { 6 } }), [5] = {}, [6] = with(needs(8), { parentQuest = 4 }), [8] = to(2) })
	case("1d:1 +f:4(1) 2c:2 3n:3 of 3", "it names one shut out", { [4] = to(5, after(1)), [5] = { exclusiveTo = { 9 } }, [9] = {} }, { 1, 9 })
	local two = { {}, with(after(1), { exclusiveTo = { 3 } }), with(after(1), { exclusiveTo = { 2 } }), needs(3) }
	T.eq((list(two, 1)), "1c:1 2x:2 2x:3 3f:4 of 3", "it asks for one of a choice: the other is as good")
	two[4] = needs(-3)
	T.eq((list(two, 1)), "1c:1 2x:2 2x:3 +f:4(3) of 2", "... or not")
	-- 4 and 5 after step 2; 6 asks for 1 and 5: with 4 it stays under step 2
	local function late(done, log)
		local q = { to(2), to(3, after(1)), after(2), with(after(2), { exclusiveTo = { 5 } }), with(after(2), { exclusiveTo = { 4 } }), needs(1, 5) }
		return (list(q, 3, done, { log = log }))
	end
	T.eq(late({ 1, 2 }, { 4 }), "1d:1 2d:2 +l:4(2) +f:6(4) 3c:3 of 3")
	T.eq(late({ 1, 2, 4 }), "1d:1 2d:2 +d:4(2) +f:6(4) 3c:3 of 3")
	-- versions
	local function camp(other, name)
		return with(after(1), { name = name or "Camping", exclusiveTo = other })
	end
	local three = { [4] = camp({ 5, 6 }), [5] = camp({ 4, 6 }), [6] = camp({ 4, 5 }), [7] = after(6) }
	case("1d:1 +f:4(1) 2c:2 3n:3 of 3", "the first by its number, and none that only another opens", three)
	case("1d:1 +l:6(1) +f:7(6) 2c:2 3n:3 of 3", "the one in your log, and what it opens", three, nil, { 6 })
	three[7] = needs(6)
	case("1d:1 +f:4(1) +f:7(4) 2c:2 3n:3 of 3", "it needs one of them: another is as good", three)
	case("1d:1 +l:4(1) +f:7(4) 2c:2 3n:3 of 3", "... that other in your log", three, nil, { 4 })
	case("1d:1 +d:4(1) +f:7(4) 2c:2 3n:3 of 3", "... done", three, { 1, 4 })
	three[6] = to(7, three[6])
	case("1d:1 +d:4(1) +f:7(4) 2c:2 3n:3 of 3", "... which that one names as its next", three, { 1, 4 })
	case("1d:1 +d:4(1) +l:7(4) 2c:2 3n:3 of 3", "... and it is in your log", three, { 1, 4 }, { 7 })
	three[7] = {}
	case("1d:1 +f:4(1) 2c:2 3n:3 of 3", "what only another names as its next", three)
	three[6].nextQuestInChain = nil
	three[7] = needs(-6)
	case("1d:1 +f:4(1) 2c:2 3n:3 of 3", "... but not where it must be that very one", three)
	case("1d:1 +l:6(1) +f:7(6) 2c:2 3n:3 of 3", "... which is in your log", three, nil, { 6 })
	three[7] = needs(1, -6)
	case("1d:1 +d:4(1) 2c:2 3n:3 of 3", "... and never will be", three, { 1, 4 })
	case("1d:1 +d:5(1) 2c:2 3n:3 of 3", "the one you did", three, { 1, 5 })
	case("1d:1 +f:4(1) +d:6(1) +f:8(6) 2c:2 3n:3 of 3", "a version only one not shown opens hides no other", { [4] = camp({ 5 }), [5] = camp({ 4 }), [6] = after(1),
		[7] = with(after(5), { name = "Later", exclusiveTo = { 8 } }), [8] = with(after(6), { name = "Later", exclusiveTo = { 7 } }) }, { 1, 6 })
	local function again() -- one you can do again and again, handed in at two camps
		return with(after(1), { name = "Stones", specialFlags = 1 })
	end
	case("1d:1 +l:5(1) 2c:2 3n:3 of 3", "one to do again and again: the one you have", { [4] = again(), [5] = again() }, nil, { 5 })
	case("1d:1 +l:5(1) 2c:2 3n:3 of 3", "... or have again, though you did it at the other", { [4] = again(), [5] = again() }, { 1, 4 }, { 5 })
	case("1d:1 +f:4(1) +f:5(1) 2c:2 3n:3 of 3", "a name shared by quests of their own", { [4] = with(after(1), { name = "Same" }), [5] = with(after(1), { name = "Same" }) })
end)
T.catches("ipairs(L.askers(id)) do\n\t\t\tif not L.never(x) then", "ipairs(L.askers(id)) do\n\t\t\tif not L.locked(x) then")
T.catches("ipairs(L.after(id)) do\n\t\t\tif not L.locked(x) then", "ipairs(L.after(id)) do\n\t\t\tif not L.never(x) then")
T.catches("ipairs(L.after(id)) do\n\t\t\tif not L.locked(x) then", "ipairs(L.after(id)) do\n\t\t\tif true then")
T.catches("ipairs(L.parts(id)) do\n\t\tif not L.never(x) then", "ipairs(L.parts(id)) do\n\t\tif true then")
T.catches("ids(r.breadcrumbForQuestId, ids(r.nextQuestInChain, ids(r.exclusiveTo)))", "ids(r.exclusiveTo)")
T.catches("ids(r.availableUntilCompleted, ids(r.parentQuest))", "{}")
T.catches("not L.met(id, p, true) and (not ok(p) or L.never(p))", "false")
T.catches("not L.met(id, p, true) and", "not L.met(id, p) and")
T.catches("table.insert(yours[L.had(id)] or {}, id)", "")
T.catches("for i = 2, 1, -1 do", "for i = 1, 2 do")
T.catches("\twalk(list, L, take)\n", "\twalk(list, L, function(id)\n\t\ttake(id)\n\t\treturn true\n\tend)\n")
T.catches("shuts(x, p) and not Logic.ThatVery(rec(id).preQuestGroup, p)", "shuts(x, p)")
T.catches("\t\t\t\tasker(x)\n", "")
T.catches("Logic.ThatVery(group, p) and {} or", "")
T.catches("x = x or L.fills(id, p, rival) and stands[rival]", "")
T.catches("table.sort(list) -- (Questie names them in any order)", "")

T.test("what a side quest needs that isn't on the list is said; none of them is counted", function()
	local function need(more, done, log)
		local q = { to(2), to(3, after(1)), after(2) }
		for i, r in pairs(more) do
			q[i] = r
		end
		local _, c, ns = list(q, 2, done or { 1 }, { log = log })
		T.eq(c.total .. " " .. ns.Logic.ChainXP(c) .. " " .. ns.Logic.XPLeft(c), "3 300 200", "the steps alone")
		T.eq(ns.Logic.GoldSums(c, function()
			return 1
		end).all, 3)
		T.eq(select(2, ns.Logic.StepAfter(c, 1)), 2, "nor does one come next")
		for _, r in ipairs(c.rows) do
			if r.id == 4 then
				T.eq(r.step, nil, "no number")
				return r.need
			end
		end
	end
	T.eq(need({ [4] = needs(1, 9), [9] = {} }), "Needs Quest 9")
	T.eq(need({ [4] = needs(1, 9), [9] = {} }, { 1, 9 }), nil, "done")
	T.eq(need({ [4] = needs(1, 5), [5] = after(1) }), nil, "on the list, above it")
	T.eq(need({ [4] = with(to(nil, after(8, 9)), { }), [5] = with(after(1), { breadcrumbForQuestId = 4 }), [8] = {}, [9] = {} }), "Needs Quest 8", "any one of those")
	T.eq(need({ [4] = with(needs(1), { preQuestSingle = { 9, 5 } }), [5] = after(1), [9] = {} }), nil, "any one, of which one is on the list")
	T.eq(need({ [4] = with(after(1), { availableStartingWith = 9 }), [9] = {} }), "Needs Quest 9")
	T.eq(need({ [4] = with(after(1), { availableStartingWith = 9 }), [9] = {} }, nil, { 9 }), nil, "it opens while that one is in your log")
end)
T.catches("one = L.rec(p).name", "one = nil")
T.catches("or L.had(p) and has(ids(r.availableStartingWith), p) then", "then")
T.catches("return { total = n, current = current, steps = steps,", "return { total = n, current = current, steps = listed(steps, opened, L, row),")

----------------------------------------
-- As drawn
----------------------------------------
-- 6184 (six steps, two a place, you on the third) with side quests under step n. db: the settings.
local function open(n, states, db, sel)
	T.MockLog()
	T.FakeQuestie()
	local ns = T.Load({ cdb = { selected = sel or 6184, drawerWant = true }, db = db or { chainRows = "mine" } })
	ns.Show()
	WOW.Advance(1)
	ns.Questie.Reset()
	T.Sides(ns.SelectedChain(), n, states)
	ns.Redraw({ chain = true })
	WOW.Advance(1)
	return ns
end
local function px(ns, r)
	local b = T.box(ns, r, ns.F.drawer)
	return { x = b.x * X, y = b.y * X, w = b.w * X, h = b.h * X }
end
local function ofTitle(ns, title)
	for _, row in ipairs(ns.F.chainRows) do
		if row:IsShown() and row.data.title == title then
			return row
		end
	end
end
-- The rows and the "more" lines on the screen, from the top down: S1 a side quest, 1 a step, "11 more".
local function lines(ns)
	local at = {}
	for _, row in ipairs(ns.F.chainRows) do
		if row:IsShown() then
			at[#at + 1] = { px(ns, row).y, row.data.under and "S" .. row.data.nth or tostring(row.data.step) }
		end
	end
	for _, row in ipairs(ns.F.chainMore) do
		if row:IsShown() then
			at[#at + 1] = { px(ns, row).y, (row.title:GetText()) }
		end
	end
	table.sort(at, function(a, b)
		return a[1] < b[1]
	end)
	local out = {}
	for i, a in ipairs(at) do
		T.ok(i == 1 or a[1] > at[i - 1][1] + 25, "none over another")
		out[i] = a[2]
	end
	return table.concat(out, " ")
end
-- The bars: { x (its middle), { top, foot, its piece's colour, how strong } each }, from the top down.
local function bars(ns)
	local out = {}
	for _, g in ipairs(ns.F.chainLine.slots) do
		if g.n > 0 then
			local rim = px(ns, g.rim[2])
			local one = { x = rim.x + rim.w / 2, g = g }
			for i = 1, g.n do
				local a, b, s = px(ns, g.steps[i][1]), px(ns, g.steps[i][3]), g.steps[i][2]._calls.SetGradient
				one[i] = { a.y + 1, b.y + b.h - 1, s[2], s[2].a }
			end
			out[#out + 1] = one
		end
	end
	return out
end
local function like(c, want)
	return c.g > c.r and c.g > c.b and want == "green" or c.r > 0.5 and c.r > c.b and want == "gold" or c.r + c.g + c.b < 0.01 and want == "black"
		or c.b > c.g and c.g > c.r and want == "blue"
end

T.test("set in under their step with a bar of their own, a piece each: green done, gold in your log, black not done; the steps' runs on past them", function()
	local ns = open(2, { "done", "log", "future" })
	T.eq(lines(ns), "1 2 S1 S2 S3 3 4 5 6")
	local step, side, inlog = ofTitle(ns, ns.SelectedChain().steps[2].title), ofTitle(ns, "Side 1"), ofTitle(ns, "Side 2")
	T.near(px(ns, side.title).x - px(ns, step.title).x, 24, 0.05, "24 further in")
	T.near(px(ns, inlog.sub).x, px(ns, inlog.title).x, 0.05, "what to do as far")
	T.eq(inlog.sub:GetText(), "Do thing 2", "said of the one in your log, as of yours")
	T.eq(side.sub:IsShown() or ofTitle(ns, "Side 3").sub:IsShown(), false, "not of the others")
	T.near((inlog.title:GetTextColor()), ns.C.rowTitle.current[1], 1e-6, "in gold")
	local b = bars(ns)
	T.eq(#b, 4, "three places, and the side quests")
	local main, own = b[1], b[2]
	T.near(own.x - main.x, 24, 0.6)
	T.eq(#main .. " " .. #own, "2 3")
	for i, c in ipairs({ "green", "gold", "black" }) do
		T.ok(like(own[i][3], c), "piece " .. i .. " " .. c)
		local row = px(ns, ofTitle(ns, "Side " .. i))
		T.near(own[i][1], row.y + 2.5, 0.6)
		T.near(own[i][2], row.y + row.h - 0.5, 0.6, "as high as its row")
	end
	T.near(main[2][1], px(ns, step).y + 2.5, 0.6)
	T.near(main[2][2], own[3][2], 0.6, "the step's own: down to its last side quest")
	T.ok(like(main[2][3], "green"), "still the step's colour")
	T.eq(own.g.lights.on .. main.g.lights.on, "10", "a light at the one in your log")
	T.eq(#ns.F.chainHeads, 3, "done elsewhere: no place of its own")
	ns = open(2, { "log", "log" })
	T.eq(bars(ns)[2].g.lights.on, 2, "one each")
end)
T.catches("x = N.x + L.chainSide.x }", "x = N.x }")
T.catches("\t\t\t\t\tmain[#main][2] = to\n\t\t\t\telseif", "\t\t\t\telseif")
T.catches('log = "chainYou", ', "")
T.catches("(r.under and L.chainSide.x or 0)", "0")
T.catches("\tg.lights.on = n\n", "\tg.lights.on = 1\n")

T.test("more than four under one step: three, and a line that opens the others and shuts them; one of them in your log: open", function()
	local function many(n, last)
		local t = {}
		for i = 1, n do
			t[i] = "future"
		end
		t[n] = last or t[n]
		return t
	end
	T.eq(lines(open(2, many(4))), "1 2 S1 S2 S3 S4 3 4 5 6", "four: all")
	local ns = open(2, many(6))
	local shut = "1 2 S1 S2 S3 3 more 3 4 5 6"
	T.eq(lines(ns), shut)
	local more = ns.F.chainMore[1]
	local b = bars(ns)
	T.eq(#b[2], 3, "no piece for the line")
	T.near(b[1][2][2], px(ns, more).y + px(ns, more).h - 0.5, 0.6, "the steps' bar runs on past it")
	local arrow = px(ns, more.arrow)
	T.near(arrow.x + arrow.w / 2, b[2].x, 0.6, "its arrow on their bar's line")
	T.near(px(ns, more.title).x, px(ns, ofTitle(ns, "Side 1").title).x, 0.05)
	WOW.RunScript(more, "OnEnter")
	T.ok(more.light:IsShown(), "lit under the pointer")
	WOW.RunScript(more, "OnLeave")
	more:Click()
	T.eq(lines(ns), "1 2 S1 S2 S3 3 more S4 S5 S6 3 4 5 6", "a click: under it")
	T.eq(more.arrow._calls.SetRotation[1], 0, "the arrow down")
	T.eq(#bars(ns), 5, "their own piece of bar under it")
	T.eq(ns.S.panel.pick, nil, "no step picked")
	ns.F.chainMore[1]:Click()
	T.eq(lines(ns), shut, "another: shut")
	ns = open(2, many(6, "log"))
	T.eq(lines(ns), "1 2 S1 S2 S3 3 more S4 S5 S6 3 4 5 6", "one of them in your log: open")
	ns.F.chainMore[1]:Click()
	T.eq(lines(ns), shut, "your click has the last word")
	-- the party on those shut in; the last place of the chain; a turn of the view
	ns = open(6, many(6))
	T.eq(lines(ns), "1 2 3 4 5 6 S1 S2 S3 3 more")
	ns.Party.fake = 2
	ns.Redraw({ chain = true })
	T.ok(ns.F.chainMore[1].party:IsShown(), "one pill for all of them")
	ns.F.chainMore[1].party:Click()
	T.eq(lines(ns), "1 2 3 4 5 6 S1 S2 S3 3 more S4 S5 S6", "a click there too")
	T.eq(ns.F.chainMore[1].party:IsShown(), false, "each has its own now")
	ns.Party.fake = nil
	ns.SetChainView("rewards")
	ns.SetChainView("steps")
	WOW.Advance(1)
	T.eq(lines(ns), "1 2 3 4 5 6 S1 S2 S3 3 more S4 S5 S6")
	-- a setting that opens second lines: the line moves with the rows
	ns.TrySettings({ chainRows = "all" })
	WOW.Advance(2)
	T.eq(lines(ns), "1 2 3 4 5 6 S1 S2 S3 3 more S4 S5 S6")
	T.eq(#ns.errors, 0)
end)
T.catches("if r.under and r.of > most and", "if r.under and r.of >= most and")
T.catches("local on = open[r.under.id]", "local on = nil")
T.catches('on = on or rows[i].state == "log"', "")
T.catches("not m.open and together(on, k, k + m.n - 1) or nil", "nil")

T.test("finished steps fold down to the first with a side quest left to do", function()
	local function folded(n, states)
		local ns = open(n, states, {}, 3509)
		local first
		for i, row in ipairs(ns.F.chainRows) do
			first = first or row:IsShown() and i or nil
		end
		return ns.F.chainFold.row:IsShown() and ns.F.chainFold.row.label:GetText() or "none", ns, first
	end
	local all = folded(99, {})
	T.ok(all:find("steps done"), "fixture: it folds")
	T.eq((folded(1, { "done" })), all, "one done folds with its step")
	T.eq((folded(1, { "done", "future" })), "none", "one left in the first place: nothing folds")
	-- one left in a later place: that one stays, whole
	local _, ns = folded(99, {})
	local chain = ns.SelectedChain()
	local at = ns.ChainPart(chain, 1).last + 1
	T.ok(chain.rows[at].state == "done", "fixture: a second finished place")
	local says, own, first = folded(chain.rows[at].step, { "future" })
	T.eq(says, chain.rows[at].step - 1 .. (at == 2 and " step done" or " steps done"))
	T.eq(first, at, "from that place on")
	local y = px(own, own.F.chainRows[first]).y
	own.TurnChainFold()
	WOW.Advance(1)
	T.near(px(own, own.F.chainRows[first]).y - px(own, own.F.chainHeads[1]).y > 0 and 1 or 0, 1, 0, "out: the finished ones over it")
	own.TurnChainFold()
	WOW.Advance(1)
	own.S.panel.off = 0
	own.Redraw({ panel = true })
	T.near(px(own, own.F.chainRows[first]).y, y + (px(own, own.F.chainRows[first]).y - y), 0.01)
	T.eq(own.F.chainFold.row.label:GetText(), says, "in again")
end)
T.catches("while mine and i < mine and not all[i].left do", "while mine and i < mine do")

T.test("a click on \"2 more\" folds nothing away, however high the chain is then (Codex, 28 Dec 2026)", function()
	local ns = open(1, { "done", "done", "done", "done", "done" }, { chainRows = "all" })
	T.eq(lines(ns), "1 S1 S2 S3 2 more 2 3 4 5 6")
	T.eq(ns.F.chainFold.row:IsShown(), false, "fixture: low enough")
	ns.F.chainMore[1]:Click()
	T.eq(lines(ns), "1 S1 S2 S3 2 more S4 S5 2 3 4 5 6")
	T.eq(ns.F.chainFold.row:IsShown(), false)
	T.ok(ns.F.chainPlan.steps > ns.Layout.mmBox.map.h, "fixture: higher than the map now")
end)
T.catches("plan(chain, 1, nil, on, nil, {}).total", "plan(chain, 1, nil, on, nil, ns.S.panel.more).total")

T.test("a side quest in your log says when it is ready to turn in, as yours does", function()
	local ns = open(2, { "log" })
	local side = ofTitle(ns, "Side 1").data
	local id
	for q, m in pairs(ns.M.byId) do
		id = id or q ~= ns.S.sel and not m.ready and q or nil
	end
	side.id = id
	local function told(ids)
		ns.OnModel(ids, false)
		WOW.Advance(1)
		return ofTitle(ns, "Side 1").sub:GetText()
	end
	T.eq(told({ [id] = true }), "Do thing 1")
	ns.M.byId[id].ready = true
	T.eq(told({ [id] = "tracked" }), "Do thing 1", "only whether it is tracked: not drawn")
	T.eq(told({ [id] = true }), "Ready to turn in")
	-- learned with the window shut
	for _, ready in ipairs({ true, false }) do
		ns.M.byId[id].ready = ready
		ns.frame:Hide()
		ns.Show()
		WOW.Advance(1)
	end
	T.eq(ofTitle(ns, "Side 1").sub:GetText(), "Do thing 1", "as the window opens")
end)
T.catches("panel = ns.ChainHas(ids) or nil", "panel = nil")
T.catches("if ids[r.id] == true then", "if ids[r.id] then")
T.catches('table.concat(ready, ","), ', "")

T.test("a side quest on the page: the header says what it is and what opens it, its page whether you have it", function()
	local ns = open(2, { "future", "log", "done" })
	local b, F = ns.F.chainBar, ns.F
	local function says()
		return b.word:GetText() .. " | " .. b.next:GetText() .. " " .. b.name:GetText()
	end
	local two = ns.SelectedChain().rows
	two[4].by = two[3]
	ofTitle(ns, "Side 1"):Click()
	T.eq(says(), "Side quest | After " .. ns.SelectedChain().steps[2].title)
	T.eq(T.StateWord(F.pageBlocks.levelState), "Not yet")
	-- under two of which you do one: the one that opens it, or the step when each does
	ofTitle(ns, "Side 1"):Click()
	two[2].choice, two[3].whole = "Choose 1 of 2", false
	ofTitle(ns, "Side 1"):Click()
	T.eq(says(), "Side quest | After " .. two[2].title, "one of the two")
	ofTitle(ns, "Side 1"):Click()
	two[3].whole = true
	ofTitle(ns, "Side 1"):Click()
	T.eq(says(), "Side quest | After step 2", "either")
	two[2].choice = nil
	ofTitle(ns, "Side 2"):Click()
	T.eq(says(), "Side quest | After Side 1", "from one to another: its own")
	T.eq(T.StateWord(F.pageBlocks.levelState), "In your log")
	ofTitle(ns, "Side 3"):Click()
	T.eq(T.StateWord(F.pageBlocks.levelState), "Done")
	ofTitle(ns, "Side 3"):Click()
	T.ok(b.word:GetText():find("^Step 3 of 6"), "let go: yours")
	T.eq(#ns.errors, 0)
end)
T.catches('by and "Side quest" or', "")
T.catches("by.choice and side.whole", "by.choice")
T.catches("tostring(r and r.id),", "tostring(shown),")
T.catches('r.state == "log" and "In your log" or', "")

T.test("a side quest to do again and again (the user, 28 Dec 2026): Questie's word, never done; blue once you can take it, gold in your log", function()
	local function again(more, done, opts)
		local q = { to(2), to(3, after(1)), after(2) }
		for i, x in pairs(more) do
			q[i] = x
		end
		local _, c, ns = list(q, 2, done or { 1 }, opts)
		local t = {}
		for i, x in ipairs(c.rows) do
			t[#t + 1] = x.under and x.id .. " " .. x.state .. " " .. (ns.Logic.AgainNow(x) and "now" or x.again and "later" or "once") or nil
			T.ok(x.under or not x.again, "a step is done once")
		end
		return table.concat(t, ", ")
	end
	local function flagged(q, flags)
		q.specialFlags = flags or 1
		return q
	end
	T.eq(again({ [3] = flagged(after(2)), [4] = flagged(after(1)), [5] = after(1), [6] = flagged(after(1), 3), [7] = flagged(after(1), 2) }),
		"4 future now, 5 future once, 6 future now, 7 future once")
	T.eq(again({ [4] = flagged(after(1)) }, { 1, 4 }), "4 future now", "you did it: again")
	T.eq(again({ [4] = flagged(after(1)) }, nil, { log = { 4 } }), "4 log later")
	T.eq(again({ [4] = flagged(after(2)) , [3] = to(5, after(2)), [5] = after(3), [2] = to(3, after(1)) }), "4 future later", "after yours")
	T.eq(again({ [4] = flagged(needs(1, 9)), [9] = {} }), "4 future later", "another quest first")
	T.eq(again({ [4] = flagged(needs(2)) }), "4 future later", "yours first")
	T.eq(again({ [4] = flagged(with(after(1), { parentQuest = 2 })) }), "4 future now", "a part of yours")
	T.eq(again({ [4] = flagged(with(after(1), { parentQuest = 3 })) }), "4 future later", "a part of one to come")
	T.eq(again({ [4] = flagged(with(after(1), { availableUntilCompleted = 1 })) }, { 1, 4 }), "4 done once", "over for good: done")
	-- what the last step opens
	local _, c = list({ {}, after(1), flagged(after(1)) }, 1)
	T.eq(tostring(c.rows[2].again) .. tostring(c.rows[3].again), "niltrue")

	-- as drawn: Side 1 again and again
	local ns = open(1, { "future", "done" })
	local C = ns.C
	local function look(state, need, free)
		local d = ofTitle(ns, "Side 1").data
		d.again, d.free, d.state, d.need = true, free ~= false, state, need
		ns.Redraw({ chain = true })
		WOW.Advance(1)
		local c, name = bars(ns)[2][1][3], ofTitle(ns, "Side 1").title
		return (like(c, "blue") and "blue" or like(c, "gold") and "gold" or like(c, "black") and "black" or "?") .. " "
			.. (math.abs(name:GetTextColor() - C.rowTitle.again[1]) < 1e-6 and "blue" or "other")
	end
	T.eq(look("future"), "blue blue")
	T.eq(look("log"), "gold other")
	T.eq(look("future", "Needs level 57"), "black blue", "not yet: the name says what it is")
	T.eq(look("future", nil, false), "black blue")
	look("future")
	local note = ns.Logic.StepNote
	T.eq(note(ofTitle(ns, "Side 1").data, 6), "Side quest: repeatable")
	ofTitle(ns, "Side 1"):Click()
	T.eq(T.StateWord(ns.F.pageBlocks.levelState), "Repeatable")
	-- it never holds the fold back, but in your log
	local function left(state)
		local d = ofTitle(ns, "Side 1").data
		d.state = state
		return ns.Logic.ChainParts(ns.SelectedChain().rows, ns.Questie.StepPlaces)[1].left
	end
	T.eq(tostring(left("future")) .. " " .. tostring(left("log")), "false true")
end)
T.catches("type(flags) == \"number\" and flags % 2 == 1 and", "flags == 1 and")
T.catches("type(flags) == \"number\" and flags % 2 == 1 and", "flags and flags > 0 and")
T.catches('and not (r.state == "done" and L.shut(r.id))', "")
T.catches("if L.had(p) ~= 2 then", "if false then")
T.catches('r.state = r.state == "done" and "future" or r.state', "")
T.catches('r.again and r.free and r.state ~= "log" and not r.need', 'r.again and r.free and not r.need')
T.catches('r.again and r.free and r.state ~= "log" and not r.need', 'r.again and r.free and r.state ~= "log"')
T.catches("		opens[i] = r.id\n\t\tmarkAgain(r, L)", "		opens[i] = r.id")
T.catches('(not r.again or r.state == "log")', "not r.again")
T.catches('and (not r.again or r.state == "log")', "")
T.catches('r.again and r.state ~= "log" and "again" or STATE', "STATE")
T.catches('Logic.AgainNow(r) and "Side quest: repeatable" or', "")
T.catches('again and "Repeatable" or', "")
T.catches("			if not L.met(id, p) then\n\t\t\t\treturn false", "			if false then\n\t\t\t\treturn false")
T.catches("return not any[1]\n", "return true\n")
