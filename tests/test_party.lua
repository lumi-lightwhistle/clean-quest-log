-- party: how far the others in your party are, under their names in the party pill's tooltip (UI/Frame/PartyPill.lua,
-- Data/Party.lua's P.Progress): from the game for those near you, from Questie for the rest; and the pill's own finish.
local PLAYER, GOAL = 18, 8

-- The log open in a party of Ana and Bo, both on the first quest with two goals or more; `sent`: what Questie has of quest id.
local function open(sent)
	T.MockLog()
	T.FakeQuestie()
	local ns = T.Load({ cdb = { selected = 6184 } })
	ns.Show()
	WOW.RunTimers()
	local quest
	for _, q in ipairs(ns.M.quests) do
		quest = quest or q.goals and #q.goals > 1 and q or nil
	end
	T.ok(quest, "fixture: a quest with two goals")
	WOW.inGroup = true
	WOW.party = { { name = "Ana", full = "Ana-Realm", quests = { [quest.id] = true } },
		{ name = "Bo", full = "Bo-Other", quests = { [quest.id] = true } } }
	WOW.addons.Questie = true
	local old = QuestieLoader.ImportModule
	QuestieLoader.ImportModule = function(self, name)
		if name == "QuestieComms" then
			return { GetQuest = function(_, id)
				return sent and sent[id]
			end }
		end
		return old(self, name)
	end
	ns.CheckListParty()
	return ns, quest
end

local function says(ns, id, k)
	local goals = ns.Party.Progress(id, (ns.Party.Who({ id = id })))[k]
	local out = {}
	for i, g in ipairs(goals or {}) do
		out[i] = g.text .. (g.done and " +" or "")
	end
	return goals and table.concat(out, " | ") .. (goals.ready and " READY" or "") or "nothing"
end

