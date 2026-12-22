-- Clean Quest Log: the selected quest's details as the page shows them, kept by quest, with the re-read events.
local _, ns = ...
local Snap = ns.Snapshot

----------------------------------------
-- A read is final (kept) or provisional (shown, never kept). Final needs confirmed reward data
-- (HaveQuestRewardData, else QUEST_DATA_LOAD_RESULT), the choices checked against Questie's items (addMissing), every
-- item named with an icon, and the quest selected.
-- Every page opening reads afresh, as the game's own log does: the game may since list choices it had left out
-- (docs/agents/quirks.md). The other reads are on data events; log rebuilds never re-read.
----------------------------------------
local D = { cache = {}, last = {}, requested = {}, loaded = {}, opening = 0 }
Snap.Details = D

local function confirmed(id)
	local have = rawget(_G, "HaveQuestRewardData")
	if type(have) == "function" then
		local ok, v = pcall(have, id)
		return ok and v and true or false
	end
	return D.loaded[id] and true or false
end

local function itemList(count, getter, kind, id)
	local out, named = {}, true
	for i = 1, count or 0 do
		local name, texture, num, quality, usable, itemID = getter(i, id)
		if not itemID and GetQuestLogItemLink then
			local link = GetQuestLogItemLink(kind, i)
			itemID = link and tonumber(link:match("item:(%d+)"))
		end
		if not name or name == "" or not texture then
			named = false
		end
		out[#out + 1] = { name = name, texture = texture, count = num or 1, quality = quality, usable = usable,
			itemID = itemID, kind = kind, index = i }
	end
	return out, named
end

-- Whether the character can use an item, as the game's own reward flag says it (right only once the item is loaded).
local function canUse(itemID)
	local info = rawget(_G, "C_PlayerInfo")
	if type(info) ~= "table" or type(info.CanUseItem) ~= "function" then
		return nil
	end
	local ok, v = pcall(info.CanUseItem, itemID)
	if ok then
		return v and true or false
	end
	return nil
end

