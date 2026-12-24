-- cover: every pair of values of every setting (the picks and sliders of Settings/, Questie there or
-- not) in a few rows that tools/make_cover.py writes below; each row goes through one session as a
-- user would: open, another quest, the game's events, the wheel, a search, a chain step picked, the chain shut and
-- opened, a pick and Back, OpenQuest, a select in combat, each page of the settings window, Esc, open again and /cql check. A Lua
-- error anywhere fails the row, and so does a FAIL from /cql check or a setting that doesn't read back as the row set it.
-- The last test fails when a setting is in no row (the rows need writing again).
local TRAY = { extra = { [6182] = { reputationReward = { { 72, 50 } } }, [6187] = { reputationReward = { { 72, 25 },
	{ 47, 100 } } } }, items = { [5001] = { questRewards = { 6187 } }, [5002] = { questRewards = { 6187 } } } }

-- rows: written by tools/make_cover.py (43 rows: every pair of values of 38 settings); don't edit by hand
local ROWS = {
	{},
	{ chainRows = "all", mapSide = "left", mapChain = "far", swapMotion = "fade", mapAreas = "both", xpShow = false,
		soundWindow = false, soundFocus = false, repMedal = true, autoChain = false, dimOthers = false,
		zoneFirst = true, zoneHold = false, zoneHigh = false, texList = "coll", texHeads = "carve",
		headMark = "word", headMarkAt = "name", openMaps = false, openPics = false, sortGroups = "game",
		sortQuests = "hard", sortReady = "mixed", scale = 80, texListDark = 0, texHeadsStrong = 10,
		texOpenStrong = 10, texOpenDark = 0, chooseStrong = 0, headText = 10, headHeight = -4, zoneGap = 16,
		questText = 10, listGap = 10, questPad = 0, questIndent = 20, noQuestie = true },
	{ chainLine = "where", chainRows = "open", mapSide = "left", mapChain = "tab", swapMotion = "instant",
		mapAreas = "bz", xpShow = false, soundWindow = false, autoChain = false, dimOthers = false,
		zoneFirst = true, texList = "lionBanner", texHeads = "line", openMaps = false, openPics = false,
		sortReady = "top", scale = 120, texListDark = 100, texHeadsStrong = 100, texOpenStrong = 200,
		texOpenDark = 100, chooseStrong = 300, headText = 16, headHeight = 10, zoneGap = 16, questText = 15,
		questPad = 16, noQuestie = true },
	{ chainLine = "where", chainRows = "open", mapChain = "far", swapMotion = "instant", mapAreas = "bz",
		soundFocus = false, repMedal = true, zoneHold = false, zoneHigh = false, texList = "lionSide",
		texHeads = "paper", headMark = "word", headMarkAt = "name", sortGroups = "game", sortQuests = "hard",
		sortReady = "top", texListDark = 100, texOpenStrong = 200, texOpenDark = 100, chooseStrong = 300,
		headText = 16, headHeight = 10, questText = 15, listGap = 10, questPad = 0, questIndent = 20 },
	{ chainLine = "where", chainRows = "all", mapChain = "tab", swapMotion = "fade", mapAreas = "both",
		texList = "signBanner", texHeads = "carve", headMarkAt = "name", sortReady = "mixed", scale = 80,
		texListDark = 0, texHeadsStrong = 100, texOpenStrong = 10, texOpenDark = 0, chooseStrong = 0, headText = 10,
		headHeight = -4, questText = 10, questPad = 16 },
	{ chainLine = "where", mapSide = "left", xpShow = false, soundWindow = false, soundFocus = false,
		repMedal = true, autoChain = false, dimOthers = false, zoneFirst = true, zoneHold = false, zoneHigh = false,
		texList = "lionTop", headMark = "word", headMarkAt = "name", openMaps = false, openPics = false,
		sortGroups = "game", sortQuests = "hard", scale = 120, texHeadsStrong = 100, zoneGap = 16, listGap = 10,
		questPad = 16, questIndent = 20, noQuestie = true },
	{ mapChain = "tab", swapMotion = "fade", soundWindow = false, soundFocus = false, repMedal = true,
		autoChain = false, zoneHold = false, texList = "signSide", texHeads = "paper", openMaps = false,
		sortQuests = "hard", sortReady = "top", scale = 120, texListDark = 0, texHeadsStrong = 10,
		texOpenStrong = 10, texOpenDark = 100, headText = 10, headHeight = 10, zoneGap = 16, questIndent = 20,
		noQuestie = true },
	{ chainRows = "all", mapSide = "left", mapChain = "far", swapMotion = "instant", mapAreas = "both",
		xpShow = false, dimOthers = false, zoneFirst = true, zoneHigh = false, texList = "signTop",
		texHeads = "line", headMark = "word", openPics = false, sortGroups = "game", sortReady = "mixed",
		scale = 80, texListDark = 100, texHeadsStrong = 10, texOpenStrong = 200, chooseStrong = 300, listGap = 10 },
	{ chainRows = "open", mapSide = "left", mapAreas = "bz", xpShow = false, repMedal = true, autoChain = false,
		zoneHold = false, zoneHigh = false, texList = "smooth", texHeads = "line", openMaps = false,
		openPics = false, texOpenStrong = 10, texOpenDark = 0, chooseStrong = 0, headText = 10, headHeight = -4,
		zoneGap = 16, questText = 10, questPad = 0 },
	{ chainRows = "all", mapAreas = "both", soundWindow = false, soundFocus = false, autoChain = false,
		dimOthers = false, zoneFirst = true, zoneHold = false, texHeads = "paper", headMark = "word",
		headMarkAt = "name", openPics = false, sortQuests = "hard", sortReady = "mixed", scale = 80,
		texOpenDark = 100, chooseStrong = 0, headText = 16, headHeight = 10, questText = 15, listGap = 10,
		noQuestie = true },
	{ chainLine = "where", mapChain = "tab", swapMotion = "fade", mapAreas = "bz", soundWindow = false,
		soundFocus = false, dimOthers = false, zoneFirst = true, texList = "smooth", texHeads = "line",
		headMark = "word", headMarkAt = "name", sortGroups = "game", sortReady = "top", texListDark = 0,
		texHeadsStrong = 10, chooseStrong = 300, headText = 16, zoneGap = 16, questText = 10, questPad = 0,
		questIndent = 20, noQuestie = true },
	{ chainLine = "where", mapSide = "left", mapChain = "far", texList = "coll", texHeads = "carve",
		sortQuests = "hard", scale = 120, texListDark = 100, texOpenStrong = 200, texOpenDark = 0, headText = 16,
		headHeight = -4, questText = 15 },
	{ chainRows = "open", swapMotion = "instant", xpShow = false, soundFocus = false, repMedal = true,
		zoneHold = false, texList = "lionBanner", headMarkAt = "name", sortGroups = "game", sortQuests = "hard",
		sortReady = "top", scale = 80, texListDark = 0, texHeadsStrong = 10, texOpenDark = 0, chooseStrong = 0,
		headHeight = -4, listGap = 10, questPad = 0, questIndent = 20 },
	{ chainRows = "all", mapSide = "left", mapChain = "tab", swapMotion = "fade", mapAreas = "bz", xpShow = false,
		zoneFirst = true, texList = "lionSide", texHeads = "paper", openMaps = false, openPics = false, scale = 80,
		texHeadsStrong = 10, texOpenStrong = 10, questText = 15, questPad = 16, noQuestie = true },
	{ chainRows = "open", swapMotion = "fade", mapAreas = "both", texList = "lionTop", sortReady = "mixed",
		texListDark = 100, texOpenStrong = 200, texOpenDark = 100, headText = 10, questText = 10 },
	{ chainRows = "all", mapSide = "left", mapChain = "far", swapMotion = "instant", xpShow = false,
		soundWindow = false, repMedal = true, autoChain = false, dimOthers = false, zoneFirst = true,
		zoneHold = false, zoneHigh = false, texList = "signBanner", texHeads = "carve", headMark = "word",
		openMaps = false, openPics = false, sortGroups = "game", sortQuests = "hard", texOpenDark = 100,
		chooseStrong = 300, headHeight = 10, zoneGap = 16, questText = 10, listGap = 10, questPad = 16,
		questIndent = 20 },
	{ chainLine = "where", chainRows = "open", mapSide = "left", mapAreas = "both", xpShow = false,
		dimOthers = false, zoneHigh = false, texList = "signSide", texHeads = "carve", headMark = "word",
		headMarkAt = "name", openPics = false, sortGroups = "game", sortReady = "top", scale = 120,
		texHeadsStrong = 100, texOpenStrong = 200, chooseStrong = 300, headText = 10, headHeight = -4,
		questText = 10, listGap = 10, questPad = 0 },
	{ chainLine = "where", mapChain = "tab", mapAreas = "both", soundWindow = false, soundFocus = false,
		repMedal = true, autoChain = false, texList = "signTop", headMarkAt = "name", openMaps = false,
		sortQuests = "hard", scale = 120, texListDark = 0, texOpenStrong = 10, chooseStrong = 0, headText = 16,
		headHeight = 10, zoneGap = 16, questText = 15, questPad = 0, questIndent = 20, noQuestie = true },
	{ chainLine = "where", chainRows = "all", mapSide = "left", mapChain = "far", swapMotion = "instant",
		mapAreas = "bz", xpShow = false, repMedal = true, zoneHigh = false, openMaps = false, sortGroups = "game",
		sortReady = "top", scale = 120, texListDark = 100, texHeadsStrong = 10, texOpenStrong = 10, texOpenDark = 0,
		chooseStrong = 300, headText = 10, headHeight = -4, zoneGap = 16, questText = 10, questPad = 0,
		questIndent = 20 },
	{ mapAreas = "bz", soundWindow = false, autoChain = false, dimOthers = false, texList = "lionSide",
		texHeads = "carve", sortReady = "mixed", scale = 120, texListDark = 0, texHeadsStrong = 100,
		texOpenDark = 0, chooseStrong = 0, headText = 10, headHeight = -4, zoneGap = 16 },
	{ mapChain = "far", swapMotion = "instant", texList = "smooth", texHeads = "line", sortQuests = "hard",
		sortReady = "mixed", scale = 80, texListDark = 100, texHeadsStrong = 100, texOpenDark = 100,
		headHeight = -4, listGap = 10 },
	{ chainRows = "open", swapMotion = "fade", zoneHold = false, texList = "signTop", texHeads = "paper",
		sortReady = "top", texHeadsStrong = 100, texOpenDark = 0, headText = 10, headHeight = -4, questText = 10,
		questPad = 0 },
	{ mapAreas = "bz", soundFocus = false, texList = "signBanner", sortReady = "top", scale = 120,
		texListDark = 100, texHeadsStrong = 10, texOpenStrong = 200, chooseStrong = 0, headText = 16,
		noQuestie = true },
	{ mapChain = "far", mapAreas = "both", zoneHigh = false, texList = "lionBanner", texHeads = "carve",
		headMark = "word", texOpenStrong = 10, headText = 10, questText = 10 },
	{ chainRows = "all", mapChain = "tab", swapMotion = "instant", mapAreas = "bz", zoneHigh = false,
		texList = "lionTop", texHeads = "carve", sortReady = "top", scale = 80, texListDark = 0,
		texHeadsStrong = 10, texOpenStrong = 10, texOpenDark = 0, chooseStrong = 0, headText = 10, headHeight = 10,
		questText = 15, listGap = 10, questPad = 0 },
	{ chainRows = "open", swapMotion = "instant", mapAreas = "bz", texList = "coll", sortReady = "top",
		texHeadsStrong = 100, chooseStrong = 300, questPad = 16 },
	{ chainRows = "all", mapChain = "far", swapMotion = "instant", mapAreas = "bz", zoneFirst = true,
		texList = "signSide", texListDark = 100, texOpenDark = 0, chooseStrong = 0, questText = 15, questPad = 16 },
	{ chainRows = "open", mapChain = "tab", swapMotion = "fade", texHeads = "line", texListDark = 0,
		texHeadsStrong = 100, texOpenStrong = 200, questPad = 16 },
	{ chainRows = "all", mapAreas = "both", texList = "smooth", scale = 120, texOpenStrong = 200, headHeight = 10,
		questText = 15, questPad = 16 },
	{ chainRows = "open", texList = "signBanner", texHeads = "line", questText = 15, questPad = 0 },
	{ mapChain = "far", texList = "lionTop", texHeads = "line", chooseStrong = 300, headText = 16,
		headHeight = -4 },
	{ chainRows = "all", swapMotion = "fade", texList = "lionBanner", texHeads = "paper", sortReady = "mixed" },
	{ mapChain = "tab", texList = "coll", texHeads = "line", texOpenDark = 100, headHeight = 10 },
	{ mapAreas = "bz", texList = "signTop", texHeads = "carve", texOpenDark = 100, questPad = 16 },
	{ texList = "signSide", texHeads = "line", sortReady = "mixed", scale = 80, headText = 16 },
	{ texList = "lionSide", questText = 10 },
	{ mapAreas = "both", texList = "lionSide", texHeads = "line" },
	{ texHeads = "carve" },
	{ texList = "coll", texHeads = "paper" },
	{ texList = "lionTop", texHeads = "paper" },
	{ texList = "signBanner", texHeads = "paper" },
	{ texList = "smooth", texHeads = "carve" },
	{ texList = "smooth", texHeads = "paper" },
}
-- end of rows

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
	local db = { schema = 3 }
	for k, v in pairs(row) do
		if k ~= "noQuestie" then
			db[k] = v
		end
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
		if k ~= "noQuestie" then
			T.eq(ns.Setting(k), v, k .. " reads back as set")
		end
	end
	T.eq(ns.MapAreas(), row.noQuestie and "bz" or row.mapAreas or "questie", "the game's areas without Questie")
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
		ns.SetChainView("rewards")
		WOW.Advance(0.4)
		ns.SetChainView("steps")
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
	for i = 1, #ns.OPTION_PAGES do
		F.options.nav[i]:Click()
		WOW.Advance(0.1)
	end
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
		set[#set + 1] = k .. " " .. tostring(v)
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
-- fields Reset to defaults clears (ns.ResetSettings); the look and its changes are colours alone, drawn in every look by
-- tests/test_colours.lua; the groups' own order is a list (tests/test_sort.lua).
T.test("the cover's rows hold every setting (else run python tools/make_cover.py)", function()
	local ns = T.Load()
	local db, fields = ns.db, {}
	ns.db = setmetatable({}, { __index = db, __newindex = function(_, k, v)
		if v == nil then
			fields[#fields + 1] = k
		end
		db[k] = v
	end })
	ns.ResetSettings()
	ns.db = db
	for i = #fields, 1, -1 do
		if fields[i] == "look" or fields[i] == "lookTweaks" or fields[i] == "lookDraft" or fields[i] == "sortMine" then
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
	T.eq(table.concat(missing, ", "), "", "in no row")
end)
