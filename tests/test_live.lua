-- live: the window follows the log while shown: the 0.5 s follow-up after events that come before the log settles,
-- the 1 s watchdog for changes with no event, and a quest turning ready updating its row, page, XP bar and badge
-- while its page stays open.
local function open(sel)
	T.MockLog()
	local ns = T.Load({ cdb = { selected = sel or 6184 } })
	ns.Show()
	WOW.RunTimers()
	return ns
end

local function rowFor(ns, id)
	for _, row in ipairs(ns.F.rows) do
		if row:IsShown() and row.data.kind == "quest" and row.data.q.id == id then
			return row
		end
	end
end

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

T.test("QUEST_WATCH_UPDATE comes before the count changes; the 0.5 s follow-up shows the new count", function()
	local ns = open()
	local id = oneGoal(ns)
	T.ok(id, "the fixture has a quest with one counted goal")
	ns.SelectQuest(id)
	local g = WOW.quests[id].objectives[1]
	local before = g[2]
	T.eq(rowFor(ns, id).right:GetText(), before .. "/" .. g[3])
	WOW.Fire("QUEST_WATCH_UPDATE", id)
	WOW.NextFrame()
	T.eq(rowFor(ns, id).right:GetText(), before .. "/" .. g[3], "the first rebuild reads the old count")
	g[2] = before + 1 -- the server's count lands after that rebuild
	WOW.Advance(0.3)
	T.eq(rowFor(ns, id).right:GetText(), before .. "/" .. g[3], "nothing more before the follow-up")
	WOW.Advance(0.25)
	T.eq(rowFor(ns, id).right:GetText(), (before + 1) .. "/" .. g[3], "the follow-up shows the new count")
	T.eq(ns.F.pageBlocks.goals[1]:GetText(), (before + 1) .. "/" .. g[3] .. " " .. g[1], "and the page's goal")
end)

T.test("the watchdog catches a change that came with no event", function()
	local ns = open()
	local id = oneGoal(ns)
	local g = WOW.quests[id].objectives[1]
	local before = g[2]
	g[2] = before + 1
	WOW.Advance(0.5)
	T.eq(rowFor(ns, id).right:GetText(), before .. "/" .. g[3], "nothing yet")
	WOW.Advance(0.6)
	T.eq(rowFor(ns, id).right:GetText(), (before + 1) .. "/" .. g[3], "the 1 s signature check rebuilt")
end)

T.test("hidden: events only mark the model dirty; showing rebuilds", function()
	local ns = open()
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

T.test("a quest turning ready: row icon, right column, page chips, XP blue and badge, the page staying open", function()
	local ns = open()
	local id = oneGoal(ns)
	ns.SelectQuest(id)
	local q = WOW.quests[id]
	local row = rowFor(ns, id)
	T.ok(not row.ready:IsShown())
	T.eq(chips(ns), "", "no chips")
	local readyN = tonumber(ns.F.ready.count:GetText())
	local blue = ns.F.xp.d.blueW
	local readyXP = ns.M.readyXP
	ns.S.pageOff = 0
	local selects = #WOW.selectCalls
	q.objectives[1][2] = q.objectives[1][3]
	q.complete = true
	WOW.Fire("QUEST_LOG_UPDATE")
	WOW.NextFrame()
	row = rowFor(ns, id)
	T.ok(row.ready:IsShown(), "the ready icon")
	T.eq(row.right:GetText(), "+" .. ns.Logic.Fmt(q.xp), "the right column shows the XP")
	local r, g, b = row.right:GetTextColor()
	T.near(r, ns.C.ice[1], 0.01, "in ice blue")
	T.near(b, ns.C.ice[3], 0.01)
	T.eq(chips(ns), "Ready to turn in", "the page's chip")
	T.eq(tonumber(ns.F.ready.count:GetText()), readyN + 1, "the Ready tab's count")
	T.eq(ns.M.readyXP, readyXP + q.xp)
	T.ok(ns.F.xp.d.blueW > blue, "the XP bar's blue grows")
	T.eq(ns.S.sel, id, "the selection stays")
	T.eq(ns.F.pageFor, id, "the same page")
	T.eq(#WOW.selectCalls, selects, "a rebuild never re-reads the page")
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
	WOW.Advance(1.1)
	T.ok(not ns.M.byId[ids[1]], "the watchdog rebuilt without the removed quests (no event)")
	T.eq(S.lastSig, shorter, "the rebuild kept the shorter signature")
	local id = oneGoal(ns)
	WOW.quests[id].objectives[1][2] = WOW.quests[id].objectives[1][2] + 1
	T.ok(S.Signature() ~= shorter, "a count change after the shrink still changes it")
	WOW.Advance(1.1)
	T.eq(rowFor(ns, id).right:GetText(), WOW.quests[id].objectives[1][2] .. "/" .. WOW.quests[id].objectives[1][3],
		"and the watchdog rebuilt it")
	local now = S.Signature()
	T.eq(T.Load({ cdb = { selected = id } }).Snapshot.Signature(), now, "equal to a fresh build's signature")
end)
