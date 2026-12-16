-- Clean Quest Log: quest log -> plain tables (zones, quests, ready, XP, tags, goals), keeping it current, and the
-- membership report. Details cache: Data/Details.lua.
local _, ns = ...
local Logic = ns.Logic

local S = {}
ns.Snapshot = S

local function public(v)
	return ns.Public(v)
end

-- Select-read-restore: the selected quest is changed only out of combat and always put back.
function S.WithSelected(id, fn)
	if ns.InCombat() then
		return false
	end
	local prev = C_QuestLog.GetSelectedQuest and C_QuestLog.GetSelectedQuest() or 0
	S.selecting = true -- not a request to show a quest (App/Redirect.lua)
	if prev ~= id then
		C_QuestLog.SetSelectedQuest(id)
	end
	local ok, err = pcall(fn)
	if prev ~= id then
		C_QuestLog.SetSelectedQuest(prev or 0)
	end
	S.selecting = false
	if not ok then
		ns.lastError = err
	end
	return ok
end

-- A quest's XP: the game's (it reads without selecting the quest, docs/agents/quirks.md), else Questie's.
local function readXP(id)
	local xp = public(GetQuestLogRewardXP and GetQuestLogRewardXP(id))
	if type(xp) == "number" and xp > 0 then
		return xp
	end
	return ns.Questie.QuestXP(id)
end

local TAG_WORD = { [81] = "Dungeon", [41] = "PvP", [62] = "Raid", [88] = "Raid", [89] = "Raid" }

local function readTag(id)
	if not (C_QuestLog.GetQuestTagInfo) then
		return nil, false
	end
	local ok, info = pcall(C_QuestLog.GetQuestTagInfo, id)
	if not ok or type(info) ~= "table" then
		return nil, false
	end
	local tagID, name = public(info.tagID), info.tagName
	local elite = info.isElite and true or false
	if tagID == 1 or name == "Elite" or name == "Group" then
		return nil, true, tagID
	end
	local word = TAG_WORD[tagID or 0] or name
	if word == "" then
		word = nil
	end
	return word, elite, tagID
end

local function readGoals(id)
	local list = C_QuestLog.GetQuestObjectives and C_QuestLog.GetQuestObjectives(id)
	if type(list) ~= "table" or #list == 0 then
		return nil
	end
	local out = {}
	for _, o in ipairs(list) do
		local have, need = public(o.numFulfilled) or 0, public(o.numRequired) or 0
		out[#out + 1] = { name = Logic.GoalName(o.text), text = o.text, have = have, need = need,
			finished = o.finished and true or false }
	end
	return out
end

local function isReady(id)
	if C_QuestLog.IsComplete and C_QuestLog.IsComplete(id) then
		return true
	end
	if C_QuestLog.ReadyForTurnIn and C_QuestLog.ReadyForTurnIn(id) then
		return true
	end
	return false
end

local function player()
	local level = public(UnitLevel("player")) or 1
	local xp = public(UnitXP("player")) or 0
	local max = public(UnitXPMax("player")) or 0
	local cap = GetMaxPlayerLevel and GetMaxPlayerLevel()
	return { level = level, xp = xp, max = max, atMax = (cap and level >= cap) or max == 0 }
end

-- Whether log entry info is a quest the model holds (seen: the ids already taken this walk).
local function counts(info, seen)
	local id = info.questID
	return not info.isHeader and id and id > 0 and not info.isHidden and not info.isTask and not info.isBounty
		and not seen[id]
end

