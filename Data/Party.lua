-- Clean Quest Log: the party on the chain's steps and the list's quests: how many other members of your party (your
-- raid subgroup in a raid) are on each, and how far they are with it, read as Clean Quest Tracker's Tracker/Party.lua reads it.
-- Read only: nothing is sent or hooked. In a group it looks once a second, the window open or not (P.Watch).
-- Ported from Clean Quest Tracker 0.10.1; tools/cqt_drift.py compares the two.
local _, ns = ...

local P = {}
ns.Party = P

----------------------------------------
-- Who is on a quest, as CQT has it (docs/decisions/party.md, "The number holds still"). Two sources, and neither always knows:
--   1. The game, C_QuestLog.IsUnitOnQuest(unit, questID): quests of your own log, of members close by. Of one far away it says no too,
--      and that no means nothing.
--   2. Questie's party sync: its users tell each other what they take and hand in, at any distance: the only source that sees a member on a
--      step you are not on. Only its users, not every quest when you join them, and a message sent during your loading screen is lost.
-- So what was last known of a member is kept, and only news changes it: the game's yes, its no while they are close by, and Questie
-- hearing of a quest it hadn't, or losing one it had. Being out of sight isn't news.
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

-- What Questie's members sent of quest id: { [name] = their goals }, empty for nobody, nil when it can't say. Later versions close
-- QuestieLoader to other add-ons and answer this through their public API (Questie pull request 8459), so that is asked first.
local NOBODY = {}
local function questiePlayers(id)
	local questie = rawget(_G, "Questie")
	local api = type(questie) == "table" and questie.API
	if type(api) == "table" and type(api.GetPartyQuestProgress) == "function" then
		local ok, players = ns.CallOut("Questie", api.GetPartyQuestProgress, id)
		return ok and type(players) == "table" and players or nil
	end
	local c = questieComms()
	if not c then
		return nil
	end
	local ok, players = ns.CallOut("Questie", c.GetQuest, c, id)
	return ok and (type(players) == "table" and players or NOBODY) or nil
end

-- What `players` has of a member, their goals: false when they aren't among them, nil when that can't be said. The full name first: two
-- members may share a first one.
local function questieHas(players, unit)
	local full, short = readable(GetUnitName(unit, true)), readable(UnitName(unit))
	if not (players and (full or short)) then
		return nil
	end
	if full and players[full] then
		return players[full]
	end
	for name, goals in pairs(players) do
		local first = shortName(readable(name))
		if first and (first == full or first == short) then
			return goals
		end
	end
	return false
end

-- The game's answer: true, false, or nil when it can't be read.
local function answer(ok, v)
	if not ok or issecretvalue(v) then
		return nil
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

-- What is known of each member, by GUID: `near`, since when they are close by; `on[id]`, whether they have that quest; `sent[id]`, whether
-- Questie said so when last asked.
local SETTLE = 3 -- seconds: somebody just come close may be in sight before the game has their quests
local people = {}
local travelling = false -- in a loading screen

-- Whether the game knows a member's quests: they are in sight, and have been for a moment.
local function isNear(unit, person)
	if travelling or not answer(pcall(UnitIsVisible, unit)) then
		person.near = nil
		return false
	end
	person.near = person.near or GetTime()
	return GetTime() - person.near >= SETTLE
end

local function personOf(unit)
	local guid = readable(UnitGUID(unit))
	if guid and not people[guid] then
		people[guid] = { on = {}, sent = {} }
	end
	return guid and people[guid], guid
end

-- Whether unit is on quest id; players: questiePlayers(id).
local function onQuest(unit, id, players)
	local game, sent = answer(pcall(C_QuestLog.IsUnitOnQuest, unit, id)), questieHas(players, unit)
	sent = sent and true or sent -- (false or nil)
	local person = C_QuestLog.GetLogIndexForQuestID(id) and personOf(unit)
	if not person then -- nothing is kept of a quest you don't have, nor of somebody the game won't name
		return game or sent or false
	end
	local on = person.on
	if sent ~= nil and sent ~= (person.sent[id] or false) then
		person.sent[id], on[id] = sent or nil, sent
	end
	if game then
		on[id] = true
	elseif game == false and isNear(unit, person) then
		on[id] = false
	end
	return on[id] or false
end

-- Once a second in a group, the window shut and in a fight too: who is close by, and what they have of every quest in your log, so it is
-- known by the time they go. Forgets who left the party, and the quests that left your log.
local asked, here = {}, {}
function P.Watch()
	if travelling then
		return
	end
	wipe(asked)
	wipe(here)
	local count, all = GetNumSubgroupMembers(), true
	for k = 1, count do
		local person, guid = personOf("party" .. k)
		if person then
			here[guid] = true
			isNear("party" .. k, person)
		else
			all = false
		end
	end
	for index = 1, (C_QuestLog.GetNumQuestLogEntries()) do
		local info = C_QuestLog.GetInfo(index)
		local id = info and not info.isHeader and readable(info.questID)
		if id then
			asked[id] = true
			local players = questiePlayers(id)
			for k = 1, count do
				onQuest("party" .. k, id, players)
			end
		end
	end
	for guid, person in pairs(people) do
		if all and not here[guid] then
			people[guid] = nil
		else
			for id in pairs(person.on) do
				if not asked[id] then
					person.on[id], person.sent[id] = nil, nil
				end
			end
		end
	end
end

-- Looks only while in a group. After a loading screen nobody is close by until they have been for a moment on the other side.
local ticker
local function follow(event)
	if event ~= "GROUP_ROSTER_UPDATE" then
		travelling = event == "PLAYER_LEAVING_WORLD"
		for _, person in pairs(people) do
			person.near = nil
		end
	end
	if travelling then
		return
	end
	if IsInGroup() then
		ticker = ticker or ns.Every(1, "party", P.Watch)
	else
		wipe(people)
		if ticker then
			ticker:Cancel()
			ticker = nil
		end
	end
end
for _, event in ipairs({ "GROUP_ROSTER_UPDATE", "PLAYER_LEAVING_WORLD", "PLAYER_ENTERING_WORLD" }) do
	ns.On(event, follow)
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
	local players = questiePlayers(r.id)
	for k = 1, size do
		local unit = "party" .. k
		if UnitExists(unit) and onQuest(unit, r.id, players) then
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
	local sent = questieHas(questiePlayers(id), m.unit)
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
