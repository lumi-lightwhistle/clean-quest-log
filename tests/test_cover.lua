-- cover: every pair of values of every setting (the picks and sliders of Settings/Settings.lua, each idea on or off,
-- Questie there or not) in a few rows that tools/make_cover.py writes below; each row goes through one session as a
-- user would: open, another quest, the game's events, the wheel, a search, a chain step picked, the chain shut and
-- opened, a pick and Back, OpenQuest, a select in combat, the settings window, Esc, open again and /cql check. A Lua
-- error anywhere fails the row, and so does a FAIL from /cql check or a setting that doesn't read back as the row set it.
-- The last test fails when a setting or an idea is in no row (the rows need writing again).
local TRAY = { extra = { [6182] = { reputationReward = { { 72, 50 } } }, [6187] = { reputationReward = { { 72, 25 },
	{ 47, 100 } } } }, items = { [5001] = { questRewards = { 6187 } }, [5002] = { questRewards = { 6187 } } } }

-- rows: written by tools/make_cover.py (20 rows: every pair of values of 25 settings); don't edit by hand
local ROWS = {
	{},
	{ chainRows = "all", chainBeads = "num", chainXP = false, chainTab = "gain", mapSide = "left", mapChain = "far",
		swapMotion = "fade", swapSound = false, mapAreas = "both", mapHover = "off", xpDividers = "lines",
		xpShow = false, soundWindow = false, soundFocus = false, showSections = false, repMedal = true,
		autoChain = true, dimOthers = false, zoneFirst = true, zoneHold = true, scale = 80, listGap = 6,
		noQuestie = true, ideasOff = { "dropcap" } },
	{ chainLine = "where", chainRows = "open", chainBeads = "num", chainXP = false, chainTab = "route",
		mapChain = "tab", swapMotion = "instant", swapSound = false, mapAreas = "bz", xpDividers = "lines",
		xpShow = false, soundWindow = false, soundFocus = false, zoneFirst = true, scale = 120, listGap = 6 },
	{ chainLine = "where", chainTab = "rw", mapSide = "left", mapChain = "tab", swapMotion = "instant",
		mapAreas = "bz", mapHover = "off", showSections = false, repMedal = true, autoChain = true,
		dimOthers = false, zoneHold = true, scale = 120, noQuestie = true, ideasOff = { "dropcap" } },
	{ chainLine = "where", chainRows = "all", chainBeads = "num", chainTab = "gain", mapChain = "far",
		swapMotion = "fade", mapAreas = "both", soundWindow = false, showSections = false, autoChain = true,
		scale = 80 },
	{ chainLine = "where", chainRows = "open", chainXP = false, mapSide = "left", swapSound = false,
		mapHover = "off", xpDividers = "lines", soundFocus = false, repMedal = true, autoChain = true,
		dimOthers = false, zoneFirst = true, zoneHold = true, listGap = 6, noQuestie = true,
		ideasOff = { "dropcap" } },
	{ chainRows = "open", chainTab = "route", mapSide = "left", mapChain = "far", swapMotion = "fade",
		mapAreas = "both", mapHover = "off", xpDividers = "lines", xpShow = false, showSections = false,
		dimOthers = false, zoneFirst = true, ideasOff = { "dropcap" } },
	{ chainBeads = "num", chainXP = false, chainTab = "rw", xpShow = false, soundWindow = false, soundFocus = false,
		showSections = false, repMedal = true, zoneHold = true, scale = 80, listGap = 6, noQuestie = true },
	{ chainRows = "all", chainXP = false, chainTab = "route", mapSide = "left", mapChain = "tab",
		swapMotion = "fade", swapSound = false, mapHover = "off", repMedal = true, zoneHold = true, scale = 80 },
	{ chainTab = "rw", mapChain = "far", swapMotion = "instant", swapSound = false, mapAreas = "both",
		xpDividers = "lines", soundWindow = false, dimOthers = false, zoneFirst = true, listGap = 6,
		noQuestie = true, ideasOff = { "dropcap" } },
	{ chainRows = "all", chainTab = "gain", mapAreas = "bz", mapHover = "off", xpDividers = "lines",
		soundFocus = false, zoneHold = true, scale = 120, ideasOff = { "dropcap" } },
	{ chainRows = "all", chainBeads = "num", mapSide = "left", mapChain = "far", swapMotion = "fade",
		mapAreas = "bz", xpShow = false, showSections = false, dimOthers = false, zoneFirst = true },
	{ chainRows = "open", mapChain = "tab", mapAreas = "both", soundWindow = false, repMedal = true, scale = 80 },
	{ chainTab = "route", swapMotion = "fade", mapAreas = "both", autoChain = true, scale = 120, noQuestie = true },
	{ chainTab = "gain", mapChain = "tab", swapMotion = "instant" },
	{ chainRows = "all", mapChain = "far", swapMotion = "instant", scale = 120 },
	{ chainRows = "all", chainTab = "rw", swapMotion = "instant", mapAreas = "bz", scale = 80 },
	{ chainRows = "open", chainTab = "gain", mapChain = "far" },
	{ chainRows = "open", chainTab = "rw", swapMotion = "fade" },
	{ chainTab = "route" },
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
	if ns.HasChain() then
		ns.HideChain()
		WOW.Advance(0.4)
		ns.ShowChain()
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
	local out, count = ns.CheckLines(6184)
	local fails = {}
	for _, l in ipairs(out) do
		l = l:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
		if l:find("FAIL", 1, true) then -- every FAIL, at every Scale: the pixel line allows for it (App/Check.lua)
			fails[#fails + 1] = l
		end
	end
	WOW.PressEscape()
	WOW.Advance(0.2)
	return table.concat(fails, " / "), count
end

for i, row in ipairs(ROWS) do
	local set = {}
	for k, v in pairs(row) do
		set[#set + 1] = k == "ideasOff" and ("ideas off: " .. table.concat(v, " ")) or (k .. " " .. tostring(v))
	end
	table.sort(set)
	T.test(("settings cover, row %d of %d: a whole session with no error, /cql check passing"):format(i, #ROWS),
		function()
		local ok, err, count = pcall(session, row)
		if not ok then
			error(tostring(err) .. " (the row: " .. (i == 1 and "the defaults" or table.concat(set, ", ")) .. ")", 0)
		end
		local with = i == 1 and "the defaults" or table.concat(set, ", ")
		T.eq(count, 0, "/cql check's fail count, with " .. with .. " (" .. err .. ")")
		T.eq(err, "", "/cql check, with " .. with)
	end)
end

-- A setting added after the rows were written is in none of them: the rows need writing again. The settings: the
-- fields Reset to defaults clears (ns.ResetSettings), and each idea; the look and the mix are colours alone, drawn in every
-- look by tests/test_colours.lua.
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
	for i = #fields, 1, -1 do
		if fields[i] == "look" or fields[i] == "lookMix" then
			table.remove(fields, i)
		end
	end
	table.sort(fields)
	T.ok(#fields > 15, "fixture: the settings found")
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