-- The model: { quests (log order), byId, zones, byZone, count, gameCount, max, readyN, readyXP, player }.
function S.Build()
	local M = { quests = {}, byId = {}, zones = {}, byZone = {}, readyN = 0, readyXP = 0 }
	local n, gameCount = C_QuestLog.GetNumQuestLogEntries()
	M.gameCount = gameCount
	local zone = "Miscellaneous"
	for i = 1, n or 0 do
		local info = C_QuestLog.GetInfo(i)
		if info then
			if info.isHeader then
				zone = info.title or zone
			elseif counts(info, M.byId) then
				local id = info.questID
				local tag, elite, tagID = readTag(id)
				local q = {
					id = id, title = info.title or C_QuestLog.GetTitleForQuestID(id) or ("Quest " .. id),
					level = public(info.level) or 0, zone = zone, logIndex = info.questLogIndex or i,
					ready = isReady(id), xp = readXP(id), tag = tag, elite = elite, tagID = tagID,
					goals = readGoals(id),
					tracked = C_QuestLog.GetQuestWatchType and C_QuestLog.GetQuestWatchType(id) ~= nil or false,
				}
				M.quests[#M.quests + 1] = q
				M.byId[id] = q
				if not M.byZone[zone] then
					M.byZone[zone] = {}
					M.zones[#M.zones + 1] = zone
				end
				local list = M.byZone[zone]
				list[#list + 1] = q
				if q.ready then
					M.readyN = M.readyN + 1
					M.readyXP = M.readyXP + (q.xp or 0)
				end
			end
		end
	end
	M.count = #M.quests
	M.max = (C_QuestLog.GetMaxNumQuestsCanAccept and C_QuestLog.GetMaxNumQuestsCanAccept()) or rawget(_G, "MAX_QUESTS") or 25
	M.player = player()
	return M
end

-- What the watchdog (every 5 s, App/Lifecycle.lua) compares: quest IDs, completion, every objective's count. One parts
-- table is reused; entries past this call's count are cleared.
local sigParts, sigCount, sigSeen = {}, 0, {}
function S.Signature()
	local parts, k = sigParts, 0
	wipe(sigSeen)
	local n = C_QuestLog.GetNumQuestLogEntries()
	for i = 1, n or 0 do
		local info = C_QuestLog.GetInfo(i)
		if info and counts(info, sigSeen) then
			local id = info.questID
			sigSeen[id] = true
			local p = { id, isReady(id) and 1 or 0 }
			local list = C_QuestLog.GetQuestObjectives and C_QuestLog.GetQuestObjectives(id)
			for _, o in ipairs(type(list) == "table" and list or {}) do
				p[#p + 1] = tostring(public(o.numFulfilled) or "?")
			end
			k = k + 1
			parts[k] = table.concat(p, ":")
			if k > sigCount then
				sigCount = k
			end
		end
	end
	local pl = player()
	k = k + 1
	parts[k] = pl.level .. "/" .. pl.xp .. "/" .. pl.max
	if k > sigCount then
		sigCount = k
	end
	for i = k + 1, sigCount do
		parts[i] = nil
	end
	sigCount = k
	return table.concat(parts, ",")
end

----------------------------------------
-- Keeping it current: coalesced once per frame; a rebuild 0.5 s after events that precede the log settling; a 1 s
-- signature check while shown. Hidden: only marked dirty.
----------------------------------------
S.dirty = true
local queued, followUp = false, false

-- A full rebuild (show, OpenQuest, the warm-up); new: a model already built.
function S.Rebuild(new)
	S.dirty = false
	local old = ns.M
	ns.M = new or S.Build()
	S.lastSig = S.Signature()
	if old then
		for id in pairs(old.byId) do
			if not ns.M.byId[id] then
				S.Drop(id)
			end
		end
	end
	if ns.Questie then
		ns.Questie.Reset()
	end
	if ns.OnModel then
		ns.OnModel()
	end
end

function S.Shown()
	return ns.frame and ns.frame:IsShown()
end
local shown = S.Shown

-- Model a equals b, every field (byId and byZone repeat quests and zones); player is compared by the caller.
local function same(a, b, top)
	if a == b then
		return true
	end
	if type(a) ~= "table" or type(b) ~= "table" then
		return false
	end
	for k, v in pairs(a) do
		if not (top and (k == "byId" or k == "byZone" or k == "player")) and not same(v, b[k]) then
			return false
		end
	end
	for k in pairs(b) do
		if a[k] == nil then
			return false
		end
	end
	return true
end

-- XP alone moved: the bar, the tray (it reads UnitXP live) and the watchdog's stored signature follow.
local function xpOnly(pl)
	local P = ns.M.player
	P.xp, P.max, P.atMax = pl.xp, pl.max, pl.atMax
	S.lastSig = S.Signature()
	ns.RenderXP()
	if ns.DrawerIsOpen() then
		ns.RenderTray()
	end
end

-- Whether the model old can stay for new: every field the same, the player's level too (the rows colour by it).
local function keeps(old, new)
	return old and same(old, new, true) and old.player.level == new.player.level
end

-- The gate (B1): keep ns.M and draw nothing when the log is unchanged; XP alone takes the short path, a level never.
local function rebuildIfChanged()
	local new, old = S.Build(), ns.M
	if not keeps(old, new) then
		return S.Rebuild(new)
	end
	S.dirty = false
	local a, b = old.player, new.player
	if a.xp ~= b.xp or a.max ~= b.max or a.atMax ~= b.atMax then
		xpOnly(b)
	else
		S.lastSig = S.Signature()
	end
end

-- A show's rebuild (lean-down SP3, L3): the same gate, so an unchanged log keeps ns.M, the list rows' memo and the
-- chain cache; the player's XP is copied in, then everything is drawn as a show does.
function S.Refresh()
	local new, old = S.Build(), ns.M
	if not keeps(old, new) then
		return S.Rebuild(new)
	end
	S.dirty = false
	local P, pl = old.player, new.player
	P.xp, P.max, P.atMax = pl.xp, pl.max, pl.atMax
	S.lastSig = S.Signature()
	ns.OnModel() -- App/Lifecycle.lua: a show's only caller
end

function S.Request(second)
	S.dirty = true
	if not shown() then
		return
	end
	if not queued then
		queued = true
		C_Timer.After(0, function()
			queued = false
			if shown() and S.dirty then
				rebuildIfChanged()
			end
		end)
	end
	if second and not followUp then
		followUp = true
		C_Timer.After(0.5, function()
			followUp = false
			if shown() then
				rebuildIfChanged()
			else
				S.dirty = true
			end
		end)
	end
end

-- What each event does: "rebuild" (S.Request), "rebuild+followup" (and again 0.5 s later), "tray" (standing shows in
-- the drawer's Overview and Gains tabs), "xp" (the XP posts snap to whole pixels). unit: only for that unit.
local ROUTES = {
	{ "QUEST_LOG_UPDATE", "rebuild+followup" }, { "QUEST_WATCH_UPDATE", "rebuild+followup" },
	{ "QUEST_WATCH_LIST_CHANGED", "rebuild" }, { "QUEST_ACCEPTED", "rebuild" }, { "QUEST_REMOVED", "rebuild" },
	{ "QUEST_TURNED_IN", "rebuild" }, { "UNIT_QUEST_LOG_CHANGED", "rebuild+followup", unit = "player" },
	{ "PLAYER_XP_UPDATE", "rebuild" }, { "PLAYER_LEVEL_UP", "rebuild" },
	{ "UPDATE_FACTION", "tray" },
	{ "UI_SCALE_CHANGED", "xp" }, { "DISPLAY_SIZE_CHANGED", "xp" },
}

local EFFECTS = {
	rebuild = function()
		S.Request(false)
	end,
	["rebuild+followup"] = function()
		S.Request(true)
	end,
	tray = function()
		if shown() and ns.DrawerIsOpen() then
			ns.RenderTray()
		end
	end,
	xp = function()
		if shown() then
			ns.RenderXP()
		end
	end,
}

for _, route in ipairs(ROUTES) do
	local effect, only = EFFECTS[route[2]], route.unit
	ns.On(route[1], function(_, unit)
		if only and unit ~= only then
			return
		end
		effect()
	end)
end

function S.Watchdog()
	if S.Signature() ~= S.lastSig then
		rebuildIfChanged()
	end
end

----------------------------------------
-- The membership report for /cql check <questID>
----------------------------------------
function S.Report(id)
	local M = S.Build()
	local n, gameCount = C_QuestLog.GetNumQuestLogEntries()
	local q = id and M.byId[id]
	local lines = {}
	lines[#lines + 1] = ("snapshot quests %d, game count %s, log entries %d, ready %d, ready XP %s"):format(
		M.count, tostring(gameCount), n or 0, M.readyN, Logic.Fmt(M.readyXP))
	if id then
		local direct = public(GetQuestLogRewardXP and GetQuestLogRewardXP(id))
		local selected
		S.WithSelected(id, function()
			selected = public(GetQuestLogRewardXP(id))
		end)
		local header, listed
		for i = 1, n or 0 do
			local info = C_QuestLog.GetInfo(i)
			if info and info.isHeader then
				header = info
			elseif info and info.questID == id then
				listed = true
				break
			end
		end
		if not listed then
			header = nil
			lines[#lines + 1] = ("quest %d is not among the log's entries (a collapsed header may hide it)"):format(id)
		end
		lines[#lines + 1] = ("quest %d: found by snapshot %s, IsOnQuest %s, log index %s, ready %s"):format(
			id, tostring(q ~= nil), tostring(C_QuestLog.IsOnQuest and C_QuestLog.IsOnQuest(id)),
			tostring(C_QuestLog.GetLogIndexForQuestID and C_QuestLog.GetLogIndexForQuestID(id)), tostring(isReady(id)))
		lines[#lines + 1] = ("quest %d XP: GetQuestLogRewardXP(id) %s, with it selected %s, Questie %s"):format(
			id, tostring(direct), ns.InCombat() and "(combat)" or tostring(selected), tostring(ns.Questie.QuestXP(id)))
		if q then
			lines[#lines + 1] = ("quest %d: zone %s, tag %s, elite %s, tracked %s"):format(id, tostring(q.zone),
				tostring(q.tag), tostring(q.elite), tostring(q.tracked))
		end
		if header then
			lines[#lines + 1] = ("its header %q collapsed %s"):format(tostring(header.title), tostring(header.isCollapsed))
		end
	end
	return lines, M
end
