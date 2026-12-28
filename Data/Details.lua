-- Clean Quest Log: the selected quest's details as the page shows them, kept by quest, with the re-read events.
local _, ns = ...
local Snap = ns.Snapshot

----------------------------------------
-- A read is final (kept) or provisional (shown, never kept). Final needs the quest's reward data loaded (HaveQuestRewardData),
-- the choices checked against Questie's items (addMissing), every item named with an icon, and the quest selected.
-- Every page opening reads afresh, as the game's own log does: the game may since list choices it had left out
-- (docs/agents/quirks/quests.md). The other reads are on data events, once a frame (App/Lifecycle.lua: "details", "items"); log rebuilds
-- never re-read.
----------------------------------------
local D = { cache = {}, last = {} }
Snap.Details = D

local function itemList(count, getter, kind, id)
	local out, named = {}, true
	for i = 1, count or 0 do
		local name, texture, num, quality, usable, itemID = getter(i, id)
		if not itemID then
			local link = GetQuestLogItemLink(kind, i)
			itemID = link and tonumber(link:match("item:(%d+)"))
		end
		if not name or name == "" or not texture then
			named = false
			if itemID then
				ns.ItemInfo(itemID) -- asked for: D.Named reads the quest again
			end
		end
		out[#out + 1] = { name = name, texture = texture, count = num or 1, quality = quality, usable = usable,
			itemID = itemID, kind = kind, index = i }
	end
	return out, named
end

-- Whether the character can use an item, as the game's own reward flag says it (right only once the item is loaded).
local function canUse(itemID)
	local ok, v = pcall(C_PlayerInfo.CanUseItem, itemID)
	if ok then
		return v and true or false
	end
	return nil
end

-- The choices the game left out, added to read e; false while one has no name yet. This client lists a quest's
-- choices while the interface loads, without the items it holds no data for then: none, or 2 of 4, until a
-- quest is accepted, with HaveQuestRewardData true (docs/agents/quirks/quests.md). It always lists the fixed rewards, so
-- what Questie has and the game's lists don't is a choice. One alone, the game listing none, is Questie's stale row
-- far more often than a choice: left out. For a quest Questie has fewer items for, the choices the game said before, too. e.unchecked: Questie can't say yet (D.ItemsKnown reads again).
local function addMissing(e)
	local Q = ns.Questie
	local game, ids = Q.GivesOf(e.id)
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
	local function add(itemID)
		if not listed[itemID] then
			listed[itemID], missing[#missing + 1] = true, itemID
		end
	end
	for _, itemID in ipairs(ids or {}) do
		add(itemID)
	end
	for i = 1, game and game.n or 0 do -- (its choices alone: the rest it always lists)
		add(game[i].id)
	end
	if #e.choices + #missing < 2 then
		return true
	end
	for _, itemID in ipairs(missing) do
		local name, quality, icon = ns.ItemInfo(itemID)
		named = named and name ~= nil and icon ~= nil
		e.choices[#e.choices + 1] = { name = name, texture = icon, count = 1, quality = quality,
			usable = name and canUse(itemID), itemID = itemID, kind = "choice" } -- no index: the item's own tooltip
	end
	return named
end

local function read(id)
	local e = { id = id, choices = {}, rewards = {}, money = 0 }
	if ns.InCombat() then
		return e
	end
	local idx = C_QuestLog.GetLogIndexForQuestID(id)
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
	e.confirmed = HaveQuestRewardData(id)
	e.final = ok and e.named and e.confirmed and e.desc ~= nil and not e.unchecked
	return e
end

-- Whether the items that have come (ids: { [id] = true }) can change read e: an incomplete read retries on any; a read waiting only
-- on reward data (QUEST_DATA_LOAD_RESULT brings that) on none; otherwise only on one of its unnamed items (or one with no ID).
local function waitsFor(e, ids)
	if not (e and e.selected and e.desc ~= nil) then
		return true
	end
	if e.named then
		return false
	end
	for _, list in ipairs({ e.choices, e.rewards }) do
		for _, it in ipairs(list) do
			if (not it.name or it.name == "" or not it.texture) and (not it.itemID or ids[it.itemID]) then
				return true
			end
		end
	end
	return false
end

function D.Open(id)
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
	C_QuestLog.RequestLoadQuestByID(id)
	return e
end

function D.Get(id)
	return id and (D.cache[id] or D.last[id]) or nil
end

-- Reads the open quest again unless its read is final already. True when it did: who shows it draws.
function D.Reread()
	local id = D.current
	if not id or ns.InCombat() or D.cache[id] then
		return false
	end
	local e = read(id)
	if e.final then
		D.cache[id], D.last[id] = e, nil
	else
		D.last[id] = e
	end
	return true
end

-- The same once items have come (ids), if its read waits for one of them.
function D.Named(ids)
	local id = D.current
	return id and not D.cache[id] and waitsFor(D.last[id], ids) and D.Reread() or false
end

-- The same once Questie's items are known, or never will be, if its read waits for them.
function D.ItemsKnown()
	local e = D.current and D.last[D.current]
	return e and e.unchecked and D.Reread() or false
end

function Snap.Drop(id)
	D.cache[id], D.last[id] = nil, nil
end

ns.On("QUEST_DATA_LOAD_RESULT", function(_, id)
	ns.DataChanged("details", id)
end)
ns.On("PLAYER_REGEN_ENABLED", function()
	ns.DataChanged("details", D.current)
end)
ns.On("QUEST_REMOVED", function(_, id)
	Snap.Drop(id)
end)
ns.On("QUEST_TURNED_IN", function(_, id)
	Snap.Drop(id)
end)
-- A level up drops every entry; the open page keeps what it shows and is re-read at once.
ns.On("PLAYER_LEVEL_UP", function()
	local id = D.current
	local keep = id and (D.cache[id] or D.last[id])
	wipe(D.cache)
	wipe(D.last)
	if keep then
		D.last[id] = keep
		if Snap.Shown() then
			C_QuestLog.RequestLoadQuestByID(id)
			ns.DataChanged("details", id)
		end
	end
end)
