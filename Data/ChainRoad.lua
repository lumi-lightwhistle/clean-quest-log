-- Clean Quest Log: which quests a chain's list has, pure: the quests you did that led to yours, and what comes next (the user, 25 Dec 2026:
-- docs/decisions/chain.md); and their order. Data/ChainRules.lua makes the rows.
local _, ns = ...
local Logic = ns.Logic
local ids, max = Logic.Ids, math.max
local ipairs, pairs, next = ipairs, pairs, next

local LIMIT = 150 -- quests walked each way, at most
local AHEAD = 60 -- quests looked through for where a split's roads meet, on each
local TRIES = 9 -- times a split's roads may meet in another split (quests that name each other in a ring would never end)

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
-- another class's (class; never qid itself), nor one that isn't in the game (db.hidden; you have done it: it is).
function Logic.ChainLinks(qid, db, mask, class)
	local rec, L = recReader(db), {}
	local function ok(id)
		local r = rec(id)
		return id == qid or next(r) ~= nil and Logic.FactionOK(r, mask) and Logic.ClassOK(r, class)
			and not (db.hidden and db.hidden(id) and not L.had(id))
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
	-- What it asks for itself: every one of `all` (the one it opens during too), any one of `any`.
	L.all = once(function(id, add)
		each(ids(rec(id).preQuestGroup), add)
		each(ids(rec(id).availableStartingWith), add)
	end)
	L.any = once(function(id, add)
		each(ids(rec(id).preQuestSingle), add)
	end)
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
	-- What it leads to: the next one it names (or is there to send you to), what it is a part of. askers: when it says neither, those that
	-- ask for it.
	L.after = once(function(id, add)
		each(ids(rec(id).nextQuestInChain), add)
		each(ids(rec(id).breadcrumbForQuestId), add)
		each(ids(rec(id).parentQuest), add)
	end)
	L.askers = once(function(id, add)
		each(db.after and db.after(id), add)
	end)
	local function shuts(a, b) -- a done or in your log: b can't be had
		return has(ids(rec(b).exclusiveTo), a)
	end
	-- Whether you can no longer do it: Questie's "only one of these", said by the one shut out.
	function L.locked(id)
		for _, x in ipairs(ids(rec(id).exclusiveTo)) do
			if x == qid or L.had(x) then
				return true
			end
		end
		return false
	end
	-- Two versions of one quest, from two givers: one name, and you do one of them, or it is one you can do again and again (the Argent
	-- Dawn's scourgestones, at three camps).
	function L.twins(a, b)
		local x, y = rec(a), rec(b)
		local again = x.specialFlags == 1 and y.specialFlags == 1 and x.questLevel == y.questLevel
		return x.name ~= nil and x.name == y.name and (again or shuts(a, b) or shuts(b, a))
	end
	-- Whether you do only one of these quests, several: "choice" when each shuts out every other, "settled" when a quest that one needs
	-- shuts out the other (you chose before); else false.
	local function against(a, b)
		if shuts(a, b) or shuts(b, a) then
			return "choice"
		end
		for _, p in ipairs(L.all(b)) do
			if shuts(p, a) then
				return "settled"
			end
		end
		return false
	end
	function L.oneOf(list)
		local all = #list > 1 and "choice"
		for i = 2, #list do
			for k = 1, i - 1 do
				local is = against(list[k], list[i])
				all = is == "choice" and all or is and all and is
			end
		end
		return all
	end
	return L
end

----------------------------------------
-- The quests on the list, and their order
----------------------------------------
-- Whether quest n comes after one of `list` too: that one must be done before it, itself or for what it needs.
local function later(n, list, L)
	local seen, queue, at = { [n] = true }, { n }, 1
	while queue[at] and at < LIMIT do
		local any = L.any(queue[at])
		for _, need in ipairs({ L.all(queue[at]), any[2] and {} or any }) do
			for _, p in ipairs(need) do
				if not seen[p] and L.had(p) ~= 1 then
					if has(list, p) then
						return true
					end
					seen[p], queue[#queue + 1] = true, p
				end
			end
		end
		at = at + 1
	end
	return false
end

-- Where quest id leads: what it says itself; else the quests that ask for it and can still be had, one of each quest's versions (with none
-- of those, the one you did), without those that come after another of them.
local function leads(id, L)
	local nxt = L.after(id)
	if nxt[1] then
		return nxt
	end
	local open, did = {}, {}
	for _, n in ipairs(L.askers(id)) do
		if L.had(n) == 1 then
			did[#did + 1] = n
		elseif not L.locked(n) then
			local twin = false
			for _, o in ipairs(open) do
				twin = twin or L.twins(o, n)
			end
			open[#open + 1] = not twin and n or nil
		end
	end
	local first = {}
	for _, n in ipairs(open) do
		first[#first + 1] = not later(n, open, L) and n or nil
	end
	return first[1] and first or open[1] and open or not did[2] and did or {}
end

-- What all of `list` lead to.
local function shared(list, L)
	local out = {}
	for _, n in ipairs(leads(list[1], L)) do
		local all = true
		for i = 2, #list do
			all = all and has(leads(list[i], L), n)
		end
		out[#out + 1] = all and n or nil
	end
	return out
end

-- The quests from `first` on, by any road: { id, ... }, nearest first, and how many on each is, by its ID.
local function onward(first, L)
	local queue, far, at = { first }, { [first] = 0 }, 1
	while queue[at] and #queue < AHEAD do
		for _, list in ipairs({ L.after(queue[at]), L.askers(queue[at]) }) do
			for _, n in ipairs(list) do
				if not far[n] and L.had(n) ~= 1 and not L.locked(n) then
					queue[#queue + 1], far[n] = n, far[queue[at]] + 1
				end
			end
		end
		at = at + 1
	end
	return queue, far
end

-- Where the roads of a split meet again (the user, 28 Dec 2026: The Staff of the Mountain needs three of them): the nearest quest that needs
-- what no one of the roads leads to alone, with any other that needs the very same. None when they never do.
local function meeting(split, L)
	local roads, best, out, wants = {}, nil, {}, {}
	for i, first in ipairs(split) do
		local queue, far = onward(first, L)
		roads[i] = { queue = queue, far = far }
	end
	local seen = {}
	for _, road in ipairs(roads) do
		for _, id in ipairs(road.queue) do
			local needs, on, alone = {}, 0, false
			for _, p in ipairs(not seen[id] and L.all(id) or {}) do
				local near
				for _, r in ipairs(roads) do
					near = r.far[p] and math.min(near or r.far[p], r.far[p]) or near
				end
				if near then
					needs[#needs + 1], on = p, max(on, near)
				end
			end
			seen[id] = true
			for _, r in ipairs(roads) do
				local every = true
				for _, p in ipairs(needs) do
					every = every and r.far[p] ~= nil
				end
				alone = alone or every
			end
			if not alone and (not best or on < best) then
				best, out, wants = on, { id }, needs
			elseif not alone and on == best and #needs == #wants then
				local same = true
				for _, p in ipairs(needs) do
					same = same and has(wants, p)
				end
				out[#out + 1] = same and id or nil
			end
		end
	end
	return out
end

-- Quest qid's list (the user, 25 Dec 2026: docs/decisions/chain.md): the quests you did that led to it, and those still to come: what
-- it leads to, and what that still needs. Every other branch is left out, and one you can no longer do. Several at once with nothing to
-- say which is next: a step when you do only one of them; else on from where their roads meet; where they never do the list ends, and they are
-- what it opens (the user, 27 and 28 Dec 2026).
-- done, ahead, opens: { id, ... }; nil when all are empty.
function Logic.ChainRoad(qid, L)
	local had = L.had
	local done, ahead, opens, seen = {}, {}, {}, { [qid] = true }
	local queue, at = { qid }, 1
	while at <= #queue and #queue < LIMIT do
		for _, p in ipairs(L.before(queue[at])) do
			if not seen[p] then
				seen[p], queue[#queue + 1] = true, p
				if had(p) == 1 then
					done[#done + 1] = p
				end
			end
		end
		at = at + 1
	end
	local on = { [qid] = true }
	for _, id in ipairs(done) do
		on[id] = true
	end
	queue = { qid }
	local function take(id)
		if not on[id] and #queue < LIMIT and not L.locked(id) then
			on[id], queue[#queue + 1] = true, id
			local to = had(id) == 1 and done or ahead
			to[#to + 1] = id
			return true
		end
	end
	local road, i = { qid }, 1
	while road[i] do -- what it leads to
		local nxt = leads(road[i], L)
		local several = nxt[2] and not L.after(road[i])[1]
		local tries = 0
		while several and not L.oneOf(nxt) do
			local meet = meeting(nxt, L)
			tries = tries + 1
			if not meet[1] or tries > TRIES then
				opens, nxt, several = i == #road and nxt or opens, {}, false
				break
			end
			nxt, several = meet, meet[2] ~= nil
		end
		local new = {}
		for _, n in ipairs(nxt) do
			new[#new + 1] = take(n) and n or nil
		end
		for _, n in ipairs(several and new[1] and shared(new, L) or new) do
			if not several or take(n) then
				road[#road + 1] = n
			end
		end
		i = i + 1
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
				one = one or not L.locked(p) and p or nil
			end
			need({ one })
		end
		at = at + 1
	end
	local rest = {}
	for _, id in ipairs(opens) do
		rest[#rest + 1] = not on[id] and id or nil
	end
	return (done[1] or ahead[1] or rest[1]) and done, ahead, rest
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
