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
		local ns = open()
		T.eq(ns.DrawerIsOpen(), false, "the chain pane is shut")
		local bar, tray = counter(ns, "RenderXP"), counter(ns, "RenderTray")
		WOW.player.xp = WOW.player.xp + 500
		WOW.Fire("PLAYER_XP_UPDATE", "player")
		WOW.NextFrame()
		T.eq(bar[1], 1, "the bar once, the pane shut")
		T.eq(tray[1], 0, "no tray: the pane is shut")
	end
	local ns = open(nil, true)
	T.ok(ns.DrawerIsOpen(), "the chain pane shows")
	local M, drawn = ns.M, counter(ns, "OnModel")
	local bar, tray = counter(ns, "RenderXP"), counter(ns, "RenderTray")
	WOW.player.xp = WOW.player.xp + 500
	WOW.Fire("PLAYER_XP_UPDATE", "player")
	WOW.NextFrame()
	T.eq(ns.M, M, "the same model")
	T.eq(ns.M.player.xp, WOW.player.xp, "its XP follows")
	T.eq(drawn[1], 0, "no full redraw")
	T.eq(bar[1], 1, "the bar once")
	T.eq(tray[1], 1, "the tray (the pane shows)")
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

-- In game (17 Dec), 95924 read 58 once among 60s, and each flip redrew the whole window (docs/agents/quirks.md).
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
		local ns = open()
		T.eq(ns.DrawerIsOpen(), false, "the chain pane is shut")
		local tray = counter(ns, "RenderTray")
		WOW.Fire("UPDATE_FACTION")
		T.eq(tray[1], 0, "standing: no tray while the pane is shut")
	end
	local ns = open(nil, true)
	T.ok(ns.DrawerIsOpen(), "the chain pane shows")
	local tray, bar = counter(ns, "RenderTray"), counter(ns, "RenderXP")
	WOW.Fire("UPDATE_FACTION")
	T.eq(tray[1], 1, "standing redraws the tray while the pane shows")
	WOW.Fire("UI_SCALE_CHANGED")
	WOW.Fire("DISPLAY_SIZE_CHANGED")
	T.eq(bar[1], 2, "a scale change re-snaps the bar")
	ns.Hide()
	WOW.Fire("UPDATE_FACTION")
	WOW.Fire("UI_SCALE_CHANGED")
	T.eq(tray[1] + bar[1], 1 + 2, "hidden: nothing")
end)

T.test("an item arriving while the window is hidden redraws nothing; showing draws it", function()
	local ns = open()
	ns.Hide()
	local tray, page = counter(ns, "RenderTray"), counter(ns, "RenderPage")
	for id = 1, 20000, 997 do
		WOW.Fire("GET_ITEM_INFO_RECEIVED", id, true)
	end
	WOW.Fire("GET_ITEM_INFO_RECEIVED", 9999, true)
	WOW.Advance(0.6)
	T.eq(tray[1], 0, "no tray redraw while hidden")
	T.eq(page[1], 0, "no page redraw while hidden")
	ns.Show()
	T.ok(page[1] >= 1, "showing draws the page")
	T.ok(tray[1] >= (ns.DrawerIsOpen() and 1 or 0), "and the tray when the pane shows")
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
