-- gate: the model is rebuilt only when it changes (an event that changes nothing keeps it and draws nothing); XP
-- alone moves the bar and the tray, a level change takes the full path; the refreshes that used to ride along on
-- every rebuild have their own triggers; nothing redraws for an item while the window is hidden.
local function open(sel, pane)
	T.MockLog()
	if pane then -- the chain pane shown (it needs Questie)
		T.FakeQuestie()
	end
	local ns = T.Load({ cdb = { selected = sel or 6184, drawerWant = pane or nil } })
	ns.Show()
	WOW.RunTimers()
	WOW.Advance(1)
	return ns
end

-- The same, the chain pane shut with a chain to show.
local function openShut()
	local ns = open(nil, true)
	ns.SetDrawer(false)
	WOW.Advance(1)
	T.ok(ns.SelectedChain(), "the quest has a chain")
	T.eq(ns.DrawerIsOpen(), false, "the chain pane is shut")
	return ns
end

-- Counts calls to ns[name] from now on (the add-on looks its ns functions up at call time).
local function counter(ns, name)
	local n, real = { 0 }, ns[name]
	ns[name] = function(...)
		n[1] = n[1] + 1
		return real(...)
	end
	return n
end

local rowFor = T.rowFor

T.test("an event that changes nothing keeps the model and draws nothing", function()
	local ns = open()
	local M, drawn = ns.M, counter(ns, "OnModel")
	for _, ev in ipairs({ "QUEST_LOG_UPDATE", "QUEST_WATCH_UPDATE", "QUEST_ACCEPTED", "QUEST_WATCH_LIST_CHANGED" }) do
		WOW.Fire(ev, 6184)
		WOW.NextFrame()
		WOW.Advance(0.6)
	end
	WOW.Fire("UNIT_QUEST_LOG_CHANGED", "player")
	WOW.Advance(0.6)
	T.eq(ns.M, M, "the same model")
	T.eq(drawn[1], 0, "nothing redrawn")
	WOW.Advance(ns.Input.WATCH_EVERY + 0.1)
	T.eq(drawn[1], 0, "the watchdog stays still too")
end)
-- every request rebuilds and redraws
T.catches("return (all or next(ids)) and ids or nil, all", "return ids, all")

