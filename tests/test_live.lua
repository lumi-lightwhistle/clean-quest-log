-- live: the window follows the log while shown: the 0.5 s follow-up after events that come before the log settles,
-- the watchdog (ns.Input.WATCH_EVERY) for changes with no event, and a quest turning ready updating its row, page,
-- XP bar and badge while its page stays open.
local function open(sel)
	T.MockLog()
	local ns = T.Load({ cdb = { selected = sel or 6184 } })
	ns.Show()
	WOW.RunTimers()
	return ns
end

local rowFor = T.rowFor

-- A quest with exactly one goal needing more than one (its right column is "n/m").
local function oneGoal(ns)
	for _, q in ipairs(ns.M.quests) do
		if q.goals and #q.goals == 1 and q.goals[1].need > 1 and q.goals[1].have < q.goals[1].need - 1 then
			return q.id
		end
	end
end

local function chips(ns)
	local out = {}
	for _, c in ipairs(ns.F.pageBlocks.chips) do
		if c.text:IsShown() then
			out[#out + 1] = c.text:GetText()
		end
	end
	return table.concat(out, ", ")
end

-- The model's count for a quest's one goal, "have/need" (the list rows no longer show it, 12 Dec 2026).
local function count(ns, id)
	local g = ns.M.byId[id].goals[1]
	return g.have .. "/" .. g.need
end

T.test("QUEST_WATCH_UPDATE comes before the count changes; the 0.5 s follow-up shows the new count", function()
	local ns = open()
	local id = oneGoal(ns)
	T.ok(id, "the fixture has a quest with one counted goal")
	ns.SelectQuest(id)
	local g = WOW.quests[id].objectives[1]
	local before = g[2]
	T.eq(count(ns, id), before .. "/" .. g[3])
	T.eq(rowFor(ns, id).right:GetText(), "", "the row shows no objective count")
	WOW.Fire("QUEST_WATCH_UPDATE", id)
	WOW.NextFrame()
	T.eq(count(ns, id), before .. "/" .. g[3], "the first rebuild reads the old count")
	g[2] = before + 1 -- the server's count lands after that rebuild
	WOW.Advance(0.3)
	T.eq(count(ns, id), before .. "/" .. g[3], "nothing more before the follow-up")
	WOW.Advance(0.25)
	T.eq(count(ns, id), (before + 1) .. "/" .. g[3], "the follow-up shows the new count")
	T.eq(ns.F.pageBlocks.goals[1]:GetText(), g[1] .. ": " .. (before + 1) .. "/" .. g[3], "and the page's goal")
end)

T.test("the watchdog catches a change that came with no event", function()
	local ns = open()
	local id = oneGoal(ns)
	local g = WOW.quests[id].objectives[1]
	local before = g[2]
	g[2] = before + 1
	WOW.Advance(0.5)
	T.eq(count(ns, id), before .. "/" .. g[3], "nothing yet")
	WOW.Advance(ns.Input.WATCH_EVERY + 0.1 - 0.5)
	T.eq(count(ns, id), (before + 1) .. "/" .. g[3], "the watchdog's signature check rebuilt")
end)

T.test("hidden: events only mark the model dirty; showing rebuilds", function()
	local ns = open()
	ns.Input.warmed = true -- the warm-up done: without Questie its first poll would rebuild while shut
	local id = oneGoal(ns)
	ns.Hide()
	local g = WOW.quests[id].objectives[1]
	g[2] = g[2] + 1
	WOW.Fire("QUEST_LOG_UPDATE")
	WOW.Advance(2)
	T.ok(ns.Snapshot.dirty, "marked dirty")
	T.ok(ns.M.byId[id].goals[1].have ~= g[2], "not rebuilt while hidden")
	ns.Show()
	T.eq(ns.M.byId[id].goals[1].have, g[2], "rebuilt on show")
end)

T.test("a quest turning ready: title green, XP only with the setting, page chips, XP blue and badge, the page open",
	function()
	local ns = open()
	local id = oneGoal(ns)
	ns.SelectQuest(id)
	local q = WOW.quests[id]
	local row = rowFor(ns, id)
	local done = ns.C.done
	T.ok(ns.QuestTitleRGB(row.data.q) ~= done[1] or select(2, ns.QuestTitleRGB(row.data.q)) ~= done[2],
		"not green yet")
	T.eq(chips(ns), "", "no chips")
	local readyN = tonumber(ns.F.ready.count:GetText())
	local blue = ns.F.xpf.readyW
	local readyXP = ns.M.readyXP
	ns.S.pageOff = 0
	local selects = #WOW.selectCalls
	q.objectives[1][2] = q.objectives[1][3]
	q.complete = true
	WOW.Fire("QUEST_LOG_UPDATE")
	WOW.NextFrame()
	row = rowFor(ns, id)
	T.ok(not row.chain:IsShown() or ns.Questie.Chain(id) ~= nil, "no ready icon: the left slot is the chain's")
	row = rowFor(ns, id)
	-- the quest's colour now CQT's finished green; the selected row draws its title white (drawn green: below)
	local r, g, b = ns.QuestTitleRGB(row.data.q)
	T.ok(not row.title:GetText():find("Complete"), "the name alone in the title")
	T.ok(row.tag:IsShown() and row.tag:GetText() == " (Complete)", "(Complete) after it, as CQT")
	T.near(r, done[1], 0.01, "the title in CQT's finished green")
	T.near(g, done[2], 0.01)
	T.near(b, done[3], 0.01)
	T.eq(("%.3f,%.3f,%.3f"):format(row.title:GetTextColor()), "1.000,1.000,1.000", "selected: white")
	T.eq(table.concat({ row.tag:GetTextColor() }, ",", 1, 3), table.concat({ row.title:GetTextColor() }, ",", 1, 3),
		"the tag too")
	T.eq(row.right:GetText(), "", "list XP off by default: no XP")
	T.ok(not row.xpIcon:IsShown(), "and no XP icon")
	ns.SetListXP(true)
	row = rowFor(ns, id)
	T.eq(row.right:GetText(), ns.Logic.Fmt(q.xp), "with the setting: the XP, no '+'")
	r, g, b = row.right:GetTextColor()
	T.near(r, 1, 0.01, "in white")
	T.near(g, 1, 0.01)
	T.near(b, 1, 0.01)
	T.ok(row.xpIcon:IsShown(), "after the game's XP icon")
	ns.SetListXP(false)
	T.ok(not rowFor(ns, id).xpIcon:IsShown(), "off again at once")
	T.eq(chips(ns), "Ready to turn in", "the page's chip")
	T.eq(tonumber(ns.F.ready.count:GetText()), readyN + 1, "the Ready tab's count")
	T.eq(ns.M.readyXP, readyXP + q.xp)
	-- the XP bar: the quest now ready joins the ready part, which grows by it (the selected quest is not on the bar,
	-- the user 14 Dec 2026: nothing of it is drawn)
	T.ok(ns.F.xpf.readyW > blue, "the ready part grows by the quest")
	T.eq(ns.F.xpf.d.ol, nil, "no selected part")
	T.eq(ns.S.sel, id, "the selection stays")
	T.eq(ns.F.pageFor, id, "the same page")
	T.eq(#WOW.selectCalls, selects, "a rebuild never re-reads the page")
	-- not selected: the title and its tag drawn in the finished green
	local other
	for oid in pairs(ns.M.byId) do
		if oid ~= id and rowFor(ns, oid) then other = oid break end
	end
	ns.SelectQuest(other)
	WOW.NextFrame()
	row = rowFor(ns, id)
	T.eq(("%.3f,%.3f,%.3f"):format(row.title:GetTextColor()), ("%.3f,%.3f,%.3f"):format(done[1], done[2], done[3]),
		"unselected: the title drawn green")
	T.eq(table.concat({ row.tag:GetTextColor() }, ",", 1, 3), table.concat({ row.title:GetTextColor() }, ",", 1, 3),
		"the tag too")
end)

T.test("the watchdog's reused signature: a shorter log leaves no stale parts, and real changes still rebuild", function()
	local ns = open()
	local S = ns.Snapshot
	local full = S.Signature()
	T.eq(S.Signature(), full, "the same log, the same signature")
	local ids = {}
	for _, q in ipairs(ns.M.quests) do
		ids[#ids + 1] = q.id
	end
	T.ok(#ids > 4, "the mock log has quests to remove")
	for i = 1, 3 do
		WOW.RemoveQuest(ids[i], true)
	end
	local shorter = S.Signature()
	T.ok(shorter ~= full, "three quests fewer: a new signature")
	T.ok(not shorter:find("^" .. ids[1] .. ":") and not shorter:find("," .. ids[3] .. ":"), "no removed quest's part")
	WOW.Advance(ns.Input.WATCH_EVERY + 0.1)
	T.ok(not ns.M.byId[ids[1]], "the watchdog rebuilt without the removed quests (no event)")
	T.eq(S.lastSig, shorter, "the rebuild kept the shorter signature")
	local id = oneGoal(ns)
	WOW.quests[id].objectives[1][2] = WOW.quests[id].objectives[1][2] + 1
	T.ok(S.Signature() ~= shorter, "a count change after the shrink still changes it")
	WOW.Advance(ns.Input.WATCH_EVERY + 0.1)
	T.eq(count(ns, id), WOW.quests[id].objectives[1][2] .. "/" .. WOW.quests[id].objectives[1][3],
		"and the watchdog rebuilt it")
	local now = S.Signature()
	T.eq(T.Load({ cdb = { selected = id } }).Snapshot.Signature(), now, "equal to a fresh build's signature")
end)

T.test("a long title: the name is cut, (Complete) stays whole, the full name on hover only when cut", function()
	local ns = open()
	local id = oneGoal(ns)
	local q = WOW.quests[id]
	q.objectives[1][2] = q.objectives[1][3]
	q.complete = true
	WOW.Fire("QUEST_LOG_UPDATE")
	WOW.NextFrame()
	local row = rowFor(ns, id)
	T.ok(row.tag:IsShown() and not row.cut, "a short title: whole, nothing cut")
	row:GetScript("OnEnter")(row)
	T.ok(not GameTooltip:IsOwned(row), "and no tooltip")
	row:GetScript("OnLeave")(row)
	q.title = "Gyrodrillmatic Excavationators and Several Other Very Long Words Indeed"
	WOW.Fire("QUEST_LOG_UPDATE")
	WOW.NextFrame()
	row = rowFor(ns, id)
	local L = ns.Layout
	local m = ns.M.byId[id]
	local full = "[" .. m.level .. ns.Logic.TypeLetter(m) .. "] " .. q.title
	local probe = ns.Text(row, L.row.font)
	probe:SetText(full)
	local natural = probe:GetStringWidth() / L.k
	T.ok(row.cut, "cut")
	T.ok(row.title:GetWidth() / L.k < natural, "the name is shortened")
	T.ok(row.title:GetText():find("%.%.%.$") and not row.title:GetText():find(" %.%.%.$"), "cut by us: '...' after a letter")
	T.near(row.title:GetWidth() / L.k, row.title:GetStringWidth() / L.k, 0.11, "sized to its text: no gap before the tag")
	T.ok(row.tag:IsShown() and row.tag:GetText() == " (Complete)", "(Complete) kept")
	local rowW = row:GetWidth() / L.k
	local Q = L.quest
	local tagR = Q.padL + Q.ready.w + Q.ready.gap + row.title:GetWidth() / L.k + row.tag:GetStringWidth() / L.k
	T.ok(tagR <= rowW - Q.padR - Q.box.w - Q.box.gap + 1e-6, "the tag before the tick box")
	row:GetScript("OnEnter")(row)
	T.ok(GameTooltip:IsOwned(row), "hover: the tooltip")
	T.eq(WOW.tooltip.lines[1].text, full .. " (Complete)", "the whole name and its (Complete)")
	T.near(WOW.tooltip.lines[1].r, ns.C.done[1], 0.01, "in the title's colour")
	row:GetScript("OnLeave")(row)
	T.ok(not GameTooltip:IsOwned(row) or not GameTooltip:IsShown(), "gone on leave")
end)
