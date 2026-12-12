-- Clean Quest Log: the selected quest's details (description, objective, choices, rewards, money) as the page
-- shows them, cached by quest (ns.Snapshot.Details, PLAN.md 4.11), with the data events that re-read them.
local _, ns = ...
local S = ns.Snapshot

------------------------------------------------------------------------------------------------------------------------
-- Details for the selected quest (PLAN.md 4.11 "Cache rules"): a read is final (cached) or provisional (shown, never
-- cached). Final needs the reward data confirmed (HaveQuestRewardData, else a successful QUEST_DATA_LOAD_RESULT after
-- our request), every item named with an icon, and the read made with the quest selected. Reads happen only when a
-- page opens and on the data events; log rebuilds never re-read.
------------------------------------------------------------------------------------------------------------------------
local D = { cache = {}, last = {}, requested = {}, loaded = {}, opening = 0 }
S.Details = D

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
	local ok = S.WithSelected(id, function()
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
						item:ContinueOnItemLoad(function()
							if D.opening == token then
								D.Reread(id)
							end
						end)
					end
				end
			end
		end
	end
end

-- A page opens on quest id (a new selection or the window shown). Returns the entry to show.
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

-- A data event for quest id: re-read it out of combat if it is still provisional; re-render the page in place. With
-- the window shut nothing is read (no SetSelectedQuest): the next opening reads it.
function D.Reread(id)
	if not id or ns.InCombat() or D.cache[id] or not S.Shown() then
		return
	end
	local e = read(id)
	if e.final then
		D.cache[id], D.last[id] = e, nil
	else
		D.last[id] = e
	end
	if ns.RenderPage and ns.S and ns.S.sel == id and S.Shown() then
		ns.RenderPage(false)
	end
	if ns.RenderTray then
		ns.RenderTray() -- the tray shows a final read's items (the chain's last step)
	end
end

function S.Drop(id)
	D.cache[id], D.last[id], D.loaded[id], D.requested[id] = nil, nil, nil, nil
	S.xpLast[id] = nil
end

ns.On("QUEST_DATA_LOAD_RESULT", function(_, id, success)
	if success and D.requested[id] then
		D.loaded[id] = true
	end
	if D.current == id then
		D.Reread(id)
	end
end)
ns.On("GET_ITEM_INFO_RECEIVED", function()
	if D.current and not D.cache[D.current] then
		D.Reread(D.current)
	end
end)
ns.On("PLAYER_REGEN_ENABLED", function()
	if D.current and not D.cache[D.current] then
		D.Reread(D.current)
	end
end)
ns.On("QUEST_REMOVED", function(_, id)
	S.Drop(id)
end)
ns.On("QUEST_TURNED_IN", function(_, id)
	S.Drop(id)
end)
-- A level up drops every entry and every load confirmation; the open page keeps what it shows (as a provisional
-- read) and, while shown, asks for its data again and is re-read at once.
ns.On("PLAYER_LEVEL_UP", function()
	local id = D.current
	local keep = id and (D.cache[id] or D.last[id])
	wipe(D.cache)
	wipe(D.last)
	wipe(D.loaded)
	wipe(D.requested)
	wipe(S.xpLast)
	if keep then
		D.last[id] = keep
		if S.Shown() then
			request(id, keep)
			D.Reread(id)
		end
	end
end)