local function near(name, ...)
	local out = { { type = PLAYER, leftText = name, guid = "Player-1-" .. name } }
	for _, l in ipairs({ ... }) do
		out[#out + 1] = { type = GOAL, leftText = l[1], completed = l[2] }
	end
	return out
end

T.test("a goal's line with somebody else's count: the name, their count, never yours", function()
	local Line = T.Load({ noLogin = true }).Logic.GoalLine
	for _, c in ipairs({
		{ "Skeletal Fragments: 2/15", 9, 15, "Skeletal Fragments: 9/15" },
		{ "2/15 Skeletal Fragments", 9, 15, "Skeletal Fragments: 9/15" },
		{ "Loups : 2/5 morts", 3, 5, "Loups : 3/5 morts" }, -- its count in the middle
		{ "Loups : 2/5 morts", nil, nil, "Loups : morts" },
		{ "Skeletal Fragments: 2/15", nil, nil, "Skeletal Fragments" },
		{ "Speak with Myranda", 0, 1, "Speak with Myranda: 0/1" },
	}) do
		T.eq(Line(c[1], c[2], c[3]), c[4], c[1])
	end
end)
-- your own count shown as theirs
T.catches('count and " " .. count or ""', '"%0"')

T.test("how far each member is: the game's word on those near you, Questie's on the rest, in the log's own words", function()
	local sent = {}
	local ns, q = open(sent)
	local a, b = q.goals[1].name, q.goals[2].name
	T.eq(says(ns, q.id, 1), "nothing", "near nobody and Questie silent: not known")
	sent[q.id] = { ["Bo-Other"] = { { fulfilled = 1, required = 7, finished = false }, { fulfilled = 3, required = 3, finished = true } } }
	T.eq(says(ns, q.id, 2), a .. ": 1/7 | " .. b .. ": 3/3 +", "Questie's counts, the goals' names as your log has them")
	T.eq(says(ns, q.id, 1), "nothing", "and only of who sent them")
	sent[q.id].Ana = { { fulfilled = 7, required = 7 }, { fulfilled = 3, required = 3 } }
	T.eq(says(ns, q.id, 1), a .. ": 7/7 + | " .. b .. ": 3/3 + READY", "a member filed without a realm")
	WOW.progress[q.id] = near("Ana", { " - Wolves: 4/7", false }, { "Pelts: 3/3", true })
	T.eq(says(ns, q.id, 1), "Wolves: 4/7 | Pelts: 3/3 +", "near you: the game's, before what Questie last heard")
	T.eq(says(ns, q.id, 2), a .. ": 1/7 | " .. b .. ": 3/3 +", "who isn't near still by Questie")
	WOW.progress[q.id][2].leftText = nil
	T.eq(says(ns, q.id, 1), a .. ": 7/7 + | " .. b .. ": 3/3 + READY", "a line the game keeps to itself: Questie's instead, never half a list")
end)
-- a member near you with a hidden goal called done
T.catches("goals.unread or #goals == 0", "#goals == 0")
-- Questie's older news before the game's own
T.catches("not goals or goals.unread", "true or goals.unread")
-- a member that isn't on it by Questie given another's goals
T.catches("if first and (first == full or first == short) then", "if true then")

T.test("two of one name from two realms: each their own progress", function()
	local sent = {}
	local ns, q = open(sent)
	WOW.party[2].name, WOW.party[2].full = "Ana", "Ana-Other"
	sent[q.id] = { ["Ana-Realm"] = { { fulfilled = 1, required = 7 } }, ["Ana-Other"] = { { fulfilled = 2, required = 7 } } }
	T.eq(says(ns, q.id, 1), q.goals[1].name .. ": 1/7")
	T.eq(says(ns, q.id, 2), q.goals[1].name .. ": 2/7")
end)
T.catches("if full and players[full] then", "if false then")

T.test("a step that isn't in your log: Questie's counts with its own names for the goals", function()
	local sent = {}
	local ns = open(sent)
	ns.Questie.Objectives = function()
		return { { name = "Skeletal Fragments" } }
	end
	sent[900001] = { ["Bo-Other"] = { { fulfilled = 9, required = 15 }, { fulfilled = 0, required = 1 } } }
	T.eq(says(ns, 900001, 1), "Skeletal Fragments: 9/15 | Goal 2: 0/1", "one without a name: its number")
end)
T.catches("text = names[i] and names[i].name or", "text =")

T.test("the tooltip: each goal under its member's name, green when done, one line once all are; a quest with none says nothing", function()
	local sent = {}
	local ns, q = open(sent)
	WOW.progress[q.id] = near("Ana", { "Wolves: 4/7", false }, { "Pelts: 3/3", true })
	local row = T.rowFor(ns, q.id)
	local pill = row.pill
	WOW.RunScript(pill, "OnEnter")
	local function said()
		local out = {}
		for i, l in ipairs(WOW.tooltip.lines) do
			out[i] = l.text
		end
		return table.concat(out, " | ")
	end
	T.eq(said(), "On this quest | Ana |    Wolves: 4/7 |    Pelts: 3/3 | Bo |    Progress shows when they're nearby | The whole party")
	local lines, C = WOW.tooltip.lines, ns.C
	T.near(lines[3].r, 1, 0.01, "to do: white")
	T.near(lines[4].r, C.done[1], 0.01, "done: green")
	T.near(lines[6].r, C.trayLabel[1], 0.01, "not known: grey")
	-- a still pointer: the news a second later, and nothing drawn again without any
	local drawn, clear = 0, GameTooltip.ClearLines
	GameTooltip.ClearLines = function(...)
		drawn = drawn + 1
		return clear(...)
	end
	WOW.Advance(2.1)
	T.eq(drawn, 0, "the same: left alone")
	WOW.progress[q.id][2].leftText, WOW.progress[q.id][2].completed = "Wolves: 7/7", true
	WOW.Advance(1.1)
	T.eq(drawn, 1)
	T.eq(said(), "On this quest | Ana |    Ready to turn in | Bo |    Progress shows when they're nearby | The whole party")
	WOW.RunScript(pill, "OnLeave")
	WOW.progress[q.id] = nil
	WOW.Advance(2.1)
	T.eq(drawn, 1, "shut: nothing more")
	GameTooltip.ClearLines = clear
	local goals = q.goals
	q.goals = nil
	WOW.RunScript(pill, "OnEnter")
	T.eq(said(), "On this quest | Ana | Bo | The whole party", "nothing to count: the names alone")
	q.goals = goals
end)
-- an open tooltip keeps the old count
T.catches("\t\tns.CheckPartyTip()\n", "")
-- drawn again every second
T.catches("~= open.said then", "~= nil then")
-- a quest with nothing to count promises progress nearby
T.catches("or mine and not mine.goals and {} or nil", "")
-- finished goals listed on instead of the one line
T.catches("goals.ready = #goals > 0", "goals.ready = false")

T.test("the pill is the tracker's Teal rim: gold at the top to teal at the foot, one whole pixel thick, round ends level with it", function()
	local ns, q = open()
	local p = T.rowFor(ns, q.id).pill
	local L = ns.Layout
	local px = ns.Pixel() * L.k
	T.near(p.top:GetHeight(), px, 1e-6)
	T.near(p.foot:GetHeight(), px, 1e-6)
	T.near(p.ends[1].rim:GetHeight(), p:GetHeight(), 1e-6, "an end as high as the pill")
	T.near(p.ends[1].hole:GetHeight() * L.party.hole, p:GetHeight() - 2 * px, 1e-6, "its hole leaves the same line above and below")
	T.eq(p.ends[2].rim._masks[1], p.ends[2].hole)
	local g = p.ends[1].rim._calls.SetGradient -- the way, its foot, its top
	for i, key in ipairs({ "r", "g", "b" }) do
		T.near(g[2][key], ns.C.partyRim[i], 1e-6, "teal at the foot")
		T.near(g[3][key], ns.C.party[i] * L.party.lit, 1e-6, "gold at the top")
	end
	-- the window at another scale: the line is a whole pixel there too
	local was = ns.Pixel
	ns.Pixel = function()
		return was() * 1.5
	end
	ns.SetPartyPill(p, p.party, p.quest)
	T.near(p.top:GetHeight(), px * 1.5, 1e-6)
	T.near(p.fill:GetHeight(), p:GetHeight() - 3 * px, 0.01)
end)
T.catches("if pill.px == ns.Pixel() then", "if pill.px then")
-- the outline upside down
T.catches("[pill.ends[1].rim] = { lit, C.partyRim }", "[pill.ends[1].rim] = { C.partyRim, lit }")

----------------------------------------
-- The number holds still (docs/decisions/party.md): being out of sight isn't news
----------------------------------------
-- The log shut, in a party of Ana and Bo, looked at once a second from when they came.
local function follow(sent)
	local ns, q = open(sent)
	ns.Hide()
	for _, m in ipairs(WOW.party) do
		m.quests = {}
	end
	for _, group in ipairs({ false, true }) do -- (what the open log saw of them forgotten)
		WOW.inGroup = group
		WOW.Fire("GROUP_ROSTER_UPDATE")
	end
	return ns, q.id, WOW.party[1], WOW.party[2], function(id)
		return #ns.Party.Who({ id = id or q.id })
	end
end

T.test("a member who goes out of sight keeps their quests, and one come back is asked once the game has them", function()
	local ns, id, ana, bo, count = follow({})
	ana.quests[id], bo.quests[id] = true, true
	WOW.Advance(4)
	T.eq(count(), 2, "both close by, with the log shut")
	ana.away, bo.away = true, true
	T.eq(count(), 2, "gone to another zone")
	WOW.Advance(60)
	T.eq(count(), 2, "a minute later")
	ana.away, ana.quests = nil, {} -- in sight again, her quests still to come
	T.eq(count(), 2, "just come back")
	WOW.Advance(2)
	T.eq(count(), 2, "a moment later")
	ana.quests[id] = true
	WOW.Advance(4)
	ana.quests[id] = nil
	T.eq(count(), 2, "handed in close by: a no has to hold")
	WOW.Advance(1)
	ana.away = true
	WOW.Advance(5)
	T.eq(count(), 2, "one that came as she went out of sight is nothing")
	ana.away = nil
	T.eq(count(), 2, "nor once she is back")
	WOW.Advance(5)
	T.eq(count(), 1, "it holds while she stays")
	bo.away, bo.quests = nil, {}
	WOW.Advance(5)
	T.eq(count(), 0, "handed in far away: known once you meet")
	WOW.party = { ana }
	ana.name, ana.quests = "Cid", {}
	WOW.Advance(1)
	T.eq(count(), 0, "another in their place starts from nothing")
end)
-- the no about one out of sight believed; one just come close believed too soon; never believed
T.catches("game == false and not travelling and answer(pcall(UnitIsVisible, unit))", "game == false and not travelling")
T.catches("GetTime() - no[id] >= HOLD", "true")
T.catches("GetTime() - no[id] >= HOLD", "false")
-- a no from before they went out of sight counted on
T.catches("	else\n		no[id] = nil\n", "	elseif false then\n		no[id] = nil\n")
-- learnt only while the log is open
T.catches('ns.Every(1, "party", P.Watch)', 'ns.Every(1, "party", function() end)')

T.test("Questie's news of one far away counts, both ways; close by the game knows better, also once they go again", function()
	local sent = {}
	local ns, id, ana, _, count = follow(sent)
	ana.away = true
	WOW.party[2] = nil
	T.eq(count(), 0, "far away from the start: not known")
	sent[id] = { ["Ana-Realm"] = {} }
	T.eq(count(), 1, "taken")
	sent[id] = nil
	T.eq(count(), 0, "handed in")
	sent[id] = { ["Ana-Realm"] = {} }
	T.eq(count(), 1, "taken again")
	ana.away = nil
	WOW.Advance(5)
	T.eq(count(), 0, "Questie missed that it went")
	ana.away = true
	WOW.Advance(5)
	T.eq(count(), 0, "and that holds when she goes")
	ana.away = nil
	WOW.Advance(5)
	sent[900001] = { ["Ana-Realm"] = {} }
	T.eq(count(900001), 1, "a step that isn't in your log: Questie's word")
	WOW.now = WOW.now + 5
	T.eq(count(900001), 1, "whatever the game says of it")
	sent[900001] = nil
	T.eq(count(900001), 0, "and nothing kept of it")
end)
-- Questie's old yes taken for news each time
T.catches("sent ~= nil and sent ~= (person.sent[id] or false)", "sent ~= nil")
-- a step you don't have remembered
T.catches("C_QuestLog.GetLogIndexForQuestID(id) and personOf(unit)", "personOf(unit)")

T.test("Questie's public way to ask, once it has one: that and not its insides, and no answer isn't a no", function()
	local sent = {}
	local _, id, ana, bo, count = follow(sent)
	ana.away, bo.away = true, true
	sent[id] = { ["Bo-Other"] = {} }
	local progress
	rawset(_G, "Questie", { API = { GetPartyQuestProgress = function()
		return progress
	end } })
	T.eq(count(), 0, "not ready yet")
	progress = { ["Ana-Realm"] = {} }
	T.eq(count(), 1)
	progress = nil
	T.eq(count(), 1, "no answer")
	progress = {}
	T.eq(count(), 0, "nobody is")
	rawset(_G, "Questie", nil)
end)
T.catches('type(api.GetPartyQuestProgress) == "function"', "false")

T.test("your own loading screen changes nothing, and out of a group nothing is looked at", function()
	local ns, id, ana, _, count = follow({})
	ana.quests[id] = true
	WOW.Advance(4)
	for _, looked in ipairs({ false, true }) do
		ana.quests[id] = nil
		WOW.Advance(1)
		WOW.Fire("PLAYER_LEAVING_WORLD")
		WOW.Advance(4)
		T.eq(looked and count() or 1, 1, "in it")
		WOW.Advance(4)
		T.eq(looked and count() or 1, 1, "still")
		WOW.Fire("PLAYER_ENTERING_WORLD")
		T.eq(count(), 1, "just out of it")
		WOW.Advance(2)
		T.eq(count(), 1, "before the game has caught up")
		ana.quests[id] = true
		WOW.Advance(4)
	end
	local looks, size = 0, GetNumSubgroupMembers
	GetNumSubgroupMembers = function()
		looks = looks + 1
		return size()
	end
	WOW.Advance(3)
	T.ok(looks >= 2, "in a group: once a second")
	looks = 0
	WOW.inGroup = false
	WOW.Fire("GROUP_ROSTER_UPDATE")
	WOW.Advance(3)
	T.eq(looks, 0, "solo")
	GetNumSubgroupMembers = size
end)
T.catches("			wipe(person.no)\n", "")
T.catches("			ticker:Cancel()\n", "")
-- somebody still in sight in your loading screen believed
T.catches("game == false and not travelling and", "game == false and")
