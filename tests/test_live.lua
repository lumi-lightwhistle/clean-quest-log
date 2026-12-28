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

-- What the line under the page's title says of the quest at its right ("" when nothing).
local function state(ns)
	local fs = ns.F.pageBlocks.levelState
	return fs:IsShown() and T.StateWord(fs) or ""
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
	ns.ShowViewParts("both") -- the list and its page in sight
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
	T.eq(ns.F.pageBlocks.goals[1].text:GetText(), g[1] .. ": " .. (before + 1) .. "/" .. g[3], "and the page's goal")
end)
-- the second look 5 s late
T.catches("local AGAIN = 0.5", "local AGAIN = 5")

T.test("the watchdog catches a change that came with no event", function()
	local ns = open()
	local id = oneGoal(ns)
	local g = WOW.quests[id].objectives[1]
	local before = g[2]
	g[2] = before + 1
	WOW.Advance(0.5)
	T.eq(count(ns, id), before .. "/" .. g[3], "nothing yet")
	WOW.Advance(ns.Input.WATCH_EVERY + 0.1 - 0.5)
	T.eq(count(ns, id), (before + 1) .. "/" .. g[3], "the watchdog's look at the log")
	WOW.RemoveQuest(id, true)
	WOW.Advance(ns.Input.WATCH_EVERY + 0.1)
	T.eq(ns.M.byId[id], nil, "a quest gone too")
end)
-- nobody looks
T.catches("Snap.Watch(I.WATCH_EVERY * 10) -- a change no event told of", "-- a change no event told of")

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

T.test("a quest turning ready: title green, no XP on its row, the page's line, XP blue and badge, the page open",
	function()
	local ns = open()
	local id = oneGoal(ns)
	ns.ShowViewParts("both")
	ns.SelectQuest(id)
	local q = WOW.quests[id]
	local row = rowFor(ns, id)
	local done = ns.C.done
	T.ok(ns.QuestTitleRGB(row.data.q) ~= done[1] or select(2, ns.QuestTitleRGB(row.data.q)) ~= done[2],
		"not green yet")
	T.eq(state(ns), "", "nothing beside its level")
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
	-- the quest's colour now CQT's finished green
	local r, g, b = ns.QuestTitleRGB(row.data.q)
	T.ok(not row.title:GetText():find("Complete"), "the name alone in the title")
	T.ok(row.tag:IsShown() and row.tag:GetText() == " (Complete)", "(Complete) after it, as CQT")
	T.near(r, done[1], 0.01, "the title in CQT's finished green")
	T.near(g, done[2], 0.01)
	T.near(b, done[3], 0.01)
	T.eq(("%.3f,%.3f,%.3f"):format(row.title:GetTextColor()), ("%.3f,%.3f,%.3f"):format(r, g, b), "drawn so, though picked")
	T.eq(table.concat({ row.tag:GetTextColor() }, ",", 1, 3), table.concat({ row.title:GetTextColor() }, ",", 1, 3),
		"the tag too")
	T.ok((row.data.q.xp or 0) > 0, "a quest with XP")
	T.eq(row.right:GetText(), "", "the list never shows a quest's XP (17 Dec 2026)")
	T.eq(row.xpIcon, nil, "and has no XP icon")
	T.eq(state(ns), "Complete", "the page says so")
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
	probe:SetText(q.title)
	local natural = probe:GetStringWidth() / L.k
	T.ok(row.cut, "cut")
	T.ok(row.title:GetWidth() / L.k < natural, "the name is shortened")
	T.ok(row.title:GetText():find("%.%.%.$") and not row.title:GetText():find(" %.%.%.$"), "cut by us: '...' after a letter")
	T.near(row.title:GetWidth() / L.k, row.title:GetStringWidth() / L.k, 0.11, "sized to its text: no gap before the tag")
	T.ok(row.tag:IsShown() and row.tag:GetText() == " (Complete)", "(Complete) kept")
	local rowW = row:GetWidth() / L.k
	local Q = L.quest
	local tagR = T.box(ns, row.title, row).x + row.title:GetWidth() / L.k + row.tag:GetStringWidth() / L.k
	T.ok(tagR <= rowW - Q.padR - Q.box.w - Q.box.gap + 1e-6, "the tag before the tick box")
	row:GetScript("OnEnter")(row)
	T.ok(GameTooltip:IsOwned(row), "hover: the tooltip")
	T.eq(WOW.tooltip.lines[1].text, full .. " (Complete)", "the whole name and its (Complete)")
	T.near(WOW.tooltip.lines[1].r, ns.C.done[1], 0.01, "in the title's colour")
	row:GetScript("OnLeave")(row)
	T.ok(not GameTooltip:IsOwned(row) or not GameTooltip:IsShown(), "gone on leave")
end)

