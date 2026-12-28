-- Clean Quest Log: what a quest gives in the game's own words, any quest's, in your log or not (docs/decisions/quest-rewards.md). What the game lists
-- is so; what it doesn't proves nothing: it leaves out choices, some or all, as a rule those of a quest it has on disk from an earlier session
-- (docs/agents/quirks/quests.md). So what it says now is filled up from its older words: what it said before on this computer (kept in the
-- settings), and our own list, from its server (Data/QuestChoices.lua).
local _, ns = ...
local Logic = ns.Logic

----------------------------------------
-- A list: { { id, count }, ... }, the choices first, n: how many those are, whole: they are sure to be all (our list's alone). As text:
-- "3:71,72,73x5,74"
----------------------------------------
local function toText(list)
	local t = {}
	for i, it in ipairs(list) do
		t[i] = it.id .. (it.count ~= 1 and "x" .. it.count or "")
	end
	return list.n .. ":" .. table.concat(t, ",")
end

local function fromText(text)
	local out = {}
	for id, count in text:gmatch("[:,](%d+)x?(%d*)") do
		out[#out + 1] = { id = tonumber(id), count = tonumber(count) or 1 }
	end
	out.n = math.min(tonumber(text:match("^%d+")) or 0, #out)
	return out
end

-- What the game says now, nil while it says nothing of the quest. unsure: of some it hasn't the name, so how many isn't known either (it says 1).
local function ask(id)
	local out = {}
	local function read(n, getter)
		for i = 1, ns.Public(n) or 0 do
			local name, _, count, _, _, item = getter(i, id)
			local named = (ns.Public(name) or "") ~= ""
			out[#out + 1] = item and { id = item, count = count or 1, unsure = not named or nil } or nil
		end
	end
	read(GetNumQuestLogChoices(id, true), GetQuestLogChoiceInfo)
	out.n = #out
	read(GetNumQuestLogRewards(id), GetQuestLogRewardInfo)
	return (#out > 0 or HaveQuestRewardData(id)) and out or nil
end

-- What the game says now, filled up from an older word (either may be nil): the choices it leaves out, and how many of what it isn't sure of; and
-- whether that adds to the older one, or puts it right. Where the two can't both be so, now counts alone: one of its choices given to all, or a
-- choice missing on an older list that is whole. What everyone gets is always listed.
function Logic.WholeGives(now, older)
	if not (now and older) then
		return now or older, now ~= nil
	end
	local at, out, new = {}, { n = older.n, whole = older.whole }, false
	for i, it in ipairs(older) do
		at[it.id] = i
		out[i] = i <= older.n and it or nil
	end
	for i, it in ipairs(now) do
		local place, choice = at[it.id], i <= now.n
		if place and (place <= older.n) ~= choice or choice and not place and older.whole then
			return now, true
		end
		it = it.unsure and place and older[place] or it
		new = new or choice and not place or place ~= nil and older[place].count ~= it.count
		if choice and not place then
			out.n = out.n + 1
			table.insert(out, out.n, it)
		else
			out[choice and place or #out + 1] = it
		end
	end
	return out, new
end

----------------------------------------
-- What quest id gives
----------------------------------------
local function ours(id)
	local _, at = ns.QUEST_CHOICES:find(" " .. id .. "=", 1, true)
	local list = at and fromText(ns.QUEST_CHOICES:match("^%S+", at + 1)) or nil
	if list then
		list.whole = true
	end
	return list
end

local function kept(id)
	local text = ns.KeptGives(id)
	return text and fromText(text) or nil
end

local function sure(list)
	for _, it in ipairs(list) do
		if it.unsure then
			return false
		end
	end
	return true
end

-- Its list. What no older word says is kept for the next session, once it is sure.
local function hear(id)
	local now, older = ask(id), Logic.WholeGives(kept(id), ours(id))
	local list, new = Logic.WholeGives(now, older)
	if now and new and (now.n > 0 or older) and sure(list) then
		ns.KeepGives(id, toText(list))
	end
	return list
end

-- What it gives (a list, above), or nil while nobody can say. Whole or not: another word may have more choices then. One that isn't sure
-- is asked for, once, and heard again each time: its items may get their names at any moment.
local known = {} -- [id] = { list, unsure }
local function take(id)
	local list = hear(id)
	known[id] = { list, unsure = list ~= nil and not sure(list) }
	return known[id]
end
function ns.GivesOf(id)
	local was = known[id]
	local k = was and not was.unsure and was or take(id)
	if k.unsure and not was then
		ns.AskQuest(id) -- (its names come: Data/QuestData.lua)
	end
	return k[1]
end

-- Whether what is shown of a quest given here has become another since this was last asked: its data came.
local news = false
function ns.GivesNews()
	local was = news
	news = false
	return was
end

-- Each word on it, for /cql check <questID>.
function ns.GivesReport(id)
	local function say(list)
		return list and toText(list) or "nothing"
	end
	local ids = ns.Questie.ItemsFor(id)
	return ("quest %d gives: the game now %s, kept %s, our list %s, Questie %s; so %s"):format(id, say(ask(id)), say(kept(id)), say(ours(id)),
		ids and table.concat(ids, ",") or "not known", say(ns.GivesOf(id)))
end

----------------------------------------
-- Listening: a quest's data are on disk at the next start, whoever asked for them, so its choices are kept when they come
----------------------------------------
ns.OnQuestData(function(id)
	local was = known[id]
	if was or (ns.Public(GetNumQuestLogChoices(id, true)) or 0) > 0 then -- (else it is nothing to us: another add-on may ask for thousands)
		local list, before = take(id)[1], was and was[1]
		if was and list and toText(list) ~= (before and toText(before) or "0:") then
			news = true
			ns.DataChanged("gold")
		end
	end
end)

-- Accepting a quest brings back the choices of all that are in your log (docs/agents/quirks/quests.md).
ns.On("QUEST_ACCEPTED", function()
	wipe(known)
	for i = 1, C_QuestLog.GetNumQuestLogEntries() do
		local q = C_QuestLog.GetInfo(i)
		if q and not q.isHeader then
			if take(q.questID).unsure then
				ns.AwaitQuest(q.questID) -- (no event says when their names come)
			end
		end
	end
	ns.DataChanged("given")
end)
