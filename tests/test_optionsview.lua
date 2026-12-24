-- optionsview: what the log shows beside the settings window (UI/Options/OptionsShow.lua; the user's picks 23 and 24 Dec 2026,
-- docs/decisions/settings.md): Quest list the list, Quest page an example quest (UI/Page/PageExample.lua), Quest chain an
-- example chain (more on it: test_examplechain.lua); at once, nothing saved, the player's own view back after. And the pages'
-- words. Theme: test_pagetheme.lua; Quest list: test_pagelist.lua.

local function open(db, sel, opts)
	opts = opts or {}
	T.MockLog(opts.filter)
	T.FakeQuestie()
	if db then
		db.schema = 3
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
T.test("from a quest's page: Quest list shows the list, the others go back to the quest; shut, all as it was, nothing saved", function()
	local ns = open()
	ns.SetAutoChain(false)
	ns.OpenSwap()
	WOW.Advance(1)
	local own = view(ns)
	T.eq(own, "page 6184")
	page(ns, "General")
	T.eq(view(ns), own, "General leaves it as it is")
	page(ns, "Quest list")
	T.eq(view(ns), "list 6184")
	page(ns, "Theme")
	T.eq(view(ns), own, "back")
	page(ns, "Quest chain")
	page(ns, "Quest list")
	ns.F.options:Hide()
	T.eq(view(ns), own, "shut: as it was")
	T.eq(ns.cdb.selected .. " " .. tostring(ns.cdb.drawerWant), "6184 false", "nothing saved")
	T.eq(#ns.errors, 0)
end)

T.test("Quest page: an example quest with everything a quest can give; its buttons off; the player's own comes back", function()
	local ns = open()
	ns.SetAutoChain(false)
	ns.OpenSwap()
	WOW.Advance(1)
	local B, F = ns.F.pageBlocks, ns.F
	local title = B.title:GetText()
	page(ns, "Quest page")
	T.eq(B.title:GetText(), "Example quest")
	T.eq(ns.S.sel, 6184, "the player's own stays the selected one")
	T.ok(F.rwPin.B.groups[1].back[1]:IsVisible(), "a box to choose from")
	for _, b in ipairs({ F.abandon, F.track, F.share }) do
		T.eq(b:IsEnabled(), false, "its buttons off")
	end
	-- the box's strength seen on it, the medallion on and off
	local box = row(ns, "Reward choice box")
	WOW.RunScript(box, "OnMouseWheel", 1)
	WOW.Advance(SOON)
	T.eq(ns.Tex("choose", "strong"), 130)
	local function medals()
		local n = 0
		for _, m in ipairs(F.rwPin.B.medals) do
			n = n + (m:IsShown() and 1 or 0)
		end
		return n
	end
	T.eq(medals(), 2, "its XP and coins")
	row(ns, "Reputation"):Click()
	T.eq(medals(), 3, "the reputation beside them, at once")
	T.ok(F.rwPin.B.medals[3]:GetAlpha() < 0.1, "coming")
	WOW.Advance(SOON)
	T.eq(F.rwPin.B.medals[3]:GetAlpha(), 1, "there")
	page(ns, "General")
	T.eq(B.title:GetText(), title, "back")
	T.ok(F.abandon:IsEnabled())
	page(ns, "Quest page")
	ns.Hide()
	ns.Show()
	WOW.Advance(1)
	T.ok(ns.ExampleQuest() == nil, "the log shut on it: gone")
	T.eq(#ns.errors, 0)
end)

T.test("an example quest with nothing selected, and with an empty log: no error", function()
	for _, none in ipairs({ false, true }) do
		local ns = open(nil, 1, { filter = none and function()
			return false
		end or nil })
		page(ns, "Quest page")
		T.eq(ns.F.pageBlocks.title:GetText(), "Example quest")
		for _, P in ipairs(ns.OPTION_PAGES) do
			for _, b in ipairs(page(ns, P.name).parts or {}) do
				b:Click()
				WOW.Advance(SOON)
			end
		end
		ns.F.options:Hide()
		T.eq(#ns.errors, 0)
	end
end)

T.test("Quest chain: the example chain, open; a side pointed at moves it; the player's list again", function()
	local ns = open()
	page(ns, "Quest chain")
	T.eq(view(ns), "page 6184 chain")
	T.ok(ns.ExampleChain() and ns.F.drawerChain == ns.ExampleChain(), "the example")
	local where = row(ns, "Chain position")
	enter(T.Choice(where, "Left side"))
	T.eq(ns.MapChain(), "far", "tried")
	T.ok(ns.DrawerIsOpen(), "the chain with it")
	leave(T.Choice(where, "Left side"))
	T.eq(ns.MapChain(), "near")
	T.eq(ns.db.mapChain, nil)
	page(ns, "General")
	T.eq(view(ns), "list 6184", "the player's list again")
	T.eq(#ns.errors, 0)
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

T.test("a quest picked on the log while a page shows its own view: that is the player's view now", function()
	local ns = open()
	page(ns, "Quest list")
	ns.PickQuest(3509)
	WOW.Advance(1)
	ns.F.options:Hide()
	WOW.Advance(1)
	T.eq(ns.S.sel, 3509)
	T.eq(ns.SwapView(), "page", "still on it")
end)

----------------------------------------
-- The words
----------------------------------------
T.test("a choice pointed at: its setting's note says what it means; the note back as the pointer leaves", function()
	local ns = open()
	for _, c in ipairs({ { "Quest chain", "Steps with text", "Unfinished" }, { "Map", "Quest icons", "Blizzard" } }) do
		page(ns, c[1])
		local r = row(ns, c[2])
		local note, seg = r:GetParent().note, T.Choice(r, c[3])
		local own = note:GetText()
		T.eq(own, r.spec.note, c[2])
		enter(seg)
		T.ok(note:GetText() ~= own and #note:GetText() > 0, c[3] .. ": what it means")
		if c[1] ~= "Map" then -- that one writes the game's own setting (test_mapchoice)
			seg:Click()
			T.ok(note:GetText() ~= own, c[3] .. ": still, clicked")
		end
		leave(seg)
		T.eq(note:GetText(), own, c[2] .. ": its own again")
	end
	T.eq(#ns.errors, 0)
end)

T.test("Chain position is a side of the map: near the list is the list's own side, and follows it across", function()
	local ns = open()
	page(ns, "Quest chain")
	local r = row(ns, "Chain position")
	local function lit()
		for _, s in ipairs(r.segs) do
			if s.on then
				return s.label:GetText()
			end
		end
	end
	T.eq(lit(), "Right side", "the list on the right, the chain by it")
	T.Choice(r, "Left side"):Click()
	T.eq(ns.MapChain(), "far")
	ns.SetMapSide("left")
	ns.Opt.Refresh()
	T.eq(lit(), "Right side", "still far from the list, now on the left")
	enter(T.Choice(r, "Left side"))
	T.eq(ns.MapChain(), "near", "tried: by the list")
	T.Choice(r, "Left side"):Click()
	leave(T.Choice(r, "Left side"))
	T.eq(ns.MapChain(), "near", "kept")
	local words = {}
	for i, s in ipairs(r.segs) do
		words[i] = s.label:GetText()
	end
	T.eq(table.concat(words, ", "), "Left side, Right side", "nothing else: In a tab went (the user, 24 Dec 2026)")
	T.eq(#ns.errors, 0)
end)

-- Every page and part once: fn(leaf, its name).
local function each(ns, fn)
	for _, P in ipairs(ns.OPTION_PAGES) do
		local leaf = page(ns, P.name)
		if leaf.parts then
			for i, b in ipairs(leaf.parts) do
				b:Click()
				WOW.Advance(SOON)
				fn(leaf.box.leaves[i], P.name .. ", " .. leaf.box.defs[i].name)
			end
		else
			fn(leaf, P.name)
		end
	end
end

T.test("every setting's name and its longest note stand clear of its control, in the window, its middle the row's own", function()
	local ns = open()
	local seen = 0
	each(ns, function(_, where)
		for _, r in ipairs(ns.Opt.controls) do
			local at = r:IsVisible() and r.GetParent and r:GetParent()
			if at and at.Say then
				seen = seen + 1
				local from, wide = at:GetLeft(), at.label:GetStringWidth()
				at.Say()
				local words = { at.note:GetText(), r.spec.needs }
				for _, o in ipairs(r.spec.o or {}) do
					words[#words + 1] = o[3]
				end
				for _, say in pairs(words) do
					at.note:SetText(say)
					wide = math.max(wide, at.note:GetStringWidth())
				end
				at.Say()
				T.ok(from + wide + 8 < r:GetLeft(), where .. ", " .. r.spec.label .. ": clear of its words")
				T.ok(r:GetRight() <= at:GetRight() + 0.01, r.spec.label .. ": its right end the row's")
				T.near((r:GetTop() + r:GetBottom()) / 2, (at:GetTop() + at:GetBottom()) / 2, 0.3, r.spec.label .. ": in the middle")
			end
		end
	end)
	T.ok(seen >= 22, "all of them: " .. seen)
end)

T.test("every page and part says something at the window's foot, clear of Reset all settings; its settings stand over the foot", function()
	local ns = open()
	local panel = nil
	each(ns, function(leaf, where)
		panel = ns.F.options
		local hint
		local on = leaf
		while on and not hint do -- a part's own, else its page's
			hint = on.hint and on.hint:IsVisible() and #(on.hint:GetText() or "") > 0 and on.hint or nil
			on = on.box and on.box.leaves[on.box.now] or nil
		end
		T.ok(hint, where .. ": its hint")
		T.ok(hint:GetLeft() + hint:GetStringWidth() < panel.reset:GetLeft(), where .. ": clear of the button")
		local foot = ns.Opt.Win.foot:GetTop()
		for _, r in ipairs(ns.Opt.controls) do
			if r:IsVisible() and r.GetParent and r:GetParent() and r:GetParent().Say then
				T.ok(r:GetParent():GetBottom() >= foot - 0.01, where .. ", " .. r.spec.label .. ": over the foot")
			end
		end
	end)
	T.eq(#ns.errors, 0)
end)