T.test("one quest's change: every other keeps its table, the chains stay, the page and the chain of another quest aren't drawn", function()
	local ns = open(nil, true)
	local id
	for _, q in ipairs(ns.M.quests) do
		local o = WOW.quests[q.id].objectives
		if q.id ~= ns.S.sel and o and o[1] and o[1][2] < o[1][3] - 1 then
			id = q.id
			break
		end
	end
	T.ok(id, "fixture: another quest with a goal")
	ns.ShowViewParts("both") -- the list and the page in sight
	local M, chain = ns.M, ns.SelectedChain()
	local parts = {}
	for _, name in ipairs({ "RenderList", "RenderPage", "RenderXP", "RenderDrawer", "RenderButtons" }) do
		parts[name] = counter(ns, name)
	end
	local function drawn()
		local out = {}
		for name, n in pairs(parts) do
			out[name], n[1] = n[1] > 0 and n[1] or nil, 0
		end
		return out
	end
	local filled = 0
	for _, row in ipairs(ns.F.rows) do
		if row.title then
			hooksecurefunc(row.title, "SetText", function()
				filled = filled + 1
			end)
		end
	end
	local g = WOW.quests[id].objectives[1]
	g[2] = g[2] + 1
	WOW.Say("QUEST_LOG_UPDATE")
	T.ok(ns.M ~= M and ns.M.byId[id] ~= M.byId[id], "its own table is new")
	T.eq(ns.M.byId[id].goals[1].have, g[2])
	for i, q in ipairs(ns.M.quests) do
		T.ok(q.id == id or q == M.quests[i], q.id .. " as it was")
	end
	T.eq(ns.SelectedChain(), chain, "the chain as it was read")
	T.same(drawn(), { RenderList = 1, RenderXP = 1, RenderButtons = 1 })
	T.ok(filled <= 2, "its own row alone written again: " .. filled)
	g = WOW.quests[ns.S.sel]
	g.complete = not g.complete
	WOW.Say("QUEST_LOG_UPDATE")
	T.same(drawn(), { RenderList = 1, RenderPage = 1, RenderXP = 1, RenderDrawer = 1, RenderButtons = 1 }, "the open one's: all of it")
	T.eq(ns.SelectedChain(), chain, "still no other step")
	local tracked = ns.M.byId[ns.S.sel].tracked
	C_QuestLog[tracked and "RemoveQuestWatch" or "AddQuestWatch"](ns.S.sel)
	WOW.Say("QUEST_WATCH_LIST_CHANGED", ns.S.sel)
	T.eq(ns.M.byId[ns.S.sel].tracked, not tracked)
	T.same(drawn(), { RenderList = 1, RenderXP = 1, RenderButtons = 1 }, "the open one only tracked or not: its page doesn't say it")
	WOW.RemoveQuest(id)
	WOW.Say("QUEST_REMOVED", id)
	T.same(drawn(), { RenderList = 1, RenderPage = 1, RenderXP = 1, RenderDrawer = 1, RenderButtons = 1 }, "one gone: any part can show it")
	T.ok(ns.SelectedChain() ~= chain, "the chains read anew")
end)
-- each read of the log makes every quest anew
T.catches("return was and same(was, q) and was or q", "return q")
-- the page and the chain drawn for every quest's change
T.catches("elseif ids and not all and ids[ns.S.sel] ~= true then", "elseif false then")
-- the open quest's own change leaves its page
T.catches("elseif ids and not all and ids[ns.S.sel] ~= true then", "elseif ids and not all then")
-- a tick box draws the whole window
T.catches('S.Same(was, q, "tracked") and "tracked" or true', "true")
-- a quest gone from the log leaves the chains
T.catches("\t\tif all then\n\t\t\tns.Questie.Reset()\n", "\t\tif false then\n\t\t\tns.Questie.Reset()\n")

T.test("what a quest is tagged is asked for till the game says, then never again", function()
	T.MockLog()
	local asked, real, known = {}, C_QuestLog.GetQuestTagInfo, false
	C_QuestLog.GetQuestTagInfo = function(id)
		asked[id] = (asked[id] or 0) + 1
		return known and { tagID = 81, tagName = "Dungeon" } or nil
	end
	local ok, err = pcall(function()
		local ns = T.Load({ cdb = { selected = 6184 } })
		ns.Show()
		WOW.RunTimers()
		T.eq(ns.M.byId[6184].tag, nil, "not known yet")
		known = true
		WOW.Say("QUEST_LOG_UPDATE")
		T.eq(ns.M.byId[6184].tag, "Dungeon", "come late")
		asked[6184] = 0
		WOW.quests[6184].title = "Renamed"
		WOW.Say("QUEST_LOG_UPDATE")
		WOW.Advance(ns.Input.WATCH_EVERY + 0.1)
		T.eq(ns.M.byId[6184].title .. ", " .. ns.M.byId[6184].tag, "Renamed, Dungeon")
		T.eq(asked[6184], 0)
	end)
	C_QuestLog.GetQuestTagInfo = real
	assert(ok, err)
end)
-- every read asks for every tag
T.catches("if was and was.tagID then", "if false then")
-- a tag that comes late never does
T.catches("if was and was.tagID then", "if was then")

