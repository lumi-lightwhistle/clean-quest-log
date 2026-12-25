-- errors (ST1, 16 Dec 2026; Core/Core.lua's ns.Record, ns.Try and ns.CallOut, Core/Clock.lua's guard): an error costs only the step it
-- happens in. It is kept (the last 8, the latest seen first, one per area and message, a repeat counted), sent to the
-- game's error handler (an area's at most once in 10 s) and listed by /cql check with where it happened; the calls into
-- other add-ons that failed are counted on the check's Questie line. An open with a failing pane still arms Esc and the
-- tick and draws the rest; the tick, the event hub, the window's raise, the chain panel's draw, the map's watch
-- and every per-frame driver get past an error; a motion that fails ends where it was going, its end guarded too.
local TOL = 0.01
local AZ, AZ_UI = 16, 1447

T.ExpectErrors() -- every test here makes errors on purpose and checks them itself

local function load(db, cdb, qopts)
	T.MockLog()
	local F = T.FakeQuestie(qopts)
	return T.Load({ db = db, cdb = cdb or { selected = 6184 } }), F
end

local function open(db, cdb)
	local ns = load(db, cdb)
	ns.Show()
	return ns
end

local function thrower(msg)
	return function()
		error(msg, 0)
	end
end

-- t[key] fails on its next call only, then is itself again.
local function once(t, key, msg)
	local fn = t[key]
	t[key] = function()
		t[key] = fn
		error(msg, 0)
	end
end

-- The quest rows the list shows.
local function listed(ns)
	local n = 0
	for _, row in ipairs(ns.F.rows) do
		if row:IsShown() and row.data and row.data.kind == "quest" then
			n = n + 1
		end
	end
	return n
end

local function check(ns)
	return table.concat((ns.CheckLines()), "\n")
end

local function kept(ns, area, msg, what)
	local e = ns.errors[1]
	T.ok(e, what .. ": an error kept")
	T.eq(e.area, area, what .. ": its area")
	T.eq(e.msg, msg, what .. ": its message")
	return e
end

