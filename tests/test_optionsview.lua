-- optionsview: what the log shows beside the settings (UI/Options/OptionsShow.lua, UI/Frame/Lend.lua; round 82, 25 Dec 2026,
-- docs/decisions/settings.md): an example quest, chain or list that has what the page changes, or the player's own; at once, nothing
-- saved, their own view back after. And the pages' words. The example chain: test_examplechain.lua; lists: test_pagelist.lua.

local function open(db, sel, opts)
	opts = opts or {}
	T.MockLog(opts.filter)
	if opts.questie ~= false then
		T.FakeQuestie()
	end
	if db then
		db.schema = 4
	end
	local ns = T.Load({ db = db, cdb = { selected = sel or 6184, drawerWant = opts.want or false } })
	ns.Show()
	WOW.Advance(0.3)
	return ns
end

-- What the settings do comes softly, some of it after a rest (Core/Motion.lua): by then it is there.
local SOON = 0.6

local function page(ns, name, part)
	if not (ns.F.options and ns.F.options:IsShown()) then
		ns.F.cog:Click()
	end
	return T.SettingsPage(ns, name, part)
end

-- "Example quests" or "My quests", in the bar under the chain's column.
local function whose(ns, words)
	T.Choice(ns.F.options.show.pick, words):Click()
	WOW.Advance(SOON)
end

local function row(ns, label)
	return T.SettingRow(ns, label) or T.fail("no setting " .. label)
end

local function enter(b)
	WOW.mouseOver[b] = true
	WOW.RunScript(b, "OnEnter")
	WOW.Advance(SOON)
end

local function leave(b)
	WOW.mouseOver[b] = nil
	WOW.RunScript(b, "OnLeave")
	WOW.Advance(SOON)
end

-- What the log shows: the view, the quest, whether the chain is open.
local function view(ns)
	return ns.SwapView() .. " " .. tostring(ns.S.sel) .. (ns.DrawerIsOpen() and " chain" or "")
end

