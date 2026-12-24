-- dispatch: what each event with more than one handler does, in order (docs/history/RESTRUCTURE-PLAN.md 5.1). The add-on loads with
-- every ns.On registration recorded (the loops in Snapshot and Buttons included), so the events follow the code. From
-- one fixed state each such event is fired, and every call of the frozen list of today's action functions (ACTIONS
-- below) is written in order with ns.combat, S.sel, the popup's quest and the pending abandon, under the registered
-- handler that is running ([k] = the k-th handler registered for that event); then the same for the next frame. Calls
-- are matched by function identity through a call hook, so a call made through a file-local and one made through ns
-- read the same; a helper a refactor adds isn't in the list and doesn't show; a reordered handler does. The trace is
-- compared with tests/golden/dispatch.trace byte for byte (python tools/golden.py dispatch shows the differences;
-- --update rewrites it, only for a deliberate new baseline). UPDATE_BINDINGS has one handler; test_keys covers it.
DISPATCH = {}

----------------------------------------
-- The frozen list (R2): Render*, Apply*, Build*, Select*, Set*, Sync*, Show / Hide / Toggle / OpenQuest and the other
-- moves of the selection, drawer and page, the Snapshot and Details entry points, Abandon.*, Input.*. Left out: queries
-- (SelectedChain, HasChain, DrawerIsOpen, Signature, ReadXP ...) and the widget helpers SetActive, SetLabel,
-- SetTreeLevel and SetFontSize, which every render calls many times. RenderBadge and BuildBadge went with the ready
-- badge (build 1, 11 Dec 2026: tools/names-removed.txt); ApplyDrawerStone with the drawer's stone (build 2, 12 Dec 2026);
-- BuildIdeaMenu, OpenIdeaMenu, SetAllIdeas and ShowOnMap with the old cog menu and the dead names (16 Dec 2026);
-- ApplyIdeas, ApplyFrameIdeas, ApplyListIdeas and ApplyPageIdeas with 11 of the ideas (17 Dec 2026).
----------------------------------------
local ACTIONS = {
	ns = [[RenderAll RenderList RenderPage RenderXP RenderDrawer RenderButtons RenderToolbar
		ApplyLevels BuildFrame
		BuildToolbar BuildList BuildPage BuildDrawer BuildButtons SelectQuest
		MoveSelection SetSearch ClearSearch ToggleAll AfterAbandon EnsureSelection Reveal DrawRows ScrollPage
		SetDrawer SyncDrawer SlideDrawer ScrollDrawer Show Hide Toggle OpenQuest
		OnModel]],
	Snapshot = "Build Rebuild Request Watchdog Drop WithSelected",
	["Snapshot.Details"] = "Open Get Reread",
	Abandon = "Open Close Accept Refresh",
	Input = "Build ApplyToggleKeys ClearArrows ArrowCheck",
}
local TABLE_ORDER = { "ns", "Snapshot", "Snapshot.Details", "Abandon", "Input" }

