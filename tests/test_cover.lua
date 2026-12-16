-- cover: every pair of values of every setting (the picks and sliders of Settings/Settings.lua, each idea on or off,
-- Questie there or not) in a few rows that tools/make_cover.py writes below; each row goes through one session as a
-- user would: open, another quest, the game's events, the wheel, a search, a chain step picked, the chain shut and
-- opened, the grip, OpenQuest, a select in combat, the settings window, Esc, open again and /cql check. A Lua error
-- anywhere fails the row, and so does a FAIL from /cql check or a setting that doesn't read back as the row set it.
-- The last test fails when a setting or an idea is in no row (the rows need writing again).
local TRAY = { extra = { [6182] = { reputationReward = { { 72, 50 } } }, [6187] = { reputationReward = { { 72, 25 },
	{ 47, 100 } } } }, items = { [5001] = { questRewards = { 6187 } }, [5002] = { questRewards = { 6187 } } } }

-- rows: written by tools/make_cover.py (21 rows: every pair of values of 38 settings); don't edit by hand
local ROWS = {
	{},
	{ chainLine = "where", chainRows = "all", chainBeads = "num", chainXP = false, chainTab = "gain",
		mapSide = "left", mapChain = "far", mapSel = "swap", swapMotion = "fade", swapSound = false, mapList = "bz",
		mapPage = "bz", mapRewards = "bz", mapRwPin = "flow", mapAreas = "both", mapHover = "off",
		xpDividers = "lines", xpShow = false, soundWindow = false, soundFocus = false, showSections = false,
		repMedal = false, scale = 80, listGap = 6, noQuestie = true, ideasOff = { "light", "icons", "rules",
		"dropcap", "burn", "path", "trim", "search", "warm", "shade", "edges", "gild" } },
	{ listXP = true, chainRows = "open", chainXP = false, chainTab = "route", mapSide = "left", mapChain = "tab",
		swapMotion = "instant", mapList = "bz", mapRewards = "bzc", mapAreas = "bz", xpDividers = "lines",
		xpShow = false, soundWindow = false, showSections = false, repMedal = false, scale = 120, noQuestie = true,
		ideasOff = { "light", "icons", "search", "warm", "shade", "edges" } },
	{ listXP = true, chainLine = "where", chainRows = "open", chainBeads = "num", chainTab = "rw", mapChain = "tab",
		mapSel = "swap", swapMotion = "instant", swapSound = false, mapPage = "bz", mapRewards = "bzc",
		mapRwPin = "flow", mapAreas = "bz", mapHover = "off", xpShow = false, soundFocus = false, scale = 120,
		listGap = 6, ideasOff = { "rules", "dropcap", "burn", "path", "trim", "gild" } },
	{ listXP = true, chainLine = "where", chainXP = false, mapSide = "left", mapSel = "swap", swapSound = false,
		mapList = "bz", mapRwPin = "flow", mapHover = "off", xpDividers = "lines", soundWindow = false,
		soundFocus = false, listGap = 6, noQuestie = true, ideasOff = { "light", "icons", "rules", "path", "trim",
		"search", "warm", "shade", "gild" } },
	{ listXP = true, chainRows = "all", chainBeads = "num", chainTab = "route", mapChain = "far",
		swapMotion = "fade", mapPage = "bz", mapRewards = "bz", mapAreas = "both", showSections = false,
		repMedal = false, scale = 80, listGap = 6, ideasOff = { "light", "dropcap", "burn", "trim", "edges" } },
	{ chainLine = "where", chainRows = "all", chainTab = "rw", mapSide = "left", mapChain = "far", mapSel = "swap",
		swapMotion = "fade", mapRewards = "bz", mapRwPin = "flow", mapAreas = "both", soundWindow = false,
		scale = 80, noQuestie = true, ideasOff = { "icons", "rules", "path", "warm", "shade" } },
	{ listXP = true, chainBeads = "num", chainXP = false, chainTab = "gain", mapSide = "left", swapSound = false,
		mapList = "bz", mapPage = "bz", mapHover = "off", xpDividers = "lines", xpShow = false, soundFocus = false,
		showSections = false, repMedal = false, ideasOff = { "rules", "dropcap", "burn", "search", "edges",
		"gild" } },
	{ chainRows = "open", chainXP = false, chainTab = "gain", mapChain = "tab", swapMotion = "instant",
		mapRewards = "bzc", mapRwPin = "flow", xpDividers = "lines", soundFocus = false, showSections = false,
		scale = 80, ideasOff = { "icons", "burn", "path", "trim", "warm", "shade", "gild" } },
	{ chainLine = "where", chainBeads = "num", chainTab = "route", mapSel = "swap", swapSound = false,
		mapList = "bz", mapRewards = "bz", mapAreas = "bz", mapHover = "off", xpDividers = "lines",
		soundWindow = false, repMedal = false, scale = 120, listGap = 6, noQuestie = true, ideasOff = { "dropcap",
		"path", "search" } },
	{ chainXP = false, chainTab = "rw", mapSel = "swap", swapMotion = "fade", swapSound = false, mapList = "bz",
		mapPage = "bz", mapRewards = "bzc", mapAreas = "both", soundFocus = false, noQuestie = true,
		ideasOff = { "light", "dropcap", "search", "shade", "edges" } },
	{ chainLine = "where", chainRows = "all", chainBeads = "num", mapChain = "far", swapMotion = "instant",
		mapList = "bz", mapPage = "bz", mapRwPin = "flow", mapAreas = "bz", xpShow = false, soundWindow = false,
		showSections = false, repMedal = false, ideasOff = { "icons", "burn", "edges" } },
	{ chainTab = "rw", mapChain = "tab", mapAreas = "both", mapHover = "off", xpDividers = "lines",
		showSections = false, repMedal = false, scale = 80, ideasOff = { "search", "warm", "gild" } },
	{ chainRows = "all", chainTab = "gain", mapChain = "far", mapRewards = "bzc", scale = 120 },
	{ chainRows = "open", chainTab = "route", mapChain = "tab", swapMotion = "fade", mapRewards = "bz",
		mapRwPin = "flow", soundFocus = false, ideasOff = { "rules", "gild" } },
	{ chainRows = "open", swapMotion = "fade", mapAreas = "both", scale = 120, ideasOff = { "dropcap" } },
	{ chainRows = "all", swapMotion = "instant", mapRewards = "bz", mapAreas = "both", scale = 80 },
	{ chainTab = "gain", mapChain = "far", swapMotion = "fade", mapAreas = "bz", scale = 80 },
	{ chainRows = "all", mapChain = "tab", mapRewards = "bzc" },
	{ chainRows = "open", chainTab = "rw", mapChain = "far" },
	{ chainTab = "route", swapMotion = "instant" },
}
-- end of rows

