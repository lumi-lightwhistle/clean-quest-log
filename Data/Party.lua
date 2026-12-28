-- Clean Quest Log: the party on the chain's steps and the list's quests: how many other members of your party (your
-- raid subgroup in a raid) are on each, and how far they are with it, read as Clean Quest Tracker's Tracker/Party.lua reads it.
-- Read only: nothing is sent or hooked.
-- Ported from Clean Quest Tracker 0.10.1; tools/cqt_drift.py compares the two.
local _, ns = ...

local P = {}
ns.Party = P

----------------------------------------
-- Who is on a quest (CQT's sources and order, without the one only the game's older versions have; a member counts when any says yes):
--   1. C_QuestLog.IsUnitOnQuest(unit, questID): your own log only.
--   2. The quest's party-progress data, read only when that answered "secret".
--   3. Questie's party sync (QuestieComms:GetQuest): the only source that sees a member on a step you are not on.
----------------------------------------
local readable = ns.Public

local comms
local function questieComms()
	if comms then
		return comms
	end
	local loader = rawget(_G, "QuestieLoader")
	if type(loader) ~= "table" or type(loader.ImportModule) ~= "function" then
		return nil
	end
	if not C_AddOns.IsAddOnLoaded("Questie") then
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

-- What Questie's members sent of quest id: { [name] = their goals }, or nil.
local function questiePlayers(id)
	local c = questieComms()
	if not c then
		return nil
	end
	local ok, players = ns.CallOut("Questie", c.GetQuest, c, id)
	return ok and type(players) == "table" and players or nil
end

local function questieNames(id)
	local names = false
	for name in pairs(questiePlayers(id) or {}) do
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
	if issecretvalue(v) then
		return "secret"
	end
	return v and v ~= 0 and true or false
end

-- A goal's line in the game's party-progress data: { text, done }; nil: not to be read.
local function progressGoal(line)
	local text = readable(line.leftText)
	if type(text) ~= "string" then
		return nil
	end
	local have, need = text:match("(%d+)%s*/%s*(%d+)")
	return { text = ns.Logic.GoalLine(text:gsub("^[%s%-]+", ""), have, need),
		done = readable(line.completed) == true or have ~= nil and tonumber(have) >= tonumber(need) }
end

