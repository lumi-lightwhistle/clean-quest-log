-- Clean Quest Log: when the game has all of a quest's data. Its QUEST_DATA_LOAD_RESULT comes before the quest's items do, and till those are in it
-- lists none of its choices and one of each thing it gives (docs/agents/quirks/quests.md). So nothing else here goes by that event, but by this.
local _, ns = ...

----------------------------------------
-- Asking, and who wants to hear of it
----------------------------------------
-- Asks the game for quest id's data.
function ns.AskQuest(id)
	C_QuestLog.RequestLoadQuestByID(id)
end

local heard = {}
-- fn(id) each time quest id's data are in, whoever asked for them; or won't be: there is no such quest.
function ns.OnQuestData(fn)
	heard[#heard + 1] = fn
end

local function tell(id)
	for _, fn in ipairs(heard) do
		ns.Try("questdata", fn, id)
	end
end

----------------------------------------
-- Waiting for its items
----------------------------------------
local FRAMES = 2 -- the choices are there a frame after the items (28 Dec 2026: 125 quests); one more to be sure
local LONGEST = 3 -- seconds from the event: a quest whose items never all come counts as in by then
local coming = {} -- [id] = { ends: when it counts as in, frames: for how many its items have been }
local without = {} -- [id] = true: in, though the game doesn't say that it has the data (there, below)

-- Whether the game has all of quest id's items, so what it lists is right: each has its name (it lets go of those unused after a while; till then
-- and from then on it says one of each). A few quests' choices (96414) come from elsewhere: it lists them, but never says it has the data.
local function there(id)
	local function named(n, getter)
		for i = 1, n do
			if (ns.Public((getter(i, id))) or "") == "" then -- (asking for it brings it)
				return false
			end
		end
		return true
	end
	local n = ns.Public(GetNumQuestLogChoices(id, true)) or 0
	return (n > 0 or HaveQuestRewardData(id)) and named(n, GetQuestLogChoiceInfo)
		and named(ns.Public(GetNumQuestLogRewards(id)) or 0, GetQuestLogRewardInfo)
end

-- Whether they are in: what the game lists of it before may be a part.
function ns.QuestIn(id)
	return not coming[id] and (HaveQuestRewardData(id) or without[id] or false)
end

local each = ns.EachFrame("questdata", function()
	local now, all = GetTime(), {}
	for id, c in pairs(coming) do
		c.frames = there(id) and c.frames + 1 or 0
		without[id] = c.frames >= FRAMES and not HaveQuestRewardData(id) or nil
		all[#all + 1] = (c.frames >= FRAMES or now >= c.ends) and id or nil
	end
	for _, id in ipairs(all) do
		coming[id] = nil
	end
	for _, id in ipairs(all) do -- (after them: it may ask for others)
		tell(id)
	end
	return next(coming) ~= nil
end)

-- Tells once quest id's items are in: its data are, or the game lists more of it than it did.
function ns.AwaitQuest(id)
	coming[id] = coming[id] or { ends = GetTime() + LONGEST, frames = 0 }
	each:Go()
end

ns.On("QUEST_DATA_LOAD_RESULT", function(_, id, found)
	if found == false then
		coming[id] = nil
		tell(id)
		return
	end
	ns.AwaitQuest(id)
end)