T.test("the party pill (43-party-count): none solo; one colour and one column in a group; live; names on hover",
	function()
	local ns = open()
	local L, C, Q = ns.Layout, ns.C, ns.Layout.quest
	local reads, who = 0, ns.Party.Who
	ns.Party.Who = function(...)
		reads = reads + 1
		return who(...)
	end
	ns.RenderList()
	ns.CheckListParty()
	T.eq(reads, 0, "solo: nothing read")
	local rows = {}
	for _, row in ipairs(ns.F.rows) do
		if row:IsShown() and row.data and row.data.kind == "quest" then
			rows[#rows + 1] = row
			T.ok(not (row.pill and row.pill:IsShown()), "solo: no pill")
		end
	end
	T.ok(#rows > 2, "quest rows shown")
	ns.Party.fake = 2
	ns.CheckListParty() -- the once-a-second check: who shares a quest changed, the rows drawn again
	local rowW = rows[1]:GetWidth() / L.k
	local right, chains = (rowW - Q.padR - Q.box.w - Q.box.gap) * L.k, 0
	for _, row in ipairs(rows) do
		local p = row.pill
		T.ok(p and p:IsShown(), "a pill on every shared quest")
		T.eq(p.label:GetText(), "2")
		local b = T.box(ns, p, row)
		T.near(b.x + b.w, right, 0.01, "one column, right before the tick box, whatever else the row has")
		T.near(b.h, Q.box.w * L.k, 0.01, "as high as the tick box beside it")
		T.ok(b.y >= 2 * L.k, "clear of the row's top")
		local tr = T.box(ns, row.title, row)
		local e = tr.x + tr.w + (row.tag:IsShown() and row.tag:GetStringWidth() or 0)
		if row.chain:IsShown() then
			chains = chains + 1
			local cb = T.box(ns, row.chain, row)
			T.near(cb.x, e + Q.link * L.k, 0.01, "the chain icon after the words")
			e = cb.x + cb.w
		end
		T.ok(e <= b.x - Q.box.gap * L.k + 0.01, "the words, and the chain icon, end before the pill")
		local ir, ig, ib = p.icon:GetVertexColor()
		T.near(ir, C.party[1], 0.01, "the icon in the badge colour")
		T.near(ig, C.party[2], 0.01)
		T.near(ib, C.party[3], 0.01)
	end
	local plain -- a row with nothing else at its right
	for _, row in ipairs(rows) do
		plain = plain or (row.right:GetText() == "" and not row.types[1]:IsShown() and row) or nil
	end
	if chains == 0 then -- the mock log has no chain: one row given one
		local has, id = ns.Questie.HasChain, plain.data.q.id
		ns.Questie.HasChain = function(qid)
			return qid == id
		end
		ns.DrawRows()
		local b, cb = T.box(ns, plain.pill, plain), T.box(ns, plain.chain, plain)
		T.ok(plain.chain:IsShown(), "a chain")
		T.ok(cb.x + cb.w <= b.x - Q.box.gap * L.k + 0.01, "after its name, before the pill")
		T.near(b.x + b.w, right, 0.01, "the pill in the same column")
		ns.Questie.HasChain = has
		ns.DrawRows()
	end
	local w2 = rows[1].pill:GetWidth()
	ns.Party.fake = 4
	ns.CheckListParty()
	local p = rows[1].pill
	T.eq(p.label:GetText(), "4", "the new count")
	T.near(p:GetWidth(), w2, 0.01, "one width whatever the count")
	T.near(w2 / L.k * 1.8, 44, 0.3, "44 px of the approved picture (round 49, \"68\")")
	local P = L.party
	local room = (P.left + P.icon * P.ink + P.gap + P.num * P.font / 2) * L.k -- the middle of the number's room
	local function say(n)
		local who = {}
		for k = 1, n do
			who[k] = { name = "Party member " .. k }
		end
		ns.SetPartyPill(p, { who = who, size = 4 }, p.quest)
	end
	for n = 1, 5 do
		say(n)
		T.near(p.label:GetLeft() + p.label:GetWidth() / 2 - p:GetLeft(), room + P.off[n] * P.font * L.k, 0.01, n .. ": its ink on that middle")
	end
	say(4)
	local ir, ig, ib = p.icon:GetVertexColor()
	T.near(ir, C.party[1], 0.01, "the whole party: the same colour")
	T.near(ig, C.party[2], 0.01)
	T.near(ib, C.party[3], 0.01)
	local lr, lg, lb = p.label:GetTextColor()
	T.near(lr, C.partyText[1], 0.01, "the number in the light text")
	T.near(lg, C.partyText[2], 0.01)
	T.near(lb, C.partyText[3], 0.01)
	p:GetScript("OnEnter")(p)
	T.ok(GameTooltip:IsOwned(p), "hover: its tooltip")
	local lines = WOW.tooltip.lines
	T.eq(lines[1].text, "On this quest")
	T.eq(lines[2].text, "Party member 1")
	T.eq(lines[#lines].text, "The whole party")
	WOW.Advance(0.3)
	T.ok(rows[1].hover:IsShown() or rows[1].data.q.id == ns.S.sel, "the row keeps its hover")
	ns.Party.fake = 3
	ns.CheckListParty()
	T.eq(WOW.tooltip.lines[#WOW.tooltip.lines].text, "3 of 4 in your party", "a new count under the pointer: told")
	p:GetScript("OnLeave")(p)
	T.ok(not GameTooltip:IsOwned(p) or not GameTooltip:IsShown(), "gone on leave")
	ns.Party.fake = nil
	ns.CheckListParty()
	for _, row in ipairs(rows) do
		T.ok(not row.pill:IsShown(), "out of the group again: gone")
	end
	ns.Party.fake = 1
	ns.CheckListParty()
	local target
	for _, row in ipairs(rows) do
		target = target or (row.data.q.id ~= ns.S.sel and row) or nil
	end
	local id = target.data.q.id
	target.pill:Click("LeftButton")
	T.eq(ns.S.sel, id, "a click on the pill is the row's: its quest selected")
	ns.Party.fake = nil
	ns.CheckListParty()
	ns.Party.Who = who
end)
-- a quest row's memo ignores its party count
T.catches("isF, pt and pt.key or ", "isF, ")
-- the list's party read out of a group
T.catches("P.InGroup() or not ", "")
-- a click on the party pill is lost
T.catches('\tpill:SetScript("OnClick", forward(K.RowClick))\n', "")
-- the pill's tooltip kept stale
T.catches("if GameTooltip:IsOwned(pill) then -", "if false then -")

T.test("in a group: who shares the log's quests is asked once a second and as the log changes, not at each draw of the list", function()
	local ns = open()
	ns.Party.fake = 2
	ns.RenderList()
	local n, who = 0, ns.Party.Who
	ns.Party.Who = function(...)
		n = n + 1
		return who(...)
	end
	for _ = 1, 5 do -- (a letter of a search, a fold)
		ns.RenderList()
	end
	T.eq(n, 0, "the same log, the same moment")
	WOW.Advance(1.1)
	T.ok(n >= #ns.M.quests, "a second later")
	n = 0
	WOW.quests[oneGoal(ns)].title = "Renamed"
	ns.Snapshot.Refresh()
	ns.RenderList()
	T.eq(n, #ns.M.quests, "the log read again")
	ns.Party.fake = nil
	ns.RenderList()
	T.eq(ns.Party.ListEntry(ns.M.quests[1].id), nil, "out of the group")
end)
-- the whole log asked at each draw
T.catches("ns.Party.ReadList(M, true)", "ns.Party.ReadList(M)")
-- another log shown with the last one's counts
T.catches("if lately and of == M and", "if lately and")
