-- The helper for Clean Quest Log's own list of the quests with a choice (docs/RELEASING.md, "What quests give"). No part of the add-on: its folder
-- is copied into Interface/AddOns by hand and taken out again. After login it asks the game's server about every quest there may be, a few at a
-- time and never in a fight, so all of them are in the game's file of quests once the game is shut (tools/quest_choices.py reads it).
-- /cqlquests: each quest of the list as the game has it now, and as the add-on shows it.
local N = CleanQuestLog._internal
local OPEN, WAIT, NEAR = 24, 5, 30 -- how many are asked at a time; seconds to wait for one; how far round a new quest others are looked for
local f, ids, waiting, open, at, last = CreateFrame("Frame"), {}, {}, 0, 0, 0

local function say(text, ...)
	print("|cff62d3efCQLQuests:|r " .. text:format(...))
end

----------------------------------------
-- Asking
----------------------------------------
-- Every number that may be a quest's and that the game hasn't got yet: all of the old game's, all that Questie or the list has, and
-- those beside a new one.
local function gather()
	local want = {}
	local function add(id)
		for i = id < 10000 and id or id - NEAR, id < 10000 and id or id + NEAR do
			want[i] = true
		end
	end
	for id = 1, 9999 do
		add(id)
	end
	local lib = N.Questie.Lib()
	for _, id in ipairs(lib and lib.Quest.GetAllIds() or {}) do
		add(id)
	end
	for id in N.QUEST_CHOICES:gmatch("(%d+)=") do
		add(tonumber(id))
	end
	for id in pairs(want) do
		ids[#ids + 1] = not HaveQuestRewardData(id) and id or nil
	end
	table.sort(ids)
end

local function tick(_, dt)
	at = at + dt
	if at < 0.1 or InCombatLockdown() then
		return
	end
	at = 0
	local now = GetTime()
	for id, t in pairs(waiting) do
		if now - t > WAIT then -- no answer: no such quest
			waiting[id], open = nil, open - 1
		end
	end
	for _ = 1, 3 do
		if open < OPEN and ids[last + 1] then
			last, open = last + 1, open + 1
			waiting[ids[last]] = now
			C_QuestLog.RequestLoadQuestByID(ids[last])
		end
	end
	if open == 0 and not ids[last + 1] then
		f:SetScript("OnUpdate", nil)
		say("done. Shut the game, then: python tools/quest_choices.py")
	end
end

f:RegisterEvent("PLAYER_LOGIN")
f:RegisterEvent("QUEST_DATA_LOAD_RESULT")
f:SetScript("OnEvent", function(_, event, id)
	if event == "PLAYER_LOGIN" then
		C_Timer.After(20, function() -- (Questie is ready by then)
			gather()
			say("asking about %d numbers, some %d minutes. Play on.", #ids, math.ceil(#ids / 1500))
			f:SetScript("OnUpdate", tick)
		end)
	elseif waiting[id] then
		waiting[id], open = nil, open - 1
	end
end)

----------------------------------------
-- /cqlquests
----------------------------------------
local function text(list)
	local t = {}
	for i, it in ipairs(list or {}) do
		t[i] = it.id .. (it.count ~= 1 and "x" .. it.count or "")
	end
	return list and list.n .. ":" .. table.concat(t, ",") or "nothing"
end

SLASH_CQLQUESTS1 = "/cqlquests"
SlashCmdList.CQLQUESTS = function()
	local all, some, none, unasked, other = 0, 0, 0, 0, {}
	for id, what in N.QUEST_CHOICES:gmatch("(%d+)=(%S+)") do
		id = tonumber(id)
		local listed, n = GetNumQuestLogChoices(id, true) or 0, tonumber(what:match("^%d+"))
		if not HaveQuestRewardData(id) then
			unasked = unasked + 1
		elseif listed >= n then
			all = all + 1
		elseif listed > 0 then
			some = some + 1
		else
			none = none + 1
		end
		local shown = text((N.GivesOf(id)))
		if shown ~= what then
			other[#other + 1] = ("%d: %s, list %s"):format(id, shown, what)
		end
	end
	say("the game lists all choices of %d quests, some of %d, none of %d; %d not asked for yet", all, some, none, unasked)
	say("the add-on shows something else than the list for %d", #other)
	for i = 1, math.min(#other, 10) do
		say("  " .. other[i])
	end
end
