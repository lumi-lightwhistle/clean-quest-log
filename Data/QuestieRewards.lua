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

-- What quest `id` gives, for its own page and the chain's panel alike: the game's word (Data/QuestGives.lua) and, unless that is our list's, what
-- Questie has besides. The game always lists what everyone gets, so those are choices it left out, or items a quest gives another way (by the
-- server's records, 28 Dec 2026). Beside choices the game lists: choices. Two or more: choices of 599 quests of 614; likely, not sure. One
-- alone hardly ever is: a guess where Questie has more than the game, else an old row. So is all of Questie's before the game has the quest's
-- data. A list as ns.GivesOf's (guess, likely: how many are to choose from isn't known), nil while nobody knows; and whether Questie may
-- still have more.
function Q.GivesOf(id)
	local game = ns.GivesOf(id)
	if game and game.whole then
		return game, false
	end
	local ids = Q.ItemsFor(id)
	if not ids then
		return game, Q.ItemsPending()
	end
	local out, more, listed = { n = game and game.n or 0 }, {}, {}
	for i, it in ipairs(game or {}) do
		out[i], listed[it.id] = it, true
	end
	for _, item in ipairs(ids) do
		more[#more + 1] = not listed[item] and { id = item, count = 1 } or nil
	end
	local choices = game and out.n + #more > 1
	if game and not choices and #ids <= #game then
		more = {}
	end
	for _, it in ipairs(more) do
		out.n = out.n + (choices and 1 or 0)
		table.insert(out, choices and out.n or #out + 1, it)
	end
	out.guess = #more > 0 and not choices and #out > 1
	out.likely = #more > 0 and choices and game.n == 0
	return out, false
end

-- The items quest `id` rewards: { items = { { itemID, name, texture, quality } }, choose, nChoice, guess } or nil while
-- unknown (a guess: "One or more of 3"). Logic.GiveSplit reads it.
local function shown(items, n, guess)
	return { items = items, choose = n > 0, nChoice = n, guess = guess or false }
end
function Q.PanelItems(id)
	local made = Q.MadeStep(id)
	if made then
		return made.gives
	end
	local e = ns.Snapshot.Details.Get(id)
	if e and e.final and not (e.again or e.stray) then
		local items = copyItems(e.choices, id)
		for _, it in ipairs(copyItems(e.rewards, id)) do
			items[#items + 1] = it
		end
		return shown(items, e.likely and 0 or #e.choices, e.likely)
	end
	local gives, waits = Q.GivesOf(id)
	if waits or not gives then
		return nil
	end
	local out = {}
	for i, it in ipairs(gives) do
		local name, quality, icon = ns.ItemInfo(it.id)
		out[i] = { itemID = it.id, name = name, texture = icon, quality = quality, count = it.count }
	end
	return shown(out, gives.likely and 0 or gives.n, gives.guess or gives.likely)
end
