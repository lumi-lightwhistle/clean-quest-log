-- sort (round 54, the user's picks 23 Dec 2026: button 1 and panel "6B"; docs/decisions/list-sort.md): the quest list sorted
-- the player's way. Out of the box it is the game's order, to the row; your order of the groups, hardest first and the ready
-- quests at the top or bottom each work alone and together, and your zone still goes first. The header's button opens the
-- panel, is lit while the list is sorted and puts it back on a right-click; the panel stays open while you pick, its groups
-- drag into place with the list following, and it shuts on a press elsewhere or as the list goes.
-- (UI/List/SortRules.lua, ListSort.lua, SortPanel.lua, Settings/Sorting.lua; L.sort.)

----------------------------------------
-- A log of every kind of heading
----------------------------------------
local LOG = {
	{ "Alterac Valley", { 1, 58 } },
	{ "Blackrock Depths", { 11, 52 }, { 12, 56, true }, { 13, 58 } },
	{ "Molten Core", { 21, 60 } },
	{ "Priest", { 31, 50 } },
	{ "Winterspring", { 41, 54 }, { 42, 55, true }, { 43, 57 }, { 44, 57 }, { 45, 58, true } },
}
local GAME = "Alterac Valley,Blackrock Depths,Molten Core,Priest,Winterspring"
local MINE = "Priest,Winterspring,Blackrock Depths,Molten Core,Alterac Valley"

local function open(db, place)
	local spec = {}
	for i, z in ipairs(LOG) do
		spec[i] = { name = z[1] }
		for n = 2, #z do
			local id, level, ready = unpack(z[n])
			spec[i][n - 1] = { id = 90000 + id, title = "Quest " .. id, level = level, complete = ready, desc = "x", obj = "y", xp = 500,
				objectives = { { "Thing slain", ready and 8 or 1, 8 } } }
		end
	end
	T.MockLog()
	WOW.SetLog(spec)
	T.FakeQuestie({ zones = { ui = { [618] = 1452 }, dungeons = { [1584] = { "Blackrock Depths" }, [2717] = { "Molten Core" },
		[2597] = { "Alterac Valley" } } } })
	WOW.areaNames = { [618] = "Winterspring", [1584] = "Blackrock Depths", [2717] = "Molten Core", [2597] = "Alterac Valley" }
	WOW.mapInfo = { [1452] = { name = "Winterspring", mapType = 3 } }
	WOW.place = place
	local ns = T.Load({ db = db or {}, cdb = {} })
	ns.Show()
	WOW.Advance(1)
	return ns
end

-- The headings in the order drawn, and one heading's quests (their ids less 90000).
local function heads(ns)
	local out = {}
	for _, r in ipairs(ns.Logic.Rows(ns.M, ns.S, ns.cdb.closed, ns.Here(), ns.Sorting())) do
		if r.kind == "zone" then
			out[#out + 1] = r.zone
		end
	end
	return table.concat(out, ",")
end

local function quests(ns, zone)
	local out, at = {}, nil
	for _, r in ipairs(ns.Logic.Rows(ns.M, ns.S, ns.cdb.closed, ns.Here(), ns.Sorting())) do
		if r.kind == "zone" then
			at = r.zone
		elseif r.kind == "quest" and at == zone then
			out[#out + 1] = r.q.id - 90000
		end
	end
	return table.concat(out, " ")
end

-- The headings as they stand on the screen, top to bottom.
local function shown(ns)
	local rows = {}
	for _, row in ipairs(ns.F.rows) do
		if row:IsShown() and row.data and row.data.kind == "zone" then
			rows[#rows + 1] = { row.data.zone, select(2, WOW.AbsRect(row)) }
		end
	end
	table.sort(rows, function(a, b)
		return a[2] > b[2]
	end)
	for i, r in ipairs(rows) do
		rows[i] = r[1]
	end
	return table.concat(rows, ",")
end

----------------------------------------
-- The rules
----------------------------------------
T.test("out of the box: the game's order, to the row; nothing sorted", function()
	local ns = open()
	T.eq(ns.Sorting(), nil, "nothing to sort by")
	T.eq(heads(ns), GAME)
	T.eq(quests(ns, "Winterspring"), "41 42 43 44 45")
	T.eq(shown(ns), GAME, "as drawn")
end)

T.test("a saved order: every group once, else the one they start in; one moved, the ones between close up", function()
	local Logic = T.Load().Logic
	local function say(list)
		return table.concat(list, " ")
	end
	local start = "zone dungeon raid battleground"
	for _, junk in ipairs({ false, "zdrb", {}, { "raid" }, { "raid", "raid", "zone", "dungeon" }, { "zone", "dungeon", "raid", "x" } }) do
		T.eq(say(Logic.SortOrder(junk)), start, "junk: the start")
	end
	T.eq(say(Logic.SortOrder({ "raid", "zone", "battleground", "dungeon" })), "raid zone battleground dungeon")
	local out = Logic.SortOrder(nil)
	out[1] = "x"
	T.eq(say(Logic.SORT_GROUPS), start, "a copy: the start can't be written over")
	local order = { "zone", "dungeon", "raid", "battleground" }
	T.eq(say(Logic.MoveGroup(order, 2, 4)), "zone raid battleground dungeon")
	T.eq(say(Logic.MoveGroup(order, 4, 1)), "battleground zone dungeon raid")
	T.eq(say(order), start, "the one given left alone")
end)

T.test("my order: zones (a class with them), dungeons, raids, battlegrounds; each group as the game has it; saved", function()
	local ns = open({ sortGroups = "mine" })
	T.eq(heads(ns), MINE)
	T.eq(shown(ns), MINE, "as drawn")
	T.eq(quests(ns, "Winterspring"), "41 42 43 44 45", "the quests in each left alone")
	ns.SetSortMine({ "raid", "dungeon", "zone", "battleground" })
	T.eq(heads(ns), "Molten Core,Blackrock Depths,Priest,Winterspring,Alterac Valley", "raids before dungeons")
	T.eq(table.concat(ns.M.zones, ","), GAME, "the log's own order untouched")
	ns = T.Load({ db = ns.db, cdb = {} })
	T.eq(table.concat(ns.SortMine(), " "), "raid dungeon zone battleground", "kept over a reload")
end)

T.test("the quests in each zone: hardest first, alike ones as they were; the ready ones top or bottom; both together", function()
	local ns = open()
	ns.SetSortQuests("hard")
	T.eq(quests(ns, "Winterspring"), "45 43 44 42 41", "hardest first")
	T.eq(heads(ns), GAME, "the headings left alone")
	ns.SetSortReady("top")
	T.eq(quests(ns, "Winterspring"), "45 42 43 44 41", "the ready ones at the top, each lot hardest first")
	ns.SetSortReady("bottom")
	T.eq(quests(ns, "Winterspring"), "43 44 41 45 42", "at the bottom")
	ns.SetSortQuests("easy")
	T.eq(quests(ns, "Winterspring"), "41 43 44 42 45", "and in the game's order")
	T.eq(quests(ns, "Blackrock Depths"), "11 13 12", "in a dungeon too")
end)

T.test("your zone first stays first over your own order; Ready and a search are sorted too", function()
	local ns = open({ zoneFirst = true, sortGroups = "mine", sortQuests = "hard" }, { zone = "Blackrock Depths", real = "Blackrock Depths" })
	T.eq(heads(ns):match("^[^,]+"), "Blackrock Depths", "yours first")
	T.eq(heads(ns), "Blackrock Depths,Priest,Winterspring,Molten Core,Alterac Valley", "then your order")
	ns.SetFilter("ready")
	T.eq(heads(ns), "Blackrock Depths,Winterspring", "on Ready")
	T.eq(quests(ns, "Winterspring"), "45 42")
	T.eq(ns.S.sel, 90045, "Ready opens the first of your order")
	ns.SetFilter("all")
	ns.SetSearch("quest 4")
	T.eq(quests(ns, "Winterspring"), "45 43 44 42 41", "a search")
end)

----------------------------------------
-- The button
----------------------------------------
T.test("the button: between the pin and the fold button, as big; lit while the list is sorted; a right-click puts it back", function()
	local ns = open()
	local F, L, b = ns.F, ns.Layout, ns.F.sortButton
	local at, pin, fold = T.box(ns, b), T.box(ns, F.hereSwitch), T.box(ns, F.fold)
	T.near(at.x - (pin.x + pin.w), L.listHead.foldGap, 0.01, "after the pin")
	T.near(fold.x - (at.x + at.w), L.listHead.foldGap, 0.01, "before the fold button")
	T.near(at.y, pin.y, 0.01)
	T.near(at.w, pin.w, 0.01)
	T.ok(tostring(b.icon:GetTexture()):find("SortIcon", 1, true), "its drawing")
	T.eq(b.lights[1]:IsShown(), false, "dim out of the box")
	T.near(b.icon._calls.SetDesaturation[1], L.here.btn.off.grey, 1e-6, "greyed")
	ns.SetSortReady("top")
	T.eq(b.lights[1]:IsShown(), true, "lit: the ready ones at the top")
	T.eq(b.icon._calls.SetDesaturation[1], 0, "gold")
	ns.SetSortMine({ "raid", "dungeon", "zone", "battleground" })
	ns.SetSortQuests("hard")
	b:Click("RightButton")
	T.eq(ns.Sorting(), nil, "a right-click: all three the game's")
	T.eq(shown(ns), GAME)
	T.eq(b.lights[1]:IsShown(), false, "dim again")
	T.eq(table.concat(ns.SortMine(), " "), "raid dungeon zone battleground", "your order kept for the next time")
	T.ok(not F.sortPanel or not F.sortPanel:IsShown(), "no panel from it")
end)

----------------------------------------
-- The panel
----------------------------------------
local function pick(ns, text)
	for _, b in ipairs(ns.F.sortPanel.choices) do
		if b.spec.text == text then
			return b
		end
	end
	T.fail("no row " .. text)
end

local function ticks(ns)
	local out = {}
	for _, b in ipairs(ns.F.sortPanel.choices) do
		if b.tick:IsShown() then
			out[#out + 1] = b.spec.text
		end
	end
	return table.concat(out, ", ")
end

-- The groups top to bottom as they stand.
local function groups(ns)
	local list = {}
	for g, s in pairs(ns.F.sortPanel.strips) do
		list[#list + 1] = { g, T.box(ns, s).y }
	end
	table.sort(list, function(a, b)
		return a[2] < b[2]
	end)
	return ("%s %s %s %s"):format(list[1][1], list[2][1], list[3][1], list[4][1])
end

T.test("the panel: a click opens it under the button, the round ticks on the picks; picking keeps it open, the list follows",
	function()
	local ns = open()
	local F, L = ns.F, ns.Layout
	WOW.RunScript(F.sortButton, "OnEnter")
	F.sortButton:Click()
	local p = F.sortPanel
	T.ok(p:IsShown(), "open")
	T.eq(GameTooltip:IsShown(), false, "the button's tooltip out of its way")
	local at, b, fold = T.box(ns, p), T.box(ns, F.sortButton), T.box(ns, F.fold)
	T.near(at.y - (b.y + b.h), L.sort.down, 0.01, "under the button")
	T.near(at.x + at.w - (fold.x + fold.w), L.sort.out, 0.01, "its right end a hair past the fold button's")
	T.near(at.w, L.sort.w, 0.01)
	T.near(at.h, 644 / 1.8, 0.5, "as tall as the picture's")
	T.ok(p:GetFrameLevel() > F.rows[1]:GetFrameLevel() + 10, "over the list")
	T.eq(ticks(ns), "The game's order, Easiest first, Mixed in", "as the list is")
	T.eq(groups(ns), "zone dungeon raid battleground")
	local function washed()
		local set = (p.strips.raid.row.placeIcon._calls or {}).SetDesaturation
		return p.strips.raid:GetAlpha() < 1 and set ~= nil and set[1] == L.sort.strips.off.grey
	end
	T.ok(washed(), "the groups greyed: not in use")
	WOW.RunScript(p.strips.raid, "OnEnter")
	T.ok(not washed(), "bright under the pointer: it can be picked up")
	WOW.RunScript(p.strips.raid, "OnLeave")
	T.ok(washed())
	pick(ns, "My order, top to bottom"):Click()
	T.ok(p:IsShown(), "still open")
	T.eq(shown(ns), MINE, "the list follows")
	T.eq(p.strips.raid:GetAlpha(), 1, "the groups bright")
	pick(ns, "Hardest first"):Click()
	pick(ns, "At the bottom"):Click()
	T.eq(ticks(ns), "My order, top to bottom, Hardest first, At the bottom")
	T.eq(quests(ns, "Winterspring"), "43 44 41 45 42")
	F.sortButton:Click("RightButton")
	T.eq(ticks(ns), "The game's order, Easiest first, Mixed in", "put back: its ticks too")
end)

T.test("the panel shuts on a press elsewhere, on its button, and as the list goes; not on a press on it", function()
	local ns = open()
	local F = ns.F
	F.sortButton:Click()
	local p = F.sortPanel
	WOW.mouseOver[p] = true
	WOW.Fire("GLOBAL_MOUSE_DOWN", "LeftButton")
	T.ok(p:IsShown(), "a press on it")
	WOW.mouseOver[p], WOW.mouseOver[F.sortButton] = nil, true
	WOW.Fire("GLOBAL_MOUSE_DOWN", "LeftButton")
	T.ok(p:IsShown(), "the button's press leaves it to the click")
	F.sortButton:Click()
	T.ok(not p:IsShown(), "which shuts it")
	F.sortButton:Click()
	WOW.mouseOver[F.sortButton] = nil
	WOW.Fire("GLOBAL_MOUSE_DOWN", "LeftButton")
	T.ok(not p:IsShown(), "a press elsewhere")
	F.sortButton:Click()
	ns.Hide()
	ns.Show()
	T.ok(not p:IsShown(), "the window shut and opened: shut")
end)

T.test("dragging a group: the list follows as it passes each place; it picks my order; let go, it settles there", function()
	local ns = open()
	local F, L = ns.F, ns.Layout
	F.sortButton:Click()
	local p = F.sortPanel
	local s, step = p.strips.dungeon, L.sort.strips.step
	-- the pointer `down` units under the middle of the group's own place
	local mid = T.box(ns, s).y + L.sort.strips.h / 2 - T.box(ns, p).y
	local function move(down)
		WOW.cursorX, WOW.cursorY = 0, (p:GetTop() - ns.U(mid + down)) * p:GetEffectiveScale()
		WOW.Advance(0.05)
	end
	move(0)
	WOW.RunScript(s, "OnMouseDown", "RightButton")
	T.eq(s:GetScript("OnUpdate"), nil, "the left button only")
	WOW.RunScript(s, "OnMouseDown", "LeftButton")
	move(0.5 * L.sort.strips.slip)
	T.eq(ns.SortGroups(), "game", "pressed, hardly moved: nothing yet")
	WOW.RunScript(s, "OnMouseUp", "LeftButton")
	T.eq(ns.SortGroups(), "game", "a click alone picks nothing")
	local y0 = T.box(ns, s).y
	move(0)
	WOW.RunScript(s, "OnMouseDown", "LeftButton")
	move(0.3 * step)
	T.eq(ns.SortGroups(), "mine", "picked up: my order")
	T.eq(shown(ns), MINE)
	T.ok(s:GetFrameLevel() > p.strips.raid:GetFrameLevel() + 5, "over the others")
	T.near(T.box(ns, s).x, T.box(ns, p.strips.raid).x - L.sort.strips.lift.x, 0.01, "lifted")
	T.near(T.box(ns, s).y - y0, 0.3 * step - L.sort.strips.lift.y, 0.01, "as far as the pointer from its press: no trailing")
	move(0.4 * step)
	T.eq(groups(ns), "zone dungeon raid battleground", "not half-way yet")
	move(0.6 * step)
	T.eq(shown(ns), "Priest,Winterspring,Molten Core,Blackrock Depths,Alterac Valley", "past half: raids before dungeons")
	move(9 * step)
	T.eq(table.concat(ns.SortMine(), " "), "zone raid battleground dungeon", "held at the last place")
	T.eq(shown(ns), "Priest,Winterspring,Molten Core,Alterac Valley,Blackrock Depths", "dungeons at the bottom")
	WOW.RunScript(s, "OnMouseUp", "LeftButton")
	T.near(T.box(ns, s).x, T.box(ns, p.strips.raid).x, 0.01, "let go: settled")
	T.near(T.box(ns, s).y - T.box(ns, p.strips.battleground).y, step, 0.01, "at its place")
	T.eq(s:GetScript("OnUpdate"), nil, "nothing left running")
	move(-9 * step)
	T.eq(table.concat(ns.db.sortMine, " "), "zone raid battleground dungeon", "saved; the pointer moves it no more")
end)

T.test("a drag ends when the button is up, or the panel goes, though the game never says so", function()
	local ns = open()
	local s, down
	ns.F.sortButton:Click()
	s, down = ns.F.sortPanel.strips.zone, true
	IsMouseButtonDown = function()
		return down
	end
	WOW.RunScript(s, "OnMouseDown", "LeftButton")
	T.ok(s:GetScript("OnUpdate"), "held")
	down = false
	WOW.Advance(0.05)
	T.eq(s:GetScript("OnUpdate"), nil, "the button up")
	down = true
	WOW.RunScript(s, "OnMouseDown", "LeftButton")
	ns.Hide()
	T.eq(s:GetScript("OnUpdate"), nil, "the window shut")
	IsMouseButtonDown = nil
end)

----------------------------------------
-- Settings
----------------------------------------
T.test("Settings > Quest list has the same three; the panel, the button and they keep step; Reset to defaults clears them", function()
	local ns = open()
	for _, w in ipairs({ { "Zones and dungeons", "SortGroups", "mine" }, { "Quests in each zone", "SortQuests", "hard" },
		{ "Ready quests", "SortReady", "bottom" } }) do
		local spec = T.Setting(ns, w[1]).spec
		T.eq(spec.get(), ns[w[2]](), w[1])
		spec.set(w[3])
		T.eq(ns[w[2]](), w[3], w[1] .. " set")
	end
	T.eq(ns.F.sortButton.lights[1]:IsShown(), true, "the button lit")
	T.eq(shown(ns), MINE)
	ns.SetSortMine({ "raid", "dungeon", "zone", "battleground" })
	ns.ResetSettings()
	T.eq(ns.Sorting(), nil, "reset")
	T.eq(ns.db.sortMine, nil, "your order too")
	T.eq(shown(ns), GAME, "the list with it")
end)
