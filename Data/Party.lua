-- Clean Quest Log: the party on the chain's steps and the list's quests: how many other members of your party (your
-- raid subgroup in a raid) are on each, read as Clean Quest Tracker's Tracker/Party.lua reads it. Read only: nothing
-- is sent or hooked.
-- Ported from Clean Quest Tracker 0.10.1; tools/cqt_drift.py compares the two.
local _, ns = ...

local P = {}
ns.Party = P

----------------------------------------
-- Who is on a quest (CQT's sources and order; a member counts when any says yes):
--   1. IsUnitOnQuest(index, unit): your own log only.   2. C_QuestLog.IsUnitOnQuest(unit, questID).
--   3. The quest's party-progress data, read only when 1 and 2 answered "secret".
--   4. Questie's party sync (QuestieComms:GetQuest): the only source that sees a member on a step you are not on.
----------------------------------------
local function readable(v)
	if issecretvalue and issecretvalue(v) then
		return nil
	end
	return v
end

local comms
local function questieComms()
	if comms then
		return comms
	end
	local loader = rawget(_G, "QuestieLoader")
	if type(loader) ~= "table" or type(loader.ImportModule) ~= "function" then
		return nil
	end
	if not (C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("Questie")) then
		return nil
	end
	local ok, mod = ns.CallOut("Questie", loader.ImportModule, loader, "QuestieComms")
	if ok and type(mod) == "table" and type(mod.GetQuest) == "function" then
		comms = mod
	end
	return comms
end

local function shortName(name)
	return type(name) == "string" and (name:match("^[^%-]+") or name) or nil
end

local function questieNames(id)
	local c = questieComms()
	if not c then
		return false
	end
	local ok, players = ns.CallOut("Questie", c.GetQuest, c, id)
	if not ok or type(players) ~= "table" then
		return false
	end
	local names = false
	for name in pairs(players) do
		if type(readable(name)) == "string" then
			names = names or {}
			names[name] = true
			names[shortName(name)] = true
		end
	end
	return names
end

local function answer(ok, v)
	if not ok then
		return false
	end
	if issecretvalue and issecretvalue(v) then
		return "secret"
	end
	return v and v ~= 0 and true or false
end

local function progressGUIDs(id)
	local info = C_TooltipInfo and C_TooltipInfo.GetQuestPartyProgress
	local kinds = Enum and Enum.TooltipDataLineType
	if not (info and kinds and kinds.QuestPlayer) then
		return false
	end
	local ok, found = pcall(function()
		local data = info(id, true, true)
		if type(data) ~= "table" or type(readable(data.lines)) ~= "table" then
			return false
		end
		local out = false
		for _, line in ipairs(data.lines) do
			if type(line) == "table" and readable(line.type) == kinds.QuestPlayer then
				local guid = readable(line.guid)
				if type(guid) == "string" then
					out = out or {}
					out[guid] = true
				end
			end
		end
		return out
	end)
	return ok and found or false
end

-- Whether unit is on quest id; cache (per quest per pass) holds the GUIDs and Questie's names once read.
local function onQuest(unit, id, cache)
	local legacy, modern = false, false
	if IsUnitOnQuest and cache.log then
		legacy = answer(pcall(IsUnitOnQuest, cache.log, unit))
	end
	if C_QuestLog and C_QuestLog.IsUnitOnQuest then
		modern = answer(pcall(C_QuestLog.IsUnitOnQuest, unit, id))
	end
	if legacy == true or modern == true then
		return true
	end
	if legacy == "secret" or modern == "secret" then
		if cache.guids == nil then
			cache.guids = progressGUIDs(id)
		end
		local guid = cache.guids and readable(UnitGUID(unit))
		if guid and cache.guids[guid] then
			return true
		end
	end
	if cache.questie == nil then
		cache.questie = questieNames(id)
	end
	if cache.questie then
		local full = readable(GetUnitName and GetUnitName(unit, true))
		local short = readable(UnitName(unit))
		return (full and cache.questie[full]) or (short and cache.questie[short]) or false
	end
	return false
end

----------------------------------------
-- A chain row's count
----------------------------------------
-- The other members on chain row r, in party order: { { name, class, file } }, and how many others are in the party;
-- {}, 0 out of a group. P.fake = n pretends n are on every step.
function P.Who(r)
	local out = {}
	if P.fake then
		for k = 1, P.fake do
			out[k] = { name = "Party member " .. k }
		end
		return out, 4
	end
	if r.id < 1 or not (IsInGroup and IsInGroup()) then -- (under 1: the settings' example)
		return out, 0
	end
	local size = GetNumSubgroupMembers and GetNumSubgroupMembers() or 0
	if size == 0 then
		return out, 0
	end
	local cache = { log = C_QuestLog and C_QuestLog.GetLogIndexForQuestID and C_QuestLog.GetLogIndexForQuestID(r.id) }
	for k = 1, size do
		local unit = "party" .. k
		if UnitExists(unit) and onQuest(unit, r.id, cache) then
			local class, file
			if UnitClass then
				class, file = UnitClass(unit)
			end
			out[#out + 1] = { name = readable(UnitName(unit)) or "?", class = readable(class), file = readable(file) }
		end
	end
	return out, size
end

----------------------------------------
-- The list's counts (UI/List/RowParty.lua): read for every quest in the log on a list render and once a second
----------------------------------------
local list, listSig = {}, ""

-- Reads who shares each quest of model M. P.ListEntry(id) then gives { who, size, key } for a quest another member is
-- on (key: what the row shows, for its memo), nil for the rest. Out of a group (and no P.fake) nothing is read.
-- Returns true when the counts changed.
function P.ReadList(M)
	if not (P.fake or (IsInGroup and IsInGroup())) or not M then
		local was = listSig
		list, listSig = {}, ""
		return was ~= ""
	end
	local new, parts = {}, {}
	for _, q in ipairs(M.quests) do
		local who, size = P.Who(q)
		if #who > 0 then
			local names = {}
			for k, m in ipairs(who) do
				names[k] = m.name
			end
			local key = #who .. "/" .. size .. ":" .. table.concat(names, ",")
			new[q.id] = { who = who, size = size, key = key }
			parts[#parts + 1] = q.id .. "=" .. key
		end
	end
	local sig = table.concat(parts, "|")
	local changed = sig ~= listSig
	list, listSig = new, sig
	return changed
end

function P.ListEntry(id)
	return list[id]
end
