-- Clean Quest Log: the selected quest's details as the page shows them, cached by quest, with the re-read events.
local _, ns = ...
local Snap = ns.Snapshot

----------------------------------------
-- A read is final (cached) or provisional (shown, never cached). Final needs confirmed reward data
-- (HaveQuestRewardData, else QUEST_DATA_LOAD_RESULT), every item named with an icon, and the quest selected.
-- Reads happen only when a page opens and on data events; log rebuilds never re-read.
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

local function read(id)
	local e = { id = id, choices = {}, rewards = {}, money = 0 }
	if ns.InCombat() then
		e.combat = true
		return e
	end
	local idx = C_QuestLog.GetLogIndexForQuestID and C_QuestLog.GetLogIndexForQuestID(id)
	local namedC, namedR = true, true
	local ok = Snap.WithSelected(id, function()
		local desc, obj = GetQuestLogQuestText(idx)
		e.desc, e.obj = desc, obj
		e.choices, namedC = itemList(GetNumQuestLogChoices(id, true), GetQuestLogChoiceInfo, "choice", id)
		e.rewards, namedR = itemList(GetNumQuestLogRewards(id), GetQuestLogRewardInfo, "reward", id)
		e.money = ns.Public(GetQuestLogRewardMoney(id)) or 0
	end)
	e.selected = ok
	e.named = namedC and namedR
	e.confirmed = confirmed(id)
	e.final = ok and e.named and e.confirmed and e.desc ~= nil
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

local function request(id, entry)
	if C_QuestLog.RequestLoadQuestByID then
		D.requested[id] = true
		pcall(C_QuestLog.RequestLoadQuestByID, id)
	end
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

function D.Open(id)
	D.opening = D.opening + 1
	D.current = id
	if not id then
		return nil
	end
	if D.cache[id] then
		return D.cache[id]
	end
	if ns.InCombat() and D.last[id] then
		return D.last[id] -- a combat read would be empty: keep the earlier one; PLAYER_REGEN_ENABLED re-reads
	end
	local e = read(id)
	if e.final then
		D.cache[id], D.last[id] = e, nil
	else
		D.last[id] = e
		request(id, e)
	end
	return e
end

function D.Get(id)
	return id and (D.cache[id] or D.last[id]) or nil
end

function D.Reread(id)
	if not id or ns.InCombat() or D.cache[id] or not Snap.Shown() then
		return
	end
	local e = read(id)
	if e.final then
		D.cache[id], D.last[id] = e, nil
	else
		D.last[id] = e
	end
	if ns.RenderPage and ns.S and ns.S.sel == id and Snap.Shown() then
		ns.RenderPage(false)
	end
	if ns.RenderTray then
		ns.RenderTray()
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
