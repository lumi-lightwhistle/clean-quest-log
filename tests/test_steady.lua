-- steady: pointing at the settings changes what they change and nothing else (docs/decisions/settings-feel.md, "Nothing else moves"; the
-- user, 25 Dec 2026: "there's other fonts are kind of flickering"). Every word on show is watched each frame: its colour goes the straight
-- way from what it was to what it is after, and never most of the way in one frame.
local FRAME = 1 / 60

local function open(page)
	T.MockLog()
	T.FakeQuestie()
	local ns = T.Load({ db = { schema = 4, autoChain = true }, cdb = { selected = 6184 } })
	ns.Show()
	WOW.Advance(0.3)
	ns.F.cog:Click()
	WOW.Advance(1)
	return ns, T.SettingsPage(ns, page)
end

local at -- what the pointer is on
local function point(f)
	if at then
		WOW.mouseOver[at] = nil
		WOW.RunScript(at, "OnLeave")
	end
	at = f
	if f then
		WOW.mouseOver[f] = true
		WOW.RunScript(f, "OnEnter")
	end
end

----------------------------------------
-- What is watched
----------------------------------------
local function words(f, fn)
	if f._shown then
		for _, r in ipairs(f._regions) do
			if r._kind == "FontString" and r:IsVisible() and (r:GetText() or "") ~= "" then
				fn(r)
			end
		end
		for _, c in ipairs(f._children) do
			words(c, fn)
		end
	end
end

-- How much of the dark lies over the middle of f's first letter.
local function darkOver(ns, f)
	local dark, l, t, _, b = ns.Opt.dark, WOW.AbsRect(f)
	for _, p in ipairs(l and dark and dark:IsVisible() and dark or {}) do
		local l2, t2, r2, b2 = WOW.AbsRect(p)
		if p:IsShown() and l + 2 > l2 and l + 2 < r2 and (t + b) / 2 < t2 and (t + b) / 2 > b2 then
			return WOW.DrawnAlpha(p)
		end
	end
	return 0
end

local function seen(ns, f, withDark)
	local r, g, b, a = f:GetTextColor()
	local k = WOW.DrawnAlpha(f) * (a or 1) * (withDark and 1 - darkOver(ns, f) or 1)
	return { r * k, g * k, b * k }
end

