-- pagetheme: Settings > Theme (UI/Options/PageTheme.lua, PageNames.lua, PageSteps.lua; the user's pick, 24 Dec 2026, docs/decisions/
-- settings.md) in its three parts: ten corners of the window and the buttons of the one worn; the quest names' four looks, then one
-- kind of quest at a time, its number's and its name's colour, that kind lit in the list; the chain's three steps. Save colours, Back to
-- defaults, and the question another theme asks (ThemeKeep.lua). What the colours do to the log: test_kinds.lua, test_colours.lua.
local TOL = 0.01
local SOON = 0.6

local function open(db, opts)
	opts = opts or {}
	T.MockLog(opts.filter)
	if opts.questie ~= false then
		T.FakeQuestie()
	end
	db = db or {}
	db.schema = 3
	local ns = T.Load({ db = db, cdb = { selected = 6184 } })
	ns.Show()
	WOW.Advance(0.3)
	return ns
end

local function part(ns, name)
	if not (ns.F.options and ns.F.options:IsShown()) then
		ns.F.cog:Click()
	end
	return T.SettingsPage(ns, "Theme", name or "Theme")
end

local function row(ns, label)
	return T.SettingRow(ns, label) or T.fail("no setting " .. label)
end

local function tile(r, v)
	for _, b in ipairs(r.tiles) do
		if b.value == v then
			return b
		end
	end
	T.fail("no picture " .. tostring(v))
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

