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
	T.ok(text:find("close box (1017.1, 6.7) 16.7 x 16.7", 1, true), text)
	T.ok(text:find("snapshot quests 37", 1, true), text)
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
-- p from the screen width
T.catches("local p = ph / uh", "local p = pw / uh")
-- the window's pixels checked against 100 % at any Scale
T.catches('p * ns.Setting("scale") / 100', "p")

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
-- the pixels expected from the window's own scale (a wrong scale passes)
T.catches('p * ns.Setting("scale") / 100', "p * f:GetScale() * L.k")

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
		T.ok(text:find("close box (1017.1, 6.7)", 1, true), text)
		T.ok(text:find("chain pane (467.1, 56.6) 236.0 x", 1, true), text)
		T.ok(text:find("final reward", 1, true), "its foot: " .. text)
		T.ok(text:find("size 1954.9 x 1013.9", 1, true), text)
	end
end)

T.test("the docked map in words, and the map it shows", function()
	local w = T.FakeMap()
	WOW.playerMap = 1453
	local text, _, ns = run(nil, true)
	T.ok(text:find("map: opening, showing none of ours", 1, true), text)
	w.deliver()
	text = table.concat(ns.CheckLines(), "\n")
	T.ok(text:find("map: docked, showing 1453", 1, true), text)
	WOW.playerMap = nil
end)
T.catches("local out = { D.at.is }", "local out = {}")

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

T.test("what the game doesn't have fails, by name: what the code reads (App/GameNames.lua), what it asks for by a text", function()
	T.ExpectErrors()
	WOW.missingAtlas["spellbook-page-right-c60"] = true
	SOUNDKIT.IG_QUEST_LOG_OPEN = nil
	QuestLogPopupDetailFrame, OpenWorldMap = CreateFrame("Frame"), nil -- (hooked where the game has the popup)
	QuestLogPopupDetailFrame:Hide()
	local text, fails, ns = run(nil, true)
	local n = tonumber(text:match("|r the game's names (%d+)/%1\n"))
	T.ok(n and n > 100, "all there: " .. text)
	T.ok(text:find("events, art, sounds, hooks: the game doesn't have ", 1, true), text)
	for _, name in ipairs({ "spellbook-page-right-c60", "IG_QUEST_LOG_OPEN", "OpenWorldMap" }) do
		T.ok(text:find(name, 1, true), name .. ": " .. text)
	end
	T.eq(fails, 1)
	local known = #ns.refused
	ns.Hide()
	ns.Show()
	T.eq(#ns.refused, known, "said once, however often it is asked for")
	ABANDON_QUEST_CONFIRM_WITH_ITEMS, C_Reputation, Enum.GameRule.WorldMapDisabled, GameTooltip.SetItemByID = nil, nil, nil, nil
	local out
	out, fails = ns.CheckLines()
	text = table.concat(out, "\n")
	T.ok(text:find(("the game's names %d/%d: missing ABANDON_QUEST_CONFIRM_WITH_ITEMS, C_Reputation.GetFactionDataByID, "
		.. "Enum.GameRule.WorldMapDisabled, GameTooltip.SetItemByID\n"):format(n - 4, n), 1, true), text)
	T.eq(fails, 2)
end)
-- a function gone from one of the game's tables passes
T.catches(" or of[word] == nil then", " then")
-- a sound the game no longer has dropped without a word
T.catches("SOUNDKIT[name] or ns.Refused(name)", "SOUNDKIT[name]")
-- a hook on a function that is gone dropped without a word
T.catches("if not pcall(hooksecurefunc, of or _G, name, fn) then\n\t\tns.Refused(name)", "if not pcall(hooksecurefunc, of or _G, name, fn) then")