-- act(), then `seconds` watched: { words, back (how far its colour went that it came back), jump (the most in one frame), old, new } for each on
-- show all the while.
local function watch(ns, act, seconds, withDark)
	local all, n = {}, 0
	local function look()
		words(ns.frame, function(f)
			local v, s = seen(ns, f, withDark), all[f]
			if not s then
				all[f] = { first = n, from = v, now = v, way = { 0, 0, 0 }, jump = 0, old = f:GetText() }
				return
			end
			for i = 1, 3 do
				local step = math.abs(v[i] - s.now[i])
				s.way[i], s.jump = s.way[i] + step, math.max(s.jump, step)
			end
			s.now, s.last, s.new = v, n, f:GetText()
		end)
	end
	look()
	act()
	for _ = 1, math.floor(seconds / FRAME) do
		WOW.Advance(FRAME)
		n = n + 1
		look()
	end
	local out = {}
	for _, s in pairs(all) do
		if s.first == 0 and s.last == n then
			s.back = 0
			for i = 1, 3 do
				s.back = math.max(s.back, s.way[i] - math.abs(s.now[i] - s.from[i]))
			end
			out[#out + 1] = s
		end
	end
	T.ok(#out > 20, "fixture: the log's words are watched")
	return out
end

local function steady(ns, what, act, seconds, withDark)
	for _, s in ipairs(watch(ns, act, seconds or 0.5, withDark)) do
		T.ok(s.back < 0.05, ("%s: %q goes another way and back, %.2f"):format(what, s.old, s.back))
		T.ok(s.jump < 0.4, ("%s: %q jumps, %.2f in a frame"):format(what, s.old, s.jump))
	end
end

----------------------------------------
-- The tests
----------------------------------------
T.test("a colour pointed at, another, then none: every word goes straight to its new colour, the chain's and the header's too", function()
	local ns, p = open("Quest names")
	p.lines[4].head:Click()
	WOW.Advance(1)
	T.ok(ns.DrawerIsOpen(), "fixture: the chain is there")
	local list = p.lines[4].rows[1].list
	point(list[1])
	WOW.Advance(1) -- its line's dark is there
	for _, i in ipairs({ 2, 5 }) do
		steady(ns, "a quest's colour", function()
			point(list[i])
		end)
	end
	p = T.SettingsPage(ns, "Theme colours")
	p.lines[2].head:Click()
	point(p.lines[2].rows[1].list[1])
	WOW.Advance(1)
	steady(ns, "a colour of the theme's", function()
		point(p.lines[2].rows[1].list[7])
	end)
	steady(ns, "none", function()
		point(nil)
	end)
end)
-- words that go back to the colour they were made with, whenever the colours change
T.catches("	inked[fs] = c\n", "	inked[fs] = inked[fs] or c\n")

T.test("a number beside a name of another colour, then of its own: its strength goes over with its colour", function()
	local ns = open("Quest names")
	local sets
	for _, r in ipairs(ns.Opt.controls) do
		sets = r:IsVisible() and r.tiles and r or sets
	end
	for _, i in ipairs({ 4, 5, 1 }) do
		steady(ns, "set " .. i, function()
			point(sets.tiles[i])
		end)
	end
end)
-- as strong as the two colours on the way have it: whole at once, faint at the end
T.catches("for n, from in ipairs(way[1][kind][i]) do", "for n, from in ipairs({ unpack(way[1][kind][i], 1, 3) }) do")

T.test("from one line to the next: what is dark for both stays dark, the rest goes over", function()
	local ns, p = open("Quest names")
	point(p.lines[1])
	WOW.Advance(1)
	steady(ns, "the next kind", function()
		point(p.lines[2])
	end, 0.6, true)
	steady(ns, "off it", function()
		point(nil)
	end, 0.6, true)
	T.ok(not ns.Opt.dark:IsShown(), "nothing dark after")
end)
-- the bright part jumps from one to the next
T.catches("ns.Mix(a.was, name == now and 1 or 0, way.x)", "name == now and 1 or 0")

T.test("the log turns to what a setting changes: the chain beside it stays, and the list that goes, goes as it stood", function()
	local ns, p = open("Theme colours")
	point(p.lines[1])
	WOW.Advance(1)
	T.ok(ns.SwapOpen() and ns.DrawerIsOpen(), "fixture: a quest's page and its chain")
	point(p.lines[2])
	for _ = 1, 60 do
		WOW.Advance(FRAME)
		T.near(ns.F.drawer:GetAlpha(), 1, 0.001, "the chain stays")
	end
	T.ok(not ns.SwapOpen(), "fixture: the list")
	local function rows()
		local t = {}
		for _, row in ipairs(ns.F.rows) do
			t[#t + 1] = row:IsVisible() and row.data and row.data.kind == "quest" and row.title:GetText() or nil
		end
		return table.concat(t, ", ")
	end
	local was = rows()
	point(p.lines[4])
	for _ = 1, 60 do
		WOW.Advance(FRAME)
		T.ok(rows() == "" or rows() == was, "the list goes as it stood: " .. rows())
	end
	T.ok(ns.SwapOpen(), "fixture: the page again")
end)
-- the chain goes with the page, then is there again at once
T.catches("not run.fwd and not ns.MapChainOpen()", "not run.fwd")
-- the player's own quests in it as it goes
T.catches('list = all and "after"', "list = all")

T.test("a set of colours picked: the words that say what each colour means go over too; so do the names of the chain's places", function()
	local ns, p = open("Quest names")
	local sets
	for _, r in ipairs(ns.Opt.controls) do
		sets = r:IsVisible() and r.tiles and r.spec.label == "Quest names" and r or sets
	end
	local function jump(f, act)
		act()
		local most, was = 0, { f:GetTextColor() }
		for _ = 1, 30 do
			WOW.Advance(FRAME)
			local now = { f:GetTextColor() }
			for i = 1, 3 do
				most = math.max(most, math.abs(now[i] - was[i]))
			end
			was = now
		end
		return most
	end
	local hard
	words(p, function(f)
		hard = f:GetText() == "Hard" and f or hard
	end)
	local before = { hard:GetTextColor() }
	local most = jump(hard, function()
		sets.tiles[4]:Click()
		T.near(select(3, hard:GetTextColor()), before[3], 0.01, "as it was, in the click's own frame")
	end)
	T.ok(math.abs(select(3, hard:GetTextColor()) - before[3]) > 0.1, "fixture: gold now")
	T.ok(most < 0.4, "Hard: " .. most .. " in a frame")

	T.SettingsPage(ns, "Zone bars")
	local head
	for _, b in ipairs(ns.F.chainHeads) do
		head = b:IsVisible() and b.state == "cur" and b or head
	end
	before = { head.name:GetTextColor() }
	most = jump(head.name, function()
		T.SettingRow(ns, "Gold zone name"):Click()
		T.near(select(3, head.name:GetTextColor()), before[3], 0.01, "its place's name, in the click's own frame")
	end)
	T.ok(math.abs(select(3, head.name:GetTextColor()) - before[3]) > 0.1, "fixture: another colour now")
	T.ok(most < 0.4, "the place's name: " .. most .. " in a frame")
end)
-- the names of the kinds change at once
T.catches("from, to, now = to and now or new, new, {}", "from, to, now = new, new, {}")
-- the chain's places' names do
T.catches("inkNames(r.names, k)", "")

T.test("Undo and Reset: darker while held, and there or not softly", function()
	local ns = open("Quest page")
	local undo = ns.F.options.undo
	local function light()
		return (undo.label:GetTextColor())
	end
	local off = light()
	T.SettingRow(ns, "Reputation reward"):Click()
	T.ok(undo.can, "something to undo")
	T.near(light(), off, 0.02, "in the click's own frame as it was")
	WOW.Advance(1)
	local on = light()
	T.ok(on > off + 0.1, "then lit")
	WOW.mouseOver[undo] = true
	WOW.RunScript(undo, "OnMouseDown", "LeftButton")
	WOW.Advance(0.5)
	T.ok(light() < on - 0.1, "held: darker")
	WOW.mouseOver[undo] = nil
	WOW.Advance(0.5)
	T.near(light(), on, 0.02, "slid off: as before")
	WOW.RunScript(undo, "OnMouseUp", "LeftButton")
end)
-- no press seen
T.catches("K.BLACK, O.press.word * dn.x", "K.BLACK, 0")
-- lit at once
T.catches("can:Go(b.can and 1 or 0)", "can:Go(b.can and 1 or 0, true)")
