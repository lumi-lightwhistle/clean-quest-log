-- Clean Quest Log: the chains made from Questie's quests (Data/ChainRules.lua): kept, asked whether they still hold, dropped; and what
-- happens as Questie becomes ready.
local _, ns = ...
local Logic, Q = ns.Logic, ns.Questie

----------------------------------------
-- What a chain is made from
----------------------------------------
Q.accessor = {
	quest = Q.Quest,
	place = Q.Place,
	zoneName = Q.ZoneName,
	xp = Q.QuestXP,
	had = function(id)
		return C_QuestLog.IsOnQuest(id) and 2 or C_QuestLog.IsQuestFlaggedCompleted(id) and 1 or nil
	end,
}

function Q.FactionMask()
	return Logic.FACTION_MASK[UnitFactionGroup("player") or ""]
end

----------------------------------------
-- The chains, kept
----------------------------------------
-- Kept till the log's quests or your level are others (Data/SnapshotLive.lua). A read that failed stays FAILED till the next Q.Reset or
-- Q.Recheck.
local chainCache, FAILED = {}, {}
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
	chainCache[id] = not ok and FAILED or res or false
	return ok and res or nil
end

-- Whether quest id is on a chain (the list's mark): kept until Questie becomes ready, never filled before.
local hasCache = {}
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
-- and id's own, asked for once more, tells it for every step. If they don't they go: true. A read that failed is tried again.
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
	for _, r in ipairs(c.rows) do
		if r.id == id and r.xp == Q.QuestXP(id) then
			return false
		end
	end
	Q.Reset()
	return true
end

-- The chains dropped; all: whatever was read from Questie too.
function Q.Reset(all)
	wipe(chainCache)
	if all then
		wipe(hasCache)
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
