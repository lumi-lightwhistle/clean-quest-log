-- Clean Quest Log: the money a quest pays, any quest's, in the log or not (round 77, 24 Dec 2026,
-- docs/decisions/quest-gold.md). The game says 0 until it holds the quest's data (docs/agents/quirks.md): a chain's are
-- asked for together, and what shows them is drawn once, when the last is in (ns.DataChanged "gold").
local _, ns = ...
local Logic = ns.Logic

local WAIT = 3 -- seconds: a quest without an answer by then counts as paying nothing (an answer still puts it right)
local gold = { known = {}, asked = {}, came = {}, seen = 0 } -- asked[id]: "wait", or "late" past WAIT; seen: how many answers

----------------------------------------
-- A quest's
----------------------------------------
local function loaded(id)
	local have = rawget(_G, "HaveQuestRewardData")
	if type(have) ~= "function" then
		return gold.came[id] or false
	end
	local ok, v = pcall(have, id)
	return ok and v and true or false
end

-- Reads it from the game: kept once it is sure (more than 0, or its data is there). Returns whether it is.
local function read(id)
	local n = ns.Public(GetQuestLogRewardMoney(id))
	if n and (n > 0 or loaded(id)) then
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

-- How many answers have come: a show after one draws the panel again (UI/Drawer/Chain/ChainRender.lua).
function ns.GoldSeen()
	return gold.seen
end

local function came()
	gold.seen = gold.seen + 1
	ns.DataChanged("gold")
end

----------------------------------------
-- A chain's
----------------------------------------
-- Asks the game for the quests in ids; those it hasn't said by WAIT count as paying nothing.
local function ask(ids)
	C_Timer.After(WAIT, function()
		local late = false
		for _, id in ipairs(ids) do
			if gold.asked[id] == "wait" and not gold.known[id] then
				gold.asked[id], late = "late", true
				read(id)
			end
		end
		if late then
			came()
		end
	end)
	for _, id in ipairs(ids) do
		gold.asked[id] = "wait"
		pcall(C_QuestLog.RequestLoadQuestByID, id)
	end
end

-- What the chain pays: { all, left } (Logic.GoldSums), or nil while one of its quests is waited for.
function ns.ChainGold(chain)
	local new, waits = {}, false
	for _, r in ipairs(chain.rows) do
		if not ns.GoldOf(r.id) then
			waits = true
			if not gold.asked[r.id] then
				new[#new + 1] = r.id
			end
		end
	end
	if #new > 0 and C_QuestLog.RequestLoadQuestByID then
		ask(new)
	end
	return not waits and Logic.GoldSums(chain, ns.GoldOf) or nil
end

ns.On("QUEST_DATA_LOAD_RESULT", function(_, id, success)
	if gold.asked[id] and not gold.known[id] then
		gold.came[id] = success or nil
		if read(id) then
			came()
		end
	end
end)

-- What a quest pays can change with your level: all of it asked again.
ns.On("PLAYER_LEVEL_UP", function()
	wipe(gold.known)
	wipe(gold.asked)
	wipe(gold.came)
end)
