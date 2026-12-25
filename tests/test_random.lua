-- random: a few short sessions of random steps, weighted toward what users do most and seeded, so every run (on any
-- machine) takes the same steps: clicking list rows, selecting and opening quests, Up and Down, the game's events, any
-- setting changed, combat, Swap's Back, the chain's button, view and a step picked, the game shutting and giving back
-- its map, the settings window, a quest turned in, Reset to defaults; half the sessions start on the quest's page. A Lua
-- error fails the session; after every step a shown window's quest is one in the log, and Blizzard's map is docked
-- only while the window shows (out of combat).
local SEEDS, STEPS = { 1, 2, 3, 4, 5 }, 60

-- Park and Miller's generator: the same numbers everywhere (math.random is the C library's). r(n): 1 to n; r(): 0 to 1.
local function generator(seed)
	local x = seed
	return function(n)
		x = x * 16807 % 2147483647
		return n and x % n + 1 or x / 2147483647
	end
end

-- { { a setting's name, the values it can have } ... }, in the same order everywhere.
local function settings(ns)
	local out = {}
	for field, p in pairs(ns.SETTINGS) do
		local values = p.bool ~= nil and { true, false } or {}
		for v in pairs(p.choices or {}) do
			values[#values + 1] = v
		end
		table.sort(values, p.choices and function(a, b)
			return a < b
		end or function(a, b)
			return a and not b
		end)
		for v = p.min or 1, p.max or 0, p.step or 1 do
			values[#values + 1] = v
		end
		out[#out + 1] = not p.list and { field, values } or nil
	end
	table.sort(out, function(a, b)
		return a[1] < b[1]
	end)
	return out
end
local EVENTS = { "QUEST_LOG_UPDATE", "QUEST_WATCH_LIST_CHANGED", "QUEST_ACCEPTED", "PLAYER_XP_UPDATE",
	"PLAYER_LEVEL_UP", "UPDATE_FACTION", "UI_SCALE_CHANGED", "GET_ITEM_INFO_RECEIVED", "QUEST_DATA_LOAD_RESULT" }

local function session(seed)
	local r = generator(seed)
	T.MockLog()
	T.FakeQuestie()
	local w = T.FakeMap()
	local ns = T.Load({ cdb = { selected = 6184, drawerWant = true } })
	ns.Show()
	w.deliver()
	w.deliver()
	if seed % 2 == 0 then
		ns.OpenSwap() -- half the sessions start on the quest's page (in the list's place, Back to return)
	end
	local F = ns.F
	local ids = {}
	for id in pairs(ns.M.byId) do
		ids[#ids + 1] = id
	end
	table.sort(ids)
	local all, log = settings(ns), {}
	local function say(text)
		log[#log + 1] = text
	end
	local function anyQuest()
		return ids[r(#ids)]
	end
	local function turnIn(id)
		if id and WOW.quests[id] and #ns.M.quests > 3 then
			say("turn in " .. id)
			WOW.RemoveQuest(id)
		end
	end
	-- a quest row in view, clicked
	local function rowClick()
		local shown = {}
		for _, row in ipairs(F.rows) do
			if row:IsVisible() and row.data and row.data.kind == "quest" then
				shown[#shown + 1] = row
			end
		end
		local row = shown[1] and shown[r(#shown)]
		if row then
			say("click " .. row.data.q.id)
			WOW.RunScript(row, "OnClick", "LeftButton")
		end
	end
	-- { weight, step }
	local steps = {
		{ 3, rowClick },
		{ 2, function() local id = anyQuest() say("select " .. id) ns.SelectQuest(id, true) end },
		{ 2, function() local id = anyQuest() say("OpenQuest " .. id) ns.OpenQuest(id) end },
		{ 1, function() say("toggle") ns.Toggle() end },
		{ 1, function() say("Esc") WOW.PressEscape() end },
		{ 1, function() local d = r(2) == 1 and 1 or -1 say("arrow " .. d) ns.MoveSelection(d) end },
		{ 2, function() local e = EVENTS[r(#EVENTS)] say(e) WOW.Fire(e, "player") end },
		{ 4, function()
			local s = all[r(#all)]
			local v = s[2][r(#s[2])]
			say(s[1] .. " " .. tostring(v))
			local set = ns.SETTINGS[s[1]].set
			if set then
				set(v)
			else
				ns.KeepSettings({ [s[1]] = v })
			end
		end },
		{ 1, function() local v = r(2) == 1 and "steps" or "rewards" say("the chain's " .. v) ns.SetChainView(v) end },
		{ 1, function()
			if WOW.lockdown then
				say("combat ends")
				WOW.LeaveCombat()
			else
				say("combat")
				WOW.EnterCombat()
			end
		end },
		{ 4, function() if ns.SwapOpen() then say("Back") ns.SwapBack() end end },
		{ 1, function() if ns.HasChain() then say("chain toggle") ns.SetDrawer(not ns.S.want) end end },
		{ 1, function() say("Auto-open chains") ns.KeepSettings({ autoChain = not ns.Setting("autoChain") }) end },
		{ 1, function()
			local row = F.chainRows[r(4)]
			if row and row:IsVisible() then
				say("step picked")
				row:Click()
			end
		end },
		{ 1, function() if F.stepBack:IsVisible() then say("Back to your step") F.stepBack:Click() end end },
		{ 1, function() if w:IsShown() and not WOW.lockdown then say("the game shuts its map") HideUIPanel(w) end end },
		{ 1, function() say("the game gives the map") w.deliver() end },
		{ 1, function() say("settings") ns.ToggleOptions() end },
		{ 0.5, function() turnIn(ns.S.sel) end },
		{ 0.3, function() turnIn(anyQuest()) end },
		{ 0.2, function() say("Reset to defaults") ns.ResetSettings() end },
	}
	local total = 0
	for _, s in ipairs(steps) do
		total = total + s[1]
	end
	local function pick()
		local x = r() * total
		for _, s in ipairs(steps) do
			x = x - s[1]
			if x <= 0 then
				return s[2]
			end
		end
		return steps[1][2]
	end
	local function fail(n, what, err)
		error(("seed %d, step %d: %s%s (the steps before: %s)"):format(seed, n, what, err and (": " .. tostring(err)) or "",
			table.concat(log, " > ", math.max(1, #log - 5))), 0)
	end
	for n = 1, STEPS do
		local ok, err = pcall(pick())
		if not ok then
			fail(n, "an error", err)
		end
		ok, err = pcall(WOW.Advance, r() < 0.3 and 0.6 or 0.05)
		if not ok then
			fail(n, "an error after it", err)
		end
		if ns.frame:IsShown() and ns.S.sel and not ns.M.byId[ns.S.sel] then
			fail(n, "the window shows quest " .. ns.S.sel .. ", which left the log")
		end
		if ns.MapDock.Docked() and not ns.frame:IsShown() and not WOW.lockdown then
			fail(n, "the map is docked to the shut window")
		end
	end
	if WOW.lockdown then
		WOW.LeaveCombat()
	end
	WOW.Advance(1)
	return #log
end

T.walks = { session = session } -- (tools/walks.py)

for _, seed in ipairs(SEEDS) do
	T.test(("random session %d: %d steps of clicks, keys, events, settings and combat, no error, nothing left astray")
		:format(seed, STEPS), function()
		T.ok(session(seed) > STEPS / 2, "most steps did something")
	end)
end
-- the selection kept after its quest leaves the log
T.catches("S.sel and M.byId[S.sel] then\n\t\treturn", "S.sel then\n\t\treturn", "random session 1")
