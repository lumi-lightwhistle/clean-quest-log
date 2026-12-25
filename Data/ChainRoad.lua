-- Clean Quest Log: which quests a chain's list has, pure: the quests you did that led to yours, and what comes next (the user, 25 Dec 2026:
-- docs/decisions/chain.md); and their order. Data/ChainRules.lua makes the rows.
local _, ns = ...
local Logic = ns.Logic
local ids, max = Logic.Ids, math.max
local ipairs, pairs, next = ipairs, pairs, next

local LIMIT = 150 -- quests walked each way, at most

----------------------------------------
-- What leads to what
----------------------------------------
-- rec(id): db.quest(id) once per id; {} when it has none.
local function recReader(db)
	local recs = {}
	return function(id)
		local r = recs[id]
		if r == nil then
			r = db.quest(id) or false
			recs[id] = r
		end
		return r or {}
	end
end

local function has(list, id)
	for _, x in ipairs(list) do
		if x == id then
			return true
		end
	end
	return false
end
Logic.Has = has

-- The links of the quests that count for you, as qid's list needs them, each asked once: the other faction's are none (mask), nor
-- another class's (class; never qid itself).
function Logic.ChainLinks(qid, db, mask, class)
	local rec, L = recReader(db), {}
	local function ok(id)
		local r = rec(id)
		return id == qid or next(r) ~= nil and Logic.FactionOK(r, mask) and Logic.ClassOK(r, class)
	end
	local function once(find)
		local kept = {}
		return function(id)
			local out = kept[id]
			if not out then
				out = {}
				find(id, function(x)
					if x ~= id and ok(x) and not has(out, x) then
						out[#out + 1] = x
					end
				end)
				kept[id] = out
			end
			return out
		end
	end
	local function each(list, add)
		for _, x in ipairs(list or {}) do
			add(x)
		end
	end
	L.rec = rec
	-- had(id): 1 done, 2 in your log, else false.
	local kept = {}
	function L.had(id)
		if kept[id] == nil then
			kept[id] = db.had and db.had(id) or false
		end
		return kept[id]
	end
	-- A quest's parts (The Green Hills of Stranglethorn's chapters): they come before it, whatever it comes after before them.
	L.parts = once(function(id, add)
		each(ids(rec(id).childQuests), add)
	end)
	-- What it asks for itself: every one of `all`, any one of `any`.
	local function asks(field)
		return once(function(id, add)
			each(ids(rec(id)[field]), add)
		end)
	end
	L.all, L.any = asks("preQuestGroup"), asks("preQuestSingle")
	-- The quests that lead to it.
	L.before = once(function(id, add)
		local function own(q)
			each(L.all(q), add)
			each(L.any(q), add)
			each(db.before and db.before(q), add)
		end
		own(id)
		each(L.parts(id), add)
		each(ids(rec(id).parentQuest), own)
	end)
	-- What it leads to: the next one it names, what it is a part of. lone: when it says neither, those that ask for it: the next when it is
	-- one.
	L.after = once(function(id, add)
		each(ids(rec(id).nextQuestInChain), add)
		each(ids(rec(id).parentQuest), add)
	end)
	L.lone = once(function(id, add)
		for _, n in ipairs(db.after and db.after(id) or {}) do
			if ok(n) then
				add(n)
				each(L.parts(n), add)
			end
		end
	end)
	return L
end

----------------------------------------
-- The quests on the list, and their order
----------------------------------------
-- Quest qid's list (the user, 25 Dec 2026: docs/decisions/chain.md): the quests you did that led to it, and those still to come: what
-- it leads to, and what that still needs. Every other branch is left out, and one you can no longer do (Questie's "only one of
-- these"). done, ahead: { id, ... }; nil when both are empty.
function Logic.ChainRoad(qid, L)
	local had = L.had
	local done, ahead, seen, taken = {}, {}, { [qid] = true }, { qid }
	local queue, at = { qid }, 1
	while at <= #queue and #queue < LIMIT do
		for _, p in ipairs(L.before(queue[at])) do
			if not seen[p] then
				seen[p], queue[#queue + 1] = true, p
				if had(p) == 1 then
					done[#done + 1], taken[#taken + 1] = p, p
				end
			end
		end
		at = at + 1
	end
	local function locked(id)
		for _, x in ipairs(ids(L.rec(id).exclusiveTo)) do
			if x == qid or had(x) then
				return true
			end
		end
		for _, x in ipairs(taken) do
			if has(ids(L.rec(x).exclusiveTo), id) then
				return true
			end
		end
		return false
	end
	local on = { [qid] = true }
	for _, id in ipairs(done) do
		on[id] = true
	end
	queue, at = { qid }, 1
	local function take(id)
		if not on[id] and #queue < LIMIT and not locked(id) then
			on[id], queue[#queue + 1] = true, id
			local to = had(id) == 1 and done or ahead
			to[#to + 1] = id
		end
	end
	while queue[at] do -- what it leads to
		local nxt = L.after(queue[at])
		if not nxt[1] and not L.lone(queue[at])[2] then
			nxt = L.lone(queue[at])
		end
		for _, n in ipairs(nxt) do
			take(n)
		end
		at = at + 1
	end
	at = 1
	while queue[at] do -- what those need; of yours, its parts; of one you did, what you did
		local id = queue[at]
		local all = had(id) ~= 1
		local function need(list)
			for _, p in ipairs(list) do
				if all or had(p) == 1 then
					take(p)
				end
			end
		end
		need(L.parts(id))
		if id ~= qid then
			need(L.all(id))
			local one -- (any one of them will do)
			for _, p in ipairs(L.any(id)) do
				if on[p] or had(p) == 1 then
					one = p
					break
				end
				one = one or not locked(p) and p or nil
			end
			need({ one })
		end
		at = at + 1
	end
	return (done[1] or ahead[1]) and done, ahead
end

-- stepOf(id): the longest way to quest id through the list's (lists: { { id, ... }, ... }), by what either names of the other.
function Logic.ChainSteps(lists, L)
	local on, step = {}, {} -- on[id]: the quests before it
	for _, list in ipairs(lists) do
		for _, id in ipairs(list) do
			on[id] = { L.before(id) }
		end
	end
	for id in pairs(on) do
		for _, n in ipairs(L.after(id)) do
			if on[n] then
				on[n][#on[n] + 1] = { id }
			end
		end
	end
	local function stepOf(id)
		if not step[id] then
			step[id] = 1 -- (a loop's: it stops here)
			local n = 0
			for _, list in ipairs(on[id]) do
				for _, p in ipairs(list) do
					n = on[p] and max(n, stepOf(p)) or n
				end
			end
			step[id] = n + 1
		end
		return step[id]
	end
	return stepOf
end
