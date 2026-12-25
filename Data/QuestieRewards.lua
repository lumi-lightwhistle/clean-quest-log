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

-- The items quest `id` rewards: { items = { { itemID, name, texture, quality } }, choose, nChoice, guess } or nil while
-- unknown. A final details entry knows choices from the rest; the database index can't, so with more than one item it
-- guesses ("one or more of"). Logic.GiveSplit reads it.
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
	local ids = Q.ItemsFor(id)
	if not ids then
		return nil
	end
	local out = {}
	for _, item in ipairs(ids) do
		local name, quality, icon = ns.ItemInfo(item)
		out[#out + 1] = { itemID = item, name = name, texture = icon, quality = quality }
	end
	return { items = out, choose = false, nChoice = 0, guess = #out > 1 }
end
