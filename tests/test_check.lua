-- check: /cql check and /cql check <questID> run without errors offline, print their sections, and report the
-- window and the anchors in pixels from the stand-in's numbers.
local function run(id, show, db)
	T.MockLog()
	T.FakeQuestie()
	local ns = T.Load({ db = db })
	if show then
		ns.Show()
	end
	local out, fails = ns.CheckLines(id)
	return table.concat(out, "\n"), fails, ns
end

T.test("window hidden: asks for it to be opened", function()
	local text, fails = run(nil, false)
	T.ok(text:find("open the window", 1, true), text)
	T.eq(fails, 0, text)
end)

T.test("window shown: boxes, absolute size and snapshot", function()
	local text, fails = run(nil, true)
	T.eq(fails, 0, text)
	T.ok(text:find("window 836.0 x 558.0 units", 1, true), text)
	T.ok(text:find("p = 1.8750 px per unit", 1, true), text)
	T.ok(text:find("size 1567.5 x 1046.2", 1, true), text)
	T.ok(text:find("close box (812.0, 4.5) 21.0 x 21.0", 1, true), text)
	T.ok(text:find("snapshot quests 37", 1, true), text)
	T.ok(text:find("abandon popup test: StaticPopup_Visible", 1, true), text)
end)

T.test("the theme line, the bar that shows and the tab's closed x follow the theme", function()
	local text, fails = run(nil, true)
	T.ok(text:find("theme classic (art false, NineSlice true)", 1, true), text)
	T.ok(text:find("xp bar (", 1, true), text)
	T.ok(text:find("(closed 834.0, open 1084)", 1, true), text)
	text, fails = run(nil, true, { theme = "default", themeDetail = "trimmed" })
	T.eq(fails, 0, text)
	T.ok(text:find("theme default, trimmed (art true, NineSlice false)", 1, true), text)
	T.ok(text:find("xp rim (17.0, 514.2) 805.0 x 30.0", 1, true), text)
	T.eq(text:find("xp bar (", 1, true), nil, text)
	T.ok(text:find("(closed 849.3, open 1084)", 1, true), text)
end)

T.test("with a quest ID: the membership report", function()
	local text = run(6184, true)
	T.ok(text:find("quest 6184: found by snapshot true, IsOnQuest true", 1, true), text)
end)

T.test("the slash command prints it", function()
	run(nil, true)
	SlashCmdList.CLEANQUESTLOG("check 6184")
	local all = table.concat(WOW.printed, "\n")
	T.ok(all:find("check: all pass", 1, true), all)
	local saved = CleanQuestLogDB.checks
	T.eq(#saved, 1)
	T.eq(saved[1].quest, 6184)
	T.eq(saved[1].lines[#saved[1].lines], "check: all pass")
	T.ok(not saved[1].lines[1]:find("|c", 1, true), "colour codes stripped")
	for _ = 1, 6 do
		SlashCmdList.CLEANQUESTLOG("check")
	end
	T.eq(#CleanQuestLogDB.checks, 5, "the last five runs")
	SlashCmdList.CLEANQUESTLOG("")
	T.eq(T.ns.frame:IsShown(), false, "/cql toggles")
end)

T.test("a missing atlas and a missing global string fail", function()
	WOW.missingAtlas.QuestLogBackground = true
	ABANDON_QUEST_CONFIRM_WITH_ITEMS = nil
	local text, fails = run(nil, false)
	T.eq(fails, 2, text)
	T.ok(text:find("missing QuestLogBackground", 1, true), text)
end)
