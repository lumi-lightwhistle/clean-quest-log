-- boot: logging in with odd saves or a failing build (Settings/Settings.lua, App/Boot.lua). A saved position nothing
-- can use opens the window where the game's own does; a build step that fails stands the window down with one chat line and leaves the game's
-- quest log in charge; the map's CVars held over a /reload come back; saved keys nothing reads, and retired ideas, go.

local function said(text)
	local n = 0
	for _, line in ipairs(WOW.printed) do
		if line:find(text, 1, true) then
			n = n + 1
		end
	end
	return n
end

T.test("a saved position nothing can use: the window built at its first place, no error; a good one kept, filled out",
	function()
		for _, p in ipairs({ { 1, 2, 3 }, { "NOWHERE", "X", "a", {} }, { "TOPLEFT", "TOPLEFT", 0 / 0, 5 },
			{ "TOPLEFT", "TOPLEFT", math.huge, 0 }, { "TOPLEFT", "UP", 1, 2 }, "TOPLEFT" }) do
			local ns = T.Load({ db = { point = p } })
			T.ok(ns.frame, "the window built")
			T.eq(ns.db.point, nil, "the odd save dropped")
			T.near(ns.frame:GetLeft() * ns.frame:GetScale(), 16, 1e-6, "at its first place")
			T.eq(ns.lastError, nil)
		end
		local ns = T.Load({ db = { point = { "TOPLEFT", "TOPLEFT", 120, -55 } } })
		T.same(ns.db.point, { "TOPLEFT", "TOPLEFT", 120, -55 }, "a good one kept")
		local point, _, rel, x, y = ns.frame:GetPoint(1)
		T.same({ point, rel, x, y }, { "TOPLEFT", "TOPLEFT", 120, -55 }, "and used")
		ns = T.Load({ db = { point = { "top" } } })
		T.same(ns.db.point, { "TOP", "TOP", 0, 0 }, "the missing parts filled as the window always did")
	end)
-- a saved position used unchecked
T.catches("ns.Logic.ValidPoint(db.point)", 'type(db.point) == "table" and db.point or nil')

-- { the screen's height in the game's units, how far under its top the game puts its own quest log }
T.test("never moved: the window opens with its top-left where the game's own quest log has it, on any screen and at any scale", function()
	for _, at in ipairs({ { 1200, 116 }, { 790, 116 }, { 768, 94 }, { 700, 26 }, { 640, 0 } }) do
		for _, scale in ipairs({ 100, 80, 120 }) do
			local ns = T.Load({ noLogin = true, db = { scale = scale } })
			UIParent._w, UIParent._h = 2133, at[1]
			WOW.Fire("PLAYER_LOGIN")
			local f = ns.frame
			local s = f:GetScale()
			T.near(s, ns.WindowScale(scale), 1e-6, "fixture: at " .. scale .. "%")
			T.near(f:GetLeft() * s, 16, 1e-6, at[1] .. " high, " .. scale .. "%: from the left")
			T.near(UIParent:GetTop() - f:GetTop() * s, at[2], 1e-6, at[1] .. " high, " .. scale .. "%: from the top")
			T.eq(ns.db.point, nil, "nothing saved until it is moved")
		end
	end
end)
-- as far down on a low screen; off a very low one's top; the scale forgotten
T.catches("math.min(first.y, height - first.h - first.foot)", "first.y")
T.catches("return math.max(0, math.min(first.y", "return (math.min(first.y")
T.catches("L.first.x / s, -ns.Logic.FirstTop(L.first, UIParent:GetHeight()) / s", "L.first.x, -ns.Logic.FirstTop(L.first, UIParent:GetHeight())")

