-- Clean Quest Log: the Questie bridge's rewards: reputation (reputationReward) and items (LibQuestieDB.Item
-- questRewards, turned round into quest -> items by an index built a slice per frame). Extends ns.Questie.
local _, ns = ...
local Q = ns.Questie

local function get(entity, id, name)
	local ok, v = pcall(entity.Get, id, name)
	if ok then
		return v
	end
	return nil
end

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

----------------------------------------
-- Rewards: reputation, and the quest -> items index
----------------------------------------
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

-- The quest -> items index: state nil, "building", "ready" or "none" (no public item API). Built within BUDGET ms a
-- frame (SLICE IDs without a clock) by a driver frame shown only while it works.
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

-- The items quest qid rewards (maybe empty) once the index is built; nil while it builds or with no item API.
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
		index.state = "none"
		return nil
	end
	index.state = "building"
	local driver = index.driver or CreateFrame("Frame")
	index.driver = driver
	driver:SetScript("OnUpdate", function(self)
		if indexStep() then
			self:Hide()
			self:SetScript("OnUpdate", nil)
			if ns.Snapshot.Shown() then -- closed mid-build: the next show draws it
				ns.RenderTray()
			end
		end
	end)
	driver:Show()
	return nil
end

function Q.ResetItems()
	if index.state ~= "building" then
		index.state, index.ids, index.map = nil, nil, {}
	end
end

function Q.ItemsState()
	return index.state
end

----------------------------------------
-- The selection panel's items (UI/Drawer/Panel/Tray.lua)
----------------------------------------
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

local waiting = {}
local function want(id)
	if waiting[id] or not (Item and Item.CreateFromItemID) then
		return
	end
	waiting[id] = true
	local ok, item = pcall(Item.CreateFromItemID, Item, id)
	if ok and item and item.ContinueOnItemLoad then
		item:ContinueOnItemLoad(function()
			if ns.Snapshot.Shown() then
				ns.RenderTray()
			end
		end)
	end
end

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

function Q.RepOf(id)
	return Q.Rewards(id).rep
end

function Q.QuestRewards(id)
	local e = ns.Snapshot.Details.Get(id)
	return { money = e and e.money or 0, choose = copyItems(e and e.choices, id),
		fixed = copyItems(e and e.rewards, id), rep = Q.RepOf(id) }
end
