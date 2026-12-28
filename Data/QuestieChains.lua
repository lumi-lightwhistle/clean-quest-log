-- Clean Quest Log: the chains made from Questie's quests (Data/ChainRules.lua): kept, asked whether they still hold, dropped; and what
-- happens as Questie becomes ready.
local _, ns = ...
local Logic, Q = ns.Logic, ns.Questie

----------------------------------------
-- What a chain is made from
----------------------------------------
-- What a quest doesn't say of itself, by the quests that name it: under its ID those that ask for it, or for one in whose
-- place it is as good, and that it doesn't name as its next;
-- under "b" and its ID those it comes next after and doesn't ask for.
local links = Q.NewIndex({ name = "quest links", kind = "Quest", save = "questLinks", rev = " 3",
	read = function(get, id, add)
		local ids = Logic.Ids
		local function asks(q)
			return ids(get(q, "availableStartingWith"), ids(get(q, "preQuestGroup"), ids(get(q, "preQuestSingle"))))
		end
		local function asker(p)
			if p ~= id and ids(get(p, "nextQuestInChain"))[1] ~= id then
				add(p, id)
			end
		end
		for _, p in ipairs(asks(id)) do
			asker(p)
		end
		local group = get(id, "preQuestGroup")
		for _, p in ipairs(ids(group)) do
			for _, x in ipairs(Logic.ThatVery(group, p) and {} or ids(get(p, "exclusiveTo"))) do
				asker(x)
			end
		end
		local nxt = ids(get(id, "breadcrumbForQuestId"), ids(get(id, "nextQuestInChain")))[1]
		for _, p in ipairs(nxt and asks(nxt) or {}) do
			nxt = p ~= id and nxt or nil
		end
		if nxt then
			add("b" .. nxt, id)
		end
	end,
	told = function()
		Q.Reset()
		ns.DataChanged("questie")
	end })
Q.LinksState = links.State -- for /cql check

Q.accessor = {
	quest = Q.Quest,
	place = Q.Place,
	zoneName = Q.ZoneName,
	xp = Q.QuestXP,
	had = function(id)
		return C_QuestLog.IsOnQuest(id) and 2 or C_QuestLog.IsQuestFlaggedCompleted(id) and 1 or nil
	end,
	after = links.For,
	before = function(id)
		return links.For("b" .. id)
	end,
	-- Questie's word that it isn't in this version of the game; one of a world event's is, when its time comes.
	hidden = function(id)
		local fix, event = Q.Module("QuestieCorrections"), Q.Module("QuestieEvent")
		if not (fix and type(fix.hiddenQuests) == "table" and fix.hiddenQuests[id] == true) then
			return false
		end
		local ok, is = ns.CallOut("Questie", event and event.IsEventQuest or type, id)
		return not (ok and is == true)
	end,
}

-- Your race as Questie has it (its bit goes by no rule: the Skyborne's), else your side's races.
function Q.FactionMask()
	local lib = Q.Lib()
	local of = lib and type(lib.Enum) == "table" and lib.Enum.raceMaskById
	local mine = type(of) == "table" and of[select(3, UnitRace("player")) or 0]
	return type(mine) == "number" and mine or Logic.FACTION_MASK[UnitFactionGroup("player") or ""]
end

----------------------------------------
-- The chains, kept
----------------------------------------
-- Kept till the log's quests or your level are others (Data/SnapshotLive.lua). A read that failed stays FAILED till the next Q.Reset or
-- Q.Recheck.
local chainCache, hasCache, FAILED = {}, {}, {}
-- fn (one of Logic's) of quest id, for your side and class; an error is kept, not only "no chain".
local function read(fn, id)
	return ns.Try("chain", fn, id, Q.accessor, Q.FactionMask(), (select(3, UnitClass("player"))))
end

function Q.Chain(id)
	local c = id and chainCache[id]
	if c == FAILED then
		return nil
	elseif c ~= nil or not (id and Q.Ready()) then
		return c or nil
	end
	local ok, res = read(Logic.Chain, id)
	Q.AddNeeds(ok and res)
	chainCache[id] = not ok and FAILED or res or false
	return ok and res or nil
end

-- Whether quest id is on a chain (the list's mark): kept as long as the chains, never filled before Questie is ready.
function Q.HasChain(id)
	local h = hasCache[id]
	if h == nil then
		if not (id and Q.Ready()) then return false end
		local ok, is = read(Logic.IsChain, id) -- (one that failed is asked again)
		h = ok and is or false
		if ok then
			hasCache[id] = h
		end
	end
	return h
end

-- Whether the chains still hold as quest id's is about to be shown: a step's XP follows your buffs (Questie leaves them out in a fight),
-- and id's own, asked for once more, tells it for every step; what its quests still need, your skills and standings. If they don't they go: true. A read that failed is tried again.
function Q.Recheck(id)
	for k, c in pairs(chainCache) do
		if c == FAILED then
			chainCache[k] = nil
		end
	end
	local c = id and chainCache[id]
	if not c or ns.InCombat() then
		return false
	end
	local same = not Q.AddNeeds(c)
	for _, r in ipairs(c.rows) do
		if r.id == id and r.xp == Q.QuestXP(id) and same then
			return false
		end
	end
	Q.Reset()
	return true
end

-- The chains dropped; all: whatever was read from Questie too.
function Q.Reset(all)
	wipe(chainCache)
	wipe(hasCache)
	if all then
		Q.Forget()
	end
end

-- Questie is ready (asked for at login, App/Boot.lua): what was read before is dropped, the log read again (a quest's XP may be
-- Questie's), and whoever shows any of it told (App/Lifecycle.lua).
function Q.BecameReady()
	Q.Reset(true)
	ns.Snapshot.Request()
	ns.DataChanged("questie")
end
