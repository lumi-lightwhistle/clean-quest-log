-- Clean Quest Log: the Questie bridge's rewards (the chain pane's tray, build 2; the selection panel since the design
-- round's P3): reputation from a quest's reputationReward, and the items a quest rewards from QuestieDB's public item
-- entity (LibQuestieDB.Item, its questRewards field) turned round into quest -> items by an index built a slice per
-- frame; the panel's items from the log's details first. Extends ns.Questie (Data/Questie.lua).
local _, ns = ...
local Q = ns.Questie -- created in Data/Questie.lua

local function get(entity, id, name)
	local ok, v = pcall(entity.Get, id, name)
	if ok then
		return v
	end
	return nil
end

-- QuestieDB's public item entity, when the bridge reads the public API (Q.Source() == "public"), or nil.
local function itemEntity()
	if Q.Source() ~= "public" then
		return nil
	end
	local lib = rawget(_G, "LibQuestieDB")
	local items = type(lib) == "table" and lib.Item
	if type(items) == "table" and type(items.Get) == "function" and type(items.GetAllIds) == "function" then
		return items
	end
	return nil
end

------------------------------------------------------------------------------------------------------------------------
-- Rewards (the tray, build 2): reputation from the quest's reputationReward; items from QuestieDB's item -> quests
-- field (questRewards), turned round into quest -> items by an index built a slice per frame
------------------------------------------------------------------------------------------------------------------------
local function factionName(id)
	local get = rawget(_G, "GetFactionInfoByID")
	if type(get) == "function" then
		local ok, name = pcall(get, id)
		if ok and type(name) == "string" and name ~= "" then
			return name
		end
	end
	local rep = rawget(_G, "C_Reputation")
	if type(rep) == "table" and type(rep.GetFactionDataByID) == "function" then
		local ok, data = pcall(rep.GetFactionDataByID, id)
		if ok and type(data) == "table" and type(data.name) == "string" and data.name ~= "" then
			return data.name
		end
	end
	return "Faction " .. id
end

