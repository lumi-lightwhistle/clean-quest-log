-- Clean Quest Log: what else the quests of a chain's list open, pure (the user's pick "E1", 28 Dec 2026: docs/decisions/chain.md): the side
-- quests, each under the step that opens it. All of it Questie's word: one it puts right moves by itself. Data/ChainRules.lua makes their rows.
local _, ns = ...
local Logic = ns.Logic
local ids = Logic.Ids
local ipairs, pairs = ipairs, pairs

local LIMIT = 150 -- side quests, at most

----------------------------------------
-- Those there are
----------------------------------------
-- What quest id leads to, its parts too: those that can be done or were.
local function each(id, L, fn)
	L.ahead(id, fn)
	for _, x in ipairs(L.parts(id)) do
		if not L.never(x) then
			fn(x)
		end
	end
end

-- Every quest those of `list` lead to, by any road, each once, nearest first: goes on from those whose fn(id) is true.
local function walk(list, L, fn)
	local queue, seen, at = {}, {}, 1
	for i, id in ipairs(list) do
		queue[i], seen[id] = id, true
	end
	while queue[at] do
		each(queue[at], L, function(id)
			if not seen[id] and #queue < #list + LIMIT then
				seen[id] = true
				queue[#queue + 1] = fn(id) and id or nil
			end
		end)
		at = at + 1
	end
end

-- Those there are, one of each quest's versions: { [id] = the one that stands for it }. Those of `list` stand for themselves; else the one
-- in your log, then the one you did, then the nearest. What only a version not shown leads to isn't there.
local function found(list, L)
	local out, named = {}, {}
	local function take(id, itself)
		local name = L.rec(id).name or id
		named[name] = named[name] or {}
		for _, x in ipairs(itself and {} or named[name]) do
			out[id] = out[id] or L.twins(x, id) and x or nil
		end
		if not out[id] then
			table.insert(named[name], id)
			out[id] = id
		end
		return out[id] == id
	end
	for _, id in ipairs(list) do
		take(id, true)
	end
	local yours = { {}, {} }
	walk(list, L, function(id)
		table.insert(yours[L.had(id)] or {}, id)
		return true
	end)
	for i = 2, 1, -1 do
		for _, id in ipairs(yours[i]) do
			take(id)
		end
	end
	walk(list, L, take)
	return out
end

----------------------------------------
-- Where each stands
----------------------------------------
-- steps: the chain's, each { id, ... } (those of which you do one are one step); opens: what the last one opens, listed already. Returns
-- { [step] = { { id, by (the quest that opens it), whole (each of a step you choose from opens it) }, ... } }: every other quest it leads to, once, under the first step after which nothing listed
-- is still in its way, those a side quest opens after it. What comes after one of `opens` isn't there: the list ends before that.
function Logic.ChainSides(steps, opens, L)
	local list = {}
	for _, step in ipairs(steps) do
		for _, id in ipairs(step) do
			list[#list + 1] = id
		end
	end
	for _, id in ipairs(opens) do
		list[#list + 1] = id
	end
	local stands = found(list, L)
	local placed, out = {}, {}
	local side = {}
	for id, x in pairs(stands) do
		side[id] = id == x
	end
	for _, id in ipairs(list) do
		side[id] = false
	end
	-- Whether what it asks for stands above, done or not (its place is the same before and after); what isn't on the list its row says
	-- (Data/ChainRules.lua). One in the place of the one it asks for is above for it, if it is as good.
	local function ready(id)
		for _, p in ipairs(L.all(id)) do
			local x = stands[p]
			for _, rival in ipairs(x and {} or ids(L.rec(p).exclusiveTo)) do
				x = x or L.fills(id, p, rival) and stands[rival]
			end
			if x and not (placed[x] and (L.fills(id, p, x) or L.met(id, p))) then
				return false
			end
		end
		local waits = false
		for _, p in ipairs(L.any(id)) do
			local x, did = stands[p], L.had(p) == 1
			if placed[x or 0] and (x == p or did) or did and not x then
				return true
			end
			waits = waits or x ~= nil
		end
		return not waits
	end
	local function opened(by, id) -- by quest `by` itself
		local is = false
		each(by, L, function(x)
			is = is or x == id
		end)
		return is
	end
	local function whole(step, id)
		for _, x in ipairs(step) do
			if not opened(x, id) then
				return false
			end
		end
		return true
	end
	for i, step in ipairs(steps) do
		local queue, under, at = {}, {}, 1
		for k, id in ipairs(step) do
			queue[k], placed[id] = id, true
		end
		while queue[at] do
			local by = queue[at]
			local function add(id)
				if side[id] and not placed[id] and ready(id) then -- (one not ready is asked again after what it waits for)
					placed[id], queue[#queue + 1], under[#under + 1] = true, id, { id = id, by = by, whole = whole(step, id) }
				end
			end
			each(by, L, add)
			at = at + 1
		end
		out[i] = under
	end
	return out
end
