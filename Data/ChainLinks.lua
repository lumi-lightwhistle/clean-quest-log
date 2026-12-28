-- Clean Quest Log: what leads to what among Questie's quests, for one player and one quest of theirs, pure: what a chain's list
-- (Data/ChainRoad.lua) and its side quests (Data/ChainSides.lua) are found by, and whether a quest can still be done.
local _, ns = ...
local Logic = ns.Logic
local ids = Logic.Ids
local ipairs, next, type = ipairs, next, type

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
	local function shuts(a, b) -- a done or in your log: b can't be had
		return has(ids(rec(b).exclusiveTo), a)
	end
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
	-- ask for it, or for one in whose place it is as good.
	L.after = once(function(id, add)
		each(ids(rec(id).nextQuestInChain), add)
		each(ids(rec(id).breadcrumbForQuestId), add)
		each(ids(rec(id).parentQuest), add)
	end)
	L.askers = once(function(id, add)
		each(db.after and db.after(id), add)
	end)
	-- Every quest it leads to that can be done or was. One it names itself comes even when what that asks for can't be: in the game it does
	-- (Lightforge Ingots names Blessed Arm, which asks for the other Ingots).
	function L.ahead(id, fn)
		for _, x in ipairs(L.after(id)) do
			if not L.locked(x) then
				fn(x)
			end
		end
		for _, x in ipairs(L.askers(id)) do
			if not L.never(x) then
				fn(x)
			end
		end
	end
	-- Whether nothing it asks for is still to do; a part of another: only while that one is in your log.
	function L.free(id)
		for _, p in ipairs(ids(rec(id).parentQuest)) do
			if L.had(p) ~= 2 then
				return false
			end
		end
		for _, p in ipairs(L.all(id)) do
			if not L.met(id, p) then
				return false
			end
		end
		local any = L.any(id)
		for _, p in ipairs(any) do
			if L.had(p) == 1 then
				return true
			end
		end
		return not any[1]
	end
	-- Whether you can no longer do it, as Questie has it (QuestieDB.IsDoable): of "only one of these" (said by the one shut out), what comes
	-- next and what it is there to send you to, one is yours or done; what it is a part of, or what it is there until, is done.
	function L.locked(id)
		return not L.had(id) and L.shut(id)
	end
	-- The same whether you did it or not: for one to do again and again.
	function L.shut(id)
		local r = rec(id)
		for _, x in ipairs(ids(r.breadcrumbForQuestId, ids(r.nextQuestInChain, ids(r.exclusiveTo)))) do
			if x == qid or L.had(x) then
				return true
			end
		end
		for _, x in ipairs(ids(r.availableUntilCompleted, ids(r.parentQuest))) do
			if L.had(x) == 1 then
				return true
			end
		end
		return false
	end
	-- Whether x is as good as p, one of L.all(id), as Questie has it (IsPreQuestGroupFulfilled): it, or one that shuts it out (not of those
	-- with a minus: "this very one").
	function L.fills(id, p, x)
		return x == p or shuts(x, p) and not Logic.ThatVery(rec(id).preQuestGroup, p)
	end
	-- Whether what quest id asks of p is done: p, or one as good; p in your log is enough when id opens during it.
	-- soon: one as good that is in your log is enough too.
	function L.met(id, p, soon)
		local r = rec(id)
		if L.had(p) == 1 or L.had(p) and has(ids(r.availableStartingWith), p) then
			return true
		end
		for _, x in ipairs(ids(rec(p).exclusiveTo)) do
			if (L.had(x) == 1 or soon and L.had(x)) and L.fills(id, p, x) then
				return true
			end
		end
		return false
	end
	-- Whether you can never do it: no longer (locked), or because of what it asks for: one that isn't for you or can't be done, or none of
	-- several that can. Never qid itself: its chain is asked for.
	local never = { [qid] = false }
	function L.never(id)
		if never[id] == nil then
			never[id] = false -- (two that ask for each other)
			local r = rec(id)
			local out = L.locked(id)
			for _, p in ipairs(L.had(id) and {} or ids(r.preQuestGroup, ids(r.availableStartingWith))) do
				out = out or not L.met(id, p, true) and (not ok(p) or L.never(p))
			end
			local any = L.had(id) and {} or ids(r.preQuestSingle)
			local way = not any[1]
			for _, p in ipairs(any) do
				way = way or L.had(p) == 1 or ok(p) and not L.never(p)
			end
			never[id] = out or not way
		end
		return never[id]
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
