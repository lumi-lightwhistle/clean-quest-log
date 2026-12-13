-- redirect: a request to show a quest in the game's own log (the world map's quest panel) opens the window instead
-- (App/Redirect.lua, 13 Dec 2026): Blizzard's tracker and Clean Quest Tracker (QuestMapFrame_OpenToQuestDetails), the
-- menus' "View in quest log" (QuestUtil.OpenQuestDetails), Questie (a quest selected, then C_Map.OpenWorldMap); and
-- what stays the game's: combat, the gamepad UI, a quest the list leaves out, a map already open, "Show on map" from a
-- menu, a map opened with no request.
local GAME = { menu = false, gamepad = false }

-- The game's side as Forever's Mainline UI has it (QuestMapFrame.lua, QuestUtils.lua, Blizzard_WorldMap.lua). The
-- game's own selection calls are secure (allowed in combat), so these set WOW.selected directly.
local function game()
	WorldMapFrame = CreateFrame("Frame", "WorldMapFrame", UIParent)
	WorldMapFrame:Hide()
	QuestLogPopupDetailFrame = CreateFrame("Frame", "QuestLogPopupDetailFrame", UIParent)
	QuestLogPopupDetailFrame:Hide()
	function QuestLogPopupDetailFrame:ShowQuest(id)
		if self:IsShown() and self.questID == id then
			HideUIPanel(self)
			return
		end
		self.questID = id
		WOW.selected = id
		ShowUIPanel(self)
	end
	function QuestUtil.OpenQuestDetails(id)
		QuestLogPopupDetailFrame:ShowQuest(id)
	end
	function QuestMapFrame_OpenToQuestDetails(id)
		ShowUIPanel(WorldMapFrame)
		WOW.selected = id
	end
	function OpenWorldMap(map)
		WOW.worldMap = map
		ShowUIPanel(WorldMapFrame)
	end
	function C_Map.OpenWorldMap(map) -- the client's WORLD_MAP_OPEN, handled by the map with OpenWorldMap
		OpenWorldMap(map)
	end
	Menu = { GetManager = function()
		return { IsAnyMenuOpen = function()
			return GAME.menu
		end }
	end }
	InputUtil = { IsGamepadUIEnabled = function()
		return GAME.gamepad
	end }
end

local function load(sel)
	game()
	T.MockLog()
	return T.Load({ cdb = { selected = sel or 6184 } })
end

-- Questie's "open the quest log" on Forever (TrackerUtils:ShowQuestLog): select, then ask the client for the map.
local function questie(id)
	C_QuestLog.SetSelectedQuest(id)
	C_Map.OpenWorldMap(1428)
end

local function shownAt(ns, id, what)
	T.ok(ns.frame:IsShown(), what .. ": the window opens")
	T.eq(ns.S.sel, id, what .. ": at the quest")
end

local function leftToGame(ns, panel, what)
	T.ok(panel:IsShown(), what .. ": the game's window stays")
	T.ok(not ns.frame:IsShown(), what .. ": the window stays shut")
end

------------------------------------------------------------------------------------------------------------------------
-- Taken
------------------------------------------------------------------------------------------------------------------------
T.test("a tracker's click (QuestMapFrame_OpenToQuestDetails) opens the window at the quest and shuts the map", function()
	local ns = load()
	QuestMapFrame_OpenToQuestDetails(4866)
	shownAt(ns, 4866, "a click")
	T.ok(not WorldMapFrame:IsShown(), "the map it opened is shut again")
	WOW.now = WOW.now + 1
	QuestMapFrame_OpenToQuestDetails(4729)
	shownAt(ns, 4729, "a second click with the window open")
	T.ok(not WorldMapFrame:IsShown())
end)

T.test("the menus' View in quest log (QuestUtil.OpenQuestDetails) opens the window and shuts the popup", function()
	local ns = load()
	QuestUtil.OpenQuestDetails(4866)
	shownAt(ns, 4866, "View in quest log")
	T.ok(not QuestLogPopupDetailFrame:IsShown(), "the detail popup is shut again")
end)

T.test("Questie: a quest selected, then the map opened through the client, opens the window", function()
	local ns = load()
	questie(4866)
	shownAt(ns, 4866, "Questie")
	T.ok(not WorldMapFrame:IsShown(), "the map is shut again")
	T.eq(ns.Redirect.sel, nil, "the request is used up")
end)