T.test("a chain's XP follows Questie's buffs at a show, a pick and a change of the log; in a fight, when Questie leaves them out, it stays", function()
	local ns = open(nil, true)
	local Q, bonus = ns.Questie, 1
	local real = Q.QuestXP
	Q.QuestXP = function(id)
		local xp = real(id)
		return xp and xp * bonus
	end
	Q.accessor.xp = Q.QuestXP
	local function own()
		for _, r in ipairs(ns.SelectedChain().rows) do
			if r.id == ns.S.sel then
				return r.xp
			end
		end
	end
	local plain = own()
	T.ok(plain and plain > 0, "fixture: XP")
	bonus = 2
	T.eq(own(), plain, "as read")
	ns.Hide()
	ns.Show()
	T.eq(own(), plain * 2, "a show")
	bonus = 3
	local other = ns.M.quests[1].id ~= 6184 and ns.M.quests[1] or ns.M.quests[2]
	WOW.quests[other.id].title = "Renamed"
	WOW.Say("QUEST_LOG_UPDATE")
	T.eq(own(), plain * 3, "a change of the log")
	ns.SelectQuest(other.id)
	bonus = 1
	ns.SelectQuest(6184)
	T.eq(own(), plain, "a pick")
	bonus = 2
	WOW.EnterCombat()
	WOW.quests[other.id].title = "Named again"
	WOW.Say("QUEST_LOG_UPDATE")
	T.eq(own(), plain, "a fight: as it was")
	WOW.LeaveCombat()
end)
-- the chains kept whatever your buffs say
T.catches("if r.id == id and r.xp == Q.QuestXP(id) and same then", "if r.id == id and same then")
-- a fight takes the buffs off the chain's XP
T.catches("if not c or ns.InCombat() then\n\t\treturn false", "if not c then\n\t\treturn false")

T.test("a quest whose XP only Questie knows keeps it through a fight", function()
	T.MockLog()
	T.FakeQuestie()
	local xp = GetQuestLogRewardXP
	GetQuestLogRewardXP = function(id)
		return id ~= 6184 and xp(id) or 0
	end
	local ok, err = pcall(function()
		local ns = T.Load({ cdb = { selected = 6184 } })
		local bonus, real = 3, ns.Questie.QuestXP
		ns.Questie.QuestXP = function(id)
			local n = real(id)
			return n and n * bonus
		end
		ns.Show()
		WOW.Advance(1)
		local was = ns.M.byId[6184].xp
		T.ok(was and was > 0, "fixture: Questie's XP")
		WOW.EnterCombat()
		bonus = 1
		WOW.Say("QUEST_LOG_UPDATE")
		T.eq(ns.M.byId[6184].xp, was, "in the fight")
		WOW.LeaveCombat()
		WOW.Say("QUEST_LOG_UPDATE")
		T.eq(ns.M.byId[6184].xp, was / 3, "after it as Questie says")
	end)
	GetQuestLogRewardXP = xp
	assert(ok, err)
end)
-- a fight takes the buffs off the quests' XP
T.catches("return was and ns.InCombat() and was.xp or ", "return ")

T.test("a real change still rebuilds: a title, the tracked flag, a goal's text", function()
	local ns = open()
	local id = ns.F.rows[2].data.q.id -- the first quest row (row 1 is its zone)
	WOW.quests[id].title = "Renamed Quest"
	WOW.Fire("QUEST_LOG_UPDATE")
	WOW.NextFrame()
	T.eq(ns.M.byId[id].title, "Renamed Quest")
	T.ok(rowFor(ns, id).title:GetText():find("Renamed", 1, true), "the row shows the new title")
	local was = ns.M.byId[id].tracked
	if was then
		C_QuestLog.RemoveQuestWatch(id)
	else
		C_QuestLog.AddQuestWatch(id)
	end
	WOW.Fire("QUEST_WATCH_LIST_CHANGED", id)
	WOW.NextFrame()
	T.eq(ns.M.byId[id].tracked, not was, "the tracked flag follows")
	for _, mq in ipairs(ns.M.quests) do
		local g = WOW.quests[mq.id].objectives and WOW.quests[mq.id].objectives[1]
		if g then
			g[1] = "Changed goal"
			WOW.Fire("QUEST_LOG_UPDATE")
			WOW.NextFrame()
			T.ok(ns.M.byId[mq.id].goals[1].text:find("Changed goal", 1, true), "the goal text follows")
			break
		end
	end
end)

