-- Clean Quest Log: a request to show a quest in the game's own quest log opens this window instead (the user, 13 Dec
-- 2026: "if they have my quest log installed, ... it opens up mine"). Forever's log is the world map's quest panel
-- (Mainline QuestMapFrame); every tracker reaches it one of three ways, each caught just after the game has run it,
-- with hooksecurefunc (nothing of the game's is replaced):
--   QuestMapFrame_OpenToQuestDetails(questID)  Blizzard's tracker and Clean Quest Tracker (a click), the quest timer
--   QuestUtil.OpenQuestDetails(questID)        the trackers' menu item "View in quest log" (the detail popup)
--   C_QuestLog.SetSelectedQuest, OpenWorldMap   a quest selected, then the map opened (C_Map.OpenWorldMap): Questie
-- The window takes a request only when the game's window opened for it this very frame; that window is then shut
-- with HideUIPanel, whose work runs in the game's secure panel manager. Left to the game: combat (the game refuses to
-- let an add-on shut a panel then), the gamepad UI, a quest the list leaves out, a map or popup already open, and
-- "Show on map" from a Blizzard menu (the map was asked for). The L key and /cql are App/Keys.lua's, unchanged.
local _, ns = ...

local R = { shownAt = {} }
ns.Redirect = R
R.WINDOW = 0.5 -- seconds from a quest's selection to the map opening that still counts as one request

------------------------------------------------------------------------------------------------------------------------
-- Taking a request
------------------------------------------------------------------------------------------------------------------------
local function gamepad()
	local input = rawget(_G, "InputUtil")
	return input and input.IsGamepadUIEnabled and input.IsGamepadUIEnabled() and true or false
end

-- A Blizzard menu is open while one of its items runs (the menu shuts after the item's function returns).
local function inMenu()
	local menu = rawget(_G, "Menu")
	local manager = menu and menu.GetManager and menu.GetManager()
	return manager and manager.IsAnyMenuOpen and manager:IsAnyMenuOpen() and true or false
end

-- The window opens at the quest and the game's panel that opened for it shuts. False (the game's window stays, as
-- before) in combat, with the gamepad UI, for a panel that was open before this frame, or a quest the list leaves out.
function R.Take(questID, panel)
	questID = tonumber(questID)
	if not (questID and questID > 0 and panel and panel:IsShown()) then
		return false
	end
	if ns.InCombat() or gamepad() or R.shownAt[panel] ~= GetTime() then
		return false
	end
	if not ns.OpenQuest(questID) then
		return false
	end
	HideUIPanel(panel)
	return true
end

------------------------------------------------------------------------------------------------------------------------
-- The three ways in
------------------------------------------------------------------------------------------------------------------------
local function onDetails(questID)
	if not inMenu() then
		R.Take(questID, rawget(_G, "WorldMapFrame"))
	end
end

local function onPopup(questID)
	local popup = rawget(_G, "QuestLogPopupDetailFrame")
	if popup and popup.questID == questID then
		R.Take(questID, popup)
	end
end

-- A quest selected while the map is shut is remembered for R.WINDOW; Clean Quest Log's own select-read-restore
-- (Snapshot.WithSelected) never counts.
local function onSelect(questID)
	local map = rawget(_G, "WorldMapFrame")
	questID = tonumber(questID)
	if questID and questID > 0 and not ns.Snapshot.selecting and not (map and map:IsShown()) then
		R.sel, R.selAt = questID, GetTime()
	else
		R.sel = nil
	end
end

local function onWorldMap()
	local id, at = R.sel, R.selAt
	R.sel = nil
	if id and GetTime() - at <= R.WINDOW and C_QuestLog.GetSelectedQuest() == id then
		R.Take(id, rawget(_G, "WorldMapFrame"))
	end
end

------------------------------------------------------------------------------------------------------------------------
-- Installing, once at login (App/Boot.lua); a client without the world map's panel keeps every request
------------------------------------------------------------------------------------------------------------------------
local function stamp(panel)
	panel:HookScript("OnShow", function(self)
		R.shownAt[self] = GetTime()
	end)
end

function R.Install()
	local map = rawget(_G, "WorldMapFrame")
	if R.installed or not (map and type(rawget(_G, "HideUIPanel")) == "function") then
		return
	end
	R.installed = true
	stamp(map)
	if type(rawget(_G, "QuestMapFrame_OpenToQuestDetails")) == "function" then
		hooksecurefunc("QuestMapFrame_OpenToQuestDetails", onDetails)
	end
	local popup, util = rawget(_G, "QuestLogPopupDetailFrame"), rawget(_G, "QuestUtil")
	if popup and util and type(util.OpenQuestDetails) == "function" then
		stamp(popup)
		hooksecurefunc(util, "OpenQuestDetails", onPopup)
	end
	if C_QuestLog.SetSelectedQuest and type(rawget(_G, "OpenWorldMap")) == "function" then
		hooksecurefunc(C_QuestLog, "SetSelectedQuest", onSelect)
		hooksecurefunc("OpenWorldMap", onWorldMap)
	end
end
