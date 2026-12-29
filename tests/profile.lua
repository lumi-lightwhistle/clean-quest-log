-- The profiler's sessions (tools/profile.py runs them): a player's actions on the offline stub, then some with Blizzard's
-- map docked (PROF_MAP), each measured apart.
-- Modes (PROF_MODE): "count" (widget and API calls made by add-on code, and which of them nobody sees), "time" (clock and
-- garbage, no wrappers) or "sample" (instruction-count sampling: self and inclusive samples and allocation per add-on
-- function). Not shipped.
PROF = { on = false, calls = {}, api = {}, dark = {}, results = {}, self = {}, incl = {}, alloc = {}, files = {}, owner = {} }
local P = PROF
local MODE = PROF_MODE or "time"
local BIG = PROF_BIG or 0 -- extra synthetic quests on top of the mock's log

----------------------------------------
-- Widget method counting: every method looked up through the stub's frame metatable is wrapped once
----------------------------------------
local mt = getmetatable(UIParent)
local LOOKUP = getmetatable(mt.__index) -- (a table as the game's, its look-up in its own: tests/wow.lua)
local origIndex = LOOKUP.__index
local INSTALL = MODE == "count"
local gi = debug.getinfo
local SITES = PROF_SITES -- set: each call is also counted under the add-on function that made it (P.sites)
local ROOT = CQL_ROOT .. "/"
local function fromAddOn(widget)
	local i = gi(3, "S")
	local s = i and i.source or ""
	if s:find("/tests/", 1, true) or s:find("profile.lua", 1, true) then
		return false
	end
	if widget and SITES and P.sites then
		local k = (s:sub(2, #ROOT + 1) == ROOT and s:sub(#ROOT + 2) or s:sub(2)) .. ":" .. (i.linedefined or 0)
		P.sites[k] = (P.sites[k] or 0) + 1
		return k
	end
	return true
end
local isVisible = origIndex(UIParent, "IsVisible")
local wrapped = {}
if INSTALL then LOOKUP.__index = function(self, key)
	local v = origIndex(self, key)
	if type(v) == "function" then
		local w = wrapped[key]
		if not w then
			local f, asks = v, key:find("^Get") or key:find("^Is")
			w = function(o, ...)
				local by = P.on and fromAddOn(true)
				if by then
					local c = P.calls
					c[key] = (c[key] or 0) + 1
					if not asks and not isVisible(o) then
						P.dark[#P.dark + 1] = { o, by }
					end
				end
				return f(o, ...)
			end
			wrapped[key] = w
		end
		return w
	end
	return v
end end

-- Global API counting
local function wrapFn(name, f)
	return function(...)
		if P.on and fromAddOn() then
			local c = P.api
			c[name] = (c[name] or 0) + 1
		end
		return f(...)
	end
end
local function wrapTable(t, prefix)
	for k, v in pairs(t) do
		if type(v) == "function" then
			t[k] = wrapFn(prefix .. k, v)
		end
	end
end
if INSTALL then for _, name in ipairs({ "C_QuestLog", "C_Map", "C_Item", "C_Timer", "C_Texture", "C_Reputation",
	"C_CurrencyInfo", "C_AddOns", "C_TooltipInfo", "C_PartyInfo", "QuestUtil" }) do
	if type(rawget(_G, name)) == "table" then
		wrapTable(_G[name], name .. ".")
	end
end
local globalsToWrap = {}
for k, v in pairs(_G) do
	if type(v) == "function" and type(k) == "string" and (k:match("^Get") or k:match("^Unit") or k:match("^Is")
		or k:match("^Have") or k == "CreateFrame" or k:match("^Set") or k:match("^Clear") or k == "PlaySound"
		or k == "hooksecurefunc" or k == "InCombatLockdown" or k == "debugprofilestop") then
		globalsToWrap[#globalsToWrap + 1] = k
	end
end
for _, k in ipairs(globalsToWrap) do
	_G[k] = wrapFn(k, _G[k])
end end

----------------------------------------
-- The stub's C_QuestLog.GetInfo rebuilds the whole entry list on every call (O(n^2) garbage the real client doesn't
-- make). Memoise the list per clock tick and hand out one fresh table per call, as the client does. These three
-- replace functions wrapped above, so they are wrapped again to be counted.
----------------------------------------
do
	local cacheAt, cacheList
	local function list()
		if cacheAt ~= WOW.now or not cacheList or P.logDirty then
			cacheAt, cacheList, P.logDirty = WOW.now, WOW.Entries(), false
		end
		return cacheList
	end
	local origNum = C_QuestLog.GetNumQuestLogEntries
	C_QuestLog.GetInfo = function(i)
		local e = list()[i]
		if not e then
			return nil
		end
		local o = {}
		for k, v in pairs(e) do
			o[k] = v
		end
		return o
	end
	C_QuestLog.GetNumQuestLogEntries = function()
		local n = 0
		for _, e in ipairs(WOW.log) do
			if e.quest and WOW.quests[e.quest] then
				n = n + 1
			end
		end
		return #list(), n
	end
	C_QuestLog.GetLogIndexForQuestID = function(id)
		for i, e in ipairs(list()) do
			if e.questID == id then
				return i
			end
		end
	end
	if INSTALL then
		for _, k in ipairs({ "GetInfo", "GetNumQuestLogEntries", "GetLogIndexForQuestID" }) do
			C_QuestLog[k] = wrapFn("C_QuestLog." .. k, C_QuestLog[k])
		end
	end
end

----------------------------------------
-- Sampling hook
----------------------------------------
local getinfo, gcount = debug.getinfo, collectgarbage
local function addOnFile(src)
	return src and (src:find("/Core/", 1, true) or src:find("/UI/", 1, true) or src:find("/Data/", 1, true)
		or src:find("/App/", 1, true) or src:find("/Settings/", 1, true))
end
local function short(src)
	return (src:gsub("^.*/Clean Quest Log/", ""))
end
local lastKB
local seen = {}
local function hook()
	local kb = gcount("count")
	local info = getinfo(2, "S")
	if info and P.on then
		local src = info.short_src or "?"
		local key = src .. ":" .. (info.linedefined or 0)
		P.self[key] = (P.self[key] or 0) + 1
		P.pself[key] = (P.pself[key] or 0) + 1
		P.files[src] = (P.files[src] or 0) + 1
		if lastKB and kb > lastKB then
			P.alloc[key] = (P.alloc[key] or 0) + (kb - lastKB)
			P.palloc[key] = (P.palloc[key] or 0) + (kb - lastKB)
		end
		-- inclusive: each distinct add-on function on the stack once; owner: the first add-on frame from the top
		for k in pairs(seen) do
			seen[k] = nil
		end
		local owner
		for level = 2, 60 do
			local fi = getinfo(level, "S")
			if not fi then
				break
			end
			local s = fi.short_src
			if addOnFile(s) then
				local fk = s .. ":" .. (fi.linedefined or 0)
				if not owner then
					owner = fk
				end
				if not seen[fk] then
					seen[fk] = true
					P.incl[fk] = (P.incl[fk] or 0) + 1
					P.pincl[fk] = (P.pincl[fk] or 0) + 1
				end
			end
		end
		if owner and not addOnFile(src) then
			P.owner[owner] = (P.owner[owner] or 0) + 1 -- stub (API) work caused by this add-on function
		end
	end
	lastKB = gcount("count")
end

----------------------------------------
-- Measuring an action
----------------------------------------
local function copy(t)
	local o = {}
	for k, v in pairs(t) do
		o[k] = v
	end
	return o
end

local function frameCount()
	return #WOW.frames
end

-- The part that keeps a widget off the screen: the highest of its parents that is hidden, by its key in ns.F. Nil for one hidden by
-- itself in a part that shows (a row's icon put away): that is how it shows nothing there.
local function hiddenPart(o)
	local part
	local p = o._parent
	while p do
		part = p._shown == false and p or part
		p = p._parent
	end
	if not part then
		return nil
	end
	for k, f in pairs(P.ns and P.ns.F or {}) do
		if f == part then
			return "F." .. k
		end
	end
	return part == (P.ns and P.ns.frame) and "the window" or "a part without a key"
end

-- The last action's calls on what nobody saw: hidden when it was drawn, and still once all is at rest. To count at the next action's
-- start. A login builds the whole window ahead: not counted there.
local function seeLast()
	local r = P.results[#P.results]
	if r and MODE == "count" and r.group ~= "boot" and not r.unseen then
		r.unseen, r.unseenSites = 0, SITES and {} or nil
		for _, d in ipairs(P.dark) do
			local part = not isVisible(d[1]) and hiddenPart(d[1])
			if part then
				r.unseen = r.unseen + 1
				if SITES then
					local k = part .. ", " .. d[2]
					r.unseenSites[k] = (r.unseenSites[k] or 0) + 1
				end
			end
		end
	end
end

function P.measure(name, fn, opts)
	opts = opts or {}
	if opts.settle ~= false and P.settled then
		P.on = false
		WOW.Advance(1.1)
	end
	seeLast()
	P.settled = true
	P.calls, P.api, P.sites, P.dark = {}, {}, {}, {}
	P.pself, P.pincl, P.palloc = {}, {}, {}
	if T.reads then
		T.reads.public, T.reads.internal = 0, 0
	end
	local frames0 = frameCount()
	collectgarbage("collect")
	collectgarbage("stop")
	local kb0 = collectgarbage("count")
	P.on = true
	local t0 = hrclock and hrclock() or os.clock()
	if MODE == "sample" then
		lastKB = nil
		debug.sethook(hook, "", 97)
	end
	local ok, err = pcall(fn)
	if MODE == "sample" then
		debug.sethook()
	end
	local t1 = hrclock and hrclock() or os.clock()
	P.on = false
	local kb1 = collectgarbage("count")
	collectgarbage("restart")
	local r = { pself = P.pself, pincl = P.pincl, palloc = P.palloc, name = name, ok = ok, err = (not ok) and tostring(err) or nil, ms = (t1 - t0) * 1000,
		kb = kb1 - kb0, calls = copy(P.calls), api = copy(P.api), sites = SITES and copy(P.sites) or nil, newObjects = frameCount() - frames0,
		questie = T.reads and (T.reads.public + T.reads.internal) or 0, group = opts.group }
	P.results[#P.results + 1] = r
	return r
end

----------------------------------------
-- The session: a player logs in, the window opens, they use it
----------------------------------------
local function item(id, name)
	WOW.items[id] = { name = name, cached = true, icon = 134400, quality = 3 }
end

-- What the warm-up shows a tooltip on ahead (App/Ahead.lua).
local function starters()
	for _, id in ipairs({ 36, 2092, 35, 2361 }) do
		item(id, "Starter weapon")
	end
end

local TRAY = { extra = { [6182] = { reputationReward = { { 72, 50 } } }, [6187] = { reputationReward = { { 72, 25 },
	{ 47, 100 } } } }, items = { [5001] = { questRewards = { 6187 } }, [5002] = { questRewards = { 6187 } } } }

local function findWheel(root)
	for _, f in ipairs(WOW.frames) do
		if f._scripts and f._scripts.OnMouseWheel then
			local p = f
			while p do
				if p == root then
					return f
				end
				p = p._parent
			end
		end
	end
end

function P.session()
	WOW.now = 1000
	local D = T.MockLog()
	if BIG > 0 then
		-- a fuller log: copies of the mock's quests under new IDs and zones (no Questie chain data for them)
		local spec = {}
		for _, e in ipairs(WOW.log) do
			spec[#spec + 1] = e
		end
		local base = {}
		for id, q in pairs(WOW.quests) do
			base[#base + 1] = { id = id, q = q }
		end
		table.sort(base, function(a, b)
			return a.id < b.id
		end)
		local n = 0
		local zi = 0
		while n < BIG do
			zi = zi + 1
			WOW.log[#WOW.log + 1] = { header = "Extra Zone " .. zi, collapsed = false }
			for _, b in ipairs(base) do
				if n >= BIG then
					break
				end
				n = n + 1
				local id = 900000 + n
				local q = {}
				for k, v in pairs(b.q) do
					q[k] = v
				end
				q.title = (q.title or "Quest") .. " " .. n
				WOW.quests[id] = q
				WOW.log[#WOW.log + 1] = { quest = id }
			end
		end
		WOW.maxQuests = 60
	end
	P.questCount = 0
	for _, e in ipairs(WOW.log) do
		if e.quest then
			P.questCount = P.questCount + 1
		end
	end
	T.FakeQuestie(TRAY)
	item(5001, "Shadowmore's Ring")
	starters()
	WOW.mapInfo = { [28] = { name = "Western Plaguelands" }, [16] = { name = "Azshara" } }

	local ns
	P.measure("Login: load files + build every frame", function()
		ns = T.Load({ cdb = { selected = 6184, drawerWant = true } })
	end, { group = "boot" })
	P.ns = ns
	local F = ns.F
	P.measure("Warm-up after login (pre-draws the closed window)", function()
		WOW.Advance(1.8) -- to its end
	end, { group = "boot", settle = false })
	P.measure("Idle 1 s, window closed", function()
		WOW.Advance(1)
	end, { group = "idle" })
	P.measure("QUEST_LOG_UPDATE, window closed", function()
		WOW.Fire("QUEST_LOG_UPDATE")
		WOW.NextFrame()
	end, { group = "events-closed" })
	P.measure("PLAYER_XP_UPDATE, window closed", function()
		WOW.Fire("PLAYER_XP_UPDATE", "player")
		WOW.NextFrame()
	end, { group = "events-closed" })
	P.measure("GET_ITEM_INFO_RECEIVED, window closed", function()
		WOW.Fire("GET_ITEM_INFO_RECEIVED", 5002, true)
		WOW.NextFrame()
	end, { group = "events-closed" })
	P.measure("BAG_UPDATE_DELAYED, window closed", function()
		WOW.Fire("BAG_UPDATE_DELAYED")
		WOW.NextFrame()
	end, { group = "events-closed" })
	P.measure("Open the window (L), first time", function()
		ns.Show()
		WOW.NextFrame()
	end, { group = "open" })
	P.measure("Idle 1 s, window open (ticker, watchdog, OnUpdates)", function()
		WOW.Advance(1)
	end, { group = "idle" })
	P.measure("Idle 1 s, window open (again)", function()
		WOW.Advance(1)
	end, { group = "idle" })
	P.measure("One frame, window open and idle (OnUpdate pass)", function()
		WOW.NextFrame()
	end, { group = "idle" })
	P.measure("Close the window", function()
		ns.Hide()
		WOW.NextFrame()
	end, { group = "open" })
	P.measure("Open the window again", function()
		ns.Show()
		WOW.NextFrame()
	end, { group = "open" })
	P.measure("Select another quest (click its row)", function()
		ns.SelectQuest(2741, true)
		WOW.NextFrame()
	end, { group = "use" })
	P.measure("Select back (chain quest, drawer content)", function()
		ns.SelectQuest(6184, true)
		WOW.NextFrame()
	end, { group = "use" })
	P.measure("QUEST_LOG_UPDATE, window open (+ the 0.5 s second rebuild)", function()
		WOW.Fire("QUEST_LOG_UPDATE")
		WOW.Advance(0.55)
	end, { group = "events-open" })
	P.measure("10 x QUEST_LOG_UPDATE in one frame, window open (+0.55 s)", function()
		for _ = 1, 10 do
			WOW.Fire("QUEST_LOG_UPDATE")
		end
		WOW.Advance(0.55)
	end, { group = "events-open" })
	P.measure("Idle 0.55 s, window open (baseline for the two above)", function()
		WOW.Advance(0.55)
	end, { group = "idle" })
	P.measure("PLAYER_XP_UPDATE, window open", function()
		WOW.Fire("PLAYER_XP_UPDATE", "player")
		WOW.NextFrame()
	end, { group = "events-open" })
	P.measure("UNIT_QUEST_LOG_CHANGED player, window open", function()
		WOW.Fire("UNIT_QUEST_LOG_CHANGED", "player")
		WOW.NextFrame()
	end, { group = "events-open" })
	P.measure("GET_ITEM_INFO_RECEIVED, window open", function()
		WOW.Fire("GET_ITEM_INFO_RECEIVED", 5002, true)
		WOW.NextFrame()
	end, { group = "events-open" })
	P.measure("QUEST_WATCH_LIST_CHANGED, window open", function()
		WOW.Fire("QUEST_WATCH_LIST_CHANGED")
		WOW.NextFrame()
	end, { group = "events-open" })
	local wheel = findWheel(F.list)
	P.measure("Wheel one notch on the list (+0.25 s glide)", function()
		if wheel then
			WOW.RunScript(wheel, "OnMouseWheel", -1)
		end
		WOW.Advance(0.25)
	end, { group = "use" })
	local pwheel = findWheel(F.page)
	P.measure("Wheel one notch on the page (+0.25 s glide)", function()
		if pwheel then
			WOW.RunScript(pwheel, "OnMouseWheel", -1)
		end
		WOW.Advance(0.25)
	end, { group = "use" })
	P.measure("Search: type 'the' (3 keystrokes)", function()
		F.search._userInput = true
		F.search:SetText("t")
		F.search:SetText("th")
		F.search:SetText("the")
		F.search._userInput = false
		WOW.NextFrame()
	end, { group = "use" })
	P.measure("Search: clear", function()
		F.search._userInput = true
		F.search:SetText("")
		F.search._userInput = false
		WOW.NextFrame()
	end, { group = "use" })
	P.measure("Pick a chain step (row 4) + 1 s glide/fade", function()
		if F.chainRows and F.chainRows[4] then
			F.chainRows[4]:Click()
		end
		WOW.Advance(1)
	end, { group = "use" })
	P.measure("Chain: shut it (the page's line, the menu)", function()
		ns.SetDrawer(false)
		WOW.Advance(0.5)
	end, { group = "use" })
	P.measure("Chain: open it (the page's line, the menu)", function()
		ns.SetDrawer(true)
		WOW.Advance(0.5)
	end, { group = "use" })
	P.measure("Relayout once (the panel re-placed, as Swap's open and Back)", function()
		ns.Relayout()
		ns.Redraw()
	end, { group = "use" })
	P.measure("Relayout 10 times (10 frames)", function()
		for _ = 1, 10 do
			ns.Relayout()
			ns.Redraw()
			WOW.NextFrame()
		end
	end, { group = "use" })
	P.measure("Hover the XP bar 1 s", function()
		local hit
		for _, f in ipairs(WOW.frames) do
			local fn = f._scripts and f._scripts.OnEnter
			if fn then
				local i = debug.getinfo(fn, "S")
				if i.short_src:find("XPTips") or i.short_src:find("XPBar") then
					hit = f
					break
				end
			end
		end
		if hit then
			WOW.cursorX = (hit:GetLeft() + 20) * hit:GetEffectiveScale()
			WOW.RunScript(hit, "OnEnter")
			WOW.Advance(1)
			WOW.RunScript(hit, "OnLeave")
		else
			error("no XP hover frame found")
		end
	end, { group = "use" })
	P.measure("GET_ITEM_INFO_RECEIVED, an item no quest shows, window open", function()
		WOW.Fire("GET_ITEM_INFO_RECEIVED", 99901, true)
		WOW.NextFrame()
	end, { group = "events-open" })
	for _, name in ipairs({ "Open the settings window, first time", "Close the settings window",
		"Open the settings window again" }) do
		P.measure(name, function()
			ns.ToggleOptions()
			WOW.NextFrame()
		end, { group = "settings" })
	end
	local nav, quest = ns.F.options.nav, nil -- a page is built on its first visit (SP6)
	for i, page in ipairs(ns.OPTION_PAGES) do
		quest = page.name == "Background" and i or quest
	end
	P.measure("Settings: Background, first visit", function()
		nav[quest]:Click()
		WOW.NextFrame()
	end, { group = "settings" })
	nav[1]:Click()
	P.measure("Settings: Background again", function()
		nav[quest]:Click()
		WOW.NextFrame()
	end, { group = "settings" })
	P.measure("Close the settings window again", function()
		ns.ToggleOptions()
		WOW.NextFrame()
	end, { group = "settings" })
	ns.ToggleOptions() -- the chain's second lines tried on its page (ChainBlend.lua): the first frame, then two on the way
	for i, page in ipairs(ns.OPTION_PAGES) do
		if page.name == "Quest chain" then
			nav[i]:Click()
		end
	end
	local tried = { autoChain = true, chainRows = "all" }
	for _, frames in ipairs({ false, 0, 2 }) do -- (once unmeasured: what goes over keeps its pieces)
		WOW.Advance(1)
		local function try()
			ns.TrySettings(tried)
			for _ = 1, frames or 0 do
				WOW.Advance(0.016)
			end
		end
		if frames then
			P.measure("Settings: the chain's second lines tried, " .. frames .. " frames on", try, { group = "settings" })
		else
			try()
		end
		WOW.Advance(1)
		ns.TrySettings({ autoChain = true })
	end
	WOW.Advance(1)
	ns.ToggleOptions()
	WOW.Advance(1)
	P.measure("Close the window (end)", function()
		ns.Hide()
		WOW.NextFrame()
	end, { group = "open" })
	P.measure("OpenQuest from the closed window (another quest)", function()
		CleanQuestLog.OpenQuest(2741)
		WOW.NextFrame()
	end, { group = "open" })
	P.measure("Close the window (after OpenQuest)", function()
		ns.Hide()
		WOW.NextFrame()
	end, { group = "open" })
	P.frames = #WOW.frames
	-- the event surface: every event any add-on frame registered
	local evs = {}
	for _, f in ipairs(WOW.frames) do
		for ev in pairs(f._events or {}) do
			evs[ev] = (evs[ev] or 0) + 1
		end
	end
	P.events = evs
	-- objects by kind
	local kinds = {}
	for _, f in ipairs(WOW.frames) do
		kinds[f._kind] = (kinds[f._kind] or 0) + 1
	end
	P.kinds = kinds
end

----------------------------------------
-- The docked-map session (PROF_MAP, its own Lua state): Map mode with Blizzard's map docked, on the WorldMapFrame
-- stand-in (T.FakeMap, made before login as in the game). Our side only: the game's own map work isn't in the stub.
----------------------------------------
function P.mapSession()
	WOW.now = 1000
	T.MockLog()
	T.FakeQuestie(TRAY)
	item(5001, "Shadowmore's Ring")
	starters()
	WOW.mapInfo = { [28] = { name = "Western Plaguelands" }, [16] = { name = "Azshara" } }
	local w = T.FakeMap()
	if INSTALL then -- the stand-in replaces a function wrapped at load
		C_Map.OpenWorldMap = wrapFn("C_Map.OpenWorldMap", C_Map.OpenWorldMap)
	end
	-- a tracker's click (Clean Quest Tracker, Questie, Blizzard's own): the game opens its map with its quest panel at the
	-- quest, then our hook takes the click (App/Redirect.lua)
	function QuestMapFrame_OpenToQuestDetails(id)
		C_QuestLog.SetSelectedQuest(id)
		SetCVar("questLogOpen", "1")
		C_Map.OpenWorldMap()
		w.deliver()
	end
	local ns
	local function opens()
		ns.Show()
		WOW.NextFrame()
		w.deliver() -- the open
		w.deliver() -- the map set afresh for the docked size (another map, then the quest's)
	end
	P.measure("Map: login", function()
		ns = T.Load({ cdb = { selected = 6184, drawerWant = true } })
	end, { group = "boot" })
	P.ns = ns
	P.measure("Map: warm-up after login", function()
		WOW.Advance(1.8) -- to its end
	end, { group = "boot", settle = false })
	P.measure("Map: open the window (the map docks: 2 deliveries)", opens, { group = "map" })
	P.measure("Map: idle 1 s, map docked", function()
		WOW.Advance(1)
	end, { group = "map" })
	P.measure("Map: select another quest (the map follows)", function()
		ns.SelectQuest(2741, true)
		WOW.NextFrame()
		w.deliver()
	end, { group = "map" })
	P.measure("Map: relayout once (the panel re-placed, as Swap's open and Back)", function()
		ns.Relayout()
		ns.Redraw()
		WOW.NextFrame()
	end, { group = "map" })
	P.measure("Map: close the window", function()
		ns.Hide()
		WOW.NextFrame()
	end, { group = "map" })
	P.measure("Map: open again (the map docks again)", opens, { group = "map" })
	ns.Hide()
	WOW.NextFrame()
	P.measure("Map: a tracker's click on another quest, the window shut", function()
		QuestMapFrame_OpenToQuestDetails(6184)
		WOW.NextFrame()
		w.deliver()
	end, { group = "map" })
	assert(ns.frame:IsShown() and ns.MapDock.Docked() and ns.S.sel == 6184, "the tracker's click: open at the quest, docked")
end

----------------------------------------
-- JSON out
----------------------------------------
local function json(v)
	local t = type(v)
	if t == "table" then
		local isArr = #v > 0 or next(v) == nil
		local out = {}
		if isArr and next(v) ~= nil then
			for i = 1, #v do
				out[#out + 1] = json(v[i])
			end
			return "[" .. table.concat(out, ",") .. "]"
		end
		for k, x in pairs(v) do
			out[#out + 1] = string.format("%q", tostring(k)) .. ":" .. json(x)
		end
		return "{" .. table.concat(out, ",") .. "}"
	elseif t == "string" then
		return string.format("%q", v):gsub("\\\n", "\\n")
	elseif t == "number" then
		if v ~= v or v == math.huge or v == -math.huge then
			return "0"
		end
		return string.format("%.6g", v)
	elseif t == "boolean" then
		return tostring(v)
	end
	return "null"
end

function P.run()
	if PROF_MAP then
		P.mapSession()
	else
		P.session()
	end
	WOW.Advance(1.1)
	seeLast()
	local out = { mode = MODE, results = P.results, questCount = P.questCount, frames = P.frames, events = P.events,
		kinds = P.kinds }
	if MODE == "sample" then
		out.self, out.incl, out.alloc, out.files, out.owner = P.self, P.incl, P.alloc, P.files, P.owner
	end
	return json(out)
end