T.test("XP alone moves the bar and the tray; a level change takes the full path", function()
	do -- the pane shut: the bar alone
		local ns = openShut()
		local bar, tray = counter(ns, "RenderXP"), counter(ns.DrawerKit, "RenderPrize")
		WOW.player.xp = WOW.player.xp + 500
		WOW.Fire("PLAYER_XP_UPDATE", "player")
		WOW.NextFrame()
		T.eq(bar[1], 1, "the bar once, the pane shut")
		T.eq(tray[1], 0, "no tray: the pane is shut")
	end
	local ns = open(nil, true)
	T.ok(ns.DrawerIsOpen(), "the chain pane shows")
	local M, drawn = ns.M, counter(ns, "OnModel")
	local bar, tray, steps = counter(ns, "RenderXP"), counter(ns, "RenderGives"), counter(ns.DrawerKit, "DrawSteps")
	WOW.player.xp = WOW.player.xp + 500
	WOW.Fire("PLAYER_XP_UPDATE", "player")
	WOW.NextFrame()
	T.eq(ns.M, M, "the same model")
	T.eq(ns.M.player.xp, WOW.player.xp, "its XP follows")
	T.eq(drawn[1], 0, "no full redraw")
	T.eq(bar[1], 1, "the bar once")
	T.eq(tray[1], 1, "what the chain gives (the pane shows)")
	T.eq(steps[1], 0, "none of its steps")
	WOW.Advance(ns.Input.WATCH_EVERY + 0.1)
	T.eq(drawn[1], 0, "the watchdog agrees")
	-- crossing a level: the list's colours depend on it
	WOW.player.level, WOW.player.xp = WOW.player.level + 1, 10
	WOW.Fire("PLAYER_XP_UPDATE", "player")
	WOW.NextFrame()
	T.eq(ns.M.player.level, WOW.player.level, "the new level")
	T.eq(drawn[1], 1, "a full redraw")
	WOW.Fire("PLAYER_LEVEL_UP", WOW.player.level)
	WOW.NextFrame()
	T.eq(drawn[1], 1, "the level-up event finds nothing more")
end)
-- an XP tick draws the steps too
T.catches("if foot ~= p.foot or all and", "if true or all and")
-- an XP tick leaves the chain panel
T.catches("return { xp = true, gives = true }", "return { xp = true }")
-- an XP tick leaves the bar
T.catches("return { xp = true, gives = true }", "return { gives = true }")
-- an XP tick draws the chain panel with the pane shut
T.catches("return ns.DrawerIsOpen() and ns.SelectedChain() or nil", "return ns.SelectedChain()")

