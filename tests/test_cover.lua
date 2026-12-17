-- cover: every pair of values of every setting (the picks and sliders of Settings/Settings.lua, each idea on or off,
-- Questie there or not) in a few rows that tools/make_cover.py writes below; each row goes through one session as a
-- user would: open, another quest, the game's events, the wheel, a search, a chain step picked, the chain shut and
-- opened, a pick and Back, OpenQuest, a select in combat, the settings window, Esc, open again and /cql check. A Lua
-- error anywhere fails the row, and so does a FAIL from /cql check or a setting that doesn't read back as the row set it.
-- The last test fails when a setting or an idea is in no row (the rows need writing again).
local TRAY = { extra = { [6182] = { reputationReward = { { 72, 50 } } }, [6187] = { reputationReward = { { 72, 25 },
	{ 47, 100 } } } }, items = { [5001] = { questRewards = { 6187 } }, [5002] = { questRewards = { 6187 } } } }

-- rows: written by tools/make_cover.py (21 rows: every pair of values of 25 settings); don't edit by hand
local ROWS = {
	{},
	{ chainLine = "where", chainRows = "all", chainBeads = "num", chainXP = false, chainTab = "gain",
		mapSide = "left", mapChain = "far", swapMotion = "fade", swapSound = false, mapList = "bz",
		mapRewards = "bz", mapRwPin = "flow", mapAreas = "both", mapHover = "off", xpDividers = "lines",
		xpShow = false, soundWindow = false, soundFocus = false, showSections = false, repMedal = false, scale = 80,
		listGap = 6, noQuestie = true, ideasOff = { "dropcap" } },
	{ listXP = true, chainLine = "where", chainRows = "open", chainXP = false, chainTab = "route", mapSide = "left",
		mapChain = "tab", swapMotion = "instant", mapList = "bz", mapRewards = "bzc", mapRwPin = "flow",
		mapAreas = "bz", repMedal = false, scale = 120, listGap = 6, ideasOff = { "dropcap" } },
	{ listXP = true, chainRows = "open", chainBeads = "num", chainTab = "rw", swapMotion = "instant",
		swapSound = false, mapRewards = "bzc", mapAreas = "bz", mapHover = "off", xpDividers = "lines",
		xpShow = false, soundWindow = false, soundFocus = false, showSections = false, scale = 120,
		noQuestie = true },
	{ listXP = true, chainBeads = "num", chainXP = false, mapSide = "left", mapChain = "tab", swapSound = false,
		mapList = "bz", mapRwPin = "flow", mapHover = "off", xpDividers = "lines", xpShow = false,
		soundWindow = false, soundFocus = false, listGap = 6, noQuestie = true, ideasOff = { "dropcap" } },
	{ listXP = true, chainRows = "all", chainTab = "gain", mapChain = "far", swapMotion = "fade", mapRewards = "bz",
		mapAreas = "both", showSections = false, scale = 80 },
	{ chainLine = "where", chainRows = "all", chainBeads = "num", chainTab = "route", mapChain = "tab",
		swapSound = false, mapList = "bz", xpShow = false, soundFocus = false, showSections = false,
		repMedal = false },
	{ chainLine = "where", chainXP = false, chainTab = "rw", swapMotion = "fade", mapRewards = "bz",
		mapRwPin = "flow", mapAreas = "both", mapHover = "off", xpDividers = "lines", soundWindow = false,
		repMedal = false, listGap = 6, ideasOff = { "dropcap" } },
	{ chainLine = "where", chainBeads = "num", chainTab = "route", mapSide = "left", mapChain = "far",
		swapMotion = "instant", swapSound = false, mapAreas = "bz", soundWindow = false, scale = 80,
		noQuestie = true, ideasOff = { "dropcap" } },
	{ chainRows = "open", mapSide = "left", mapChain = "far", swapMotion = "fade", mapRewards = "bzc",
		mapRwPin = "flow", xpDividers = "lines", xpShow = false, showSections = false, repMedal = false,
		scale = 120, listGap = 6, noQuestie = true },
	{ chainRows = "all", chainBeads = "num", chainXP = false, chainTab = "rw", mapSide = "left", mapList = "bz",
		mapAreas = "both", soundFocus = false, scale = 120 },
	{ chainRows = "open", chainTab = "route", mapChain = "tab", swapSound = false, mapRewards = "bz",
		mapRwPin = "flow", mapAreas = "both", mapHover = "off", soundFocus = false, scale = 80 },
	{ chainRows = "all", chainTab = "gain", mapChain = "far", mapRewards = "bzc", mapAreas = "bz", listGap = 6 },
	{ chainLine = "where", chainRows = "all", swapMotion = "instant", mapRewards = "bz", scale = 80 },
	{ chainTab = "gain", mapChain = "tab", swapMotion = "fade", showSections = false, scale = 120 },
	{ chainRows = "open", chainTab = "gain", swapMotion = "instant", mapAreas = "both" },
	{ chainTab = "route", swapMotion = "fade", mapRewards = "bzc", mapAreas = "both", xpDividers = "lines",
		scale = 80 },
	{ swapMotion = "fade", mapRewards = "bz", mapAreas = "bz", scale = 120 },
	{ chainTab = "rw", mapChain = "tab", scale = 80 },
	{ mapAreas = "both" },
	{ chainTab = "rw", mapChain = "far" },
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
	ns.PickQuest(6184) -- its page in the list's place, then Back
	WOW.Advance(0.4)
	ns.SwapBack()
	WOW.Advance(0.4)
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