-- Each multi-handler event's steps: a title and what fires it; prep runs first, unrecorded.
local STEPS = {
	PLAYER_LOGIN = { { title = "PLAYER_LOGIN (the build, then the map-icons choice for this character)", fire = function()
		WOW.Fire("PLAYER_LOGIN")
	end } },
	MAP_EXPLORATION_UPDATED = { { title = "MAP_EXPLORATION_UPDATED (more of a map seen: the headings' pictures, the list's and the chain's, the page's)",
		fire = function()
			WOW.Fire("MAP_EXPLORATION_UPDATED")
		end } },
	PLAYER_LEVEL_UP = { { title = "PLAYER_LEVEL_UP 57", fire = function()
		WOW.Fire("PLAYER_LEVEL_UP", 57)
	end } },
	PLAYER_REGEN_DISABLED = { { title = "PLAYER_REGEN_DISABLED (combat starts, the event before lockdown)",
		fire = function()
			WOW.EnterCombat("event-first")
		end } },
	PLAYER_REGEN_ENABLED = { { title = "PLAYER_REGEN_ENABLED (combat ends)", fire = function()
		WOW.LeaveCombat()
	end } },
	QUEST_LOG_UPDATE = { { title = "QUEST_LOG_UPDATE", fire = function()
		WOW.Fire("QUEST_LOG_UPDATE")
	end } },
	QUEST_REMOVED = {
		{ title = "QUEST_REMOVED 5082 (plain: the game took it out of the log)", fire = function()
			WOW.RemoveQuest(5082, true)
			WOW.Fire("QUEST_REMOVED", 5082)
		end },
		{ title = "QUEST_REMOVED 6184 (our abandon pending for it: Abandon, Accept, then the game removes it)",
			prep = function(ns)
				ns.SelectQuest(6184)
				ns.F.abandon:Click()
				ns.F.popup.accept:Click()
			end,
			fire = function()
				WOW.RemoveQuest(6184, true)
				WOW.Fire("QUEST_REMOVED", 6184)
			end },
	},
	QUEST_TURNED_IN = { { title = "QUEST_TURNED_IN 2741 (handed in; it left the log)", fire = function()
		WOW.RemoveQuest(2741, true)
		WOW.Fire("QUEST_TURNED_IN", 2741, 1200, 0)
	end } },
	GET_ITEM_INFO_RECEIVED = { { title = "GET_ITEM_INFO_RECEIVED 9999 (an item's name loaded; the chain's Rewards second, a step's page third)",
		fire = function()
			WOW.Fire("GET_ITEM_INFO_RECEIVED", 9999, true)
		end } },
	QUEST_DATA_LOAD_RESULT = { { title = "QUEST_DATA_LOAD_RESULT 6187 (a quest of the chain read: its page's text, then what it pays, round 77)",
		fire = function()
			WOW.gold[6187], WOW.rewardData[6187] = 100, true
			WOW.Fire("QUEST_DATA_LOAD_RESULT", 6187, true)
		end } },
	GLOBAL_MOUSE_DOWN = { { title = "GLOBAL_MOUSE_DOWN (a press: the docked map's click, the sort panel, round 54)", fire = function()
		WOW.Fire("GLOBAL_MOUSE_DOWN", "LeftButton")
	end } },
	QUEST_WATCH_LIST_CHANGED = { { title = "QUEST_WATCH_LIST_CHANGED 3509 (tracked)", fire = function()
		C_QuestLog.AddQuestWatch(3509)
		WOW.Fire("QUEST_WATCH_LIST_CHANGED", 3509, true)
	end } },
}

