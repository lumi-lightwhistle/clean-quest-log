-- snapshot: grouping, ready, counts, ready XP, tag / elite, goal text; the /cql check <questID> membership report with
-- the stub's header collapsed and expanded, whether or not collapsed headers hide quests.
local function build()
	return T.ns.Snapshot.Build()
end

T.test("the mock's log: zones in order, counts, ready and ready XP", function()
	local D = T.MockLog()
	T.Load()
	local M = build()
	T.eq(M.count, #D.quests)
	T.eq(M.count, 37)
	T.eq(M.max, 40)
	T.eq(M.gameCount, 37)
	T.same(M.zones, D.zones)
	local ready, xp = 0, 0
	for _, q in ipairs(D.quests) do
		if q.state == "ready" then
			ready, xp = ready + 1, xp + q.xp
		end
	end
	T.eq(M.readyN, ready)
	T.eq(M.readyN, 16, "the mock's badge")
	T.eq(M.readyXP, 73510, "the mock's '+73,510 XP'")
	T.eq(M.byId[6184].zone, "Western Plaguelands")
	T.eq(M.byId[6184].ready, true)
	local first
	for _, q in ipairs(D.quests) do
		if q.zone == "Azshara" then
			first = first or q.id
		end
	end
	T.eq(M.byZone["Azshara"][1].id, first, "log order inside a zone")
	T.eq(M.player.level, 56)
end)

T.test("tags, elite and goal names", function()
	WOW.SetLog({ { name = "Zone",
		{ id = 1, title = "Dungeon quest", level = 58, tag = "Dungeon", objectives = { { "Claws of the Great Bear", 0, 1 } } },
		{ id = 2, title = "Elite quest", level = 58, elite = true, objectives = { { "Thundering Charge", 3, 8 } } },
		{ id = 3, title = "Elite dungeon", level = 58, tag = "Dungeon", elite = true },
		{ id = 4, title = "PvP", level = 60, tag = "PvP" },
		{ id = 5, title = "Plain", level = 50 },
	} })
	T.Load()
	local M = build()
	T.eq(M.byId[1].tag, "Dungeon")
	T.eq(M.byId[1].elite, false)
	T.eq(M.byId[2].tag, nil, "the elite group tag is not a type")
	T.eq(M.byId[2].elite, true)
	T.eq(M.byId[3].tag, "Dungeon")
	T.eq(M.byId[3].elite, true)
	T.eq(M.byId[4].tag, "PvP")
	T.eq(M.byId[5].tag, nil)
	T.eq(M.byId[1].goals[1].name, "Claws of the Great Bear")
	T.eq(M.byId[2].goals[1].have, 3)
	T.eq(M.byId[2].goals[1].need, 8)
	T.eq(M.byId[5].goals, nil)
end)

T.test("hidden, task and header-less entries", function()
	WOW.SetLog({ { name = "Zone", { id = 1, title = "A", level = 1 }, { id = 2, title = "Hidden", level = 1, hidden = true },
		{ id = 3, title = "Task", level = 1, task = true } } })
	T.Load()
	local M = build()
	T.eq(M.count, 1)
	T.eq(M.byId[2], nil)
	T.eq(M.byId[3], nil)
end)

local function report(id)
	local lines = T.ns.Snapshot.Report(id)
	return table.concat(lines, "\n")
end

local LOG = { { name = "Elwynn", { id = 10, title = "Ready one", level = 5, complete = true, xp = 450 },
	{ id = 11, title = "Other", level = 6, xp = 300 } }, { name = "Westfall", { id = 20, title = "West", level = 12 } } }

T.test("membership report, headers expanded", function()
	WOW.SetLog(LOG)
	T.Load()
	local text = report(10)
	T.ok(text:find("snapshot quests 3, game count 3", 1, true), text)
	T.ok(text:find("found by snapshot true, IsOnQuest true", 1, true), text)
	T.ok(text:find('header "Elwynn" collapsed false', 1, true), text)
	T.ok(text:find("GetQuestLogRewardXP(id) 450, with it selected 450", 1, true), text)
end)

T.test("membership report, header collapsed, quests still listed", function()
	WOW.SetLog(LOG)
	WOW.Collapse("Elwynn", true)
	T.Load()
	local text = report(10)
	T.ok(text:find("snapshot quests 3, game count 3", 1, true), text)
	T.ok(text:find("found by snapshot true, IsOnQuest true", 1, true), text)
	T.ok(text:find('header "Elwynn" collapsed true', 1, true), text)
end)

T.test("membership report, header collapsed and hiding its quests", function()
	WOW.SetLog(LOG)
	WOW.Collapse("Elwynn", true)
	WOW.collapseHides = true
	T.Load()
	local text = report(10)
	T.ok(text:find("snapshot quests 1, game count 3", 1, true), text)
	T.ok(text:find("found by snapshot false, IsOnQuest true", 1, true), text)
	T.eq(T.ns.Snapshot.Build().readyN, 0, "a hidden ready quest drops out of the count")
end)

T.test("membership report, XP read through the selection", function()
	WOW.SetLog(LOG)
	WOW.xpSelected = true
	WOW.selected = 20
	T.Load()
	local text = report(10)
	T.ok(text:find("GetQuestLogRewardXP(id) 0, with it selected 450", 1, true), text)
	T.eq(WOW.selected, 20, "selection restored")
end)

T.test("xpBySelect reads under select-read-restore, never in combat", function()
	WOW.SetLog(LOG)
	WOW.xpSelected = true
	WOW.selected = 20
	local ns = T.Load()
	ns.Snapshot.xpBySelect = true
	local M = build()
	T.eq(M.byId[10].xp, 450)
	T.eq(M.readyXP, 450)
	T.eq(WOW.selected, 20)
	WOW.EnterCombat("event-first")
	local before = #WOW.selectCalls
	M = build()
	T.eq(#WOW.selectCalls, before, "no selection change in combat")
	T.eq(M.byId[10].xp, 450, "the last value out of combat is kept")
end)
