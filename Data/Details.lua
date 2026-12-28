-- Clean Quest Log: the selected quest's details as the page shows them, kept by quest, with the re-read events.
local _, ns = ...
local Snap = ns.Snapshot

----------------------------------------
-- A read is final (kept) or provisional (shown, never kept). Final needs the quest's reward data loaded (ns.QuestIn; e.again:
-- they have come once more since, and may be others),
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

-- The choices the game left out, added to read e, each in its place; false while one has no name yet. This client lists a quest's
-- choices while the interface loads, without the items it holds no data for then: none, or 2 of 4, until a quest is accepted, with
-- HaveQuestRewardData true (docs/agents/quirks/quests.md). Who knows them: Q.GivesOf (Data/QuestieRewards.lua); a guess of its names no choice.
-- Of an item without its name the game says one, whatever the number: Q.GivesOf's then. e.unchecked: Questie can't say yet (D.ItemsKnown reads
-- again); e.likely: the choices are Questie's alone, likely ones (the chain's panel says so);
-- e.stray: it has an item that is hardly one, on the panel alone.
local function addMissing(e)
	local gives, waits = ns.Questie.GivesOf(e.id)
	e.unchecked, e.likely, e.stray = waits or nil, gives and gives.likely or nil, gives and gives.guess or nil
	local listed, named, many = {}, true, {}
	for _, it in ipairs(gives or {}) do
		many[it.id] = it.count
	end
	for _, list in ipairs({ e.choices, e.rewards }) do
		for _, it in ipairs(list) do
			if not it.itemID then
				return true -- can't be compared
			end
			listed[it.itemID] = true
			it.count = (it.name or "") == "" and many[it.itemID] or it.count
		end
	end
	for i = 1, gives and gives.n or 0 do
		local it = gives[i]
		if not listed[it.id] then
			local name, quality, icon = ns.ItemInfo(it.id)
			named = named and name ~= nil and icon ~= nil
			table.insert(e.choices, math.min(i, #e.choices + 1), { name = name, texture = icon, count = it.count, quality = quality,
				usable = name and canUse(it.id), itemID = it.id, kind = "choice" }) -- no index: the item's own tooltip
		end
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
	e.confirmed = ns.QuestIn(id)
	e.final = ok and e.named and e.confirmed and e.desc ~= nil and not e.unchecked
	return e
end

-- Whether the items that have come (ids: { [id] = true }) can change read e: an incomplete read retries on any; a read waiting only
-- on reward data (ns.OnQuestData brings that) on none; otherwise only on one of its unnamed items (or one with no ID).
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

-- What read e gives, to compare.
local function told(e)
	local t = {}
	for _, list in ipairs({ e.choices, e.rewards }) do
		for _, it in ipairs(list) do
			t[#t + 1] = tostring(it.itemID) .. "x" .. it.count
		end
		t[#t + 1] = "/"
	end
	return table.concat(t, " ")
end

-- Reads quest id and keeps that: the read now to go by, and whether it says something else than a final one before it.
local function take(id)
	local e, kept = read(id), D.cache[id]
	if e.final then
		D.cache[id], D.last[id] = e, nil
		return e, not kept or told(e) ~= told(kept)
	end
	if kept and #e.choices + #e.rewards <= #kept.choices + #kept.rewards then
		kept.again = nil
		return kept, false -- nothing new: the client only let the items' names go
	end
	D.cache[id], D.last[id] = nil, e
	return e, true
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
	local e = take(id)
	if not e.final then
		C_QuestLog.RequestLoadQuestByID(id)
	end
	return e
end

function D.Get(id)
	return id and (D.cache[id] or D.last[id]) or nil
end

-- Reads the open quest again unless its read is final already and nothing has come since. True when there is something to draw: who shows it does.
function D.Reread()
	local id = D.current
	local kept = id and D.cache[id]
	if not id or ns.InCombat() or kept and not kept.again then
		return false
	end
	local _, new = take(id)
	return new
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

ns.OnQuestData(function(id)
	if D.cache[id] then
		D.cache[id].again = true
	end
	ns.DataChanged("details", id)
end)
ns.On("QUEST_REMOVED", function(_, id)
	Snap.Drop(id)
end)
ns.On("QUEST_TURNED_IN", function(_, id)
	Snap.Drop(id)
end)
-- Every entry is dropped when the game's lists change: at a level up, and as a quest is accepted (the choices it left out are back, the others
-- at new places: their tooltips go by those). The open page keeps what it shows and is re-read at once. In a fight, which reads nothing: after it.
local late = false
local function readAgain()
	late = ns.InCombat()
	if late then
		return
	end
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
end
ns.On("PLAYER_LEVEL_UP", readAgain)
ns.On("QUEST_ACCEPTED", readAgain)
ns.On("PLAYER_REGEN_ENABLED", function()
	if late then
		readAgain()
	else
		ns.DataChanged("details", D.current)
	end
end)