-- In game (17 Dec), 95924 read 58 once among 60s, and each flip redrew the whole window (docs/agents/quirks/quests.md).
T.test("a quest's level holds while the player's level stays; a new player level or a show reads the game's shown one",
	function()
	local ns = open()
	local SETTLE = ns.Snapshot.SETTLE
	WOW.Advance(SETTLE) -- past login's settling
	local M, drawn = ns.M, counter(ns, "OnModel")
	local id = ns.F.rows[2].data.q.id -- the first quest row (row 1 is its zone)
	local was = WOW.quests[id].level
	local function update()
		WOW.Fire("QUEST_LOG_UPDATE")
		WOW.NextFrame()
	end
	WOW.quests[id].level = was - 2
	update()
	WOW.Advance(0.6)
	WOW.Advance(ns.Input.WATCH_EVERY + 0.1)
	T.eq(drawn[1], 0, "a level flip redraws nothing")
	T.eq(ns.M, M, "the same model")
	T.eq(ns.M.byId[id].level, was, "the level held")
	T.ok(rowFor(ns, id).level:GetText():find("[" .. was, 1, true), "the row keeps its label")
	WOW.quests[id].difficulty = was + 2 -- GetInfo's difficultyLevel, what the game's own log prints
	WOW.player.level = WOW.player.level + 1
	WOW.Fire("PLAYER_LEVEL_UP", WOW.player.level)
	WOW.NextFrame()
	T.eq(drawn[1], 1, "a new player level redraws")
	T.eq(ns.M.byId[id].level, was + 2, "the level the game's log prints")
	T.ok(rowFor(ns, id).level:GetText():find("[" .. (was + 2), 1, true), "the row shows it")
	WOW.quests[id].difficulty = was + 3 -- the server's rescale, a moment after the level-up
	update()
	T.eq(ns.M.byId[id].level, was + 3, "a read just after a level-up counts")
	WOW.Advance(SETTLE)
	drawn[1] = 0
	WOW.quests[id].difficulty = was + 1
	update()
	T.eq(drawn[1], 0, "settled: a flip redraws nothing")
	T.eq(ns.M.byId[id].level, was + 3, "settled: held")
	ns.Hide()
	WOW.quests[id].difficulty = 0 -- not given: GetInfo's level
	update() -- shut: marks the model dirty
	ns.Show()
	WOW.NextFrame()
	T.eq(ns.M.byId[id].level, was - 2, "a show after a log event reads afresh; no difficultyLevel: the level")
	T.ok(rowFor(ns, id).level:GetText():find("[" .. (was - 2), 1, true), "the row shows it after a show")
end)
-- a quest's level flip redraws the window
T.catches("if held and held > 0", "if false")
-- the level read isn't the one the game's log prints
T.catches("info.difficultyLevel", "info.level")
-- the server's rescale after a level-up is ignored
T.catches("now - M.player.since >= S.SETTLE", "true")
-- a show's rebuild keeps a stale level
T.catches("ns.M, S.Build(fresh)", "ns.M, S.Build()")

T.test("hidden, task, bounty and repeated entries never make the watchdog rebuild", function()
	WOW.SetLog({ { name = "Elwynn Forest",
		{ id = 1, title = "One", level = 5, objectives = { { "Wolves", 1, 8 } } },
		{ id = 2, title = "Hidden", level = 5, hidden = true, objectives = { { "A", 0, 1 } } },
		{ id = 3, title = "Task", level = 5, task = true },
		{ id = 4, title = "Bounty", level = 5, bounty = true },
	} })
	table.insert(WOW.log, { quest = 1 }) -- the same quest twice
	local ns = T.Load({ cdb = { selected = 1 } })
	ns.Show()
	WOW.RunTimers()
	local drawn = counter(ns, "OnModel")
	local watch = ns.Input.WATCH_EVERY
	WOW.Advance(2 * watch + 0.1)
	T.eq(drawn[1], 0, "two idle watchdog ticks: no rebuild")
	WOW.quests[2].objectives[1][2] = 1 -- a hidden quest's count moves
	WOW.Advance(watch + 0.1)
	T.eq(drawn[1], 0, "a hidden quest's change draws nothing")
	WOW.quests[1].objectives[1][2] = 2
	WOW.Advance(watch + 0.1)
	T.eq(drawn[1], 1, "a shown quest's change rebuilds")
end)

