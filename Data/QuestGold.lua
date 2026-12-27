-- Clean Quest Log: the money a quest pays, any quest's, in the log or not (round 77, 24 Dec 2026,
-- docs/decisions/quest-gold.md). The game says 0 until it holds the quest's data (docs/agents/quirks/quests.md): a chain's are
-- asked for together, and what shows them is drawn once, when the last is in (ns.DataChanged "gold").
local _, ns = ...
local Logic = ns.Logic

local WAIT = 3 -- seconds: a quest without an answer by then counts as paying nothing (an answer still puts it right)
local gold = { known = {}, asked = {} } -- asked[id]: "wait", or "late" past WAIT

----------------------------------------
-- A quest's
----------------------------------------
-- Reads it from the game: kept once it is sure (more than 0, or its data is there). Returns whether it is.
local function read(id)
	local n = ns.Public(GetQuestLogRewardMoney(id))
	if n and (n > 0 or HaveQuestRewardData(id)) then
		gold.known[id] = n
		return true
	end
	return false
end

-- What quest id pays, in copper; nil while the game hasn't said. One asked for is read again when it answers, not here. A step
-- of the settings' example says its own (Data/ExampleChain.lua).
function ns.GoldOf(id)
	local made = ns.Questie.MadeStep(id)
	if made then
		return made.gold
	end
	local how = gold.asked[id]
	if gold.known[id] or not how and read(id) then
		return gold.known[id]
	end
	return how == "late" and 0 or nil
end

----------------------------------------
-- A chain's
----------------------------------------
-- Asks the game for the quests in ids; those it hasn't said by WAIT count as paying nothing.
local function ask(ids)
	ns.After(WAIT, "gold", function()
		local late = false
		for _, id in ipairs(ids) do
			if gold.asked[id] == "wait" and not gold.known[id] then
				gold.asked[id], late = "late", true
				read(id)
			end
		end
		if late then
			ns.DataChanged("gold")
		end
	end)
	for _, id in ipairs(ids) do
		gold.asked[id] = "wait"
		C_QuestLog.RequestLoadQuestByID(id)
	end
end

-- What the chain pays: { all, left } (Logic.GoldSums), or nil while one of its quests is waited for. Those it opens are asked for
-- with them, for their own pages; no part of the sum, they aren't waited for.
function ns.ChainGold(chain)
	local new, waits = {}, false
	for _, r in ipairs(chain.rows) do
		if not ns.GoldOf(r.id) then
			waits = waits or not r.fork
			if not gold.asked[r.id] then
				new[#new + 1] = r.id
			end
		end
	end
	if #new > 0 then
		ask(new)
	end
	return not waits and Logic.GoldSums(chain, ns.GoldOf) or nil
end

ns.On("QUEST_DATA_LOAD_RESULT", function(_, id)
	if gold.asked[id] and not gold.known[id] and read(id) then
		ns.DataChanged("gold")
	end
end)

-- What a quest pays can change with your level: all of it asked again.
ns.On("PLAYER_LEVEL_UP", function()
	wipe(gold.known)
	wipe(gold.asked)
end)
