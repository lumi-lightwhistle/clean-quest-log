-- boot: logging in with odd saves or a failing build (Settings/Settings.lua, App/Boot.lua). A saved position nothing
-- can use centres the window; a build step that fails stands the window down with one chat line and leaves the game's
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

T.test("a saved position nothing can use: the window built and centred, no error; a good one kept, filled out",
	function()
		for _, p in ipairs({ { 1, 2, 3 }, { "NOWHERE", "X", "a", {} }, { "TOPLEFT", "TOPLEFT", 0 / 0, 5 },
			{ "TOPLEFT", "TOPLEFT", math.huge, 0 }, { "TOPLEFT", "UP", 1, 2 }, "TOPLEFT" }) do
			local ns = T.Load({ db = { point = p } })
			T.ok(ns.frame, "the window built")
			T.eq(ns.db.point, nil, "the odd save dropped")
			T.eq(ns.frame:GetPoint(1), "CENTER", "centred")
			T.eq(ns.lastError, nil)
		end
		local ns = T.Load({ db = { point = { "TOPLEFT", "TOPLEFT", 120, -55 } } })
		T.same(ns.db.point, { "TOPLEFT", "TOPLEFT", 120, -55 }, "a good one kept")
		local point, _, rel, x, y = ns.frame:GetPoint(1)
		T.same({ point, rel, x, y }, { "TOPLEFT", "TOPLEFT", 120, -55 }, "and used")
		ns = T.Load({ db = { point = { "top" } } })
		T.same(ns.db.point, { "TOP", "TOP", 0, 0 }, "the missing parts filled as the window always did")
	end)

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
end)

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
	ns.MapDock.HoldCVars()
	T.eq(GetCVar("miniWorldMap"), "1", "held while the game opens the map")
	T.same(ns.cdb.heldCVars, { miniWorldMap = "0", questLogOpen = "1" }, "the values from before, in the save")
	ns.MapDock.FreeCVars()
	T.eq(GetCVar("miniWorldMap"), "0", "freed once it shows")
	T.eq(ns.cdb.heldCVars, nil, "nothing left to put back")
	ns = T.Load({ cdb = { heldCVars = "odd" } })
	T.eq(ns.cdb.heldCVars, nil, "an odd save dropped")
end)

T.test("saved keys nothing reads and retired ideas are cleared; the ideas in use keep their values", function()
	local dead = { "chars", "rewardStyle", "markOnMapClick", "useQuestLogKey", "showLevels", "mapInPage", "width" }
	local db = { ideas = { goneIdea = false, dropcap = false } }
	for _, k in ipairs(dead) do
		db[k] = true
	end
	T.Load({ db = db })
	for _, k in ipairs(dead) do
		T.eq(CleanQuestLogDB[k], nil, k)
	end
	T.eq(CleanQuestLogDB.ideas.goneIdea, nil, "a retired idea")
	T.eq(CleanQuestLogDB.ideas.dropcap, false, "an idea in use keeps its value")
end)

T.test("the list's XP gone (17 Dec 2026): a saved listXP, on or off, loads and is dropped", function()
	for _, v in ipairs({ true, false }) do
		T.Load({ db = { listXP = v } })
		T.eq(CleanQuestLogDB.listXP, nil, tostring(v) .. ": the key dropped")
	end
end)

T.test("Page style gone (17 Dec 2026): a Blizzard page loads with the drop cap off, a Clean one keeps its own", function()
	T.Load({ db = { mapPage = "bz", ideas = { rules = false, warm = false, dropcap = true } } })
	local db = CleanQuestLogDB
	T.eq(db.mapPage, nil, "the key dropped")
	T.eq(db.ideas.dropcap, false, "Blizzard's page: no drop cap")
	T.eq(db.ideas.rules, nil, "a retired idea dropped")
	T.eq(db.ideas.warm, nil, "a retired idea dropped (warm)")
	T.Load({ db = { mapPage = "cql", ideas = { dropcap = false } } })
	T.eq(CleanQuestLogDB.mapPage, nil, "cql: the key dropped")
	T.eq(CleanQuestLogDB.ideas.dropcap, false, "cql: the drop cap keeps its value (off)")
	T.Load({ db = { mapPage = "cql", ideas = { dropcap = true } } })
	T.eq(CleanQuestLogDB.ideas.dropcap, true, "cql: the drop cap keeps its value (on)")
end)
