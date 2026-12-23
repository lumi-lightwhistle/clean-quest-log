-- errors (ST1, 16 Dec 2026; Core/Core.lua's ns.Record, ns.Try, ns.Guard and ns.CallOut): an error costs only the step it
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
		ns.Show()
		T.ok(ns.Input.esc:IsShown(), "Esc's catcher shown")
		T.ok(ns.Input.ticker, "the tick started")
		T.ok(listed(ns) > 0, "the list drawn")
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
		geterrorhandler = nil
	end)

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

T.test("the tick's error: kept and counted, and the tick goes on", function()
	local ns = open()
	local was = ns.ButtonsTick
	ns.ButtonsTick = thrower("tick probe")
	WOW.Advance(0.55)
	local e = kept(ns, "tick", "tick probe", "the tick")
	T.ok(e.count >= 4, "counted at each tick: " .. e.count)
	local n = 0
	ns.ButtonsTick = function()
		n = n + 1
		return was()
	end
	WOW.Advance(0.35)
	T.ok(n >= 2, "the tick goes on: " .. n)
	T.eq(#ns.errors, 1, "no other error kept")
end)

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
	debugstack = nil
	T.eq(inner, "x", "the inner event's own argument")
	T.eq(#seen, 2, "both outer handlers ran")
	for i, s in ipairs(seen) do
		T.ok(s[1] == 1 and s[2] == nil and s[3] == 3, "outer handler " .. i .. "'s arguments after the inner event")
	end
	T.ok(kept(ns, "CQL_INNER", "inner probe", "the inner handler").stack, "kept with its stack")
end)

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
	geterrorhandler = nil
end)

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