----------------------------------------
-- The open, the tick and the hub (App/Lifecycle.lua, Core/Core.lua)
----------------------------------------
T.test("a pane's error during an open: Esc and the tick armed, the rest drawn, the error kept, sent once, listed",
	function()
		local sent = {}
		geterrorhandler = function()
			return function(err)
				sent[#sent + 1] = err
			end
		end
		local ns = load()
		local buttons, drawn = ns.RenderButtons, 0
		ns.RenderButtons = function()
			drawn = drawn + 1
			return buttons()
		end
		ns.RenderXP = thrower("xp probe")
		T.ShowPage(ns)
		T.ok(ns.Input.esc:IsShown(), "Esc's catcher shown")
		T.ok(ns.Input.ticker, "the tick started")
		T.ok((ns.F.pageBlocks.title:GetText() or "") ~= "", "the page drawn")
		T.eq(drawn, 1, "the buttons drawn after the failed pane")
		local e = kept(ns, "xp bar", "xp probe", "the open")
		T.eq(#ns.errors, 1, "that one")
		T.eq(e.count, 1)
		T.eq(ns.lastError, "xp probe", "the newest for /run")
		T.same(sent, { "xp probe" }, "sent to the game's error handler")
		ns.Hide()
		ns.Show()
		T.eq(#ns.errors, 1, "a repeat: no new entry")
		T.eq(e.count, 2, "a repeat counted")
		T.eq(#sent, 1, "and not sent again")
		local text = check(ns)
		T.ok(text:find("\nerrors: 1 kept, newest first\n  xp bar x2: xp probe", 1, true), text)
	end)
-- a repeated error kept again and sent on again
T.catches("e.area == area and e.msg == msg", "false")
-- an error kept but never sent to the game's error handler
T.catches("pcall(geterrorhandler(), err)", "")
-- a pane's error during an open leaves Esc dead and the tick stopped
T.catches("ns.Try(p.name, p.draw, now[p.mark])", "p.draw(now[p.mark])")

T.test("the levels failing at the open's start: Esc's catcher shown, the tick started, the rest drawn", function()
	local ns = load()
	once(ns, "ApplyLevels", "levels probe")
	ns.Show()
	T.ok(ns.Input.esc:IsShown(), "Esc's catcher shown")
	T.ok(ns.Input.ticker, "the tick started")
	T.ok(listed(ns) > 0, "the list drawn")
	kept(ns, "levels", "levels probe", "the open")
	WOW.PressEscape()
	T.eq(ns.frame:IsShown(), false, "Esc shuts the window")
	T.eq(#ns.errors, 1, "no other error kept")
end)
-- the levels' error at the open's start leaves Esc dead
T.catches('try("levels", ns.ApplyLevels', "ns.ApplyLevels(")

T.test("a lay-out failing as a quest opens over a hidden list, or as the panel changes sides: the view is there all the same", function()
	local ns = open()
	local F = ns.F
	local function view(page, what)
		WOW.Advance(1)
		T.eq(ns.SwapView(), page and "page" or "list", what .. ": what the window goes by")
		T.eq(F.page:IsShown() and F.swapBack:IsShown() and not F.list:IsShown(), page, what .. ": what it shows")
		T.eq(F.list:IsShown() and F.listCtl:IsShown() and not F.page:IsShown(), not page, what .. ": and nothing else")
	end
	ns.SetListHidden(true)
	once(ns, "PlaceMapMode", "band probe")
	ns.PickQuest(3509)
	kept(ns, "map band", "band probe", "the pick")
	T.eq(ns.S.sel, 3509, "the quest picked")
	view(true, "a pick")
	once(ns, "PlaceDrawer", "drawer probe")
	ns.KeepSettings({ mapSide = "left" })
	kept(ns, "lay-out", "drawer probe", "the other side")
	view(true, "the other side")
	ns.SwapBack()
	view(false, "Back")
	T.eq(#ns.errors, 2, "no other error")
end)
-- a lay-out failing leaves the list in view under a page
T.catches("building and bare or ns.Try", "bare")

T.test("one of the tick's looks failing: kept and counted, the others and the tick go on", function()
	local ns = open()
	local I = ns.Input
	local was, party, after = I.ArrowCheck, ns.ButtonsTick, 0
	ns.ButtonsTick = function()
		after = after + 1
		return party()
	end
	I.ArrowCheck = thrower("tick probe")
	WOW.Advance(0.55)
	local e = kept(ns, "arrows", "tick probe", "the tick")
	T.ok(e.count >= 4, "counted at each tick: " .. e.count)
	T.eq(after, e.count, "the looks after it")
	local n = 0
	I.ArrowCheck = function()
		n = n + 1
		return was()
	end
	WOW.Advance(0.35)
	T.ok(n >= 2, "the tick goes on: " .. n)
	T.eq(#ns.errors, 1, "no other error kept")
end)
-- one failing look stops the others
T.catches("try(look[1], look[3])", "look[3]()")

T.test("the window shut: a step that fails costs only itself: the map put away, the log back on its list", function()
	local ns = open()
	ns.OpenQuest(6184)
	T.eq(ns.S.swapOpen, true, "a quest on the page")
	once(ns.Input, "ClearArrows", "arrows probe")
	once(ns.MapDock, "Close", "close probe")
	ns.Hide()
	T.eq(ns.S.swapOpen, false, "the list again")
	T.eq(#ns.errors, 2)
	T.eq(ns.errors[2].area .. ", " .. ns.errors[1].area, "arrows, docked map")
end)
-- the arrows' keys failing leaves the map docked
T.catches('try("arrows", I.ClearArrows)', "I.ClearArrows()")
-- the map's putting away failing leaves a page open
T.catches('try("docked map", ns.MapDock.Close)', "ns.MapDock.Close()")

T.test("the settings failing to load: the first error kept, the game's own log in charge, and the check still says so", function()
	T.MockLog()
	local ns = setmetatable({}, { __newindex = function(t, key, v)
		rawset(t, key, key == "LoadSettings" and thrower("load probe") or v)
	end })
	T.Load({ ns = ns })
	T.eq(ns.frame, nil, "no window")
	local first = ns.errors[#ns.errors]
	T.eq(first.area .. ": " .. first.msg, "settings: load probe")
	WOW.printed = {}
	ns.Check()
	T.ok(table.concat(WOW.printed, "\n"):find("settings: load probe", 1, true), "in the check")
end)
-- a failed load kept nowhere
T.catches('ns.Try("settings", ns.LoadSettings)', "ns.LoadSettings()")
-- the check writes into settings that aren't there
T.catches("if not ns.db then\n\t\treturn -- the settings", "if false then\n\t\treturn -- the settings")

T.test("the log's own reading failing in its timer: kept, and the next change is read", function()
	local ns = open()
	once(ns.Snapshot, "Build", "read probe")
	WOW.Fire("QUEST_LOG_UPDATE")
	WOW.NextFrame()
	kept(ns, "quest log", "read probe", "the reading")
	local n, build = 0, ns.Snapshot.Build
	ns.Snapshot.Build = function(...)
		n = n + 1
		return build(...)
	end
	WOW.Fire("QUEST_LOG_UPDATE")
	WOW.NextFrame()
	T.eq(n, 1, "read again")
	T.eq(#ns.errors, 1, "no other error kept")
	once(ns.Snapshot, "Build", "second look")
	WOW.Advance(0.6)
	kept(ns, "quest log", "second look", "the look half a second later")
end)
-- what a timer runs reaches no check
T.catches("C_Timer.After(seconds, function()\n\t\tns.Try(area, fn)", "C_Timer.After(seconds, function()\n\t\tfn()")

T.test("an event the game no longer has: the add-on loads, and the check names it", function()
	local make = CreateFrame
	CreateFrame = function(...)
		local f = make(...)
		local listen = f.RegisterEvent
		f.RegisterEvent = function(self, event)
			if event == "MAP_EXPLORATION_UPDATED" then
				error("Attempt to register unknown event", 0)
			end
			return listen(self, event)
		end
		return f
	end
	local ns = load()
	CreateFrame = make
	T.same(ns.refused, { "MAP_EXPLORATION_UPDATED" })
	T.ok(check(ns):find("the game doesn't have MAP_EXPLORATION_UPDATED", 1, true), "in the check")
	T.ok(check(load()):find("events, art, sounds, hooks: all known to the game", 1, true), "none: said so")
	T.eq(#ns.errors, 0)
end)
-- a refused event dropped without a word
T.catches("ns.Refused(event)", "")

T.test("one handler's error on an event: the next handler still runs, the error kept under the event", function()
	local ns = load()
	local ran = {}
	ns.On("CQL_PROBE", function()
		ran[#ran + 1] = "first"
		error("hub probe", 0)
		T.eq(#ns.errors, 1, "no other error kept")
	end)
	ns.On("CQL_PROBE", function(_, a)
		ran[#ran + 1] = a
	end)
	WOW.Fire("CQL_PROBE", "second")
	T.same(ran, { "first", "second" }, "the second handler ran")
	kept(ns, "CQL_PROBE", "hub probe", "the hub")
end)
-- one handler's error skips the rest on its event
T.catches("ns.Try(event, fn, event", "fn(event")

T.test("the hub: each handler gets the event's arguments, nils kept, through an event fired from a handler", function()
	local ns = load()
	local seen, inner = {}, nil
	debugstack = function()
		return "Interface/AddOns/CleanQuestLog/Data/Details.lua:7: in function"
	end
	ns.On("CQL_OUTER", function(_, a, b, c)
		WOW.Fire("CQL_INNER", "x")
		seen[#seen + 1] = { a, b, c }
		T.eq(#ns.errors, 1, "no other error kept")
	end)
	ns.On("CQL_INNER", function(_, x)
		inner = x
		error("inner probe", 0)
	end)
	ns.On("CQL_OUTER", function(_, a, b, c)
		seen[#seen + 1] = { a, b, c }
	end)
	WOW.Fire("CQL_OUTER", 1, nil, 3)
	T.eq(inner, "x", "the inner event's own argument")
	T.eq(#seen, 2, "both outer handlers ran")
	for i, s in ipairs(seen) do
		T.ok(s[1] == 1 and s[2] == nil and s[3] == 3, "outer handler " .. i .. "'s arguments after the inner event")
	end
	T.ok(kept(ns, "CQL_INNER", "inner probe", "the inner handler").stack, "kept with its stack")
end)
-- a tried call gets its first argument only
T.catches("unpack(call, 1, call.n)", "call[1]")

T.test("a repeat moves to the front; an area's new messages reach the error handler at most once in 10 s", function()
	local sent = {}
	geterrorhandler = function()
		return function(err)
			sent[#sent + 1] = err
		end
	end
	local ns = load()
	ns.Try("a", thrower("a1"))
	ns.Try("b", thrower("b1"))
	ns.Try("a", thrower("a1"))
	T.eq(ns.errors[1].area, "a", "the repeat moved to the front")
	T.eq(ns.errors[1].count, 2)
	T.eq(ns.errors[2].area, "b")
	ns.Try("a", thrower("a2"))
	ns.Try("a", thrower("a3"))
	T.eq(#ns.errors, 4, "each message kept")
	T.same(sent, { "a1", "b1" }, "a's new messages within 10 s: not sent on")
	WOW.Advance(10.5)
	ns.Try("a", thrower("a4"))
	T.same(sent, { "a1", "b1", "a4" }, "10 s later: sent on again")
end)
-- a repeated error stays where it was first kept
T.catches("\t\t\tif i > 1 then", "\t\t\tif false then")
-- a message that changes every frame floods the error handler
T.catches("now - (sentAt[area] or -QUIET) >= QUIET", "true")

----------------------------------------
-- The two flags (UI/Frame/Window.lua, UI/Drawer/Chain/ChainRender.lua)
----------------------------------------
T.test("the window's raise failing once: kept, and the next raise works", function()
	local ns = open()
	once(ns.frame, "Raise", "raise probe")
	T.eq(ns.Stack(true), false, "the raise that failed")
	kept(ns, "stack", "raise probe", "the raise")
	T.eq(ns.Stack(true), true, "the next raises again")
	T.eq(#ns.errors, 1, "no other error kept")
end)
-- the raise's flag stuck after an error
T.catches("stacking = false\n\treturn ok", "stacking = not ok\n\treturn ok")

T.test("the chain panel's draw failing: kept, the map and the rest drawn, and drawn whole the next time", function()
	local ns = open(nil, { selected = 6184, drawerWant = true })
	once(ns.DrawerKit, "DrawSteps", "panel probe") -- where everything goes is known, nothing drawn
	ns.SelectQuest(3509)
	kept(ns, "chain panel", "panel probe", "the draw")
	T.eq(ns.F.drawerChain, ns.SelectedChain(), "the render went on past it")
	ns.Hide()
	ns.Show() -- (an open keeps a panel that shows the same)
	WOW.Advance(1)
	for k, r in ipairs(ns.SelectedChain().rows) do
		T.ok(not ns.F.chainPlan.rows[k] or ns.F.chainRows[k].data == r, "the next draw: the whole chain, step " .. k)
	end
	T.eq(#ns.errors, 1, "no other error kept")
end)
-- the panel that failed taken for drawn
T.catches("F.chainRowsKey = ok and ns.frame", "F.chainRowsKey = ns.frame")
-- an error in the chain panel's draw takes the map's with it
T.catches('ns.Try("chain panel", drawPanel, chain, on, party, how == "turn" or isAnother(chain))', "drawPanel(chain, on, party)")

T.test("a part that failed half drawn is drawn again the next time, though nothing it shows has changed", function()
	local ns = open(nil, { selected = 6184, drawerWant = true })
	WOW.player.xp = WOW.player.xp + 1000
	once(ns.Logic, "XPCentre", "bar probe")
	WOW.Fire("PLAYER_XP_UPDATE", "player")
	WOW.NextFrame()
	kept(ns, "xp bar", "bar probe", "the draw")
	local text = ns.F.xpf.text:GetText()
	ns.Redraw({ xp = true })
	T.ok(ns.F.xpf.text:GetText() ~= text, "its number after all")
	T.eq(#ns.errors, 1, "no other error kept")
end)
-- the bar taken for drawn before it is
T.catches("Y.drawn = nil\n\tplace(Y, px)", "Y.drawn = key\n\tplace(Y, px)")

----------------------------------------
-- A row of the list, a block of the page, a page of the settings (ListPane.lua, PageRender.lua, OptionsTurn.lua, OptionsKit.lua)
----------------------------------------
-- What the list shows: each row's quest or zone and where it lies.
local function places(ns)
	local at = {}
	for _, row in ipairs(ns.F.rows) do
		if row:IsShown() and row.data then
			at[row.data.q and row.data.q.id or row.data.zone] = select(5, row:GetPoint(1))
		end
	end
	return at
end

T.test("a row that can't be filled is left out, the others in their places; a heading whose picture fails keeps its words", function()
	local ns = open()
	local K, was = ns.ListKit, places(ns)
	local fill, bad = K.FillQuest, nil
	K.FillQuest = function(row, q, ...)
		bad = bad or q.id
		if q.id == bad then
			error("row probe", 0)
		end
		return fill(row, q, ...)
	end
	ns.Redraw({ list = true })
	kept(ns, "list row", "row probe", "the list")
	T.ok(was[bad], "it was there")
	was[bad] = nil
	T.same(places(ns), was, "all but that one, where they were")
	K.FillQuest = fill
	ns.Redraw({ list = true })
	T.ok(places(ns)[bad], "back once it can be")
	was = places(ns)
	local picture = K.FillMap
	K.FillMap = thrower("picture probe")
	ns.Redraw({ list = true })
	kept(ns, "list picture", "picture probe", "the list")
	T.same(places(ns), was, "every heading there")
	K.FillMap = picture
	once(K, "PlaceBeds", "bed probe")
	T.eq(ns.F.listFadeTop:IsShown(), false)
	ns.S.listPos = 200
	ns.Redraw({ list = true })
	kept(ns, "list picture", "bed probe", "the list")
	T.eq(ns.F.listFadeTop:IsShown(), true, "the fades after the pictures behind the rows")
end)
-- one row that fails stops the list
T.catches('if not ns.Try("list row", fill, row, r, rowW) then', "fill(row, r, rowW)\n\tif false then")
-- a row that failed shows what it showed before
T.catches("row.on, row.memo = false, nil\n\t\trow:Hide()\n\tend\nend\nK.FillRow", "row.memo = nil\n\tend\nend\nK.FillRow")
-- a heading goes with its picture
T.catches('ns.Try("list picture", K.FillMap, row, r)', "K.FillMap(row, r)")
-- what is behind the rows failing leaves the fades as they were
T.catches('ns.Try("list picture", K.PlaceBeds, pos)', "K.PlaceBeds(pos)")

T.test("a block of the page that fails, made or placed: the rest of the page, and nothing of the quest before", function()
	local ns = open()
	local K, B = ns.PageKit, ns.F.pageBlocks
	local long, short, most, least = nil, nil, 1, 1 -- quests with several goals, and with none
	for id in pairs(ns.M.byId) do
		local n = #(WOW.quests[id].objectives or {})
		if n > most or n == most and long and id < long then
			long, most = id, n
		elseif n < least or n == least and short and id < short then
			short, least = id, n
		end
	end
	local function goals()
		local n = 0
		for _, g in ipairs(B.goals) do
			n = n + (g:IsShown() and 1 or 0)
		end
		return n
	end
	ns.PickQuest(long)
	T.ok(goals() > 1, "its goals")
	once(K, "AddGoals", "goals probe")
	ns.PickQuest(short)
	kept(ns, "page block", "goals probe", "the page")
	T.eq(goals(), 0, "none of the quest before")
	T.eq(B.title:GetText(), ns.M.byId[short].title)
	T.ok(B.paras[1]:IsShown() or B.capRest:IsShown(), "its description")
	local level = K.AddLevel
	K.AddLevel = function(ctx)
		K.Add(ctx, 0, 0, thrower("place probe"), "level")
	end
	ns.PickQuest(long)
	K.AddLevel = level
	kept(ns, "page block", "place probe", "the page")
	T.eq(B.title:GetText(), ns.M.byId[long].title)
	T.ok(goals() > 1, "its goals, after the block that failed")
end)
-- a block that can't be made empties the page
T.catches('ns.Try("page block", K["Add" .. name], ctx)', 'K["Add" .. name](ctx)')
-- a block that can't be placed stops the page there
T.catches('local ok, h = ns.Try("page block", b.place, ctx, top, b.arg, b.arg2)', "local ok, h = true, b.place(ctx, top, b.arg, b.arg2)")

T.test("a settings page that fails as it is built is built again on the next visit; a control that fails leaves the others", function()
	local ns = open()
	ns.F.cog:Click()
	WOW.Advance(1)
	local n
	for i, P in ipairs(ns.OPTION_PAGES) do
		n = P.name == "Quest page" and i or n
	end
	local before = #ns.Opt.controls
	once(ns.OPTION_PAGES[n], "build", "page probe")
	ns.F.options.nav[n]:Click()
	WOW.Advance(1)
	kept(ns, "settings page", "page probe", "the settings")
	T.eq(#ns.Opt.controls, before, "nothing on it")
	ns.F.options.nav[1]:Click()
	WOW.Advance(1)
	ns.F.options.nav[n]:Click()
	WOW.Advance(1)
	T.ok(#ns.Opt.controls > before, "built this time")
	local seen, first = 0, nil
	for _, r in ipairs(ns.Opt.controls) do
		if r:IsVisible() and first then
			local fresh = r.Refresh
			r.Refresh = function(...)
				seen = seen + 1
				return fresh(...)
			end
		elseif r:IsVisible() then
			first = r
			once(r, "Refresh", "control probe")
		end
	end
	ns.Opt.Refresh()
	kept(ns, "settings control", "control probe", "the settings")
	T.ok(seen > 0, "the controls after it")
	T.eq(#ns.errors, 2, "no other error kept")
end)
-- a page that failed stays half made
T.catches("if not (leaf and leaf.whole) then", "if not leaf then")
-- a page that can't be built stops the window's opening
T.catches('leaf.whole = ns.Try("settings page", d.build, leaf, d)', "leaf.whole = true\n\t\t\td.build(leaf, d)")
-- one control that fails stops the others
T.catches('ns.Try("settings control", r.Refresh, r, not r.seen)', "r:Refresh(not r.seen)")

----------------------------------------
-- What moves, frame by frame: one record, the motion at its end and off the clock
----------------------------------------
T.test("the wheel's glide failing: one record, the pane at its target, the glider stopped", function()
	local ns = load()
	local v, calls = 0, 0
	local function get()
		return v
	end
	local function set(x)
		calls = calls + 1
		if calls == 2 then
			error("glide probe", 0)
		end
		v = x
		return x
	end
	ns.Glide("probe", get, set, 100, 1000)
	WOW.NextFrame()
	T.ok(v > 0 and v < 100, "on its way")
	WOW.NextFrame()
	T.eq(v, 100, "the pane at its target")
	T.eq(kept(ns, "scroll glide", "glide probe", "the glide").count, 1)
	WOW.Advance(0.5)
	T.eq(calls, 3, "the glider stopped")
	T.eq(#ns.errors, 1)
end)
-- a glide that fails leaves its pane half way
T.catches('ns.EachFrame("scroll glide", glide, glideEnd)', 'ns.EachFrame("scroll glide", glide)')

T.test("a glide's end after an error: a pane that fails again passed by, one record; a pane drawn meanwhile kept",
	function()
		local ns = load()
		-- a pane whose set fails from its call `from` (only that once when `once`), moved to `moveTo` as it fails
		local function pane(from, onlyOnce, moveTo)
			local p = { v = 0, calls = 0 }
			function p.get()
				return p.v
			end
			function p.set(x)
				p.calls = p.calls + 1
				if p.calls == from or (p.calls > from and not onlyOnce) then
					p.v = moveTo or p.v -- other code drew it meanwhile
					error("glide probe", 0)
				end
				p.v = x
				return x
			end
			return p
		end
		local stuck = pane(2)
		ns.Glide("stuck", stuck.get, stuck.set, 100, 1000)
		WOW.NextFrame()
		local at = stuck.v
		WOW.NextFrame()
		T.eq(stuck.v, at, "a pane that fails again stays where it was")
		T.eq(kept(ns, "scroll glide", "glide probe", "the glide").count, 1, "one record")
		local moved = pane(2, true, 55)
		ns.Glide("moved", moved.get, moved.set, 100, 1000)
		WOW.NextFrame()
		WOW.NextFrame()
		T.eq(moved.v, 55, "a pane drawn elsewhere meanwhile keeps its place")
	end)
-- a glide's end fails again on the pane that failed
T.catches("pcall(g.set, g.to)", "g.set(g.to)")
-- a glide's end snaps a pane other code drew meanwhile
T.catches("and not moved(g, now) ", "")

T.test("the search well's motion failing: one record, the well at its full width", function()
	local function opened(fail)
		local ns = open()
		WOW.Advance(0.2)
		local well, n = ns.F.searchWell, 0
		local setWidth = well.SetWidth
		well.SetWidth = function(self, w)
			n = n + 1
			if fail and n == 2 then -- the motion's first frame
				error("search probe", 0)
			end
			return setWidth(self, w)
		end
		ns.OpenSearch()
		WOW.Advance(1)
		return ns, n
	end
	local want = opened(false).F.searchWell:GetWidth()
	local ns, n = opened(true)
	T.near(ns.F.searchWell:GetWidth(), want, 1e-6, "the well at its full width")
	T.eq(n, 3, "set once more, at its end")
	T.eq(kept(ns, "search motion", "search probe", "the search").count, 1)
end)
-- the search well's motion failing leaves it half way
T.catches('\t\tns.Try("search motion", set, way.T.dur)\n\t\tland()\n', "")

T.test("the search well's close failing at every frame: the well hidden, the button back, the error kept", function()
	local ns = open()
	WOW.Advance(0.2)
	ns.OpenSearch()
	WOW.Advance(1)
	local well = ns.F.searchWell
	well.SetWidth = thrower("search probe")
	ns.CloseSearch()
	WOW.Advance(1)
	T.eq(well:IsShown(), false, "the well hidden")
	T.eq(ns.F.searchBtn:IsShown(), true, "the button back")
	kept(ns, "search motion", "search probe", "the close")
	T.eq(#ns.errors, 1)
end)
-- the search well's end stops at a set that fails again
T.catches('ns.Try("search motion", set, way', "set(way")
-- the search well's first frame unguarded
T.catches('ns.Try("search motion", set, 0', "set(0")

local function otherRow(ns)
	for _, row in ipairs(ns.F.rows) do
		if row:IsShown() and row.data and row.data.kind == "quest" and row.data.q.id ~= ns.S.sel then
			return row
		end
	end
end

T.test("Swap's motion failing: one record, the page open and whole", function()
	local ns = open()
	WOW.Advance(0.2)
	local F = ns.F
	otherRow(ns):Click()
	T.ok(ns.SwapMoving(), "moving")
	once(F.listArea, "SetAlpha", "swap probe")
	WOW.NextFrame()
	T.eq(ns.SwapMoving(), nil, "no motion")
	T.eq(F.page:IsShown(), true, "the page")
	T.eq(F.list:IsShown(), false, "the list gone")
	T.near(F.page:GetAlpha(), 1, TOL, "the page whole")
	T.near(F.pageArea:GetAlpha(), 1, TOL, "its writing whole")
	T.eq(kept(ns, "swap motion", "swap probe", "the swap").count, 1)
end)
-- Swap's motion failing leaves it half way
T.catches('ns.EachFrame("swap motion", step, stopped)', 'ns.EachFrame("swap motion", step)')

T.test("Swap's motion failing in its own end: the end drawn still, the presses let go", function()
	local ns = open()
	WOW.Advance(0.2)
	local F = ns.F
	local let, done = 0, ns.SwapPressDone
	ns.SwapPressDone = function()
		let = let + 1
		return done()
	end
	otherRow(ns):Click()
	once(F.list, "SetShown", "swap end probe")
	WOW.Advance(1)
	T.eq(ns.SwapMoving(), nil, "no motion")
	T.eq(F.list:IsShown(), false, "the list gone")
	T.eq(F.page:IsShown(), true, "the page")
	T.ok(let >= 1, "the presses let go")
	kept(ns, "swap motion", "swap end probe", "the end")
	T.eq(#ns.errors, 1, "no other error kept")
end)
-- an error in Swap's own end leaves it half done
T.catches("run = true\n\tfinish()", "finish()")

T.test("the chain's finished steps failing as they slide: one record, the slide at its end", function()
	local ns = open(nil, { selected = 3509, drawerWant = true })
	local fold = ns.F.chainFold
	ns.TurnChainFold()
	T.ok(fold.run, "sliding")
	once(ns.DrawerKit.StepsView, "place", "fold probe")
	WOW.Advance(1.5) -- (the preloading over too)
	T.eq(fold.run, nil, "over")
	T.ok(ns.Resting(), "and off the clock")
	T.eq(ns.S.panel.fold, true, "open: every step there")
	T.eq(ns.S.panel.off, 0, "from the first")
	T.eq(kept(ns, "chain fold", "fold probe", "the slide").count, 1)
end)
-- a failed slide leaves the chain's steps half way
T.catches("\tif run then\n\t\tsettle()\n\tend\nend, settle)", "\tif run then\n\t\tsettle()\n\tend\nend)")

T.test("the light on the chain header and strip failing as it fades: one record, lit as far as it should be", function()
	local ns = open(nil, { selected = 6184, drawerWant = true })
	local band = ns.F.chainTabs.tabs[2].band
	WOW.RunScript(ns.F.chainTabs.tabs[2], "OnEnter")
	T.eq(band.at, 0, "fading in")
	once(band.line, "SetColorTexture", "light probe")
	WOW.Advance(1)
	T.eq(band.at, 1, "at its end")
	T.eq(kept(ns, "chain light", "light probe", "the light").count, 1)
end)
-- the light on the chain's header failing leaves it half lit
T.catches("\t\tb.at = want(b)\n", "")

----------------------------------------
-- The map: the dock's watch, what is lit on it (UI/Map/MapDockWatch.lua, MapLight.lua, MapRings.lua)
----------------------------------------
local function dockOpen()
	local w = T.FakeMap()
	local ns, Q = load(nil, { selected = 92069, drawerWant = true }, { zones = { ui = { [AZ] = AZ_UI } },
		extra = { [92069] = { objectives = { { { 90001, "Plague Wolf" } }, {}, {} } } } })
	Q.npcs[90001] = { name = "Plague Wolf", zoneID = AZ, spawns = { [AZ] = { { 40, 50 } } } }
	Q.npcs[99001] = { name = "Ogtinc", zoneID = AZ, spawns = { [AZ] = { { 42.4, 42.6 } } } }
	Q.quests[92069] = { name = "Claws That Rend, Tusks that Gore", questLevel = 56, zoneOrSort = AZ,
		preQuestSingle = {}, preQuestGroup = {}, childQuests = {}, startedBy = { {}, {}, {} },
		finishedBy = { { 99001 }, {}, {} } }
	ns.OpenSwap(true) -- its page left open: the map opens at the quest's (on the list, at the player's)
	ns.Show()
	w.deliver()
	w.deliver()
	T.ok(ns.MapDock.Docked(), "docked")
	return ns, w
end

T.test("the map's watch: a placing error still raises the stack and syncs the marks; a watch error, the watch goes on",
	function()
		local ns = dockOpen()
		local D = ns.MapDock
		T.ok(D.watch.on, "watched")
		local synced, stacked = 0, 0
		local sync, stack = ns.MapMarks.Sync, ns.Stack
		ns.MapMarks.Sync = function(...)
			synced = synced + 1
			return sync(...)
		end
		ns.Stack = function(...)
			stacked = stacked + 1
			return stack(...)
		end
		once(D, "HideChrome", "place probe")
		D.Tick()
		kept(ns, "map place", "place probe", "the placing")
		T.eq(stacked, 1, "the stack raised")
		T.eq(synced, 1, "the marks synced")
		once(D, "Maxed", "watch probe")
		D.Tick()
		kept(ns, "map watch", "watch probe", "the watch")
		T.ok(D.watch.on, "the watch goes on")
		WOW.NextFrame()
		T.eq(synced, 2, "and runs as before")
		T.eq(#ns.errors, 2)
	end)
-- a placing error skips the stack and the marks
T.catches('ns.Try("map place", follow, ', "follow(")
-- the map's watch unguarded
T.catches('ns.Try("map watch", tick', "tick(")

T.test("the map highlight failing: kept, put out, the marks still synced; its fade's error: all where it was going",
	function()
		local ns, w = dockOpen()
		local sc = w.ScrollContainer
		sc.Child = CreateFrame("Frame", nil, sc)
		sc.Child:SetSize(1002, 668)
		ns.OpenSwap() -- the quest's page, where the turn-in line is
		ns.F.pageBlocks.metaBtn:Click()
		local Li = ns.MapLight
		T.ok(Li.lit, "lit")
		local dims, dim = 0, ns.MapDim.Sync
		ns.MapDim.Sync = function(...)
			dims = dims + 1
			return dim(...)
		end
		once(Li, "SyncBack", "light probe")
		WOW.NextFrame()
		kept(ns, "map light", "light probe", "the light")
		T.eq(Li.top:IsShown(), false, "put out")
		T.eq(Li.dark:IsShown(), false)
		T.ok(dims > 0, "the marks still synced")
		WOW.NextFrame()
		T.eq(Li.go, nil, "the click's light let go")
		T.ok(Li.stay:IsShown(), "the turn-in's mark back at the next frame")
		ns.F.pageBlocks.metaBtn:Click()
		T.ok(Li.top:IsShown(), "a click lights it again")
		once(Li.dark, "SetAlpha", "fade probe")
		WOW.NextFrame()
		kept(ns, "map light", "fade probe", "the fade")
		T.eq(Li.dark:IsShown(), true, "shown, whole")
		T.eq(Li.dark:GetAlpha(), 1)
	end)
-- a failing highlight stops the marks and the watch
T.catches('not ns.Try("map light", ns.MapLight.Sync, ', "ns.MapLight.Sync(")

T.test("a quest opened, its places failing: kept as the light's, let go once, the marks still synced", function()
	local ns, w = dockOpen()
	local sc = w.ScrollContainer
	sc.Child = CreateFrame("Frame", nil, sc)
	sc.Child:SetSize(1002, 668)
	T.ok(ns.LightQuest(92069), "a tracker's click")
	local reads, read = 0, ns.SuperTracked
	ns.SuperTracked = function(...)
		reads = reads + 1
		return read(...)
	end
	once(ns.MapLight, "Opened", "opened probe")
	WOW.NextFrame()
	T.eq(ns.MapLight.go, nil, "let go")
	kept(ns, "map light", "opened probe", "the light")
	T.ok(reads > 0, "the marks still synced")
	WOW.NextFrame()
	T.eq(#ns.errors, 1, "once")
end)
-- an opened quest that fails to light errs every docked frame
T.catches("Li.EndGo()\n\tlast.p, Li", "last.p, Li")

T.test("a goal's rings failing on their way in: kept, put out, all of it", function()
	local ns, w = dockOpen()
	local sc = w.ScrollContainer
	sc.Child = CreateFrame("Frame", nil, sc)
	sc.Child:SetSize(1002, 668)
	T.ok(ns.LightQuest(92069))
	for _ = 1, 3 do -- lit; its grid; its line
		WOW.NextFrame()
	end
	local Li = ns.MapLight
	T.ok(Li.rings.n > 0, "closing in")
	Li.rings.Tick = thrower("ring probe")
	WOW.NextFrame()
	kept(ns, "map light", "ring probe", "the rings")
	T.eq(Li.lit or Li.go, nil, "put out")
	T.eq(Li.dark:IsShown() or Li.top:IsShown(), false)
	T.eq(Li.rings.n, 0, "none of it left")
end)
-- rings that fail stay on the map for the next light
T.catches("put(on)\n\t\tLi.Show(lit", "Li.Show(lit")

----------------------------------------
-- The rest of what runs frame by frame: one record, off the clock, the work let go or at its end
----------------------------------------
-- How many of what runs now have this area.
local function runs(ns, area)
	local n = 0
	for _, a in ipairs(ns.Running()) do
		n = n + (a == area and 1 or 0)
	end
	return n
end

T.test("a scroll bar's hover watch failing: one record, the watch stopped, the bar left showing", function()
	local ns = open()
	local F = ns.F
	T.ok(F.listThumb.overflow, "the list scrolls")
	T.eq(runs(ns, "scroll bar"), 1, "watched")
	once(F.list, "IsMouseOver", "bar probe")
	WOW.Advance(0.2)
	kept(ns, "scroll bar", "bar probe", "the bar")
	T.eq(runs(ns, "scroll bar"), 0, "the watch stopped")
	T.eq(F.listThumb:GetAlpha(), 1, "the bar shows")
	WOW.Advance(0.2)
	T.eq(#ns.errors, 1, "once")
	ns.Hide()
	ns.Show()
	T.eq(runs(ns, "scroll bar"), 1, "watched again once it shows anew")
end)
-- a scroll bar whose watch fails is gone for good
T.catches("thumb:SetAlpha(thumb.overflow and 1 or 0)", "local _ = nil")

T.test("a scroll bar's drag failing: one record, the drag let go", function()
	local ns = open()
	local grip = ns.F.listGrip
	WOW.RunScript(grip, "OnMouseDown", "LeftButton")
	T.ok(grip.dragging, "dragging")
	once(_G, "GetCursorPosition", "drag probe")
	WOW.NextFrame()
	T.eq(grip.dragging, false, "let go")
	T.eq(runs(ns, "scroll drag"), 0, "off the clock")
	kept(ns, "scroll drag", "drag probe", "the drag")
	T.eq(#ns.errors, 1, "no other error kept")
end)
-- a scroll bar's drag that fails is never let go
T.catches("\t\treturn true\n\tend, stop)", "\t\treturn true\n\tend)")

T.test("the XP bar's tooltip failing as the pointer enters: kept, the enter unharmed, the follow goes on", function()
	local ns = open()
	local hit = ns.F.xpf.hit
	once(_G, "GetCursorPosition", "tip probe")
	WOW.RunScript(hit, "OnEnter")
	kept(ns, "xp tooltip", "tip probe", "the tooltip")
	T.eq(runs(ns, "xp tooltip"), 1, "following")
	WOW.NextFrame()
	T.eq(#ns.errors, 1, "once")
end)
-- the XP tooltip's first look unguarded
T.catches('ns.Try("xp tooltip", follow)', "follow()")

T.test("a run on the clock that fails, and what puts it right too: both kept, it is off, nothing thrown; the others go on", function()
	local ns = load()
	local n = 0
	local bad = ns.EachFrame("probe", thrower("step probe"), thrower("stop probe"))
	local good = ns.EachFrame("good", function()
		n = n + 1
		return true
	end)
	bad:Go()
	good:Go()
	WOW.NextFrame()
	T.eq(bad.on, false, "off")
	T.ok(good.on and n == 1, "the other on")
	kept(ns, "probe", "stop probe", "the stop")
	T.eq(ns.errors[2].msg, "step probe", "the step's kept too")
	T.eq(#ns.errors, 2)
end)
-- an error on the clock comes again every frame
T.catches("r.on = false\n\t\tif r.mend", "r.on = true\n\t\tif r.mend")
-- what puts a failed run right stops the clock when it fails
T.catches("ns.Try(r.area, r.mend)", "r.mend()")

T.test("a settings slider's drag failing at the press: kept, the press unharmed, the drag let go", function()
	local ns = open()
	local track = T.Setting(ns, "Gap between quests")
	WOW.cursorX = (track:GetLeft() + 0.5 * track:GetWidth()) * track:GetEffectiveScale()
	once(_G, "GetCursorPosition", "slider probe")
	WOW.RunScript(track, "OnMouseDown", "LeftButton")
	T.eq(ns.Opt.held, nil, "the drag let go")
	kept(ns, "settings press", "slider probe", "the slider")
	T.eq(#ns.errors, 1, "no other error kept")
end)
-- a settings slider's press unguarded
T.catches('ns.Try("settings press", down, ', "true, down(")

-- The item index started (Q.ItemsFor's first call).
local function indexing()
	local ns = load(nil, { selected = 6184, drawerWant = true }, { items = { [5001] = { questRewards = { 6187 } } } })
	ns.Questie.ItemsFor(6187)
	T.eq(ns.Questie.ItemsState(), "building")
	T.eq(runs(ns, "item index"), 1, "at it")
	return ns
end

T.test("the item index failing: one record, no index (as with no item API), off the clock", function()
	local ns = indexing()
	once(_G, "debugprofilestop", "index probe")
	WOW.NextFrame()
	T.eq(ns.Questie.ItemsState(), "none", "no index")
	kept(ns, "item index", "index probe", "the index")
	T.eq(runs(ns, "item index"), 0, "stopped")
	WOW.NextFrame()
	T.eq(ns.Questie.ItemsState(), "none", "still none")
	T.eq(#ns.errors, 1, "once")
end)
-- an item index that failed is waited for for ever
T.catches('index.state, index.ids = "none", nil', "index.ids = nil")

T.test("the notice failing as the index ends: the index kept, the error kept", function()
	local ns = indexing()
	ns.Show()
	once(ns, "DataChanged", "notice probe")
	WOW.NextFrame()
	T.eq(ns.Questie.ItemsState(), "ready", "the index kept")
	T.eq(runs(ns, "item index"), 0, "done")
	kept(ns, "item index", "notice probe", "the notice")
	T.eq(#ns.errors, 1)
end)
-- a notice that fails as the index ends throws the index away
T.catches('if index.state == "building" then', "if true then")

----------------------------------------
-- The data's errors and the calls out (Data/Questie.lua, Data/Snapshot.lua)
----------------------------------------
T.test("a chain read that fails: kept under chain, not only no chain; a read in the snapshot: kept under snapshot",
	function()
		local ns = load()
		once(ns.Logic, "Chain", "chain probe")
		T.eq(ns.Questie.Chain(6186), nil, "no chain")
		kept(ns, "chain", "chain probe", "the chain")
		T.eq(ns.Snapshot.WithSelected(6184, thrower("read probe")), false)
		kept(ns, "snapshot", "read probe", "the read")
		T.eq(#ns.errors, 2, "no other error kept")
	end)
-- a failed chain read shows only as no chain
T.catches('return ns.Try("chain", ', "return pcall(")
-- a failed read in the snapshot not kept
T.catches('= ns.Try("snapshot", ', "= pcall(")

T.test("calls into other add-ons that fail: counted by add-on on the check's Questie line, the results as pcall's",
	function()
		local ns = open()
		T.ok(check(ns):find("; failed calls none", 1, true), "none yet")
		T.same({ ns.CallOut("Questie", function(a, b)
			return a + b, "x"
		end, 1, 2) }, { true, 3, "x" }, "a call that works: pcall's results")
		local ok, err = ns.CallOut("Questie", thrower("out probe"))
		T.eq(ok, false)
		T.eq(err, "out probe")
		T.eq(ns.Questie.Get({ Get = thrower("get probe") }, 1, "name"), nil, "Questie's entity read")
		ns.CallOut("Spoken", thrower("spoken probe"))
		T.ok(check(ns):find("; failed calls Questie 2, Spoken 1", 1, true), check(ns))
		T.eq(#ns.errors, 0, "counted, not kept as ours")
	end)
-- the calls out that fail not counted
T.catches("ns.outsideFails[dep] = (ns.outsideFails[dep] or 0) + 1", "local _ = dep")
-- Questie's entity read not counted when it fails
T.catches('ns.CallOut("Questie", entity', "pcall(entity")

----------------------------------------
-- /cql check's list (App/Check.lua)
----------------------------------------
T.test("the check: errors none; the last 8 kept, newest first, the oldest dropped; where each happened, as written",
	function()
		local ns = open()
		T.ok(check(ns):find("\nerrors: none", 1, true), "none yet")
		-- the game's stack from debugstack's caller (ns.Record, level 1) down; read from the level asked
		local frames = { '[string "@Interface/AddOns/CleanQuestLog/Core/Core.lua"]:50: in function `Record\'',
			'[string "@Interface/AddOns/CleanQuestLog/Core/Core.lua"]:68: in function <...>', "[C]: in function `error'",
			"Interface/AddOns/CleanQuestLog/UI/Footer/XPBar.lua:12: in function <Interface/AddOns/x.lua:9>",
			'[string "@Interface/AddOns/CleanQuestLog/Core/Core.lua"]:79: in function <...>', "[C]: ?",
			"Interface/AddOns/CleanQuestLog/App/Lifecycle.lua:40: in function", "Interface/a.lua:1:" }
		debugstack = function(level)
			return table.concat(frames, "\n", level or 1)
		end
		for i = 1, 9 do
			ns.Try("area " .. i, thrower("probe " .. i .. (i == 9 and " |cffff0000" or "")))
		end
			T.eq(#ns.errors, 8, "the last 8 kept")
		T.eq(ns.errors[1].area, "area 9", "newest first")
		T.eq(ns.errors[8].area, "area 2", "the oldest dropped")
		local text = check(ns)
		T.ok(text:find("\nerrors: 8 kept, newest first\n  area 9: probe 9 ||cffff0000\n"
			.. "    at XPBar.lua:12 < Lifecycle.lua:40 < a.lua:1\n  area 8: probe 8\n", 1, true), text)
		ns.Check()
		local lines = CleanQuestLogDB.checks[#CleanQuestLogDB.checks].lines
		T.ok(table.concat(lines, "\n"):find("  area 2: probe 2", 1, true), "kept with the saved checks")
	end)
-- every error kept, none dropped
T.catches("\tlist[KEEP + 1] = nil", "")
-- an error kept without its stack
T.catches(".Record(area, err, 3", ".Record(area, err")
-- a | in an error's message starts a colour or link in chat
T.catches('.msg:gsub("|", "||")', ".msg")
-- the check's where line full of the error plumbing's own frames
T.catches('and not (#at > 0 and file == "Core.lua") ', "")
-- the kept stack starts in our message handler, not where the error happened
T.catches(".Record(area, err, 3", ".Record(area, err, 2")

T.test("a build that failed at login: the check lists its error under the window's line", function()
	local ns = T.Load({ noLogin = true })
	ns.BuildDrawer = thrower("build probe")
	WOW.Fire("PLAYER_LOGIN")
	T.eq(ns.frame, nil, "stood down")
	local text = check(ns)
	T.ok(text:find("window not built (PLAYER_LOGIN not seen)\nerrors: 1 kept, newest first\n  build: build probe", 1, true),
		text)
	T.eq(#ns.errors, 1, "no other error kept")
end)
-- a failed build's error missing from the check
T.catches("\t\tcheckErrors(line) -- a build that failed: its error", "")