T.test("a build step failing at login: one chat line, the window stands down, the game's quest log stays", function()
	T.ExpectErrors() -- the failing build's, kept as "build"
	local ns = T.Load({ noLogin = true })
	ns.BuildDrawer = function()
		error("a step fails")
	end
	WOW.Fire("PLAYER_LOGIN")
	T.eq(ns.frame, nil, "no half-built window in use")
	T.ok(tostring(ns.lastError):find("a step fails", 1, true), "the error kept for /run and /cql check")
	T.eq(said("couldn't start"), 1, "one chat line")
	T.eq(WOW.bindings.L, nil, "L stays the game's")
	T.eq(CleanQuestLog.OpenQuest(6184), false, "OpenQuest answers false")
	CleanQuestLog.Toggle()
	WOW.Fire("QUEST_LOG_UPDATE")
	WOW.Advance(6)
	T.ok(tostring(ns.lastError):find("a step fails", 1, true), "no new error after it")
	-- the first lay-out failing: the same, no half-placed window (a later one's error costs only itself: test_errors.lua)
	ns = T.Load({ noLogin = true })
	ns.PlaceMapMode = function()
		error("a placement fails")
	end
	WOW.Fire("PLAYER_LOGIN")
	T.eq(ns.frame, nil, "the first lay-out failing: no window")
	T.eq(CleanQuestLog.OpenQuest(6184), false, "and the game's own log in charge")
	-- the last step failing (only the Kerzo check), after the keys were bound and the redirect installed: both stand
	-- down too, and the game's own log then opens untouched
	local w = T.FakeMap()
	ns = T.Load({ noLogin = true })
	local loaded, bound, bind = C_AddOns.IsAddOnLoaded, 0, SetOverrideBindingClick
	C_AddOns.IsAddOnLoaded = function(name)
		if name == "Kerzo Classic Quest Log" then
			error("the last step fails")
		end
		return loaded and loaded(name)
	end
	SetOverrideBindingClick = function(...)
		bound = bound + 1
		return bind(...)
	end
	WOW.Fire("PLAYER_LOGIN")
	T.eq(ns.frame, nil)
	T.ok(bound > 0 and ns.Redirect.installed, "the keys were bound and the redirect installed before it")
	T.eq(WOW.bindings.L, nil, "our L binding cleared")
	T.eq(ns.Redirect.CanTake(), false, "the redirect takes nothing")
	ns.lastError = nil
	w:Show() -- the game's own log: its map and quest panel
	QuestMapFrame:Show()
	local ok, err = pcall(WOW.NextFrame)
	T.ok(ok, "the redirect's check leaves the game's log be: " .. tostring(err))
	T.ok(w:IsShown() and QuestMapFrame:IsShown(), "the game's log stays")
	T.eq(ns.lastError, nil, "nothing of ours fails after it")
end)
-- the first lay-out's error kept to itself: a half-placed window
T.catches("building and bare or ns.Try", "ns.Try")
-- a failed build carries on half-built
T.catches('ns.Try("build", I.Build)', "pcall(I.Build) or true")
-- the redirect's check reads a stood-down window
T.catches("if ns.frame and ns.frame:IsShown() and ns.MapDock", "if ns.frame:IsShown() and ns.MapDock")

T.test("a /reload while the map opened: its held CVars back at the next load; an open keeps them in the save", function()
	SetCVar = function(k, v)
		WOW.cvars[k] = tostring(v)
	end
	WOW.cvars.miniWorldMap, WOW.cvars.questLogOpen = "1", "0" -- as the /reload left them
	local ns = T.Load({ cdb = { heldCVars = { miniWorldMap = "0", questLogOpen = "1", other = "x" } } })
	T.eq(GetCVar("miniWorldMap"), "0", "the player's own back")
	T.eq(GetCVar("questLogOpen"), "1")
	T.eq(WOW.cvars.other, nil, "only the two the map holds")
	T.eq(ns.cdb.heldCVars, nil, "then forgotten")
	local own = ns.MapDock.HoldCVars()
	T.eq(GetCVar("miniWorldMap"), "1", "held while the game opens the map")
	T.same(ns.cdb.heldCVars, { miniWorldMap = "0", questLogOpen = "1" }, "the values from before, in the save")
	ns.MapDock.FreeCVars(own)
	T.eq(GetCVar("miniWorldMap"), "0", "freed once it shows")
	T.eq(ns.cdb.heldCVars, nil, "nothing left to put back")
	ns = T.Load({ cdb = { heldCVars = "odd" } })
	T.eq(ns.cdb.heldCVars, nil, "an odd save dropped")
end)

T.test("saved keys nothing reads are cleared, the ideas with them (round 66)", function()
	local dead = { "chars", "rewardStyle", "markOnMapClick", "useQuestLogKey", "showLevels", "mapInPage", "width",
		"listXP", "mapPage", "aNewerOne" } -- (the list's XP and Page style: 17 Dec 2026)
	for _, was in ipairs({ true, false }) do
		local db = { ideas = { goneIdea = false, dropcap = false } }
		for _, k in ipairs(dead) do
			db[k] = was
		end
		T.Load({ db = db })
		for _, k in ipairs(dead) do
			T.eq(CleanQuestLogDB[k], nil, k .. ", saved " .. tostring(was))
		end
		T.eq(CleanQuestLogDB.ideas, nil, "every idea: the drop cap is always on")
	end
	-- what is no setting and kept beside them
	local index = { made = "1", text = "a" }
	local kept = { schema = 4, point = { "CENTER", "CENTER", 1, 2 }, tipRightBack = true, tipMapTray = true, mapChoice = "both", mapChoiceN = 2, mapAsked = true,
		listHidden = true, look = "slate", lookTweaks = { slate = { btn = "forest" } }, questNames = "soft", questOwn = { hardNo = "6aa9ee" }, checks = { {} },
		questItems = index, questLinks = index }
	local want = {}
	for k, v in pairs(kept) do
		want[k] = v
	end
	T.Load({ db = kept })
	for k, v in pairs(want) do
		T.ok(type(CleanQuestLogDB[k]) == type(v), k .. " kept")
	end
end)
-- an old save's dead keys kept (no migrate)
T.catches("\tmigrate(db)", "")
-- what isn't a setting lost at each login
T.catches("(KEPT[key] or ns.SETTINGS[key])", "ns.SETTINGS[key]")

-- Rounds 66 and 82 (docs/decisions/settings.md): a save from before the settings were redone, carried over once.
T.test("the settings redone: an old save's picks said the new way, once; what is the same for everyone now is dropped", function()
	local old = { schema = 2, texListDark = 40, texOpen = "plain", swapSound = false, soundFocus = true, mapChoice = "both",
		footList = "fine", texHeads = "map", footListFinish = "flat", chainXP = true, xpDividers = "gold", showSections = false,
		texTitle = "plain", footChain = "web", listGap = 3, look = "mix",
		lookMix = { from = "iron", panel = "wine", names = "soft", green = "lime", btn = "now" } }
	local ns = T.Load({ db = old })
	local db = ns.db
	T.eq(db.schema, 4)
	T.eq(ns.Setting("listLight"), 35, "the list's brightness starts again")
	T.eq(ns.Setting("openMapStrong") .. " " .. ns.Setting("openPicStrong"), "0 0", "Plain: nothing behind the quests")
	T.eq(ns.Setting("soundFocus"), false, "one switch for the clicks and the page: off when either was")
	T.eq(ns.MapAreas(), "bz", "without Questie the game's areas")
	Questie = { API = { isReady = true } }
	T.eq(ns.MapAreas(), "both", "with it the areas go with the icons")
	Questie = nil
	T.eq(ns.Setting("listGap"), 3, "kept")
	T.eq(ns.Look(), "iron", "My mix: the look it began as")
	T.same(db.lookTweaks, { iron = { btn = "now" } }, "with what of it can be changed")
	T.eq(db.questNames, "soft", "its quests' colours: every theme's")
	T.eq(db.questOwn, nil)
	for _, k in ipairs({ "texOpen", "swapSound", "footList", "footListFinish", "chainXP", "xpDividers", "showSections", "texTitle", "footChain",
		"lookMix", "texListDark", "texOpenStrong" }) do
		T.eq(db[k], nil, k .. " dropped")
	end
	ns.KeepSettings({ listLight = 60, openMapStrong = 20 })
	ns = T.Load({ db = db })
	T.eq(ns.Setting("listLight") .. " " .. ns.Setting("openMapStrong"), "60 20", "loaded again: nothing carried over twice")
end)

T.test("a save from before the ten pages looks as it did: each strength out of 100 now, a switch that was off is 0", function()
	for _, c in ipairs({ { {}, "50 50 35 40" }, { { texOpenStrong = 40, openPics = false }, "20 0 35 40" }, { { openMaps = false }, "0 50 35 40" },
		{ { texListDark = 10, chooseStrong = 150 }, "50 50 90 50" }, { { texOpenStrong = 0, chooseStrong = 0 }, "0 0 35 0" },
		{ { texOpenStrong = "x", texListDark = {}, chooseStrong = false }, "50 50 35 40" } }) do
		c[1].schema = 3
		local ns = T.Load({ db = c[1] })
		T.eq(table.concat({ ns.Setting("openMapStrong"), ns.Setting("openPicStrong"), ns.Setting("listLight"), ns.Setting("chooseStrong") }, " "), c[2])
		T.eq(#ns.errors, 0)
	end
end)
-- the pictures behind the quests come back though they were turned off
T.catches("db.openPics == false and 0 or strong", "strong")

T.test("the quests' colours from before, each theme's own: those of the theme worn, what waited to be saved with them; the step colours are gone", function()
	local ns = T.Load({ db = { schema = 3, look = "wine", lookTweaks = { wine = { btn = "steel", own = { zones = "93d3ea" } },
		ember = { names = "gold", own = { hardNo = "6aa9ee", zones = "f4b04e" } } },
		lookDraft = { btn = "now", names = "soft", own = { readyName = "58e3a6", stepDone = "9ad0ff", zones = "f4e8cb" } } } })
	T.eq(ns.db.questNames, "soft")
	T.same(ns.db.questOwn, { readyName = "58e3a6" })
	T.same(ns.db.lookTweaks, { wine = { btn = "now", own = { zones = "f4e8cb" } }, ember = { own = { zones = "f4b04e" } } }, "the themes' own stay theirs")
	T.eq(ns.db.lookDraft, nil)
	local again = T.Load({ db = ns.db })
	T.eq(again.db.questNames .. " " .. again.LookWorn().quests.readyName, "soft 58e3a6", "loaded again: the same")
	T.eq(#again.errors, 0)
end)
-- colours that waited to be saved are lost
T.catches("\t\tall[key] = db.lookDraft\n", "")