T.test("the chain panel's draw failing: kept, the map and the rest drawn, and drawn whole the next time", function()
	local ns = open(nil, { selected = 6184, drawerWant = true })
	once(ns.DrawerKit, "RenderPrize", "panel probe")
	ns.SelectQuest(3509)
	kept(ns, "chain panel", "panel probe", "the draw")
	T.eq(ns.F.drawerChain, ns.SelectedChain(), "the render went on past it")
	ns.RenderDrawer()
	T.eq(#ns.F.chainPlan.rows, #ns.SelectedChain().rows, "the next draw: the whole chain")
	T.eq(#ns.errors, 1, "no other error kept")
end)

----------------------------------------
-- The per-frame motions: one record, the motion at its end, its OnUpdate gone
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

T.test("the chain's finished steps failing as they slide: one record, the slide at its end", function()
	local ns = open(nil, { selected = 3509, drawerWant = true })
	local fold = ns.F.chainFold
	ns.TurnChainFold()
	T.ok(fold.driver:GetScript("OnUpdate"), "sliding")
	once(ns.DrawerKit.StepsView, "place", "fold probe")
	WOW.Advance(1)
	T.eq(fold.driver:GetScript("OnUpdate"), nil, "its tick gone")
	T.eq(fold.run, nil)
	T.eq(fold.open, true, "open: every step there")
	T.eq(ns.S.drawerOff, 0, "from the first")
	T.eq(kept(ns, "chain fold", "fold probe", "the slide").count, 1)
end)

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

----------------------------------------
-- The map: the dock's watch, what is lit on it (UI/Frame/MapDockWatch.lua, MapLight.lua, MapRings.lua)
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
		T.eq(D.driver:GetScript("OnUpdate"), D.Tick, "watched")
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
		T.eq(D.driver:GetScript("OnUpdate"), D.Tick, "the watch goes on")
		WOW.NextFrame()
		T.eq(synced, 2, "and runs as before")
		T.eq(#ns.errors, 2)
	end)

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

T.test("a goal's rings failing on their way in: kept, put out, all of it", function()
	local ns, w = dockOpen()
	local sc = w.ScrollContainer
	sc.Child = CreateFrame("Frame", nil, sc)
	sc.Child:SetSize(1002, 668)
	T.ok(ns.LightQuest(92069))
	WOW.NextFrame()
	local Li = ns.MapLight
	T.ok(Li.rings.n > 0, "closing in")
	Li.rings.Tick = thrower("ring probe")
	WOW.NextFrame()
	kept(ns, "map light", "ring probe", "the rings")
	T.eq(Li.lit or Li.go, nil, "put out")
	T.eq(Li.dark:IsShown() or Li.top:IsShown(), false)
	T.eq(Li.rings.n, 0, "none of it left")
end)

----------------------------------------
-- The other per-frame drivers: one record, the OnUpdate gone, the work let go or at its end
----------------------------------------
-- The frame under parent with an OnUpdate script (a driver: one only).
local function driverOf(parent)
	local found
	for _, f in ipairs(WOW.frames) do
		if f:GetParent() == parent and f:GetScript("OnUpdate") then
			T.ok(not found, "one driver under the frame")
			found = f
		end
	end
	return found
end

T.test("a scroll bar's hover watch failing: one record, the watch stopped, the bar left showing", function()
	local ns = open()
	local F = ns.F
	T.ok(F.listThumb.overflow, "the list scrolls")
	local watch = driverOf(F.list)
	T.ok(watch, "watched")
	once(F.list, "IsMouseOver", "bar probe")
	WOW.Advance(0.2)
	kept(ns, "scroll bar", "bar probe", "the bar")
	T.eq(watch:GetScript("OnUpdate"), nil, "the watch stopped")
	T.eq(F.listThumb:GetAlpha(), 1, "the bar shows")
	WOW.Advance(0.2)
	T.eq(#ns.errors, 1, "once")
end)

T.test("a scroll bar's drag failing: one record, the drag let go", function()
	local ns = open()
	local grip = ns.F.listGrip
	WOW.RunScript(grip, "OnMouseDown", "LeftButton")
	T.ok(grip.dragging, "dragging")
	once(_G, "GetCursorPosition", "drag probe")
	WOW.NextFrame()
	T.eq(grip.dragging, false, "let go")
	T.eq(grip:GetScript("OnUpdate"), nil, "its OnUpdate gone")
	kept(ns, "scroll drag", "drag probe", "the drag")
	T.eq(#ns.errors, 1, "no other error kept")
end)

T.test("the XP bar's tooltip failing as the pointer enters: kept, the enter unharmed, the follow goes on", function()
	local ns = open()
	local hit = ns.F.xpf.hit
	once(_G, "GetCursorPosition", "tip probe")
	WOW.RunScript(hit, "OnEnter")
	kept(ns, "xp tooltip", "tip probe", "the tooltip")
	T.ok(hit:GetScript("OnUpdate"), "following")
	WOW.NextFrame()
	T.eq(#ns.errors, 1, "once")
end)

T.test("the toast's fade failing: one record, that toast gone, the next one fades in", function()
	local ns = open()
	local t = ns.F.toast
	ns.Toast("first")
	once(t, "SetAlpha", "toast probe")
	WOW.NextFrame()
	T.eq(t:IsShown(), false, "the toast gone")
	kept(ns, "toast", "toast probe", "the toast")
	ns.Toast("second")
	WOW.Advance(0.2)
	T.ok(t:IsShown() and t:GetAlpha() > 0, "the next one fades in")
	T.eq(#ns.errors, 1, "no other error kept")
end)

T.test("a guarded driver whose stop fails too: both kept, its OnUpdate gone, nothing thrown", function()
	local ns = load()
	local f = CreateFrame("Frame")
	f:SetScript("OnUpdate", ns.Guard("probe", thrower("step probe"), thrower("stop probe")))
	WOW.NextFrame()
	T.eq(f:GetScript("OnUpdate"), nil, "its OnUpdate gone")
	kept(ns, "probe", "stop probe", "the stop")
	T.eq(ns.errors[2].msg, "step probe", "the step's kept too")
	T.eq(#ns.errors, 2)
end)

-- The game sets a scroll frame's child at its top-left; the stub leaves it where it was put (as test_options).
local function placeChild(region)
	local f = region
	while f:GetParent():GetObjectType() ~= "ScrollFrame" do
		f = f:GetParent()
	end
	f:SetPoint("TOPLEFT", f:GetParent(), "TOPLEFT", 0, 0)
end

T.test("a settings slider's drag failing at the press: kept, the press unharmed, the drag let go", function()
	local ns = open()
	local track = T.Setting(ns, "Quest spacing").track
	placeChild(track)
	WOW.cursorX = (track:GetLeft() + 0.5 * track:GetWidth()) * track:GetEffectiveScale()
	once(_G, "GetCursorPosition", "slider probe")
	WOW.RunScript(track, "OnMouseDown", "LeftButton")
	T.eq(track:GetScript("OnUpdate"), nil, "the drag let go")
	kept(ns, "settings slider", "slider probe", "the slider")
	T.eq(#ns.errors, 1, "no other error kept")
end)

-- The item index started (Q.ItemsFor's first call): ns and the index's driver frame.
local function indexing()
	local ns = load(nil, { selected = 6184, drawerWant = true }, { items = { [5001] = { questRewards = { 6187 } } } })
	local made, create = nil, CreateFrame
	CreateFrame = function(...)
		local f = create(...)
		made = made or f
		return f
	end
	ns.Questie.ItemsFor(6187)
	CreateFrame = create
	T.eq(ns.Questie.ItemsState(), "building")
	T.ok(made and made:GetScript("OnUpdate"), "its driver")
	return ns, made
end

T.test("the item index failing: one record, no index (as with no item API), its driver hidden and stopped", function()
	local ns, driver = indexing()
	once(_G, "debugprofilestop", "index probe")
	WOW.NextFrame()
	T.eq(ns.Questie.ItemsState(), "none", "no index")
	kept(ns, "item index", "index probe", "the index")
	T.eq(driver:IsShown(), false, "its driver hidden")
	T.eq(driver:GetScript("OnUpdate"), nil, "and stopped")
	WOW.NextFrame()
	T.eq(ns.Questie.ItemsState(), "none", "still none")
	T.eq(#ns.errors, 1, "once")
end)

T.test("the chain panel's draw failing as the index ends: the index kept, the error kept", function()
	local ns, driver = indexing()
	ns.Show()
	once(ns, "RenderTray", "tray probe")
	WOW.NextFrame()
	T.eq(ns.Questie.ItemsState(), "ready", "the index kept")
	T.eq(driver:GetScript("OnUpdate"), nil, "its driver stopped")
	kept(ns, "item index", "tray probe", "the draw")
	T.eq(#ns.errors, 1)
end)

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
		debugstack = nil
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