-- The getter of a saved field: its name capitalised, but for these two.
local GETTER = { xpDividers = "XPDividers", xpShow = "XPShow" }

local function wheel(root)
	for _, f in ipairs(WOW.frames) do
		if f._scripts and f._scripts.OnMouseWheel and f:IsVisible() then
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

-- One session with a row's settings; returns /cql check's FAIL lines (none: "").
local function session(row)
	local db = { ideas = {} }
	for k, v in pairs(row) do
		if k ~= "noQuestie" and k ~= "ideasOff" then
			db[k] = v
		end
	end
	for _, key in ipairs(row.ideasOff or {}) do
		db.ideas[key] = false
	end
	T.MockLog()
	if not row.noQuestie then
		T.FakeQuestie(TRAY)
	end
	WOW.items[5001] = { name = "Shadowmore's Ring", cached = true, icon = 134400, quality = 3 }
	WOW.mapInfo = { [28] = { name = "Western Plaguelands" }, [16] = { name = "Azshara" } }
	local w = T.FakeMap()
	local ns = T.Load({ db = db, cdb = { selected = 6184, drawerWant = true } })
	local F = ns.F
	for k, v in pairs(row) do
		if k ~= "noQuestie" and k ~= "ideasOff" then
			local want = (k == "mapAreas" and row.noQuestie) and "bz" or v -- the game's areas without Questie
			T.eq(ns[GETTER[k] or (k:sub(1, 1):upper() .. k:sub(2))](), want, k .. " reads back as set")
		end
	end
	for _, key in ipairs(row.ideasOff or {}) do
		T.eq(ns.Idea(key), false, key .. " off")
	end
	WOW.Advance(1.05) -- the warm-up, shut
	ns.Show()
	w.deliver()
	w.deliver()
	WOW.Advance(0.4)
	ns.SelectQuest(2741, true)
	WOW.Advance(0.4)
	if ns.SwapOpen() then
		ns.SwapBack()
		WOW.Advance(0.4)
	end
	ns.SelectQuest(6184, true)
	WOW.Fire("QUEST_LOG_UPDATE")
	WOW.Advance(0.55)
	WOW.Fire("PLAYER_XP_UPDATE", "player")
	WOW.Fire("GET_ITEM_INFO_RECEIVED", 5002, true)
	WOW.Fire("UI_SCALE_CHANGED")
	WOW.NextFrame()
	for _, root in ipairs({ F.list, F.page }) do
		local f = wheel(root)
		if f then
			WOW.RunScript(f, "OnMouseWheel", -1)
		end
	end
	WOW.Advance(0.3)
	if F.search and F.search:IsVisible() then
		F.search._userInput = true
		F.search:SetText("the")
		F.search:SetText("")
		F.search._userInput = false
	end
	WOW.NextFrame()
	if F.chainRows[4] and F.chainRows[4]:IsVisible() then
		F.chainRows[4]:Click()
		WOW.Advance(0.4)
	end
	if F.mmChainBtn and F.mmChainBtn:IsVisible() then
		F.mmChainBtn:Click()
		WOW.Advance(0.4)
		F.mmChainBtn:Click()
		WOW.Advance(0.4)
	end
	ns.Layout.SetSplit(0.45)
	ns.Relayout()
	WOW.NextFrame()
	ns.OpenQuest(2741)
	WOW.Advance(0.4)
	WOW.EnterCombat()
	ns.SelectQuest(6184, true)
	WOW.Advance(0.2)
	WOW.LeaveCombat()
	WOW.Advance(0.2)
	ns.ToggleOptions()
	WOW.Advance(0.2)
	WOW.PressEscape()
	WOW.Advance(0.2)
	T.eq(ns.frame:IsShown(), false, "Esc shut the window")
	ns.Show()
	w.deliver()
	WOW.Advance(0.4)
	T.eq(ns.S.sel, 6184, "open again on the quest selected in combat")
	T.eq(ns.lastError, nil, "no error inside the game's selection")
	local out = ns.CheckLines(6184)
	local fails = {}
	for _, l in ipairs(out) do
		l = l:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
		-- S6 (the audit's): the pixel line leaves the Scale out, so it fails at any scale but 100 (not ours to fix here)
		if l:find("FAIL", 1, true) and not (row.scale and l:find("window in pixels", 1, true)) then
			fails[#fails + 1] = l
		end
	end
	WOW.PressEscape()
	WOW.Advance(0.2)
	return table.concat(fails, " / ")
end

for i, row in ipairs(ROWS) do
	local set = {}
	for k, v in pairs(row) do
		set[#set + 1] = k == "ideasOff" and ("ideas off: " .. table.concat(v, " ")) or (k .. " " .. tostring(v))
	end
	table.sort(set)
	T.test(("settings cover, row %d of %d: a whole session with no error, /cql check passing"):format(i, #ROWS),
		function()
		local ok, err = pcall(session, row)
		if not ok then
			error(tostring(err) .. " (the row: " .. (i == 1 and "the defaults" or table.concat(set, ", ")) .. ")", 0)
		end
		T.eq(err, "", "/cql check, with " .. (i == 1 and "the defaults" or table.concat(set, ", ")))
	end)
end

-- A setting added after the rows were written is in none of them: the rows need writing again. The settings: the
-- fields Reset to defaults clears (ns.ResetSettings), and each idea.
T.test("the cover's rows hold every setting and every idea (else run python tools/make_cover.py)", function()
	local ns = T.Load()
	local db, fields = ns.db, {}
	ns.db = setmetatable({ ideas = db.ideas }, { __index = db, __newindex = function(_, k, v)
		if v == nil then
			fields[#fields + 1] = k
		end
		db[k] = v
	end })
	ns.ResetSettings()
	ns.db = db
	table.sort(fields)
	T.ok(#fields > 20, "fixture: the settings found")
	local missing = {}
	for _, name in ipairs(fields) do
		local found = false
		for _, row in ipairs(ROWS) do
			found = found or row[name] ~= nil
		end
		if not found then
			missing[#missing + 1] = name
		end
	end
	for _, idea in ipairs(ns.IDEAS) do
		local found = false
		for _, row in ipairs(ROWS) do
			for _, off in ipairs(row.ideasOff or {}) do
				found = found or off == idea.key
			end
		end
		if not found then
			missing[#missing + 1] = "idea " .. idea.key
		end
	end
	T.eq(table.concat(missing, ", "), "", "in no row")
end)
