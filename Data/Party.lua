-- Clean Quest Log: the party on the chain's steps (the user's ask, 12 Dec 2026): how many other members of your party
-- (your raid subgroup in a raid) are on each step of the chain, read the way Clean Quest Tracker's Tracker/Party.lua
-- reads it, so the two add-ons agree. Read only: nothing is sent, and Questie's comms are read, never hooked.
local _, ns = ...

local P = {}
ns.Party = P

------------------------------------------------------------------------------------------------------------------------
-- Who is on a quest (CQT's sources, in CQT's order; a member counts when any says yes):
--   1. IsUnitOnQuest(questLogIndex, unit), the older global: only for a quest in your own log.
--   2. C_QuestLog.IsUnitOnQuest(unit, questID), the newer API.
--   3. The quest's party-progress data (the game's party tooltip), read only when 1 and 2 answered "secret".
--   4. Questie's party sync (QuestieComms:GetQuest): Questie members send each other their quest logs, so this is
--      the one source that sees a member on a step you are not on yourself (a done or later step), at any distance.
------------------------------------------------------------------------------------------------------------------------
local function readable(v)
	if issecretvalue and issecretvalue(v) then
		return nil
	end
	return v
end

-- Questie's comms module, or nil: through Questie's own loader, only once Questie has loaded (so the loader never
-- makes an empty module for us). A miss is tried again next time; a hit is kept.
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
	local ok, mod = pcall(loader.ImportModule, loader, "QuestieComms")
	if ok and type(mod) == "table" and type(mod.GetQuest) == "function" then
		comms = mod
	end
	return comms
end

local function shortName(name)
	return type(name) == "string" and (name:match("^[^%-]+") or name) or nil
end

-- Names (full and short) Questie says have the quest, or false when it has nothing for it.
local function questieNames(id)
	local c = questieComms()
	if not c then
		return false
	end
	local ok, players = pcall(c.GetQuest, c, id)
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

-- A source's answer: true, false, or "secret" when the client won't let add-on code read it.
local function answer(ok, v)
	if not ok then
		return false
	end
	if issecretvalue and issecretvalue(v) then
		return "secret"
	end
	return v and v ~= 0 and true or false
end

-- The GUIDs in the quest's party-progress data, or false when it can't be read.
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

-- Whether unit is on quest id. cache (one per quest per pass) holds the progress GUIDs and Questie's names once read.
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

------------------------------------------------------------------------------------------------------------------------
-- A chain row's count
------------------------------------------------------------------------------------------------------------------------
-- The other members on chain row r (its quest, r.id), in party order: { { name, class (localized), file (the class
-- token, for its colour) } }, and how many others are in the party; {}, 0 out of a group. P.fake = n pretends n
-- members are on every step (an in-game check; the panel's tooltip names them "Party member 1" ...).
function P.Who(r)
	local out = {}
	if P.fake then
		for k = 1, P.fake do
			out[k] = { name = "Party member " .. k }
		end
		return out, 4
	end
	if not (IsInGroup and IsInGroup()) then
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
			if UnitClass then -- the offline stand-in has none
				class, file = UnitClass(unit)
			end
			out[#out + 1] = { name = readable(UnitName(unit)) or "?", class = readable(class), file = readable(file) }
		end
	end
	return out, size
end

-- How many other members are on chain row r, and how many others are in the party (the rows' count).
function P.OnStep(r)
	local who, size = P.Who(r)
	return #who, size
end