local function words(f)
	local out = {}
	local function look(on)
		for _, t in ipairs({ on:GetRegions() }) do
			if t:IsObjectType("FontString") and (t:GetText() or "") ~= "" then
				out[#out + 1] = t:GetText()
			end
		end
		for _, c in ipairs({ on:GetChildren() }) do
			look(c)
		end
	end
	look(f)
	return out
end

local function swatch(r, says)
	for _, b in ipairs(r.list) do
		if b.says == says then
			return b
		end
	end
	T.fail("no " .. says)
end

----------------------------------------
-- Theme
----------------------------------------
T.test("ten corners of the window, five to a line, each its theme's: its title bar's buttons, All and its count; a click wears one", function()
	local ns = open()
	local P = part(ns)
	local themes = row(ns, "Theme")
	T.eq(#themes.tiles, 10)
	for i, b in ipairs(themes.tiles) do
		T.near(b.says:GetLeft() + b.says:GetWidth() / 2, b:GetLeft() + b:GetWidth() / 2, TOL, b.value .. ": its name in the middle")
		T.ok(b.says:GetTop() < b:GetBottom(), b.value .. ": under it")
		T.near(b:GetTop(), themes.tiles[i < 6 and 1 or 6]:GetTop(), TOL, b.value .. ": in its line")
		T.eq(table.concat(words(b.pic), " "), "All " .. ns.F.all.count:GetText(), b.value)
	end
	T.ok(tile(themes, "classic").on)
	enter(tile(themes, "midnight"))
	T.eq(ns.Look(), "classic", "tried, not saved")
	leave(tile(themes, "midnight"))
	tile(themes, "midnight"):Click()
	T.eq(ns.db.look, "midnight")
	T.ok(tile(themes, "midnight").on and not tile(themes, "classic").on)
	T.eq(P.note:GetText(), "The colours of the whole log")
	T.eq(#ns.errors, 0)
end)

T.test("the buttons: eight, of the theme in use, which their note names; kept with it once saved; a dot by its name while another is worn", function()
	local ns = open({ look = "midnight" })
	local P = part(ns)
	local themes, btn = row(ns, "Theme"), row(ns, "Buttons")
	T.eq(#btn.tiles, 8)
	for i, b in ipairs(btn.tiles) do
		T.near(b:GetTop(), btn.tiles[1]:GetTop(), TOL, "one line")
		T.eq(words(b.pic)[1], ns.Logic.LookChoices("btn")[i][2], "its name on it")
	end
	T.near(btn.tiles[8]:GetRight(), themes.tiles[5]:GetRight(), TOL, "to the corners' right edge")
	T.ok(table.concat(words(P), "|"):find("in the Midnight theme.", 1, true))
	T.ok(tile(btn, "steel").on, "Midnight's own lit")
	T.ok(not P.save:IsShown() and not P.back:IsShown() and P.note:IsVisible(), "nothing changed: neither button, the note")
	enter(tile(btn, "forest"))
	T.eq(ns.LookWorn().btn, "steel", "tried, not kept")
	leave(tile(btn, "forest"))
	tile(btn, "forest"):Click()
	WOW.Advance(SOON)
	T.ok(ns.db.lookTweaks == nil and P.save:IsShown() and P.save.can and P.back:IsShown() and not P.note:IsShown(), "worn, not saved: both buttons")
	T.eq(P.hint:GetText(), "Save colours keeps these for the Midnight theme.")
	P.save:Click()
	T.eq(P.save.text:GetText(), "Saved")
	T.ok(P.save:IsShown() and not P.save.can)
	T.same(ns.db.lookTweaks, { midnight = { btn = "forest" } })
	T.eq(P.hint:GetText(), "Point at a choice to try it. Click to keep it.")
	local mine = tile(themes, "midnight")
	T.ok(not mine.dot:IsShown(), "in use: its buttons say so")
	tile(themes, "wine"):Click()
	WOW.Advance(SOON)
	T.ok(mine.dot:IsShown() and not tile(themes, "wine").dot:IsShown(), "not in use: a dot by its name")
	T.ok(table.concat(words(P), "|"):find("in the Wine theme.", 1, true))
	T.ok(not P.save:IsShown() and not P.back:IsShown(), "Wine as it comes")
	mine:Click()
	WOW.Advance(SOON)
	T.ok(P.back:IsShown() and not P.save:IsShown(), "changed, all of it saved")
	P.back:Click()
	T.ok(ns.db.lookTweaks and P.back.text:GetText() == "Click again to reset", "asked first")
	P.back:Click()
	WOW.Advance(SOON)
	T.eq(ns.db.lookTweaks, nil, "Back to defaults")
	T.ok(not P.back:IsShown() and not P.save:IsShown() and P.note:IsShown())
	T.eq(#ns.errors, 0)
end)
-- Save colours stays with nothing to save
T.catches("ns.LookUnsaved() or changed and save.said or false", "changed")
-- a theme with your changes has no mark
T.catches("SetShown(ns.LookChanged(key) and not b.on", "Hide(")

T.test("Theme: another one asks first while there are colours that aren't saved: cancel, save them, or let them go", function()
	local ns = open()
	part(ns)
	local themes = row(ns, "Theme")
	local function pick(key)
		enter(tile(themes, key))
		tile(themes, key):Click()
		leave(tile(themes, key))
		return ns.Opt.ThemeAsked()
	end
	T.ok(not pick("wine") and ns.Look() == "wine", "nothing to lose: no question")
	ns.SetOwnColor("zones", "9fd0ea")
	T.ok(not pick("wine"), "the one worn")
	local ask = pick("midnight")
	T.ok(ask and ns.Look() == "wine" and ns.LookUnsaved(), "asked, nothing lost")
	T.eq(ask.title:GetText(), "Switch to Midnight?")
	T.eq(ask.line:GetText(), "Your new colours in Wine aren't saved")
	ask.stay:Click()
	WOW.Advance(SOON)
	T.ok(not ask:IsShown() and not ns.Opt.ThemeAsked() and ns.Look() == "wine" and ns.LookChanges().own.zones == "9fd0ea", "Cancel")
	T.near(ns.C.zone[1], 0x9f / 255, 0.01, "the log as it was, not the one asked about")
	enter(tile(themes, "dusk")) -- under the button just clicked
	WOW.Advance(0.1)
	T.near(ns.C.zone[1], 0x9f / 255, 0.01, "nor the one that lay under the question")
	WOW.cursorX = (WOW.cursorX or 0) + 3
	WOW.Advance(0.1)
	T.ok(math.abs(ns.C.zone[1] - 0x9f / 255) > 0.02, "until the pointer moves on it")
	leave(tile(themes, "dusk"))
	WOW.Advance(0.1)
	T.near(ns.C.zone[1], 0x9f / 255, 0.01)
	pick("midnight").save:Click()
	T.ok(not ns.Opt.ThemeAsked() and ns.Look() == "midnight" and not ns.LookUnsaved(), "saved, then the other")
	T.eq(ns.db.lookTweaks.wine.own.zones, "9fd0ea")
	T.ok(not pick("wine") and ns.LookChanges().own.zones == "9fd0ea", "they are back with their theme")
	ns.SetOwnColor("zones", "ffffff")
	pick("classic").drop:Click()
	T.eq(ns.Look(), "classic")
	T.eq(ns.db.lookTweaks.wine.own.zones, "9fd0ea", "what was saved before stays")
	ns.SetOwnColor("zones", "ffffff")
	pick("wine")
	ns.F.options:Hide()
	ns.ToggleOptions()
	part(ns)
	T.ok(not ns.Opt.ThemeAsked() and ns.Look() == "classic" and ns.LookUnsaved(), "shut unanswered: as Cancel")
	T.eq(#ns.errors, 0)
end)
-- Cancel tries the theme that lay under the button
T.catches("ns.TryLook() -- the log no longer shows the one asked about\n\t\t\tK.Still()\n",
	"ns.TryLook() -- the log no longer shows the one asked about\n")
-- another theme takes unsaved colours without asking
T.catches("key == ns.Look() or not ns.LookUnsaved()", "true")

T.test("the question covers all of the settings, names and foot too, and goes with a click beside it", function()
	local ns = open()
	part(ns)
	ns.SetOwnColor("zones", "9fd0ea")
	tile(row(ns, "Theme"), "wine"):Click()
	WOW.Advance(SOON)
	local ask, p, edge = ns.Opt.ThemeAsked(), ns.F.options, ns.Opt.P(ns.Layout.opt.edge) + TOL
	T.ok(ask)
	for _, b in ipairs({ p.nav[1], p.nav[6], p.done, p.reset }) do
		T.ok(ask:GetLeft() <= b:GetLeft() + edge, "left")
		T.ok(ask:GetRight() >= b:GetRight() - edge, "right")
		T.ok(ask:GetTop() >= b:GetTop() - edge and ask:GetBottom() <= b:GetBottom() + edge, "top and foot, to the window's own edge")
		T.ok(ask:GetFrameLevel() > b:GetFrameLevel(), "over them")
	end
	ask:Click()
	WOW.Advance(SOON)
	T.ok(not ns.Opt.ThemeAsked() and ns.Look() == "classic" and ns.LookUnsaved(), "as Cancel")
end)

----------------------------------------
-- Quest names
----------------------------------------
T.test("Quest names: the list beside it; four looks, six kinds in each, the level of each an example at yours; a click keeps one", function()
	local ns = open()
	local P = part(ns, "Quest names")
	T.eq(ns.SwapView(), "list")
	local names = row(ns, "Quest names")
	local says = {}
	for i, b in ipairs(names.tiles) do
		says[i] = b.says:GetText() .. ": " .. b.what:GetText()
		T.eq(#b.lines, 6)
		for n, k in ipairs(ns.Logic.QUEST_KINDS) do
			local one = b.lines[n]
			T.eq(one.no:GetText() .. " " .. one.name:GetText(), "[" .. ns.Logic.KindLevel(k, ns.M.player.level) .. "] " .. k.short)
			T.ok(one.name:GetRight() <= b:GetRight(), "in the picture")
			local same = math.abs(select(3, one.no:GetTextColor()) - select(3, one.name:GetTextColor())) < 1e-3
			T.eq(same, i <= 2 or k.key == "ready" or (i == 4 and k.key == "normal" and same), says[i] .. ", " .. k.key)
		end
	end
	T.eq(table.concat(says, " / "), "Full colour: Number and name / Soft colour: Number and name, paler / White names: Only the number is coloured / "
		.. "Gold names: Only the number is coloured")
	T.ok(tile(names, "game").on)
	tile(names, "level"):Click()
	WOW.Advance(SOON)
	T.eq(ns.LookChanges().names, "level")
	T.ok(tile(names, "level").on and P.save:IsShown())
	ns.SetLookPick("btn", "forest")
	T.eq(ns.LookChanges().names, "level", "another part of it: this change kept beside it")
	ns.SetLookPick("btn", ns.Logic.LookPicks("classic").btn)
	T.eq(P.note:GetText(), "For the Game classic theme. Every theme has its own.")
	T.eq(P.box.leaves[1].hint:GetText(), "Save colours keeps these for the Game classic theme.")
	T.eq(#ns.errors, 0)
end)
-- another part changed in a theme drops the first
T.catches("Logic.LookWith(tweaks(ns.Look()), part, v)", "{ [part] = v }")
-- all four looks of the quest names drawn as the one in use
T.catches('Logic.LookWith(ns.LookChanges(), not b.on and "names" or nil, c[1]', "ns.LookChanges(")

T.test("Choose colours: one kind at a time, its number and its name each ten colours and the theme's own; that kind lit in the list; back", function()
	local ns = open({ openMaps = false, openPics = false })
	local P = part(ns, "Quest names")
	P.box.leaves[1].choose:Click()
	WOW.Advance(SOON)
	local k = P.box.leaves[2]
	T.ok(k:IsVisible() and not P.box.leaves[1]:IsVisible())
	T.eq(#k.rows, 6)
	local count = {}
	for _, q in ipairs(ns.M.quests) do
		count[ns.QuestKind(q)] = (count[ns.QuestKind(q)] or 0) + 1
	end
	for _, r in ipairs(k.rows) do
		r:Click()
		WOW.Advance(SOON)
		for _, other in ipairs(k.rows) do
			T.eq(other.on, other == r, "one at a time")
		end
		T.eq(k.big.name:GetText(), r.k.name)
		local n = count[r.k.key] or 0
		T.eq(k.many:GetText(), n == 0 and "You have none of these right now." or n == 1 and "You have 1 of these. It is lit in your list."
			or "You have " .. n .. " of these. They are lit in your list.")
		for _, line in ipairs(ns.F.rows) do
			local q = line:IsShown() and line.data.q
			if q then
				T.near(line:GetAlpha(), n > 0 and ns.QuestKind(q) ~= r.k.key and 0.42 or 1, 1e-3, r.k.key .. ": " .. q.title)
			end
		end
		T.eq(#k.number.list .. " " .. #k.name.list, "11 11")
		T.ok(k.number.list[1].on and k.name.list[1].on, "the theme's own")
		T.eq(k.number.p.key .. " " .. k.name.p.key, r.k.no .. " " .. r.k.title)
	end
	k.rows[2]:Click()
	local b = swatch(k.name, "blue")
	enter(b)
	T.eq(ns.LookChanges(), nil, "tried, not kept")
	T.near(ns.C.kinds.hard[2][3], 0xee / 255, 1e-3, "on the log")
	leave(b)
	T.eq(ns.C.kinds.hard, nil)
	b:Click()
	swatch(k.number, "purple"):Click()
	WOW.Advance(SOON)
	T.same(ns.LookChanges(), { own = { hardNo = "b795ea", hardName = "6aa9ee" } })
	T.ok(b.on and k.rows[2].changed:IsShown() and not k.rows[1].changed:IsShown(), "it says so by its kind")
	ns.F.options.undo:Click()
	T.same(ns.LookChanges(), { own = { hardName = "6aa9ee" } }, "Undo: the last one")
	swatch(k.name, "default"):Click()
	T.eq(ns.LookChanges(), nil, "the first: the theme's own")
	swatch(k.name, "blue"):Click()
	k.back:Click()
	WOW.Advance(SOON)
	T.ok(P.box.leaves[1]:IsVisible(), "Back to looks")
	T.eq(tile(row(ns, "Quest names"), "game").what:GetText(), "With your changes")
	for _, line in ipairs(ns.F.rows) do
		T.near(line:GetAlpha(), 1, 1e-3, "all whole again")
	end
	tile(row(ns, "Quest names"), "soft"):Click()
	T.same(ns.LookChanges(), { names = "soft" }, "another look: theirs go")
	ns.F.options.undo:Click()
	T.same(ns.LookChanges(), { own = { hardName = "6aa9ee" } }, "and Undo brings them back")
	T.eq(#ns.errors, 0)
end)

T.test("the wheel turned and cancelled is no change: Undo takes back the one before it; turned and kept, that is the last", function()
	local ns = open()
	local P = part(ns, "Quest names")
	P.box.leaves[1].choose:Click()
	WOW.Advance(SOON)
	local k = P.box.leaves[2]
	k.rows[2]:Click()
	swatch(k.name, "blue"):Click()
	swatch(k.number, "purple"):Click()
	local rgb
	ColorPickerFrame = CreateFrame("Frame")
	function ColorPickerFrame.GetColorRGB()
		return rgb[1], rgb[2], rgb[3]
	end
	function ColorPickerFrame:SetupColorPickerAndShow(info)
		self.info, self.swatchFunc, rgb = info, info.swatchFunc, { info.r, info.g, info.b }
		self:Show()
	end
	local function turn(to)
		k.number.more:Click()
		for _, c in ipairs(to) do
			rgb = c
			ColorPickerFrame.swatchFunc()
			WOW.NextFrame()
		end
	end
	turn({ { 1, 0, 1 }, { 0, 1, 1 } })
	T.eq(ns.LookChanges().own.hardNo, "00ffff", "turned")
	ColorPickerFrame.info.cancelFunc()
	T.same(ns.LookChanges(), { own = { hardNo = "b795ea", hardName = "6aa9ee" } }, "Cancel")
	T.ok(ns.Opt.CanUndo(), "the one before it still there to take back")
	ns.F.options.undo:Click()
	T.same(ns.LookChanges(), { own = { hardName = "6aa9ee" } }, "Undo: the purple before it")
	turn({ { 1, 0, 1 }, { 0, 1, 1 } })
	ColorPickerFrame:Hide()
	ns.F.options.undo:Click()
	T.same(ns.LookChanges(), { own = { hardName = "6aa9ee" } }, "kept: Undo takes back all of the turning")
	T.eq(ns.Opt.CanUndo() or false, false, "the last one only")
	ColorPickerFrame = nil
	T.eq(#ns.errors, 0)
end)
-- the wheel's Cancel is a change of its own
T.catches(" or a ~= nil and b ~= nil and Logic.SameLook(a, b)", "")
-- a run back where it began loses the change before it
T.catches("last = was -- a run back", "last = nil -- a run back")

T.test("a quest clicked in the list picks its kind there, from the looks too, and opens nothing; on another page it opens as ever", function()
	local ns = open()
	local P = part(ns, "Quest names")
	local clicked
	for _, r in ipairs(ns.F.rows) do
		if r:IsShown() and r.data.q and not r.data.q.ready and r.data.q.id ~= ns.S.sel then
			clicked = r
		end
	end
	local kind = ns.QuestKind(clicked.data.q)
	clicked:Click("LeftButton")
	WOW.Advance(SOON)
	T.eq(ns.SwapView() .. " " .. ns.S.sel, "list 6184", "not opened")
	T.ok(P.box.leaves[2]:IsVisible(), "its colours")
	for _, r in ipairs(P.box.leaves[2].rows) do
		T.eq(r.on, r.k.key == kind, r.k.key)
	end
	part(ns, "Theme")
	for _, r in ipairs(ns.F.rows) do
		if r:IsShown() then
			T.near(r:GetAlpha(), 1, 1e-3, "left: all whole")
		end
	end
	local id = clicked.data.q.id
	clicked:Click("LeftButton")
	WOW.Advance(1)
	T.eq(ns.SwapView() .. " " .. ns.S.sel, "page " .. id)
	T.eq(#ns.errors, 0)
end)
-- a quest clicked to pick its kind opens too
T.catches("show(ns.QuestKind(q))\n\treturn true", "show(ns.QuestKind(q))\n\treturn false")

----------------------------------------
-- Chain steps
----------------------------------------
T.test("Chain steps: the example chain over them; three, each its piece of the bar, one colour each; yours first", function()
	local ns = open()
	local P = part(ns, "Chain steps")
	T.ok(ns.ExampleChain() and ns.DrawerIsOpen())
	T.near(ns.F.options:GetHeight(), ns.U(ns.Px(ns.Layout.opt.steps)), TOL, "low, under it")
	local steps = row(ns, "Step")
	T.eq(#steps.tiles, 3)
	T.ok(steps.tiles[2].on, "yours")
	T.eq(P.row.p.key, "stepNow")
	steps.tiles[1]:Click()
	T.ok(steps.tiles[1].on and P.row.p.key == "stepDone")
	T.eq(ns.Opt.CanUndo() or false, false, "which is open is no change")
	local b = swatch(P.row, "jade")
	enter(b)
	T.near(ns.C.rowTitle.done[2], 0xe3 / 255, 1e-3, "tried on the chain")
	T.eq(ns.LookChanges(), nil)
	leave(b)
	b:Click()
	WOW.Advance(SOON)
	T.same(ns.LookChanges(), { own = { stepDone = "58e3a6" } })
	T.ok(P.save:IsShown())
	part(ns, "Theme")
	T.ok(not ns.ExampleChain(), "gone with the part")
	T.eq(#ns.errors, 0)
end)

T.test("Chain steps without Questie: faint, says why, takes no click", function()
	local ns = open(nil, { questie = false })
	local P = part(ns, "Chain steps")
	T.ok(not ns.ExampleChain())
	local steps = row(ns, "Step")
	T.ok(steps.tiles[2]:GetAlpha() < 1 and P.row:GetAlpha() < 1)
	T.eq(P.hint:GetText(), "Quest chains come from Questie.")
	T.ok(table.concat(words(P), "|"):find("Load Questie to use this", 1, true))
	local covered
	for _, c in ipairs({ P:GetChildren() }) do
		covered = covered or c.raise == 60 and c:IsShown() and c:IsMouseEnabled() and c:GetTop() >= steps.tiles[1]:GetTop() - TOL
			and c:GetBottom() <= P.row:GetBottom() + TOL
	end
	T.ok(covered, "something over them takes it")
	T.eq(#ns.errors, 0)
end)
-- the steps take clicks without Questie
T.catches("cover:SetShown(not ok)\n\t\ttiles.mark", "cover:Hide()\n\t\ttiles.mark")
