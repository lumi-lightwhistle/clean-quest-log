-- Clean Quest Log: quest log -> plain tables (zones, quests, ready, XP, tags, goals), and the membership report. Keeping it current:
-- Data/SnapshotLive.lua; details cache: Data/Details.lua.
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
	local prev = C_QuestLog.GetSelectedQuest() or 0
	S.selecting = true -- not a request to show a quest (App/Redirect.lua)
	if prev ~= id then
		C_QuestLog.SetSelectedQuest(id)
	end
	local ok = ns.Try("snapshot", fn) -- an error kept with its stack
	if prev ~= id then
		C_QuestLog.SetSelectedQuest(prev or 0)
	end
	S.selecting = false
	return ok
end

-- A quest's XP: the game's (it reads without selecting the quest, docs/agents/quirks/quests.md), else Questie's. was: the quest as read last;
-- its XP stays in a fight, where Questie leaves out what your buffs add.
local function readXP(id, was)
	local xp = public(GetQuestLogRewardXP(id))
	if type(xp) == "number" and xp > 0 then
		return xp
	end
	return was and ns.InCombat() and was.xp or ns.Questie.QuestXP(id)
end

local TAG_WORD = { [81] = "Dungeon", [41] = "PvP", [62] = "Raid", [88] = "Raid", [89] = "Raid" }

-- was: the quest as read last; what it is tagged never changes.
local function readTag(id, was)
	if was and was.tagID then
		return was.tag, was.elite, was.tagID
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
	local list = C_QuestLog.GetQuestObjectives(id)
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
	return (C_QuestLog.IsComplete(id) or C_QuestLog.ReadyForTurnIn(id)) and true or false
end

local function player()
	local level = public(UnitLevel("player")) or 1
	local xp = public(UnitXP("player")) or 0
	local max = public(UnitXPMax("player")) or 0
	return { level = level, xp = xp, max = max, atMax = level >= GetMaxPlayerLevel() or max == 0 }
end
S.Player = player -- an XP tick's one read (Data/SnapshotLive.lua)

-- No next level: as the model has it, read from the game before there is one.
function S.AtMax()
	return (ns.M and ns.M.player or player()).atMax
end

-- Whether two plain values, tables too, are the same; but: whatever they have by that key.
local function same(a, b, but)
	if a == b then
		return true
	elseif type(a) ~= "table" or type(b) ~= "table" then
		return false
	end
	for k, v in pairs(a) do
		if k ~= but and not same(v, b[k]) then
			return false
		end
	end
	for k in pairs(b) do
		if a[k] == nil and k ~= but then
			return false
		end
	end
	return true
end
S.Same = same

-- A quest's level: the one the game's own log prints (difficultyLevel, Blizzard's Camelot QuestUtilsOverrides), else
-- level. Every quest here scales with the player, and now and then a read gives another level (95924: one 58 among
-- 60s, docs/agents/quirks/quests.md), so while the player's level stays a quest keeps the level the model has (held): a flip
-- neither redraws the window nor changes its label. Every read counts for SETTLE s after the player's level changes
-- (login too: the server rescales then), and on a show's rebuild (S.Refresh: it draws everything anyway).
S.SETTLE = 5
local function readLevel(info, held)
	if held and held > 0 then
		return held
	end
	local shown = public(info.difficultyLevel)
	if shown and shown > 0 then
		return shown
	end
	return public(info.level) or 0
end

-- Whether log entry info is a quest the model holds (seen: the ids already taken this walk).
local function counts(info, seen)
	local id = info.questID
	return not info.isHeader and id and id > 0 and not info.isHidden and not info.isTask and not info.isBounty
		and not seen[id]
end

-- Log entry info's quest, in zone. was: as read last, its own table when it still is the same; held: its level kept.
local function readQuest(info, zone, was, held)
	local id = info.questID
	local tag, elite, tagID = readTag(id, was)
	local q = {
		id = id, title = info.title or C_QuestLog.GetTitleForQuestID(id) or ("Quest " .. id),
		level = readLevel(info, held and was and was.level), zone = zone,
		ready = isReady(id), failed = C_QuestLog.IsFailed(id) and true or nil,
		xp = readXP(id, was), tag = tag, elite = elite, tagID = tagID,
		goals = readGoals(id),
		tracked = C_QuestLog.GetQuestWatchType(id) ~= nil,
	}
	return was and same(was, q) and was or q
end

-- The model: { quests (log order), byId, zones, byZone, count, max, readyN, readyXP, player, log }; log: by the log's own entries, a
-- header's name, a quest's table, or false (not one of ours). fresh: every quest's level read anew
-- (readLevel). A quest that is as ns.M has it keeps its table while your level stays, so whoever remembers something by a quest's table
-- still has it; nobody changes one.
function S.Build(fresh)
	local M = { quests = {}, byId = {}, zones = {}, byZone = {}, readyN = 0, readyXP = 0, player = player(), log = {} }
	local old, now = ns.M, GetTime()
	local kept = old and old.player.level == M.player.level
	local known = kept and old.byId or {}
	M.player.since = kept and old.player.since or now -- when the player's level was first seen
	local held = not fresh and kept and now - M.player.since >= S.SETTLE -- its levels kept
	local zone = "Miscellaneous"
	local n = C_QuestLog.GetNumQuestLogEntries()
	for i = 1, n or 0 do
		local info = C_QuestLog.GetInfo(i)
		M.log[i] = false
		if info then
			if info.isHeader then
				zone = info.title or zone
				M.log[i] = zone
			elseif counts(info, M.byId) then
				local q = readQuest(info, zone, known[info.questID], held)
				M.log[i] = q
				M.quests[#M.quests + 1] = q
				M.byId[q.id] = q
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
	M.max = C_QuestLog.GetMaxNumQuestsCanAccept()
	return M
end

-- Whether the log's entry i is as model M has it; 0: what is of no entry.
function S.Holds(M, i)
	if i == 0 then
		local pl = player()
		return #M.log == (C_QuestLog.GetNumQuestLogEntries() or 0) and M.max == C_QuestLog.GetMaxNumQuestsCanAccept()
			and pl.level == M.player.level and pl.xp == M.player.xp and pl.max == M.player.max
	end
	local info, was = C_QuestLog.GetInfo(i), M.log[i]
	if not info or info.isHeader then
		return (info and info.title or false) == was
	elseif not was or was.id ~= info.questID then
		return not was and not counts(info, M.byId)
	end
	return readQuest(info, was.zone, was, GetTime() - M.player.since >= S.SETTLE) == was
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
		local direct = public(GetQuestLogRewardXP(id))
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
			id, tostring(q ~= nil), tostring(C_QuestLog.IsOnQuest(id)),
			tostring(C_QuestLog.GetLogIndexForQuestID(id)), tostring(isReady(id)))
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