T.test("standing and UI scale have their own triggers", function()
	do -- the pane shut: standing draws nothing
		local ns = openShut()
		local tray = counter(ns.DrawerKit, "RenderPrize")
		WOW.Say("UPDATE_FACTION")
		T.eq(tray[1], 0, "standing: no tray while the pane is shut")
	end
	local ns = open(nil, true)
	T.ok(ns.DrawerIsOpen(), "the chain pane shows")
	local tray, bar, list = counter(ns, "RenderGives"), counter(ns, "RenderXP"), counter(ns, "RenderList")
	local page, chain = counter(ns, "RenderPage"), counter(ns, "RenderDrawer")
	for _ = 1, 4 do
		WOW.Fire("UPDATE_FACTION")
	end
	WOW.NextFrame()
	T.eq(tray[1], 1, "a frame's standings: what the chain gives once, while the pane shows")
	WOW.Fire("UI_SCALE_CHANGED")
	WOW.Say("DISPLAY_SIZE_CHANGED")
	T.eq(bar[1], 1, "a scale change re-snaps the bar")
	T.eq(list[1], 1, "and the list's lines and cut names")
	T.eq(page[1] .. " " .. chain[1], "0 1", "and the chain's")
	ns.OpenSwap()
	page[1] = 0
	WOW.Say("UI_SCALE_CHANGED")
	T.eq(page[1], 1, "and the page's, while it is in sight")
	ns.Hide()
	WOW.Say("UPDATE_FACTION")
	WOW.Say("UI_SCALE_CHANGED")
	T.eq(tray[1] + bar[1] + page[1], 4, "hidden: nothing")
end)
-- a standing change draws nothing
T.catches('{ "standing", { gives = true } }', '{ "standing", {} }')
-- each event of a frame draws for itself
T.catches("\t\tids[id] = true\n\tend\n\tqueue()", "\t\tids[id] = true\n\tend\n\tpass()")
-- a scale change draws nothing
T.catches("{ list = true, page = true, xp = true, chain = true } }", "{ page = true, xp = true, chain = true } }")
-- a standing change draws the chain panel with the pane shut
T.catches("return ns.DrawerIsOpen() and ns.SelectedChain() or nil", "return ns.SelectedChain()")

T.test("an item arriving while the window is hidden redraws nothing; showing draws it", function()
	local ns = open()
	ns.Hide()
	WOW.Advance(1.5) -- (the preloading)
	local tray, page = counter(ns, "RenderGives"), counter(ns, "RenderPage")
	for id = 1, 20000, 997 do
		WOW.Fire("GET_ITEM_INFO_RECEIVED", id, true)
	end
	WOW.Fire("GET_ITEM_INFO_RECEIVED", 9999, true)
	WOW.Advance(0.6)
	T.eq(tray[1], 0, "no tray redraw while hidden")
	T.eq(page[1], 0, "no page redraw while hidden")
	T.ShowPage(ns)
	T.ok(page[1] >= 1, "showing draws the page")
end)

T.test("ns.Place, ns.Anchor and K.PlaceText skip a repeat; a region moved behind their back is caught", function()
	local ns = open()
	local f = ns.frame
	local t = f:CreateTexture()
	local calls, clear = 0, t.ClearAllPoints
	t.ClearAllPoints = function(...)
		calls = calls + 1
		return clear(...)
	end
	ns.Place(t, f, 1, 2, 3, 4)
	ns.Place(t, f, 1, 2, 3, 4)
	T.eq(calls, 1, "the repeat Place made no calls")
	ns.Anchor(t, "LEFT", f, "LEFT", 5, 6)
	ns.Anchor(t, "LEFT", f, "LEFT", 5, 6)
	T.eq(calls, 2, "the repeat Anchor made no calls")
	ns.Place(t, f, 1, 2, 3, 4)
	T.eq(calls, 3, "an Anchor in between: Place places again")
	t:SetPoint("CENTER", f, "CENTER", 0, 0)
	T.ok(not pcall(ns.Place, t, f, 1, 2, 3, 4), "a region moved by other code is caught")
	local fs = f:CreateFontString()
	local K = ns.DrawerKit
	local w = K.PlaceText(fs, f, "Hello", 10, ns.C.gold, 3, nil, 4)
	T.eq(K.PlaceText(fs, f, "Hello", 10, ns.C.gold, 3, nil, 4), w, "a repeat keeps the width")
	fs:SetText("Changed")
	T.ok(not pcall(K.PlaceText, fs, f, "Hello", 10, ns.C.gold, 3, nil, 4), "text changed by other code is caught")
end)