----------------------------------------
-- Loading with the registrations recorded, and the fixed state
----------------------------------------
local function load()
	WOW.now = 1000
	T.MockLog()
	T.FakeQuestie()
	WOW.mapInfo = { [28] = { name = "Western Plaguelands" }, [16] = { name = "Azshara" } }
	local regs = {}
	-- ns.On is wrapped as Core.lua defines it, before its own first registration.
	local ns = setmetatable({}, { __newindex = function(t, k, v)
		if k == "On" and type(v) == "function" then
			local on = v
			v = function(event, fn)
				regs[#regs + 1] = { event = event, fn = fn }
				return on(event, fn)
			end
		end
		rawset(t, k, v)
	end })
	T.Load({ ns = ns, cdb = { selected = 6184, drawerWant = true } })
	setmetatable(ns, nil)
	T.ok(#regs > 0, "ns.On registrations recorded")
	ns.Show()
	WOW.Advance(2)
	return ns, regs
end

local function names(ns)
	local out = {}
	for _, tname in ipairs(TABLE_ORDER) do
		local tab = ns
		for part in tname:gmatch("[^.]+") do
			if part ~= "ns" then
				tab = tab[part]
			end
		end
		T.ok(type(tab) == "table", "ns." .. tname .. " is a table")
		for name in ACTIONS[tname]:gmatch("%S+") do
			local fn = tab[name]
			local label = (tname == "ns" and "" or tname .. ".") .. name
			T.ok(type(fn) == "function", label .. " (a frozen action) is a function")
			out[fn] = out[fn] and (out[fn] .. "/" .. label) or label
		end
	end
	return out
end

local function dash(v)
	return v == nil and "-" or tostring(v)
end

function DISPATCH.Trace()
	local ns, regs = load()
	local known = names(ns)
	local out = { "# dispatch trace (tests/test_dispatch.lua): the frozen action calls while each event with more "
		.. "than one handler is handled, then on the next frame" }
	local byEvent, events = {}, {}
	for _, r in ipairs(regs) do
		if not byEvent[r.event] then
			byEvent[r.event] = {}
			events[#events + 1] = r.event
		end
		local list = byEvent[r.event]
		list[#list + 1] = r.fn
	end
	table.sort(events)
	local counts = {}
	for _, e in ipairs(events) do
		counts[#counts + 1] = e .. " " .. #byEvent[e]
	end
	out[#out + 1] = "registered: " .. table.concat(counts, ", ")

	local handlers
	local function hook()
		local info = debug.getinfo(2, "f")
		local fn = info and info.func
		if not fn then
			return
		end
		local k = handlers and handlers[fn]
		if k then
			out[#out + 1] = "  [" .. k .. "]"
		end
		local name = known[fn]
		if name then
			local A = ns.Abandon
			out[#out + 1] = ("    %s combat=%s sel=%s popup=%s pending=%s"):format(name, dash(ns.combat), dash(ns.S.sel),
				dash(A.id), dash(A.pending and A.pending.id))
		end
	end
	local function phase(title, fn)
		out[#out + 1] = title
		debug.sethook(hook, "c")
		local ok, err = pcall(fn)
		debug.sethook()
		if not ok then
			error(err, 0)
		end
	end

	for _, event in ipairs(events) do
		local list = byEvent[event]
		if #list > 1 then
			handlers = {}
			for k, fn in ipairs(list) do
				handlers[fn] = k
			end
			for _, step in ipairs(STEPS[event] or { { title = event .. " (no step written for it)", fire = function()
				WOW.Fire(event)
			end } }) do
				if step.prep then
					step.prep(ns)
					WOW.Advance(1)
				end
				out[#out + 1] = "== " .. step.title
				phase("dispatch", step.fire)
				phase("next frame", WOW.NextFrame)
				WOW.Advance(1)
			end
			handlers = nil
		end
	end
	return table.concat(out, "\n") .. "\n"
end

----------------------------------------
-- The test
----------------------------------------
local readFile = T.readFile

local function lines(s)
	local out = {}
	for l in s:gmatch("([^\n]*)\n") do
		out[#out + 1] = l
	end
	return out
end

T.test("each event with more than one handler: the calls, in order, as recorded at R2", function()
	local got = DISPATCH.Trace()
	local path = "tests/golden/dispatch.trace"
	local want = readFile(CQL_ROOT .. "/" .. path)
	if not want then
		T.fail("dispatch trace differs from tests/golden/dispatch.trace: the file is missing "
			.. "(python tools/golden.py --update dispatch)")
	end
	if got ~= want then
		local a, b = lines(want), lines(got)
		local i = 1
		while a[i] == b[i] and (a[i] or b[i]) do
			i = i + 1
		end
		local event = "?"
		for j = math.min(i, #b), 1, -1 do
			if (b[j] or ""):sub(1, 3) == "== " then
				event = b[j]:sub(4)
				break
			end
		end
		T.fail(("dispatch trace differs from tests/golden/dispatch.trace at line %d (in %s)\n want: %s\n got:  %s\n"
			.. "(python tools/golden.py dispatch shows every difference)"):format(i, event, a[i] or "(end)",
			b[i] or "(end)"))
	end
end)