-- The choices the game left out, added to read e; false while one has no name yet. This client lists a quest's
-- choices while the interface loads, without the items it holds no data for then: none, or 2 of 4, until a
-- quest is accepted, with HaveQuestRewardData true (docs/agents/quirks.md). It always lists the fixed rewards, so
-- what Questie has and the game's lists don't is a choice. One alone, the game listing none, is Questie's stale row
-- far more often than a choice: left out. e.unchecked: Questie can't say yet (D.Recheck reads again).
local function addMissing(e)
	local Q = ns.Questie
	local ids = Q.ItemsFor(e.id)
	e.unchecked = not ids and Q.ItemsPending() or nil
	local listed, missing, named = {}, {}, true
	for _, list in ipairs({ e.choices, e.rewards }) do
		for _, it in ipairs(list) do
			if not it.itemID then
				return true -- can't be compared
			end
			listed[it.itemID] = true
		end
	end
	for _, itemID in ipairs(ids or {}) do
		if not listed[itemID] then
			missing[#missing + 1] = itemID
		end
	end
	if #e.choices + #missing < 2 then
		return true
	end
	for _, itemID in ipairs(missing) do
		local name, quality, icon = Q.ItemInfo(itemID)
		named = named and name ~= nil and icon ~= nil
		e.choices[#e.choices + 1] = { name = name, texture = icon, count = 1, quality = quality,
			usable = name and canUse(itemID), itemID = itemID, kind = "choice" } -- no index: the item's own tooltip
	end
	return named
end

local function read(id)
	local e = { id = id, choices = {}, rewards = {}, money = 0 }
	if ns.InCombat() then
		e.combat = true
		return e
	end
	local idx = C_QuestLog.GetLogIndexForQuestID and C_QuestLog.GetLogIndexForQuestID(id)
	local namedC, namedR, namedM = true, true, true
	local ok = Snap.WithSelected(id, function()
		local desc, obj = GetQuestLogQuestText(idx)
		e.desc, e.obj = desc, obj
		e.choices, namedC = itemList(GetNumQuestLogChoices(id, true), GetQuestLogChoiceInfo, "choice", id)
		e.rewards, namedR = itemList(GetNumQuestLogRewards(id), GetQuestLogRewardInfo, "reward", id)
		e.money = ns.Public(GetQuestLogRewardMoney(id)) or 0
		namedM = addMissing(e)
	end)
	e.selected = ok
	e.named = namedC and namedR and namedM
	e.confirmed = confirmed(id)
	e.final = ok and e.named and e.confirmed and e.desc ~= nil and not e.unchecked
	return e
end

-- Whether item itemID can change read e: an incomplete read retries on any item; a read waiting only on reward data
-- (QUEST_DATA_LOAD_RESULT brings that) on none; otherwise only one of its unnamed items (or one with no ID).
local function waitsFor(e, itemID)
	if not (e and e.selected and e.desc ~= nil) then
		return true
	end
	if e.named then
		return false
	end
	for _, list in ipairs({ e.choices, e.rewards }) do
		for _, it in ipairs(list) do
			if (not it.name or it.name == "" or not it.texture) and (not it.itemID or it.itemID == itemID) then
				return true
			end
		end
	end
	return false
end

-- Asks for the read's unnamed items; the read again as each comes.
local function askItems(id, entry)
	if Item and Item.CreateFromItemID then
		local token = D.opening
		for _, list in ipairs({ entry.choices, entry.rewards }) do
			for _, it in ipairs(list) do
				if it.itemID and (not it.name or not it.texture) then
					local ok, item = pcall(Item.CreateFromItemID, Item, it.itemID)
					if ok and item and item.ContinueOnItemLoad then
						local itemID = it.itemID
						item:ContinueOnItemLoad(function()
							if D.opening == token and waitsFor(D.last[id], itemID) then -- the event may have read it
								D.Reread(id)
							end
						end)
					end
				end
			end
		end
	end
end

local function request(id, entry)
	if C_QuestLog.RequestLoadQuestByID then
		D.requested[id] = true
		pcall(C_QuestLog.RequestLoadQuestByID, id)
	end
	askItems(id, entry)
end

function D.Open(id)
	D.opening = D.opening + 1
	D.current = id
	if not id then
		return nil
	end
	local kept = D.cache[id]
	if ns.InCombat() and (kept or D.last[id]) then
		return kept or D.last[id] -- a combat read would be empty; PLAYER_REGEN_ENABLED re-reads a provisional one
	end
	local e = read(id)
	if e.final then
		D.cache[id], D.last[id] = e, nil
		return e
	end
	if kept and #e.choices + #e.rewards <= #kept.choices + #kept.rewards then
		return kept -- nothing new: the client only let the items' names go
	end
	D.cache[id], D.last[id] = nil, e
	request(id, e)
	return e
end

function D.Get(id)
	return id and (D.cache[id] or D.last[id]) or nil
end

function D.Reread(id)
	if not id or ns.InCombat() or D.cache[id] or not Snap.Shown() then
		return
	end
	local before, e = D.last[id], read(id)
	if e.final then
		D.cache[id], D.last[id] = e, nil
	else
		D.last[id] = e
		if before and before.unchecked and not e.unchecked then
			askItems(id, e) -- Questie's, new in this read
		end
	end
	ns.DataChanged("details", id)
end

-- The open page's read waiting on Questie's items: read again once they are known, or never will be (the 0.1 s ticker).
function D.Recheck()
	local id = D.current
	local e = id and D.last[id]
	if e and e.unchecked and (ns.Questie.ItemsFor(id) or not ns.Questie.ItemsPending()) then
		D.Reread(id)
	end
end

function Snap.Drop(id)
	D.cache[id], D.last[id], D.loaded[id], D.requested[id] = nil, nil, nil, nil
end

ns.On("QUEST_DATA_LOAD_RESULT", function(_, id, success)
	if success and D.requested[id] then
		D.loaded[id] = true
	end
	if D.current == id then
		D.Reread(id)
	end
end)
ns.On("GET_ITEM_INFO_RECEIVED", function(_, itemID)
	local id = D.current
	if id and not D.cache[id] and waitsFor(D.last[id], itemID) then
		D.Reread(id)
	end
end)
ns.On("PLAYER_REGEN_ENABLED", function()
	if D.current and not D.cache[D.current] then
		D.Reread(D.current)
	end
end)
ns.On("QUEST_REMOVED", function(_, id)
	Snap.Drop(id)
end)
ns.On("QUEST_TURNED_IN", function(_, id)
	Snap.Drop(id)
end)
-- A level up drops every entry and load confirmation; the open page keeps what it shows and is re-read at once.
ns.On("PLAYER_LEVEL_UP", function()
	local id = D.current
	local keep = id and (D.cache[id] or D.last[id])
	wipe(D.cache)
	wipe(D.last)
	wipe(D.loaded)
	wipe(D.requested)
	if keep then
		D.last[id] = keep
		if Snap.Shown() then
			request(id, keep)
			D.Reread(id)
		end
	end
end)