----------------------------------------
-- Beside each page
----------------------------------------
T.test("each page its own view: a list, a quest's page, its chain or not; shut, all as it was, nothing saved", function()
	local ns = open()
	ns.KeepSettings({ autoChain = false })
	ns.OpenSwap()
	WOW.Advance(1)
	local own = view(ns)
	T.eq(own, "page 6184")
	for _, c in ipairs({ { "Theme", "page 6184 chain" }, { "Theme colours", "page 6184 chain" }, { "Quest names", "list 6184 chain" },
		{ "Background", "list 6184" }, { "Zone bars", "list 6184 chain" }, { "List size", "list 6184" }, { "Quest page", "page 6184" },
		{ "Quest chain", "page 6184 chain" }, { "Map", "page 6184" }, { "Window", "list 6184" }, { "Sound", "list 6184" } }) do
		page(ns, c[1])
		T.eq(view(ns), c[2], c[1])
		T.ok(ns.ExampleQuest() or ns.ListSampled(), c[1] .. ": examples")
	end
	ns.F.options:Hide()
	T.eq(view(ns), own, "shut: as it was")
	T.ok(not ns.ExampleQuest() and not ns.ListSampled(), "no example left")
	T.eq(ns.cdb.selected .. " " .. tostring(ns.cdb.drawerWant), "6184 false", "nothing saved")
	T.eq(#ns.errors, 0)
end)
-- the settings' own view kept as the player's
T.catches("\tlocal S = ns.S\n\tif not own then\n", "\tlocal S = ns.S\n\tif true then\n")

T.test("My quests: the same views of the player's own, a chain from one of their quests that has one; it stays so from page to page; examples first again", function()
	local ns = open(nil, 92069) -- (no chain)
	page(ns, "Quest chain")
	T.eq(view(ns), "page 92069 chain")
	whose(ns, "My quests")
	T.ok(not ns.ExampleQuest(), "no example")
	T.ok(ns.S.sel ~= 92069 and ns.Questie.HasChain(ns.S.sel) and ns.DrawerIsOpen(), "a quest of theirs with a chain")
	T.eq(ns.F.pageFor, ns.S.sel)
	page(ns, "Quest page")
	T.eq(view(ns), "page 92069", "their selected one")
	page(ns, "Background")
	T.ok(not ns.ListSampled() and ns.SwapView() == "list")
	ns.F.cog:Click()
	WOW.Advance(1)
	T.eq(ns.S.sel .. " " .. ns.cdb.selected, "92069 92069", "shut: theirs selected")
	page(ns, "Background")
	T.ok(ns.ListSampled(), "opened again: the examples first")
	T.eq(#ns.errors, 0)
	ns = open(nil, nil, { filter = function()
		return false
	end })
	for _, P in ipairs(ns.OPTION_PAGES) do
		page(ns, P.name)
		whose(ns, "My quests")
		whose(ns, "Example quests")
		whose(ns, "My quests")
	end
	ns.F.options:Hide()
	WOW.Advance(1)
	T.eq(ns.SwapView() .. " " .. #ns.errors, "list 0", "an empty log: no error")
end)
-- a chain asked for of a quest that has none
T.catches("to.sel = v.want and chained(own) or own.sel", "to.sel = own.sel")
-- the settings open on the player's own, as they were left
T.catches("function K.ShowExamples()\n\tmine = false", "function K.ShowExamples()\n\tmine = mine")

T.test("a setting about something not on show brings it: a colour of the page's words the page, of the zones' names the list", function()
	local ns = open()
	local p = page(ns, "Theme colours")
	T.eq(ns.SwapView(), "page")
	enter(p.lines[2]) -- Zone names
	WOW.Advance(1)
	T.eq(ns.SwapView(), "list", "pointed at: the list")
	leave(p.lines[2])
	enter(p.lines[4]) -- Quest page words
	WOW.Advance(1)
	T.eq(ns.SwapView(), "page")
	T.eq(#ns.errors, 0)
end)

T.test("Quest page: an example quest with everything a quest can give; its buttons off; the player's own comes back", function()
	local ns = open()
	ns.KeepSettings({ autoChain = false })
	ns.OpenSwap()
	WOW.Advance(1)
	local B, F = ns.F.pageBlocks, ns.F
	local title = B.title:GetText()
	page(ns, "Quest page")
	T.eq(B.title:GetText(), "Your step now")
	T.eq(ns.S.sel, 6184, "the player's own stays the selected one")
	T.ok(F.rwPin.B.groups[1].back[1]:IsVisible(), "a box to choose from")
	F.track:Click()
	F.abandon:Click()
	T.ok(not (F.popup and F.popup:IsShown()), "its buttons do nothing")
	-- the box's strength seen on it, the medallion on and off
	local box = row(ns, "Box around rewards")
	WOW.RunScript(box, "OnMouseWheel", 1)
	WOW.Advance(SOON)
	T.eq(ns.Setting("chooseStrong"), 45)
	local function medals()
		local n = 0
		for _, m in ipairs(F.rwPin.B.medals) do
			n = n + (m:IsShown() and 1 or 0)
		end
		return n
	end
	T.eq(medals(), 2, "its XP and coins")
	row(ns, "Reputation reward"):Click()
	T.eq(medals(), 3, "the reputation beside them, at once")
	T.ok(F.rwPin.B.medals[3]:GetAlpha() < 0.1, "coming")
	WOW.Advance(SOON)
	T.eq(F.rwPin.B.medals[3]:GetAlpha(), 1, "there")
	whose(ns, "My quests")
	T.eq(B.title:GetText(), title, "back")
	T.ok(F.abandon:IsEnabled())
	page(ns, "Quest page")
	ns.Hide()
	ns.Show()
	WOW.Advance(1)
	T.ok(ns.ExampleQuest() == nil, "the log shut on it: gone")
	T.eq(#ns.errors, 0)
end)
-- the examples never lent: Quest page shows the player's own quest
T.catches("to.example, to.sample = true, v.sample", "to.sample = v.sample")

T.test("an example quest with nothing selected, and with an empty log: no error", function()
	for _, none in ipairs({ false, true }) do
		local ns = open(nil, 1, { filter = none and function()
			return false
		end or nil })
		page(ns, "Quest page")
		T.eq(ns.F.pageBlocks.title:GetText(), "Your step now")
		for _, P in ipairs(ns.OPTION_PAGES) do
			page(ns, P.name)
		end
		ns.F.options:Hide()
		T.eq(#ns.errors, 0)
	end
end)

T.test("Map: the map clear of an open chain; the chain as it was after, nothing saved", function()
	local ns = open(nil, nil, { want = true })
	ns.OpenSwap()
	WOW.Advance(1)
	local own = view(ns)
	T.eq(own, "page 6184 chain")
	page(ns, "Map")
	T.eq(view(ns), "page 6184", "the map clear")
	ns.F.options:Hide()
	T.eq(view(ns), own, "the chain again")
	T.eq(ns.cdb.selected .. " " .. tostring(ns.cdb.drawerWant), "6184 true", "nothing saved")
end)
-- an open chain covers the map its page is about
T.catches("want = v.want or false }", "want = v.want or own.want }")

T.test("a quest picked on the log while a page shows its own view: that is the player's view now", function()
	for _, id in ipairs({ 3509, 6184 }) do
		local ns = open()
		page(ns, "Background")
		whose(ns, "My quests")
		ns.PickQuest(id)
		WOW.Advance(1)
		ns.F.options:Hide()
		WOW.Advance(1)
		T.eq(ns.S.sel, id)
		T.eq(ns.SwapView(), "page", "still on it")
	end
end)
-- a quest picked meanwhile is lost as the settings shut
T.catches("\tns.TakeView()\n\tns.S.swapOpen = true\n", "\tns.S.swapOpen = true\n")

T.test("their quest gone from the log beside a page of the settings isn't the player going on: their page, or their hidden list, is back after", function()
	for _, how in ipairs({ "turned in", "abandoned" }) do
		for _, at in ipairs({ "Background", "List size", "Map" }) do
			local ns = open(nil, 6804)
			ns.OpenSwap()
			WOW.Advance(1)
			page(ns, at)
			whose(ns, "My quests")
			if how == "abandoned" then
				ns.Abandon.Open(6804)
				ns.Abandon.Accept()
			end
			WOW.RemoveQuest(6804)
			WOW.Advance(1)
			local now = ns.S.sel
			T.ok(now and now ~= 6804, "fixture: another one selected")
			ns.F.options:Hide()
			WOW.Advance(1)
			T.eq(ns.SwapView() .. " " .. ns.S.sel, "page " .. now, at .. ", " .. how)
			T.eq(ns.F.pageFor, now)
			T.eq(#ns.errors, 0)
		end
	end
	local ns = open({ listHidden = true })
	page(ns, "Background")
	T.ok(not ns.ListHidden(), "fixture: out")
	WOW.RemoveQuest(6184)
	WOW.Advance(1)
	ns.F.options:Hide()
	WOW.Advance(1)
	T.ok(ns.ListHidden(), "hidden again")
end)
-- a quest abandoned on a page's view leaves it there
T.catches("\t\tselect(pick) -- (not their move: a view lent stays lent)\n", "\t\tns.SelectQuest(pick)\n")

----------------------------------------
-- The words
----------------------------------------
T.test("Side of the map is a side of the map: near the list is the list's own side, and follows it across", function()
	local ns = open()
	page(ns, "Quest chain")
	local r = row(ns, "Side of the map")
	local function lit()
		for _, s in ipairs(r.segs) do
			if s.on then
				return s.label:GetText()
			end
		end
	end
	T.eq(lit(), "Right side", "the list on the right, the chain by it")
	T.Choice(r, "Left side"):Click()
	T.eq(ns.Setting("mapChain"), "far")
	ns.KeepSettings({ mapSide = "left" })
	ns.Opt.Refresh()
	T.eq(lit(), "Right side", "still far from the list, now on the left")
	enter(T.Choice(r, "Left side"))
	T.eq(ns.Setting("mapChain"), "far", "pointed at: nothing moves")
	T.Choice(r, "Left side"):Click()
	leave(T.Choice(r, "Left side"))
	T.eq(ns.Setting("mapChain"), "near", "kept")
	local words = {}
	for i, s in ipairs(r.segs) do
		words[i] = s.label:GetText()
	end
	T.eq(table.concat(words, ", "), "Left side, Right side", "nothing else: In a tab went (the user, 24 Dec 2026)")
	T.eq(#ns.errors, 0)
end)
-- the chain's side of the map wrong with the list on the left
T.catches('(ns.Setting("mapSide") == "left") and', "false and")

T.test("every setting's name and what it says of itself stand clear of its control, in the page, without Questie too", function()
	for _, questie in ipairs({ true, false }) do
		local ns = open(nil, nil, { questie = questie })
		local seen = 0
		for _, P in ipairs(ns.OPTION_PAGES) do
			local p = page(ns, P.name)
			for _, r in ipairs(ns.Opt.controls) do
				local at = r:IsVisible() and r.spec and r.GetParent and r:GetParent()
				local note = at and at.note
				if note and at.label then
					seen = seen + 1
					local lines = { at.label, unpack(note) }
					for _, t in ipairs(lines) do
						local right, beside = t:GetLeft() + t:GetStringWidth(), t:GetTop() > r:GetBottom() and t:GetBottom() < r:GetTop()
						T.ok(right <= (beside and r:GetLeft() or p:GetRight()) + 0.01, P.name .. ": clear of its control: " .. (t:GetText() or ""))
					end
					T.ok(r:GetRight() <= p:GetRight() + 0.01, tostring(r.spec.label) .. ": in the page")
				end
			end
		end
		T.ok(seen >= 15, "all of them: " .. seen)
		T.eq(#ns.errors, 0)
	end
end)

T.test("\"Hide quest list\", the arrow in the map's corner, is gone while the settings are open", function()
	local ns = open()
	T.ok(ns.F.listToggle:IsShown())
	page(ns, "Map")
	T.ok(not ns.F.listToggle:IsShown())
	ns.F.options.done:Click()
	WOW.Advance(SOON)
	T.ok(ns.F.listToggle:IsShown(), "back with the log")
	T.eq(#ns.errors, 0)
end)
-- it peeks out from under "Example quests | My quests"
T.catches("\t\tF.listToggle:Hide()", "")
-- it stays away once the settings are shut
T.catches("\t\tF.listToggle:Show()\n", "")
