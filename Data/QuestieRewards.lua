-- Clean Quest Log: the Questie bridge's rewards: reputation (reputationReward) and items (QuestieDB's Item questRewards,
-- turned round into quest -> items by an index built a slice per frame, once for each build of QuestieDB).
-- Extends ns.Questie.
local _, ns = ...
local Q = ns.Questie

local get = Q.Get

-- QuestieDB's item reader (with GetAllIds), or nil.
local function itemEntity()
	local lib = Q.Lib()
	local items = lib and lib.Item
	if type(items) == "table" and type(items.Get) == "function" and type(items.GetAllIds) == "function" then
		return items
	end
	return nil
end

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

-- The quest -> items index, one line of text, ";quest:item,item;" for each quest, read as it is asked for. Questie has it
-- the other way round, by item. Reading its 24,000 items costs 138 ms and leaves a row of each in QuestieDB till the next
-- /reload (about 10 MB), so they are read once for each build of QuestieDB, and the text kept (ns.SaveQuestItems).
-- index: state (nil, "building", "ready" or "none": no public item API); text; lists, the quests read so far; while it
-- builds: ids, i, and gives, the text of each quest. Built within BUDGET ms a frame.
local BUDGET = 2
local index = { lists = {} }

-- The build of QuestieDB the index is made from; nil when it doesn't say: then none is kept.
local function made()
	local version = Q.Toc("QuestieDB", "Version")
	return version and version .. " " .. (Q.Toc("QuestieDB", "X-BUILD-COMMIT") or "")
end

local function indexStep()
	local items = itemEntity()
	if not items then
		index.state = "none"
		return true
	end
	if not index.ids then
		local ok, ids = ns.CallOut("Questie", items.GetAllIds)
		if not ok or type(ids) ~= "table" then
			index.state = "none"
			return true
		end
		index.ids, index.i, index.gives = ids, 0, {}
	end
	local ids, gives, n, t0 = index.ids, index.gives, #index.ids, debugprofilestop()
	while index.i < n do
		index.i = index.i + 1
		local item = ids[index.i]
		local qs = get(items, item, "questRewards")
		if type(qs) == "table" then
			for _, q in ipairs(qs) do
				gives[q] = gives[q] and gives[q] .. "," .. item or tostring(item)
			end
		end
		if index.i % 50 == 0 and debugprofilestop() - t0 >= BUDGET then
			break
		end
	end
	if index.i < n then
		return false
	end
	local out = {}
	for q, list in pairs(gives) do
		out[#out + 1] = q .. ":" .. list
	end
	index.state, index.text, index.ids, index.gives = "ready", ";" .. table.concat(out, ";") .. ";", nil, nil
	ns.SaveQuestItems(made(), index.text)
	return true
end

local building = ns.EachFrame("item index", function()
	if not indexStep() then
		return true
	end
	ns.DataChanged("index")
end, function() -- after an error (ST1): no index, as with no item API (one built kept: the draw failed)
	if index.state == "building" then
		index.state, index.ids = "none", nil
		ns.DataChanged("index")
	end
end)

-- The kept index, when this QuestieDB made it; else it is built.
local function start()
	local kept, now = ns.db.questItems, made()
	if kept and kept.made == now then
		index.state, index.text = "ready", kept.text
		return
	end
	index.state = "building"
	building:Go()
end

-- The items quest qid rewards (maybe empty) once the index is there; nil while it builds or with no item API.
function Q.ItemsFor(qid)
	if index.state == nil and Q.Ready() then
		if itemEntity() then
			start()
		else
			index.state = "none"
		end
	end
	if index.state ~= "ready" then
		return nil
	end
	local list = index.lists[qid]
	if not list then
		list = {}
		local _, at = index.text:find(";" .. qid .. ":", 1, true)
		for item in (at and index.text:match("^[%d,]+", at + 1) or ""):gmatch("%d+") do
			list[#list + 1] = tonumber(item)
		end
		index.lists[qid] = list
	end
	return list
end

-- Whether Q.ItemsFor, nil now, may still answer: the index building, or Questie loading.
function Q.ItemsPending()
	return index.state == "building" or index.state == nil and Q.Loaded() and not Q.Ready()
end

function Q.ResetItems()
	if index.state ~= "building" then
		index.state, index.text, index.ids, index.lists = nil, nil, nil, {}
	end
end

function Q.ItemsState() -- for /cql check
	return index.state
end

----------------------------------------
-- The selection panel's items (UI/Drawer/Panel/Tray.lua)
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
