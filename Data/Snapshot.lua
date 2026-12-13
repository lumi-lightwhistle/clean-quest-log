-- Clean Quest Log: quest log -> plain tables (zones, quests, ready, XP, tags, goals), keeping it current, and the
-- membership report (PLAN.md 4.11). The selected quest's details cache is Data/Details.lua.
local _, ns = ...
local Logic = ns.Logic

local S = {}
ns.Snapshot = S

-- Unknown 2 (PLAN.md 4.11): set to true if /cql check shows GetQuestLogRewardXP reading the selected quest.
S.xpBySelect = false
S.xpLast = {}

local function public(v)
	return ns.Public(v)
end

-- Select-read-restore: Blizzard's selected quest is changed only out of combat and always put back (R5, R17).
function S.WithSelected(id, fn)
	if ns.InCombat() then
		return false
	end
	local prev = C_QuestLog.GetSelectedQuest and C_QuestLog.GetSelectedQuest() or 0
	S.selecting = true -- App/Redirect.lua: these selections are no one's request to show a quest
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

local function readXP(id)
	local xp
	if not S.xpBySelect then
		xp = public(GetQuestLogRewardXP and GetQuestLogRewardXP(id))
	elseif not ns.InCombat() then
		S.WithSelected(id, function()
			xp = public(GetQuestLogRewardXP(id))
		end)
	else
		xp = S.xpLast[id]
	end
	if type(xp) == "number" and xp > 0 then
		S.xpLast[id] = xp
		return xp
	end
	return ns.Questie.QuestXP(id)
end
S.ReadXP = readXP

-- tagID -> the canonical tag word Logic.TYPE_ICON knows. readTag also returns the tagID itself, for the list's type
-- letter (Logic.TypeLetter: D, R or + after the level, read as Clean Quest Tracker reads it).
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
S.Player = player

-- The model: { quests (log order), byId, zones (log order, zones holding quests), byZone, count, gameCount, max,
-- readyN, readyXP, player }.
function S.Build()
	local M = { quests = {}, byId = {}, zones = {}, byZone = {}, readyN = 0, readyXP = 0 }
	local n = C_QuestLog.GetNumQuestLogEntries()
	local _, gameCount = C_QuestLog.GetNumQuestLogEntries()
	M.gameCount = gameCount
	local zone = "Miscellaneous"
	for i = 1, n or 0 do
		local info = C_QuestLog.GetInfo(i)
		if info then
			if info.isHeader then
				zone = info.title or zone
			elseif info.questID and info.questID > 0 and not info.isHidden and not info.isTask and not info.isBounty
				and not M.byId[info.questID] then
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

-- What the once-a-second watchdog compares: quest IDs, completion, every objective's count. One parts table is
-- reused (docs/history/RESTRUCTURE-PLAN.md 8 item 5); entries past this call's count are cleared, so a shorter log leaves none.
-- sigCount rises as each entry is written, so entries left by a call an error stopped part-way are still cleared.
local sigParts, sigCount = {}, 0
function S.Signature()
	local parts, k = sigParts, 0
	local n = C_QuestLog.GetNumQuestLogEntries()
	for i = 1, n or 0 do
		local info = C_QuestLog.GetInfo(i)
		if info and not info.isHeader and info.questID then
			local id = info.questID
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

------------------------------------------------------------------------------------------------------------------------
-- Keeping it current (PLAN.md 4.11): coalesced once per frame; a second rebuild 0.5 s after the events that arrive
-- before the log settles; a once-a-second signature check while shown. Hidden: only marked dirty.
------------------------------------------------------------------------------------------------------------------------
S.dirty = true
local queued, followUp = false, false

function S.Rebuild()
	S.dirty = false
	local old = ns.M
	ns.M = S.Build()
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
		ns.OnModel(old)
	end
end

-- Whether the window is shown (Data/Details.lua asks it too).
function S.Shown()
	return ns.frame and ns.frame:IsShown()
end
local shown = S.Shown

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
				S.Rebuild()
			end
		end)
	end
	if second and not followUp then
		followUp = true
		C_Timer.After(0.5, function()
			followUp = false
			if shown() then
				S.Rebuild()
			else
				S.dirty = true
			end
		end)
	end
end

local LIVE = { QUEST_LOG_UPDATE = true, QUEST_WATCH_UPDATE = true, QUEST_WATCH_LIST_CHANGED = false,
	QUEST_ACCEPTED = false, QUEST_REMOVED = false, QUEST_TURNED_IN = false, UNIT_QUEST_LOG_CHANGED = true,
	PLAYER_XP_UPDATE = false, PLAYER_LEVEL_UP = false }
for event, second in pairs(LIVE) do
	ns.On(event, function(_, unit)
		if event == "UNIT_QUEST_LOG_CHANGED" and unit ~= "player" then
			return
		end
		S.Request(second)
	end)
end

-- Called by the window's 1 s ticker while shown.
function S.Watchdog()
	if S.Signature() ~= S.lastSig then
		S.Rebuild()
	end
end

------------------------------------------------------------------------------------------------------------------------
-- The membership report for /cql check <questID> (PLAN.md 4.11 unknown 1)
------------------------------------------------------------------------------------------------------------------------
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
