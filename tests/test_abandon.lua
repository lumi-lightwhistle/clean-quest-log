-- abandon: our confirmation keeps its own quest, Accept rechecks everything, the chat line and the move wait for the
-- game to confirm the removal, item warnings, combat, and one confirmation at a time with the game's own popup
-- (PLAN.md 6.2 a to f).
local function open(sel)
	T.MockLog()
	local ns = T.Load({ db = { sortReady = "mixed" }, cdb = { selected = sel or 6804 } })
	ns.Show()
	WOW.RunTimers()
	return ns
end

local function popup(ns)
	return ns.F.popup
end

local function accept(ns)
	popup(ns).accept:Click()
end

local function item(id, name, cached)
	WOW.items[id] = { name = name, cached = cached ~= false, icon = 134400 }
end

T.test("the popup keeps its own quest; Accept stages and abandons that quest; selection restored", function()
	local ns = open(6804)
	WOW.selected = 4263
	ns.F.abandon:Click()
	T.ok(popup(ns):IsShown())
	T.eq(ns.Abandon.id, 6804)
	T.eq(popup(ns).text:GetText(), 'Abandon "Poisoned Water"?')
	T.eq(WOW.selected, 4263, "the game's selection is restored after reading")
	ns.SelectQuest(6805) -- the selection moves while the popup is open
	accept(ns)
	T.eq(WOW.abandoned[#WOW.abandoned], 6804, "the popup's own quest")
	T.eq(WOW.selected, 4263, "restored again")
	T.ok(not popup(ns):IsShown())
end)

T.test("no chat line or move until the game confirms; then next visible, previous, first visible, first quest", function()
	-- next visible
	local ns = open(6804)
	ns.F.abandon:Click()
	accept(ns)
	T.eq(T.Chat(), nil, "nothing said on Accept")
	T.eq(ns.S.sel, 6804, "no move on Accept")
	WOW.RemoveQuest(6804)
	WOW.RunTimers()
	T.eq(T.Chat(), "Clean Quest Log: you've abandoned Poisoned Water.")
	T.eq(ns.S.sel, 6805, "the next visible quest")

	-- previous: the last visible quest
	ns = open(7261)
	local order = ns.Logic.Order(ns.rows)
	local last = order[#order]
	ns.SelectQuest(last)
	ns.F.abandon:Click()
	accept(ns)
	WOW.RemoveQuest(last)
	WOW.RunTimers()
	T.eq(ns.S.sel, order[#order - 1], "the previous visible quest")

	-- first visible: the abandoned quest was hidden by a search
	ns = open(6184)
	ns.F.search:SetText("azshara")
	ns.F.abandon:Click()
	accept(ns)
	WOW.RemoveQuest(6184)
	WOW.RunTimers()
	T.eq(ns.S.sel, 6804, "the first visible quest")

	-- first quest: nothing visible
	ns = open(6184)
	ns.F.search:SetText("zzzz")
	ns.F.abandon:Click()
	accept(ns)
	WOW.RemoveQuest(6184)
	WOW.RunTimers()
	T.eq(ns.S.sel, 7261, "the first quest left in the log")
end)
-- an abandoned quest isn't said in chat
T.catches("\tns.Print(\"you've abandoned \" .. p.title .. \".\")\n", "")

T.test("IsOnQuest turning false on a QUEST_LOG_UPDATE also confirms", function()
	local ns = open(6804)
	ns.F.abandon:Click()
	accept(ns)
	WOW.RemoveQuest(6804, true) -- silently: no QUEST_REMOVED
	WOW.Fire("QUEST_LOG_UPDATE")
	WOW.RunTimers()
	T.eq(T.Chat(), "Clean Quest Log: you've abandoned Poisoned Water.")
	T.eq(ns.S.sel, 6805)
end)

T.test("a snapshot without the quest while IsOnQuest is still true says nothing and moves nothing", function()
	local ns = open(6804)
	WOW.collapseHides = true
	ns.F.abandon:Click()
	accept(ns)
	WOW.Collapse("Azshara", true)
	WOW.Fire("QUEST_LOG_UPDATE")
	WOW.RunTimers()
	T.eq(ns.M.byId[6804], nil, "the snapshot lost it")
	T.ok(C_QuestLog.IsOnQuest(6804), "but the game still has it")
	T.eq(T.Chat(), nil, "nothing said")
	T.ok(ns.S.sel ~= 6805, "no move to the next quest")
end)

T.test("no confirmation within 5 s: nothing said and no move later", function()
	local ns = open(6804)
	ns.F.abandon:Click()
	accept(ns)
	WOW.Advance(5.1)
	WOW.RemoveQuest(6804)
	WOW.RunTimers()
	T.eq(T.Chat(), nil)
	T.ok(ns.S.sel ~= 6805, "not the abandon move")
end)

T.test("draw order: the popup's art, text and buttons all above the window's face, also after a raise", function()
	local ns = open(6804)
	ns.F.abandon:Click()
	local p = popup(ns)
	T.ok(p:IsShown())
	local function check(when)
		local face = ns.F.face:GetFrameLevel()
		T.ok(p:GetFrameLevel() > face, when .. ": the popup frame above the face")
		local function owner(region)
			return region:GetParent():GetFrameLevel()
		end
		T.ok(owner(p.text) > face, when .. ": its text above the face")
		for _, r in ipairs({ p:GetRegions() }) do
			T.ok(owner(r) > face, when .. ": its art above the face")
		end
		for _, c in ipairs({ p:GetChildren() }) do
			T.ok(c:GetFrameLevel() > face, when .. ": its children above the face")
			for _, r in ipairs({ c:GetRegions() }) do
				T.ok(owner(r) > face, when .. ": its children's art above the face")
			end
		end
	end
	check("shown")
	ns.frame:SetFrameLevel(ns.frame:GetFrameLevel() + 5)
	WOW.Advance(0.2)
	check("after a raise")
end)

T.test("placement: on UIParent at the top centre where the game's dialogs appear, DIALOG strata; closed with the log",
	function()
		local ns = open(6804)
		ns.F.abandon:Click()
		local p = popup(ns)
		T.ok(p:IsShown())
		T.eq(p:GetParent(), UIParent)
		T.eq(p:GetFrameStrata(), "DIALOG")
		local point, rel, relPoint, x, y = p:GetPoint(1)
		T.eq(point, "TOP")
		T.eq(rel, UIParent)
		T.eq(relPoint, "TOP")
		T.eq(x, 0)
		T.eq(y, -135 * ns.Layout.k)
		T.eq(p:GetScale(), ns.frame:GetScale(), "the window's scale")
		ns.Hide()
		T.ok(not p:IsShown(), "closed when the log hides")
		T.eq(ns.Abandon.id, nil)
	end)

T.test("the popup closes when its quest leaves the log", function()
	local ns = open(6804)
	ns.F.abandon:Click()
	T.ok(popup(ns):IsShown())
	WOW.RemoveQuest(6804)
	T.ok(not popup(ns):IsShown())
	T.eq(ns.Abandon.id, nil)
	T.eq(T.Chat(), nil, "not ours: nothing said")
end)

T.test("Accept rechecks: a quest that can't be abandoned, or already gone, closes with no call", function()
	local ns = open(6804)
	ns.F.abandon:Click()
	WOW.quests[6804].canAbandon = false
	accept(ns)
	T.eq(#WOW.abandoned, 0)
	T.ok(not popup(ns):IsShown())
end)

T.test("item warnings: IDs named through the item cache, uncached names", function()
	local ns = open(6804)
	item(1001, "Bloodpetal", true)
	item(1002, "Thorium Bar", true)
	WOW.quests[6804].items = { 1001, 1002 }
	ns.F.abandon:Click()
	T.eq(popup(ns).text:GetText(),
		'Abandon "Poisoned Water"? The following items will be destroyed: Bloodpetal, Thorium Bar')
	T.ok(popup(ns).accept:IsEnabled())
	ns.Abandon.Close()

	-- an uncached name fills in on load; Accept greyed until then
	item(1003, "Fel Lotus", false)
	WOW.quests[6804].items = { 1001, 1003 }
	ns.F.abandon:Click()
	T.ok(not popup(ns).accept:IsEnabled(), "greyed while a name is missing")
	T.ok(popup(ns).text:GetText():find("Bloodpetal, ...", 1, true), "a placeholder for the missing name")
	accept(ns)
	T.eq(#WOW.abandoned, 0, "a greyed Accept does nothing")
	WOW.LoadItem(1003)
	T.eq(popup(ns).text:GetText(),
		'Abandon "Poisoned Water"? The following items will be destroyed: Bloodpetal, Fel Lotus')
	T.ok(popup(ns).accept:IsEnabled())
	ns.Abandon.Close()

	-- a name that never arrives keeps Accept greyed
	item(1004, "Never", false)
	WOW.quests[6804].items = { 1004 }
	ns.F.abandon:Click()
	WOW.Advance(10)
	T.ok(not popup(ns).accept:IsEnabled())
	T.ok(not ns.Abandon.named)
end)

T.test("combat: Abandon and Accept greyed, no abandon call", function()
	local ns = open(6804)
	ns.F.abandon:Click()
	WOW.EnterCombat()
	WOW.Advance(0.1)
	T.ok(not ns.F.abandon:IsEnabled(), "Abandon greyed")
	T.ok(not popup(ns).accept:IsEnabled(), "Accept greyed")
	ns.Abandon.Accept()
	T.eq(#WOW.abandoned, 0)
	T.eq(#WOW.setAbandon, 1, "only the staging at open, before combat")
	WOW.LeaveCombat()
	WOW.Advance(0.1)
	T.ok(popup(ns).accept:IsEnabled())
	ns.Abandon.Close()
	WOW.EnterCombat()
	ns.Abandon.Open(6804)
	T.ok(not popup(ns):IsShown(), "no popup opens in combat")
	WOW.LeaveCombat()
end)

T.test("a fight starting with the pointer on Abandon: greyed, neither lit nor pressed, nor once the fight is over", function()
	local ns = open(6804)
	local b = ns.F.abandon
	WOW.RunScript(b, "OnEnter")
	WOW.RunScript(b, "OnMouseDown", "LeftButton")
	T.ok(b.over and b.down and b.hl:IsShown(), "fixture: lit and pressed")
	WOW.EnterCombat()
	WOW.Advance(0.2)
	T.eq(b.active, false, "greyed")
	T.ok(not (b.over or b.down or b.hl:IsShown()))
	WOW.LeaveCombat() -- (the pointer gone meanwhile: the game told it of nothing)
	WOW.Advance(0.2)
	T.eq(b.active, true)
	T.ok(not (b.over or b.down or b.hl:IsShown()), "as any other")
end)
-- lit for good, the pointer long gone
T.catches("\tb.Rest()\n\tredLook(b)\n", "\tredLook(b)\n")

T.test("a staged quest other than ours means no AbandonQuest", function()
	local ns = open(6804)
	ns.F.abandon:Click()
	local real = C_QuestLog.SetAbandonQuest
	C_QuestLog.SetAbandonQuest = function()
		WOW.staged = 4263
	end
	accept(ns)
	C_QuestLog.SetAbandonQuest = real
	T.eq(#WOW.abandoned, 0)
end)
-- Accept abandons whatever quest is staged
T.catches("C_QuestLog.GetAbandonQuest() ~= id", "false")

T.test("(a) the stock popup open for A: our Abandon for B makes no call and A stays staged", function()
	local ns = open(6804)
	WOW.ShowStockAbandon(4263)
	local before = #WOW.setAbandon
	WOW.Advance(0.1)
	T.ok(not ns.F.abandon:IsEnabled(), "Abandon greyed while the stock popup is up")
	ns.Abandon.Open(6804)
	T.ok(not popup(ns):IsShown())
	T.eq(#WOW.setAbandon, before, "no SetAbandonQuest")
	T.eq(WOW.staged, 4263, "A stays staged")
end)

T.test("(b) ours open for B, the stock popup opens for A, Accept in the same frame: nothing happens to B", function()
	local ns = open(6804)
	ns.F.abandon:Click() -- ours for B (6804)
	local calls = #WOW.setAbandon
	WOW.ShowStockAbandon(4263) -- the game's own for A, re-staging A
	accept(ns) -- same frame, before any ticker run
	T.eq(#WOW.setAbandon, calls, "no SetAbandonQuest")
	T.eq(#WOW.abandoned, 0, "no AbandonQuest")
	T.eq(WOW.staged, 4263, "A stays staged")
	T.ok(not popup(ns):IsShown(), "ours closes")
end)

T.test("(c) the stock popup opened and cancelled before our Accept: ours stages B and abandons B", function()
	local ns = open(6804)
	ns.F.abandon:Click()
	WOW.ShowStockAbandon(4263)
	WOW.HideStockAbandon()
	accept(ns)
	T.eq(WOW.setAbandon[#WOW.setAbandon], 6804)
	T.eq(WOW.abandoned[#WOW.abandoned], 6804)
end)

T.test("(e) the item set changes between opening and Accept: refreshed warning, then a second Accept", function()
	local ns = open(6804)
	item(1001, "Bloodpetal", true)
	item(1002, "Thorium Bar", true)
	WOW.quests[6804].items = { 1001 }
	ns.F.abandon:Click()
	WOW.quests[6804].items = { 1001, 1002 }
	accept(ns)
	T.eq(#WOW.abandoned, 0, "no AbandonQuest")
	T.ok(popup(ns):IsShown(), "the popup stays")
	T.eq(popup(ns).text:GetText(),
		'Abandon "Poisoned Water"? The following items will be destroyed: Bloodpetal, Thorium Bar', "refreshed")
	accept(ns)
	T.eq(WOW.abandoned[#WOW.abandoned], 6804, "the second Accept abandons")
end)

T.test("(f) A's late item-name callback leaves B's popup untouched", function()
	local ns = open(6804)
	item(2001, "Slow Thing", false)
	WOW.quests[6804].items = { 2001 }
	ns.F.abandon:Click()
	popup(ns).cancel:Click()
	item(2002, "Also Slow", false)
	WOW.quests[6805].items = { 2002 }
	ns.SelectQuest(6805)
	ns.F.abandon:Click()
	local text = popup(ns).text:GetText()
	T.ok(not popup(ns).accept:IsEnabled())
	WOW.LoadItem(2001)
	T.eq(popup(ns).text:GetText(), text, "B's text untouched")
	T.ok(not popup(ns).accept:IsEnabled(), "B's Accept untouched")
	T.eq(ns.Abandon.id, 6805)
end)

T.test("Track and Untrack; Share only when shareable", function()
	local ns = open(6804)
	T.eq(ns.F.track.label:GetText(), "Track")
	ns.F.track:Click()
	T.ok(C_QuestLog.GetQuestWatchType(6804) ~= nil)
	T.eq(ns.F.track.label:GetText(), "Untrack")
	WOW.RunTimers()
	local row
	for _, r in ipairs(ns.F.rows) do
		if r:IsShown() and r.data.kind == "quest" and r.data.q.id == 6804 then
			row = r
		end
	end
	T.ok(row.check:IsShown(), "the tracked check on the row")
	ns.F.track:Click()
	T.eq(C_QuestLog.GetQuestWatchType(6804), nil)
	T.eq(ns.F.track.label:GetText(), "Track")
	T.ok(not ns.F.share:IsEnabled(), "not in a group")
	WOW.inGroup = true
	ns.RenderButtons()
	T.ok(ns.F.share:IsEnabled())
	ns.F.share:Click()
	T.eq(WOW.shared, 6804)
	-- Close is dropped (the panes build): the strip holds Abandon, Track and Share, and the one button of a chain step on
	-- the page (test_chainpage); the header's x closes.
	local labels = {}
	for _, b in ipairs({ ns.F.pageStrip:GetChildren() }) do
		labels[#labels + 1] = b.label and b.label:GetText()
	end
	T.same(labels, { "Abandon", "Track", "Share", "Back to your step" })
	T.eq(ns.F.stepBack:IsShown(), false, "not with your own quest on the page")
end)
-- a track toggle doesn't redraw the buttons
T.catches("\tns.OnChanged({ watch = {} })", "\t")
-- the watch notice draws nothing
T.catches("function()\n\t\tns.RenderButtons()", "function()")