-- A quest's rewards the database knows: { rep = { { id, amount, name } } } (the quest record is cached; items are
-- Q.ItemsFor's, not cached here, since the index may still be building).
function Q.Rewards(id)
	local r = id and Q.Quest(id)
	local out = {}
	local rep = r and r.reputationReward
	if type(rep) == "table" then
		for _, e in ipairs(rep) do
			if type(e) == "table" and type(e[1]) == "number" and type(e[2]) == "number" and e[2] ~= 0 then
				out[#out + 1] = { id = e[1], amount = e[2], name = factionName(e[1]) }
			end
		end
	end
	return { rep = out }
end

-- The quest -> items index: state nil (not started), "building", "ready" or "none" (no public item API: the internal
-- fallback has no item list). Each frame works through item IDs until BUDGET ms (debugprofilestop), or SLICE IDs
-- when the client has no clock; the driver frame is shown only while it works (a hidden frame gets no OnUpdate).
local BUDGET, SLICE, EMPTY = 2, 300, {}
local index = { map = {} }

local function indexStep()
	local items = itemEntity()
	if not items then
		index.state = "none"
		return true
	end
	if not index.ids then
		local ok, ids = pcall(items.GetAllIds)
		if not ok or type(ids) ~= "table" then
			index.state = "none"
			return true
		end
		index.ids, index.i = ids, 0
	end
	local clock = rawget(_G, "debugprofilestop")
	local t0 = type(clock) == "function" and clock() or nil
	local ids, n, done = index.ids, #index.ids, 0
	while index.i < n do
		index.i = index.i + 1
		local item = ids[index.i]
		local qs = get(items, item, "questRewards")
		if type(qs) == "table" then
			for _, q in ipairs(qs) do
				local list = index.map[q]
				if not list then
					list = {}
					index.map[q] = list
				end
				list[#list + 1] = item
			end
		end
		done = done + 1
		if t0 then
			if done % 50 == 0 and clock() - t0 >= BUDGET then
				break
			end
		elseif done >= SLICE then
			break
		end
	end
	if index.i >= n then
		index.state, index.ids = "ready", nil
		return true
	end
	return false
end

-- The items the database says quest qid rewards (a list, maybe empty) once the index is built; nil while it builds
-- (the first call starts it; ns.RenderTray runs when it is done) or when there is no item API.
function Q.ItemsFor(qid)
	if index.state == "ready" then
		return index.map[qid] or EMPTY
	elseif index.state == "building" or index.state == "none" then
		return nil
	end
	if not Q.Ready() then
		return nil
	end
	if not itemEntity() then
		index.state = "none" -- no public item entity: no driver frame, no index
		return nil
	end
	index.state = "building"
	local driver = index.driver or CreateFrame("Frame")
	index.driver = driver
	driver:SetScript("OnUpdate", function(self)
		if indexStep() then
			self:Hide()
			self:SetScript("OnUpdate", nil)
			if ns.RenderTray then
				ns.RenderTray()
			end
		end
	end)
	driver:Show()
	return nil
end

-- Drop the index (Questie became ready, Q.Reset(true)) unless it is being built.
function Q.ResetItems()
	if index.state ~= "building" then
		index.state, index.ids, index.map = nil, nil, {}
	end
end

-- The index's state, for /cql check and the tests: nil, "building", "ready" or "none".
function Q.ItemsState()
	return index.state
end

------------------------------------------------------------------------------------------------------------------------
-- The selection panel's items (UI/Drawer/Tray.lua): the chain's last step's, from its final details when the log has
-- read them, else from the database's index; the selected quest's own from its details
------------------------------------------------------------------------------------------------------------------------
-- An item's name, quality and icon as far as the client knows them (the name is nil until the item is loaded).
local function itemInfo(id)
	local name, quality, icon
	local get = rawget(_G, "GetItemInfo") or (C_Item and C_Item.GetItemInfo)
	if type(get) == "function" then
		local ok, n, _, q, _, _, _, _, _, _, ic = pcall(get, id)
		if ok then
			name, quality, icon = n, q, ic
		end
	end
	if not icon and C_Item and type(C_Item.GetItemIconByID) == "function" then
		local ok, ic = pcall(C_Item.GetItemIconByID, id)
		if ok then
			icon = ic
		end
	end
	return name, quality, icon
end

-- Asks the client to load an item once; the panel is drawn again when it arrives.
local waiting = {}
local function want(id)
	if waiting[id] or not (Item and Item.CreateFromItemID) then
		return
	end
	waiting[id] = true
	local ok, item = pcall(Item.CreateFromItemID, Item, id)
	if ok and item and item.ContinueOnItemLoad then
		item:ContinueOnItemLoad(function()
			ns.RenderTray()
		end)
	end
end

-- A details entry's items as the panel keeps them (the quest log's kind and index for the game's own tooltip).
local function copyItems(list, questID)
	local out = {}
	for _, it in ipairs(list or {}) do
		out[#out + 1] = { itemID = it.itemID, name = it.name, texture = it.texture, quality = it.quality,
			count = it.count, kind = it.kind, index = it.index, questID = questID }
	end
	return out
end

-- The items quest `id` rewards (Logic.ChainRewards' itemsOf): { items = { { itemID, name, texture, quality } },
-- choose, nChoice, guess } or nil while unknown. A final details entry (the quest is in the log and was read) knows:
-- its choices first (choose, nChoice of them), then what it gives besides. Otherwise the database's quest -> items
-- index, which can't tell a choice from a reward: guess with more than one item ("one or more of": the user, 13 Dec
-- 2026; Jail Break! gives one of two blades and Ward of the Elements besides). Logic.GiveSplit reads it.
function Q.PanelItems(id)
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
		local name, quality, icon = itemInfo(item)
		if not name then
			want(item)
		end
		out[#out + 1] = { itemID = item, name = name, texture = icon, quality = quality }
	end
	return { items = out, choose = false, nChoice = 0, guess = #out > 1 }
end

-- Quest id's reputation (Logic.ChainRewards' repOf).
function Q.RepOf(id)
	return Q.Rewards(id).rep
end

-- Quest id's own rewards (in the log): its details' money, choices and fixed items; Questie's reputation.
function Q.QuestRewards(id)
	local e = ns.Snapshot.Details.Get(id)
	return { money = e and e.money or 0, choose = copyItems(e and e.choices, id),
		fixed = copyItems(e and e.rewards, id), rep = Q.RepOf(id) }
end