-- The members near you by GUID, each with their goals ({ text, done }; `unread`: one of them not to be read), or false.
local function progressGUIDs(id)
	local ok, found = pcall(function()
		local data = C_TooltipInfo.GetQuestPartyProgress(id, true, true)
		if type(data) ~= "table" or type(readable(data.lines)) ~= "table" then
			return false
		end
		local out, goals = false, nil
		for _, line in ipairs(data.lines) do
			local kind = type(line) == "table" and readable(line.type)
			if kind == Enum.TooltipDataLineType.QuestPlayer then
				local guid = readable(line.guid)
				goals = nil
				if type(guid) == "string" then
					out, goals = out or {}, {}
					out[guid] = goals
				end
			elseif goals and kind == Enum.TooltipDataLineType.QuestObjective then
				local goal = progressGoal(line)
				goals[#goals + 1] = goal
				goals.unread = goals.unread or not goal
			end
		end
		return out
	end)
	return ok and found or false
end

-- Whether unit is on quest id; cache (per quest per pass) holds the GUIDs and Questie's names once read.
local function onQuest(unit, id, cache)
	local on = answer(pcall(C_QuestLog.IsUnitOnQuest, unit, id))
	if on == true then
		return true
	end
	if on == "secret" then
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
		local full = readable(GetUnitName(unit, true))
		local short = readable(UnitName(unit))
		return (full and cache.questie[full]) or (short and cache.questie[short]) or false
	end
	return false
end

----------------------------------------
-- A chain row's count
----------------------------------------
-- Whether there is anyone to ask about (P.fake: pretended, below).
function P.InGroup()
	return P.fake ~= nil or IsInGroup()
end

-- The other members on chain row r, in party order: { { name, class, file, unit } }, and how many others are in the party;
-- {}, 0 out of a group. P.fake = n pretends n are on every step.
function P.Who(r)
	local out = {}
	if P.fake then
		for k = 1, P.fake do
			out[k] = { name = "Party member " .. k }
		end
		return out, 4
	end
	if r.id < 1 or not IsInGroup() then -- (under 1: the settings' example)
		return out, 0
	end
	local size = GetNumSubgroupMembers()
	if size == 0 then
		return out, 0
	end
	local cache = {}
	for k = 1, size do
		local unit = "party" .. k
		if UnitExists(unit) and onQuest(unit, r.id, cache) then
			local class, file = UnitClass(unit)
			out[#out + 1] = { name = readable(UnitName(unit)) or "?", class = readable(class), file = readable(file), unit = unit }
		end
	end
	return out, size
end

----------------------------------------
-- The list's counts (UI/List/RowParty.lua): read for every quest in the log once a second and as the log changes
----------------------------------------
local list, listSig = {}, ""

-- Reads who shares each quest of model M. P.ListEntry(id) then gives { who, size, key } for a quest another member is
-- on (key: what the row shows, for its memo), nil for the rest. Out of a group (and no P.fake) nothing is read.
-- Returns true when the counts changed. lately: a reading of the same M less than a second old will do.
local of, at

function P.ReadList(M, lately)
	if not P.InGroup() or not M then
		local was = listSig
		list, listSig, of = {}, "", nil
		return was ~= ""
	end
	if lately and of == M and GetTime() - at < 1 then
		return false
	end
	of, at = M, GetTime()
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

----------------------------------------
-- How far they are (UI/Frame/PartyPill.lua's tooltip; the user's pick 28 Dec 2026, docs/decisions/party.md): read while it is open only
----------------------------------------
-- Member m's goals of quest id as they last sent them to Questie, at any distance: counts in the log's order, no words. The words are
-- the game's own (`own`, the quest's goals), else Questie's names for them. nil: nothing from them.
local function questieGoals(id, m, own)
	local players = questiePlayers(id)
	local sent = players and players[readable(GetUnitName(m.unit, true)) or m.name] -- two members may share a name: the realm first
	for name, goals in pairs(not sent and players or {}) do
		if shortName(readable(name)) == m.name then
			sent = goals
		end
	end
	if type(sent) ~= "table" then
		return nil
	end
	local names, out = nil, {}
	for i, g in ipairs(sent) do
		local text = own[i] and readable(own[i].text)
		if not text or text == "" then
			names = names or ns.Questie.Objectives(id) or {}
			text = names[i] and names[i].name or "Goal " .. i
		end
		local have, need = readable(g.fulfilled), readable(g.required)
		out[i] = { text = ns.Logic.GoalLine(text, have, need), done = readable(g.finished) == true or have ~= nil and have == need }
	end
	return out
end

-- Quest id's goals for each member of `who` (P.Who), by their place in it: { { text, done } ..., ready (all done) }, {} for a quest
-- with nothing to count, nil where nothing is known. The game knows members near you, and it alone in its own words; Questie any that
-- have it. P.fake: each has your own.
function P.Progress(id, who)
	local out = {}
	local own = readable(C_QuestLog.GetQuestObjectives(id)) or {}
	local near = not P.fake and progressGUIDs(id) or {}
	local mine = ns.M and ns.M.byId[id]
	for k, m in ipairs(who) do
		local goals
		if P.fake then
			goals = {}
			for i, g in ipairs(mine and mine.goals or {}) do
				goals[i] = { text = ns.Logic.GoalLine(g.text, g.have, g.need), done = g.finished }
			end
		else
			goals = near[readable(UnitGUID(m.unit)) or ""]
			if not goals or goals.unread or #goals == 0 then
				goals = questieGoals(id, m, own) or mine and not mine.goals and {} or nil
			end
		end
		if goals then
			goals.ready = #goals > 0
			for _, g in ipairs(goals) do
				goals.ready = goals.ready and g.done
			end
		end
		out[k] = goals
	end
	return out
end
