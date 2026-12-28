-- Clean Quest Log: the Questie bridge's rewards: reputation (reputationReward) and items (QuestieDB's Item questRewards,
-- turned round into quest -> items).
-- Extends ns.Questie.
local _, ns = ...
local Q = ns.Questie

----------------------------------------
-- Rewards: reputation, and the quest -> items index
----------------------------------------
-- The factions quest id's reward counts with: { { id, amount, name }, ... }.
function Q.RepOf(id)
	local made = Q.MadeStep(id)
	if made then
		return made.rep
	end
	local r = id and Q.Quest(id)
	local out, rep = {}, r and r.reputationReward
	for _, e in ipairs(type(rep) == "table" and rep or {}) do
		if type(e) == "table" and type(e[1]) == "number" and type(e[2]) == "number" and e[2] ~= 0 then
			local name, real = ns.Faction(e[1])
			if real then
				out[#out + 1] = { id = e[1], amount = e[2], name = name }
			end
		end
	end
	return out
end

-- The quest -> items index (Data/QuestieIndex.lua): Questie has it the other way round, by item. Reading its 24,000 items costs 138 ms
-- and leaves a row of each in QuestieDB till the next /reload (about 10 MB).
local items = Q.NewIndex({ name = "item index", kind = "Item", save = "questItems",
	read = function(get, item, add)
		local qs = get(item, "questRewards")
		for _, q in ipairs(type(qs) == "table" and qs or {}) do
			add(q, item)
		end
	end,
	told = function()
		ns.DataChanged("index")
	end })

-- The items quest qid rewards (maybe empty) once the index is there; nil while it builds or with no item API.
Q.ItemsFor = items.For

-- Whether Q.ItemsFor, nil now, may still answer: the index building, or Questie loading.
Q.ItemsPending = items.Pending

Q.ItemsState = items.State -- for /cql check

----------------------------------------
-- What the chain panel shows of a quest's items: its foot and its Rewards view (UI/Drawer/Panel/)
----------------------------------------
local function copyItems(list, questID)
	local out = {}
	for _, it in ipairs(list or {}) do
		out[#out + 1] = { itemID = it.itemID, name = it.name, texture = it.texture, quality = it.quality,
			count = it.count, kind = it.kind, index = it.index, questID = questID }
	end
	return out
end

-- What the game says now: { { id, count }, ... }, the choices first, n: how many those are.
local function ask(id)
	local out = {}
	local function read(n, getter)
		for i = 1, ns.Public(n) or 0 do
			local _, _, count, _, _, item = getter(i, id)
			out[#out + 1] = item and { id = item, count = count or 1 } or nil
		end
	end
	read(GetNumQuestLogChoices(id, true), GetQuestLogChoiceInfo)
	out.n = #out
	read(GetNumQuestLogRewards(id), GetQuestLogRewardInfo)
	return out
end

-- Such a list as kept in the settings, and back: "2:71x1,72x5,74x1".
local function toText(list)
	local t = {}
	for i, it in ipairs(list) do
		t[i] = it.id .. "x" .. it.count
	end
	return list.n .. ":" .. table.concat(t, ",")
end
local function fromText(text)
	local out = { n = tonumber(text:match("^%d+")) or 0 }
	for id, count in text:gmatch("(%d+)x(%d+)") do
		out[#out + 1] = { id = tonumber(id), count = tonumber(count) }
	end
	return out
end

-- The items the game itself says quest `id` gives, in your log or not, when they are more than Questie's; and Questie's (nil: not known). The
-- game's data come with the gold (Data/QuestGold.lua). The choices of a quest it has on disk from an earlier session it leaves out (docs/agents/quirks/quests.md; one
-- in your log: till you accept a quest): the longest list it gave is kept in the settings, and stands in then.
local said = {}
function Q.GivesOf(id)
	local ids = Q.ItemsFor(id)
	local have = ids and #ids or 0
	if said[id] == nil then
		local text = ns.KeptGives(id)
		local kept, now = text and fromText(text), HaveQuestRewardData(id) and ask(id)
		if kept and not (now and #now >= #kept) then
			now = kept
		elseif now and now.n > 0 and #now > have and not (ids == nil and Q.ItemsPending()) then
			ns.KeepGives(id, toText(now))
		end
		said[id] = now or false
	end
	local game = said[id]
	return game and #game > have and game or nil, ids
end
ns.On("QUEST_DATA_LOAD_RESULT", function(_, id)
	said[id] = nil
end)
ns.On("QUEST_ACCEPTED", function()
	if next(said) ~= nil then
		wipe(said)
		ns.DataChanged("given")
	end
end)

-- The items quest `id` rewards: { items = { { itemID, name, texture, quality } }, choose, nChoice, guess } or nil while
-- unknown. A final details entry knows choices from the rest; the database index can't, so with more than one item it
-- guesses ("one or more of"). Of a quest Questie has fewer items for than the game (none for hundreds of the new ones), the game's: never
-- when it has fewer, as it can leave out choices (docs/agents/quirks/quests.md). Logic.GiveSplit reads it.
function Q.PanelItems(id)
	local made = Q.MadeStep(id)
	if made then
		return made.gives
	end
	local e = ns.Snapshot.Details.Get(id)
	if e and e.final then
		local items = copyItems(e.choices, id)
		for _, it in ipairs(copyItems(e.rewards, id)) do
			items[#items + 1] = it
		end
		return { items = items, choose = #e.choices > 0, nChoice = #e.choices }
	end
	local game, ids = Q.GivesOf(id)
	if not ids then
		return nil
	end
	local out = {}
	for i, it in ipairs(game or ids) do
		local item = game and it.id or it
		local name, quality, icon = ns.ItemInfo(item)
		out[i] = { itemID = item, name = name, texture = icon, quality = quality, count = game and it.count }
	end
	local n = game and game.n or 0
	return { items = out, choose = n > 0, nChoice = n, guess = not game and #out > 1 }
end
