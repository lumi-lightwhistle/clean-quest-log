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
	T.ok(text:find("window 1042.6 x 540.8 units", 1, true), text)
	T.ok(text:find("p = 1.8750 px per unit", 1, true), text)
	T.ok(text:find("size 1954.9 x 1013.9", 1, true), text)
	T.ok(text:find("close box (1013.4, 4.5) 21.0 x 21.0", 1, true), text)
	T.ok(text:find("snapshot quests 37", 1, true), text)
	T.ok(text:find("abandon popup test: StaticPopup_Visible", 1, true), text)
end)

T.test("at another Scale the window's pixels are checked at that scale: 120% is 1.2 times the size, and passes",
	function()
		local text, fails, ns = run(nil, true, { scale = 120 })
		T.near(ns.frame:GetScale() * ns.Layout.k, 1.2, 1e-9, "the window at 120%")
		local mark, w, h, ew, eh = text:match("(%a+)|r window in pixels: [^\n]* size ([%d.]+) x ([%d.]+) %(expected "
			.. "([%d.]+) x ([%d.]+)%)")
		T.eq(mark, "ok", "the pixel line at 120%: " .. tostring(text:match("[^\n]*window in pixels[^\n]*")))
		T.near(tonumber(w), 1954.9 * 1.2, 0.1, "1.2 times the 100% width in pixels")
		T.near(tonumber(h), 1013.9 * 1.2, 0.1, "and height")
		T.near(tonumber(ew), tonumber(w), 0.1, "expected so")
		T.near(tonumber(eh), tonumber(h), 0.1)
		T.eq(fails, 0, text)
	end)

T.test("a window drawn at another scale than its Scale setting fails the pixel line (100% set, 120% drawn)", function()
	T.MockLog()
	T.FakeQuestie()
	local ns = T.Load({})
	ns.Show()
	ns.frame:SetScale(1.2 / ns.Layout.k) -- rescaled behind the setting's back
	local out, fails = ns.CheckLines()
	local text = table.concat(out, "\n")
	T.ok(text:find("FAIL|r window in pixels", 1, true),
		"a window at the wrong scale is caught: " .. tostring(text:match("[^\n]*window in pixels[^\n]*")))
	T.eq(fails, 1, text)
end)

T.test("the bar's channel fills the footer's section; no theme line; the chain's line while shut", function()
	local text, fails = run(nil, true)
	T.eq(fails, 0, text)
	T.eq(text:find("theme ", 1, true), nil, text)
	T.ok(text:find("xp channel (3.1, 525.0) 1036.4 x 10.0", 1, true), text)
	T.eq(text:find("xp bar (", 1, true), nil, text)
	T.ok(text:find("chain shut", 1, true), text)
end)

T.test("chain open: the window, close box, title, cog, the drawer over the map, its final reward", function()
	for _, db in ipairs({ {}, { theme = "default", themeDetail = "full" } }) do -- an old save's theme: dropped
		local _, _, ns = run(nil, true, db)
		ns.SetDrawer(true)
		local out, fails = ns.CheckLines()
		local text = table.concat(out, "\n")
		T.eq(fails, 0, text)
		T.ok(text:find("window 1042.6 x 540.8 units (layout 1042.6 x 540.77)", 1, true), text)
		T.ok(text:find("close box (1013.4, 4.5)", 1, true), text)
		T.ok(text:find("chain pane (467.1, 56.6) 236.0 x", 1, true), text)
		T.eq(text:find("final reward", 1, true), nil, "no final reward known: no foot to check")
		T.ok(text:find("size 1954.9 x 1013.9", 1, true), text)
	end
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
	WOW.missingAtlas.QuestDetailsBackgrounds = true
	ABANDON_QUEST_CONFIRM_WITH_ITEMS = nil
	local text, fails = run(nil, false)
	T.eq(fails, 2, text)
	T.ok(text:find("missing QuestDetailsBackgrounds", 1, true), text)
end)