T.test("Questie: the map may open up to half a second after the selection", function()
	local ns = load()
	C_QuestLog.SetSelectedQuest(4866)
	WOW.now = WOW.now + 0.3
	C_Map.OpenWorldMap(1428)
	shownAt(ns, 4866, "0.3 s later")
	ns.Hide()
	WOW.now = WOW.now + 1
	C_QuestLog.SetSelectedQuest(4729)
	WOW.now = WOW.now + 0.6
	C_Map.OpenWorldMap(1428)
	leftToGame(ns, WorldMapFrame, "0.6 s later")
end)

------------------------------------------------------------------------------------------------------------------------
-- Left to the game
------------------------------------------------------------------------------------------------------------------------
T.test("Show on map from a Blizzard menu (a menu is open while its item runs) keeps the map", function()
	local ns = load()
	GAME.menu = true
	QuestMapFrame_OpenToQuestDetails(4866)
	leftToGame(ns, WorldMapFrame, "Show on map")
end)

T.test("a map that was already open is left as it is", function()
	local ns = load()
	ShowUIPanel(WorldMapFrame)
	WOW.now = WOW.now + 1
	QuestMapFrame_OpenToQuestDetails(4866)
	leftToGame(ns, WorldMapFrame, "map open before")
	C_QuestLog.SetSelectedQuest(4729)
	C_Map.OpenWorldMap(1428)
	leftToGame(ns, WorldMapFrame, "Questie with the map open")
end)

T.test("in combat the game keeps its window (an add-on may not shut a panel), and nothing is tried", function()
	local ns = load()
	WOW.EnterCombat()
	QuestMapFrame_OpenToQuestDetails(4866)
	leftToGame(ns, WorldMapFrame, "combat")
	HideUIPanel(WorldMapFrame)
	T.eq(WOW.blockedPanels, 1, "only this test's own HideUIPanel was refused")
	WOW.LeaveCombat()
	HideUIPanel(WorldMapFrame)
	WOW.now = WOW.now + 1
	QuestMapFrame_OpenToQuestDetails(4866)
	shownAt(ns, 4866, "after combat")
end)

T.test("with the gamepad UI on, requests stay the game's", function()
	local ns = load()
	GAME.gamepad = true
	QuestMapFrame_OpenToQuestDetails(4866)
	leftToGame(ns, WorldMapFrame, "gamepad")
end)

T.test("a quest the list leaves out, or one not in the log, stays the game's", function()
	local ns = load()
	WOW.quests[4866].hidden = true
	WOW.Fire("QUEST_LOG_UPDATE")
	QuestMapFrame_OpenToQuestDetails(4866)
	leftToGame(ns, WorldMapFrame, "hidden quest")
	HideUIPanel(WorldMapFrame)
	WOW.now = WOW.now + 1
	QuestUtil.OpenQuestDetails(123456)
	leftToGame(ns, QuestLogPopupDetailFrame, "not in the log")
end)

T.test("a map opened with no request (Show on map, M, the add-on's own selections) stays the map", function()
	local ns = load()
	OpenWorldMap(1429)
	leftToGame(ns, WorldMapFrame, "a plain map")
	HideUIPanel(WorldMapFrame)
	WOW.now = WOW.now + 1
	ns.Snapshot.WithSelected(4866, function() end)
	C_Map.OpenWorldMap(1428)
	leftToGame(ns, WorldMapFrame, "after the add-on's select-read-restore")
	T.ok(not ns.Snapshot.selecting, "the flag is down again")
end)

T.test("View in quest log on the quest the popup already shows shuts the popup, as the game does", function()
	local ns = load()
	GAME.gamepad = true
	QuestUtil.OpenQuestDetails(4866)
	GAME.gamepad = false
	WOW.now = WOW.now + 1
	QuestUtil.OpenQuestDetails(4866)
	T.ok(not QuestLogPopupDetailFrame:IsShown(), "the popup shut")
	T.ok(not ns.frame:IsShown(), "the window not opened")
end)

------------------------------------------------------------------------------------------------------------------------
-- Installing
------------------------------------------------------------------------------------------------------------------------
T.test("installed once at login: four hooks; a client without the world map hooks nothing", function()
	local ns = load()
	T.eq(WOW.calls.hooksecurefunc, 4)
	ns.Redirect.Install()
	T.eq(WOW.calls.hooksecurefunc, 4, "a second Install adds none")
end)

T.test("without WorldMapFrame (the other suites' stub) nothing is hooked", function()
	T.MockLog()
	local ns = T.Load({ cdb = { selected = 6184 } })
	T.eq(WOW.calls.hooksecurefunc, nil)
	T.eq(ns.Redirect.installed, nil)
end)
