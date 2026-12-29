-- redirect: all roads lead here (App/Redirect.lua, 15 Dec 2026). Every way the game opens its quest log (the world
-- map's quest panel, the quest popup) opens this window at the quest with the map docked and the game's panel parked
-- (UI/Map/MapDockPanel.lua): the trackers' clicks and "Show quest map", "View in quest log", Questie, the "!" button,
-- M and the map's shrink and side-panel buttons with the panel's setting on, OpenQuestLog from anyone; what stays the
-- game's: a plain map, the gamepad UI, the popup in combat, a protected map in combat.
local GAME = { gamepad = false }
local LOG_W, MINI_W = 333, 702

-- The map laid out for the state it is in, as the game's panel manager does at every show and every change of state: in its left slot at a
-- place for the scale the map has then (UpdateUIPanelPositions).
local function layOut(w)
	w:ClearAllPoints()
	if w.maxed then
		w:SetPoint("TOP", UIParent, "TOP", 0, 0)
		w:SetSize(1703, 1200)
	else
		w:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16 / w:GetScale(), 0)
		w:SetSize(MINI_W + (QuestMapFrame:IsShown() and LOG_W or 0), 534)
	end
	w.BlackoutFrame:SetShown(w.maxed)
	w.SidePanelToggle:SetShown(not w.maxed)
	if w.TitleCanvasSpacerFrame then -- UpdateSpacerFrameAnchoring
		w.TitleCanvasSpacerFrame:SetPoint("BOTTOMRIGHT", w, "TOPRIGHT", -3 - (QuestMapFrame:IsShown() and LOG_W or 0), -67)
	end
end

-- The game's side as Forever's UI has it (Blizzard_WorldMap QuestLogOwnerMixin's display states, Blizzard_WorldMap.lua's
-- globals, QuestMapFrame.lua, QuestUtils.lua). The game's own selection calls are secure: allowed in combat.
local function game()
	SetCVar = function(k, v)
		WOW.cvars[k] = v ~= nil and tostring(v) or nil
	end
	WOW.cvars.miniWorldMap, WOW.cvars.questLogOpen = "1", "1"
	local w = CreateFrame("Frame", "WorldMapFrame", UIParent)
	w:Hide()
	w.mapID, w.maxed, w.needUpdate, w.questLogWidth = 1453, false, true, LOG_W
	w.minimizedWidth, w.minimizedHeight = MINI_W, 534
	function w.GetMapID(self)
		return self.mapID
	end
	function w.IsMaximized(self)
		return self.maxed
	end
	function w.GetHitRectInsets()
		return 0, 0, 0, 0
	end
	w.ScrollContainer = CreateFrame("Frame", nil, w)
	w.BorderFrame = CreateFrame("Frame", nil, w)
	w.SidePanelToggle = CreateFrame("Button", nil, w)
	w.BlackoutFrame = CreateFrame("Frame", nil, w)
	local spacer = CreateFrame("Frame", nil, w) -- the title's band, its path bar on it
	spacer:SetPoint("TOPLEFT", w, "TOPLEFT", 2, 0)
	w.TitleCanvasSpacerFrame, w.NavBar = spacer, CreateFrame("Frame", nil, w)
	w.NavBar:SetPoint("TOPLEFT", spacer, "TOPLEFT", 64, -25)
	w.NavBar:SetPoint("BOTTOMRIGHT", spacer, "BOTTOMRIGHT", -4, 9)
	local p = CreateFrame("Frame", "QuestMapFrame", w)
	p:Hide()
	p:SetWidth(LOG_W) -- (its height is its anchors')
	p:SetPoint("TOPRIGHT", w, "TOPRIGHT", -3, -25)
	p:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", -3, 3)
	p.DetailsFrame = CreateFrame("Frame", nil, p)
	p.DetailsFrame:Hide()
	p:SetScript("OnHide", function() -- QuestMapFrame_OnHide: back to its list
		p.DetailsFrame:Hide()
		p.DetailsFrame.questID = nil
	end)
	layOut(w)

	function w.SetDisplayState(self, state)
		if state == "closed" then
			HideUIPanel(self)
			return
		end
		ShowUIPanel(self)
		local max = state == "max"
		if max ~= self.maxed then
			self.maxed = max
			self.NavBar:SetPoint("TOPLEFT", spacer, "TOPLEFT", max and 8 or 64, -25) -- the game moves its TOPLEFT only
		end
		p:SetShown(state == "log")
		layOut(self)
	end
	local function openState()
		if GetCVar("miniWorldMap") ~= "1" then
			return "max"
		end
		return GetCVar("questLogOpen") == "1" and "log" or "nolog"
	end
	function w.Minimize(self) -- HandleUserActionMinimizeSelf (the shrink button)
		SetCVar("miniWorldMap", 1)
		self:SetDisplayState((GetCVar("questLogOpen") == "1" or self.wasShowing) and "log" or "nolog")
	end
	function w.Maximize(self) -- HandleUserActionMaximizeSelf
		SetCVar("miniWorldMap", 0)
		self.wasShowing = p:IsShown()
		self:SetDisplayState("max")
	end
	local mm = CreateFrame("Frame", nil, w.BorderFrame)
	w.BorderFrame.MaximizeMinimizeFrame = mm
	mm:SetPoint("RIGHT", w.BorderFrame, "RIGHT", -20, 0)
	mm.MaximizeButton = CreateFrame("Button", nil, mm)
	mm.MaximizeButton:SetSize(24, 24)
	mm.MaximizeButton:SetScript("OnClick", function()
		w:Maximize()
	end)
	function w.ToggleSidePanel(self) -- HandleUserActionToggleSidePanel (the side-panel button)
		SetCVar("questLogOpen", p:IsShown() and 0 or 1)
		self:SetDisplayState(p:IsShown() and "nolog" or "log")
	end
	-- WorldMapMixin:OnShow: by the player's settings since the login, else as it was last shown, even after a CVar change (Forever, 18 Dec);
	-- the player's map; its state once more where miniWorldMap says the same.
	w:SetScript("OnShow", function(self)
		if self.needUpdate then
			self:SetDisplayState(openState())
			self.needUpdate = nil
		end
		self.mapID = WOW.playerMap or self.mapID -- MapUtil.GetDisplayableMapForPlayer
		if (GetCVar("miniWorldMap") == "1") ~= self.maxed then
			(self.maxed and self.Maximize or self.Minimize)(self)
		end
	end)
	local show = ShowUIPanel
	function ShowUIPanel(f) -- the panel manager's: the other "left" panel (pushable 0) goes, the map laid out, then shown
		if f == w and not w:IsShown() then
			QuestLogPopupDetailFrame:Hide()
			layOut(w)
		end
		show(f)
	end
	function ToggleWorldMap()
		local state
		if w:IsShown() then
			if w.maxed then
				state = "closed"
			elseif (GetCVar("questLogOpen") == "1") == p:IsShown() then
				state = GetCVar("miniWorldMap") == "1" and "closed" or "max"
			else
				state = GetCVar("miniWorldMap") == "1" and "nolog" or "max"
			end
		else
			w.wasShowing = nil
			state = openState()
		end
		w:SetDisplayState(state)
	end
	function ToggleQuestLog()
		w:SetDisplayState((w:IsShown() and p:IsShown()) and "closed" or "log")
	end
	function OpenQuestLog(mapID)
		w:SetDisplayState("log")
		if mapID then
			w.mapID = mapID
		end
	end
	function OpenWorldMap(mapID)
		WOW.worldMap = mapID
		ShowUIPanel(w)
		if mapID then
			w.mapID = mapID
		end
	end
	function C_Map.OpenWorldMap(mapID) -- the client's WORLD_MAP_OPEN, handled by the map with OpenWorldMap within the call
		if WOW.lockdown and not WOW.secure then
			w.refused = (w.refused or 0) + 1 -- the red "Interface action failed"
			return
		end
		OpenWorldMap(mapID)
	end
	QuestModelScene = CreateFrame("Frame", "QuestModelScene", UIParent)
	QuestModelScene:Hide()
	function QuestMapFrame_OpenToQuestDetails(id)
		OpenQuestLog()
		WOW.Secure(C_QuestLog.SetSelectedQuest, id)
		p.DetailsFrame.questID = id
		p.DetailsFrame:Show()
		w.mapID = 1429
		if GAME.portrait then -- QuestFrame_ShowQuestPortrait(mapFrame, ...): off the map's right edge
			QuestModelScene:ClearAllPoints()
			QuestModelScene:SetPoint("TOPLEFT", w, "TOPRIGHT", 1, -43)
			QuestModelScene:SetParent(w)
			QuestModelScene:Show()
		end
	end

	QuestLogPopupDetailFrame = CreateFrame("Frame", "QuestLogPopupDetailFrame", UIParent)
	QuestLogPopupDetailFrame:Hide()
	function QuestLogPopupDetailFrame:ShowQuest(id)
		if self:IsShown() and self.questID == id then
			HideUIPanel(self)
			return
		end
		self.questID = id
		WOW.Secure(C_QuestLog.SetSelectedQuest, id)
		w:Hide() -- replaced: the panel manager's own (secure) hide, allowed in combat
		ShowUIPanel(self)
	end
	function QuestUtil.OpenQuestDetails(id)
		QuestLogPopupDetailFrame:ShowQuest(id)
	end
	InputUtil = { IsGamepadUIEnabled = function()
		return GAME.gamepad
	end }
	return w, p
end

REDIRECT = { game = game, layOut = layOut, flags = GAME } -- for test_dockwalk.lua (T.Borrow)

local function load(sel)
	local w, p = game()
	T.MockLog()
	local ns = T.Load({ cdb = { selected = sel or 6184 } })
	return ns, w, p
end

-- Questie's "open the quest log" on Forever (TrackerUtils:ShowQuestLog): select, then ask the client for the map.
local function questie(id)
	C_QuestLog.SetSelectedQuest(id)
	C_Map.OpenWorldMap(1428)
end

local function settle()
	WOW.NextFrame()
	WOW.NextFrame()
end

-- Ours, with the map: the window open (at the quest), the map docked, the game's panel nowhere in view.
local function ours(ns, id, what)
	T.ok(ns.frame:IsShown(), what .. ": the window opens")
	if id then
		T.eq(ns.S.sel, id, what .. ": at the quest")
	end
	T.ok(WorldMapFrame:IsShown() and ns.MapDock.Docked(), what .. ": the map docked")
	T.eq(ns.MapDock.PanelShown(), false, what .. ": the game's quest log out of sight")
	T.eq(QuestLogPopupDetailFrame:IsShown(), false, what .. ": no popup")
end

local function shut(ns, what)
	T.eq(ns.frame:IsShown(), false, what .. ": the window shut")
	T.eq(WorldMapFrame:IsShown(), false, what .. ": the map shut")
end

----------------------------------------
-- Quest requests
----------------------------------------
T.test("a tracker's click opens the window at the quest with the map docked, the game's panel parked", function()
	local ns, w, p = load()
	QuestMapFrame_OpenToQuestDetails(4866)
	ours(ns, 4866, "a click")
	T.ok(p:IsShown() and ns.MapDock.Parked(), "the game's panel left open, parked (never shut from here)")
	T.ok(p:GetHeight() > 400, "as tall as it was: nothing in it laid out again")
	settle()
	ours(ns, 4866, "a frame later")
	T.near(w:GetWidth(), 697 + ns.MapDock.IN_L + ns.MapDock.IN_R + LOG_W, 0.01, "the canvas fills the slot")
	WOW.now = WOW.now + 1
	QuestMapFrame_OpenToQuestDetails(4729)
	ours(ns, 4729, "a second click with the window open")
	ns.Hide()
	shut(ns, "closed")
	T.eq(ns.MapDock.Parked(), false, "the panel back in its place once the map is hidden")
end)
-- the parked panel without its height
T.catches("\tf:SetSize(width, height) -- the size it has now", "\t-- the size it has now")

T.test("the game hands offsets back as floats (-4000.0002): the panel counts as parked and goes back home", function()
	local ns, w, p = load()
	local get = p.GetPoint
	function p.GetPoint(self, i) -- as in game, 15 Dec 2026
		local a, rel, b, x, y = get(self, i)
		return a, rel, b, x and x - 0.0002441406, y
	end
	QuestMapFrame_OpenToQuestDetails(4866)
	settle()
	settle()
	T.eq(ns.MapDock.PanelShown(), false, "parked, not the game's log in view")
	ns.Hide()
	T.eq(select(2, p:GetPoint(1)), w, "back on the map, not left off the screen")
end)

T.test("the map docks after a click even when the game left its panel open from before (the shut-map bug)", function()
	local ns = load()
	QuestMapFrame_OpenToQuestDetails(4866)
	settle()
	ns.Hide()
	WOW.now = WOW.now + 1
	ns.Show() -- L: the dock opens the map again; the game shows it with its panel still open
	settle()
	ours(ns, nil, "L after a click")
	T.eq(ns.F.mmMap.note:IsShown(), false, "no 'map is shut' note")
	ns.Hide()
	WOW.now = WOW.now + 1
	QuestMapFrame_OpenToQuestDetails(4729)
	settle()
	ours(ns, 4729, "a second click")
end)

T.test("a click with the window open and its map docked: the quest follows, the map stays docked", function()
	local ns = load()
	ns.Show()
	settle()
	ours(ns, 6184, "open")
	QuestMapFrame_OpenToQuestDetails(4866)
	ours(ns, 4866, "the click")
	settle()
	ours(ns, 4866, "a frame later")
end)

T.test("View in quest log opens the window at the quest and shuts the game's popup", function()
	local ns = load()
	QuestUtil.OpenQuestDetails(4866)
	T.eq(QuestLogPopupDetailFrame:IsShown(), false, "the popup shut at once")
	settle()
	ours(ns, 4866, "View in quest log")
	-- with the window open: the popup pushes the docked map out of the game's left slot; the map docks again
	WOW.now = WOW.now + 1
	QuestUtil.OpenQuestDetails(4729)
	settle()
	ours(ns, 4729, "View in quest log with the window open")
end)

T.test("every way in lights the quest as a tracker's click does, View in quest log with the window open too", function()
	local ns = load()
	local function pings(id, what)
		local G = ns.MapLight.go
		T.ok(G, what .. ": the quest's light waits for its map")
		T.eq(G.sel, id, what .. ": at the quest")
		T.eq(G.bright, false, what .. ": the map dark round it")
		ns.MapLight.EndGo()
		WOW.now = WOW.now + 1
	end
	QuestMapFrame_OpenToQuestDetails(4866)
	pings(4866, "a tracker's click, shut")
	QuestMapFrame_OpenToQuestDetails(4866)
	pings(4866, "the same quest again, open")
	QuestMapFrame_OpenToQuestDetails(4729)
	pings(4729, "another quest, open")
	-- the popup pushes the docked map out: the redock must not let the click's light go with the old dock
	QuestUtil.OpenQuestDetails(4866)
	pings(4866, "View in quest log, open")
	settle()
	ns.Hide()
	settle()
	QuestUtil.OpenQuestDetails(4729)
	pings(4729, "View in quest log, shut")
	ns.Hide()
	settle()
	questie(4866)
	pings(4866, "Questie's tracker, shut")
end)

T.test("Questie: a quest selected, then the map opened through the client, opens the window with the map", function()
	local ns = load()
	questie(4866)
	ours(ns, 4866, "Questie")
	T.eq(ns.Redirect.sel, nil, "the request is used up")
	ns.Hide()
	WOW.now = WOW.now + 1
	C_QuestLog.SetSelectedQuest(4729)
	WOW.now = WOW.now + 0.6
	C_Map.OpenWorldMap(1428)
	settle()
	-- not the quest's request any more, but the game shows its map with the panel the last request left open: ours,
	-- at the map asked for
	ours(ns, 4866, "0.6 s later: the window as it was")
	T.eq(WorldMapFrame.mapID, 1428, "the map asked for, kept")
end)

----------------------------------------
-- The log without a quest: the "!" button, M, the map's own buttons, anyone's OpenQuestLog
----------------------------------------
T.test("the quest giver's portrait the game hangs off the map's edge is parked with the panel, and put back", function()
	local ns, w = load()
	GAME.portrait = true
	QuestMapFrame_OpenToQuestDetails(4866)
	settle()
	ours(ns, 4866, "a click")
	T.ok(QuestModelScene:IsShown() and select(2, QuestModelScene:GetPoint(1)) == UIParent, "the portrait out of sight")
	QuestMapFrame_OpenToQuestDetails(4729) -- the game anchors it anew: parked again
	settle()
	T.eq(select(2, QuestModelScene:GetPoint(1)), UIParent)
	ns.Hide()
	T.eq(select(2, QuestModelScene:GetPoint(1)), w, "back where the game put it once the map is hidden")
	GAME.portrait = false
end)

T.test("closing gives the game's map back at the game's own size for its state (the panel shut while docked)", function()
	local ns, w, p = load()
	QuestMapFrame_OpenToQuestDetails(4866)
	settle()
	w:SetDisplayState("nolog") -- M: the game shuts its parked panel, keeps the map
	settle()
	ns.Hide()
	T.near(w:GetWidth(), MINI_W, 0.01, "702 wide, no panel's width left")
	T.eq(w.SidePanelToggle:IsShown(), true, "its side-panel button back")
	T.eq(p:IsShown(), false)
end)

T.test("in combat '!' with the window open shuts the window and doesn't reopen it the same frame", function()
	local ns, w = load()
	ns.Show()
	settle()
	WOW.EnterCombat()
	WOW.now = WOW.now + 1
	ToggleQuestLog()
	settle()
	T.eq(ns.frame:IsShown(), false, "shut")
	T.ok(w:IsShown() and w:GetRight() < 0 and not ns.MapDock.PanelShown(), "the map can't be shut: out of sight")
	WOW.LeaveCombat()
	settle()
	T.eq(w:IsShown(), false, "shut once combat ends")
	T.eq(WOW.blockedPanels or 0, 0, "no refused call")
end)

-- Shut in a fight by /cql, the map still open out of sight (docs/decisions/map-view.md "Closed in combat"): what the
-- player does next. The game's own code runs in WOW.Secure (its panel calls allowed in combat).
local function hiddenMap(questID)
	local ns, w, p = load()
	if questID then
		QuestMapFrame_OpenToQuestDetails(questID) -- a tracker's click: the game's panel left open, parked
	else
		ns.Show()
	end
	settle()
	WOW.EnterCombat()
	WOW.now = WOW.now + 1
	SlashCmdList.CLEANQUESTLOG("")
	settle()
	T.ok(not ns.frame:IsShown() and w:IsShown() and w:GetRight() < 0, "fixture: the map out of sight")
	WOW.now = WOW.now + 1
	return ns, w, p
end

T.test("shut in a fight, the map out of sight: M shuts it, or gets it back whole; '!' and a click open the window", function()
	local ns, w, p = hiddenMap()
	WOW.cvars.questLogOpen = "0"
	WOW.Secure(ToggleWorldMap) -- the panel as the player's setting has it: the game shuts its map
	settle()
	T.eq(w:IsShown(), false, "M: shut")
	T.eq(ns.MapDock.Docked(), false, "and put back")
	WOW.Secure(ToggleWorldMap)
	settle()
	T.ok(w:IsShown() and w:GetLeft() == 16 and not ns.frame:IsShown(), "M again: the game's map in its own place")
	WOW.LeaveCombat()
	settle()
	T.ok(w:IsShown(), "and left open when the fight ends")
	-- the panel not as the setting has it: the game leaves its map open, so it is the player's
	ns, w, p = hiddenMap(4866)
	WOW.cvars.questLogOpen = "0"
	WOW.Secure(ToggleWorldMap)
	T.ok(w:IsShown() and w:GetLeft() == 16 and not p:IsShown(), "M: the map back in view at once, no quest list")
	T.near(w:GetWidth(), MINI_W, 0.01, "at its own size")
	T.ok(w.BorderFrame:IsShown() and not ns.MapDock.Docked(), "whole, and let go")
	WOW.LeaveCombat()
	settle()
	T.ok(w:IsShown(), "left open when the fight ends")
	T.eq(WOW.blockedPanels or 0, 0, "no refused call")
	-- "!" and a tracker's click: the window with the live map, though the fight goes on
	for name, press in pairs({ ["!"] = ToggleQuestLog, click = function()
		QuestMapFrame_OpenToQuestDetails(4866)
	end }) do
		for _, quest in ipairs({ false, 4866 }) do
			ns, w = hiddenMap(quest or nil)
			WOW.Secure(name == "!" and ToggleQuestLog or press)
			settle()
			if not (name == "!" and quest) then
				ours(ns, nil, name)
			else -- its panel open already: the game's "!" shuts the map; the window opens without it
				T.ok(ns.frame:IsShown() and not w:IsShown(), "the window, the placeholder map")
			end
			T.eq(WOW.blockedPanels or 0, 0, "no refused call")
			WOW.LeaveCombat()
			settle()
			ours(ns, nil, name .. ", the fight over")
		end
	end
end)

T.test("shut in a fight, the map out of sight: a map link gets the game's map back, whole, its quest list in it", function()
	local ns, w, p = hiddenMap(4866)
	WOW.Secure(OpenWorldMap, 1429)
	T.ok(w:IsShown() and w:GetLeft() == 16 and w.mapID == 1429, "the game's map in its own place")
	T.near(w:GetWidth(), MINI_W + LOG_W, 0.01, "as wide as with its list")
	T.ok(p:IsShown() and select(2, p:GetPoint(1)) == w, "and the list in it: no blank column")
	settle()
	WOW.LeaveCombat()
	settle()
	T.ok(w:IsShown() and not ns.frame:IsShown(), "left open when the fight ends")
	T.eq(WOW.blockedPanels or 0, 0, "no refused call")
end)

T.test("shut in a fight, the map out of sight: the game's log asked for at a map: this window, and that map stays", function()
	WOW.playerMap, WOW.mapArt[1453] = 1453, { layer = {} }
	local ns, w = hiddenMap()
	WOW.Secure(OpenQuestLog, 1429)
	settle()
	ours(ns, nil, "asked for at a map")
	T.eq(w.mapID, 1429, "that map")
	WOW.LeaveCombat()
	settle()
	T.eq(w.mapID, 1429, "still, the fight over")
	T.eq(ns.MapDock.Stands(), "docked")
	T.eq(WOW.blockedPanels or 0, 0, "no refused call")
	WOW.playerMap = nil
end)
-- the map asked for turned to the player's own by the window opening
T.catches("ns.MapDock.Keep(open) -- the map", "open() -- the map")

T.test("the '!' button (ToggleQuestLog) opens the window with the map, and shuts both again", function()
	local ns = load()
	ToggleQuestLog()
	ours(ns, 6184, "the button")
	settle()
	WOW.now = WOW.now + 1
	ToggleQuestLog()
	shut(ns, "pressed again")
	WOW.now = WOW.now + 1
	ns.Show()
	settle()
	ToggleQuestLog() -- the window open with no game panel behind its map: the game opens its panel, the toggle shuts all
	shut(ns, "with the window opened by L")
end)

T.test("M: with the panel's setting on it opens this window; off, the game's plain map; with the window open, both shut", function()
	local ns, w = load()
	ToggleWorldMap()
	settle()
	ours(ns, nil, "M, quest log setting on")
	T.eq(w.mapID, 1453, "the map the game opened, kept")
	WOW.now = WOW.now + 1
	ToggleWorldMap()
	settle()
	shut(ns, "M again")
	WOW.cvars.questLogOpen = "0"
	WOW.now = WOW.now + 1
	ToggleWorldMap()
	settle()
	T.ok(w:IsShown() and not ns.frame:IsShown(), "setting off: the game's plain map")
	ToggleWorldMap()
	WOW.now = WOW.now + 1
	QuestMapFrame_OpenToQuestDetails(4866) -- leaves the game's panel open behind the dock
	settle()
	WOW.now = WOW.now + 1
	ToggleWorldMap() -- the game shuts its parked panel and keeps the map: the window and map shut here
	settle()
	shut(ns, "M with the window open")
end)
-- a way in no hook knows (M with the panel's setting on) leaves the game's quest log showing
T.catches("\tchecking:Go()\n", "")

T.test("the map's shrink and side-panel buttons open this window instead of the game's panel", function()
	local ns, w = load()
	WOW.cvars.miniWorldMap, WOW.cvars.questLogOpen = "0", "0"
	ToggleWorldMap()
	settle()
	T.ok(w:IsShown() and w.maxed and not ns.frame:IsShown(), "the full-screen map")
	w.wasShowing = true
	w:Minimize()
	settle()
	ours(ns, nil, "shrink")
	ns.Hide()
	WOW.cvars.questLogOpen = "0"
	WOW.now = WOW.now + 1
	ToggleWorldMap()
	settle()
	T.ok(w:IsShown() and not ns.frame:IsShown(), "the windowed plain map")
	w:ToggleSidePanel()
	settle()
	ours(ns, nil, "the side-panel button")
end)

T.test("the game's lent arrow: our dark box over it in every look (round 68), its art clear, its clicks its own; back as it was", function()
	local ns, w = load()
	local mm = w.BorderFrame.MaximizeMinimizeFrame
	local b = mm.MaximizeButton
	mm:SetFrameStrata("HIGH")
	local function look()
		local point, on = mm:GetPoint(1)
		return ("%s %s %s %d, scale %.3f, %s %d, alpha %d"):format(tostring(mm:GetParent()), point, tostring(on), mm:GetNumPoints(),
			mm:GetScale(), mm:GetFrameStrata(), mm:GetFrameLevel(), mm:GetAlpha())
	end
	local was = look()
	local function wear(key)
		ns.WearLook(ns.Logic.LookPicks(key))
		ns.Repaint()
	end
	WOW.cvars.miniWorldMap = "0"
	ToggleWorldMap()
	settle()
	b:SetSize(0, 0) -- (the game lays it out late)
	w:Minimize()
	settle()
	b:SetSize(24, 24)
	WOW.NextFrame()
	T.near(b:GetWidth() * mm:GetScale(), ns.F.maxBtn:GetWidth(), 1e-6, "as large as our own")
	local cover = ns.F.maxCover
	T.ok(ns.F.arrow == mm and cover:IsShown() and cover.glyph:IsShown() and mm:GetAlpha() == 0, "Game classic: ours")
	local ours = ns.F.maxBtn
	T.eq(look(), ("%s CENTER %s 1, scale %.3f, %s %d, alpha 0"):format(tostring(ns.frame), tostring(ours), mm:GetScale(),
		ours:GetFrameStrata(), ours:GetFrameLevel()), "in our own button's place")
	T.eq(ns.F.maxBtn:IsShown(), false, "which is hidden")
	wear("midnight")
	T.ok(cover:IsShown() and mm:GetAlpha() == 0, "Midnight too")
	T.ok(not cover:IsMouseEnabled() and b:IsVisible(), "the click goes to the game's button")
	T.ok(cover:GetFrameLevel() > b:GetFrameLevel(), "over it")
	ns.ApplyLevels()
	T.ok(cover:GetFrameLevel() > b:GetFrameLevel(), "after a relayout too")
	b:Click()
	settle()
	T.ok(w.maxed and mm:GetParent() == w.BorderFrame)
	T.ok(mm:GetAlpha() == 1 and not cover:IsShown(), "given back with its art")
	T.eq(look(), was, "as the game had it")
	T.ok(ns.F.maxBtn:IsShown(), "our own button back")
	w:Minimize()
	settle()
	T.ok(cover:IsShown() and mm:GetAlpha() == 0, "lent again: ours again")
	-- lit and pressed as the game's button is
	WOW.mouseOver[b] = true
	WOW.NextFrame()
	T.ok(cover.over and not cover.down, "lit under the pointer")
	b._state = "PUSHED"
	WOW.NextFrame()
	T.ok(cover.down, "down with it")
	b._state = nil
	WOW.mouseOver[b] = nil
	WOW.NextFrame()
	T.ok(not cover.over and not cover.down, "and off again")
end)
-- the game's arrow somewhere else than ours is drawn; ours left under it; the game's given back at our level
T.catches('\tmm:SetPoint("CENTER", F.maxBtn, "CENTER")\n', '\tmm:SetPoint("CENTER", F.close, "CENTER")\n')
T.catches("\tF.maxBtn:Hide()\n\tns.CoverArrow()", "\tns.CoverArrow()")
T.catches("\t\tns.SetTreeLevel(mm, a.level)\n", "")
-- the arrow as the game first has it, nothing to press
T.catches("\t\tD.SizeArrow() -- once the game", "\t\t-- once the game")

T.test("shrink, maximise, shrink again: a real title click leaves only the full map, including a recent selection", function()
	local ns, w = load()
	local mm = w.BorderFrame.MaximizeMinimizeFrame
	WOW.cvars.miniWorldMap = "0"
	ToggleWorldMap()
	settle()
	for i = 1, 3 do
		w:Minimize()
		settle()
		ours(ns, nil, "shrink")
		T.ok(mm.MaximizeButton:IsVisible(), "the native arrow is clickable")
		ns.ApplyLevels() -- a relayout keeps it over the title bar's border, like our own button
		T.ok(mm:GetFrameLevel() > ns.frame.NineSlice:GetFrameLevel(), "the arrow drawn over the border")
		T.eq(mm:GetFrameStrata(), ns.F.maxBtn:GetFrameStrata())
		C_QuestLog.SetSelectedQuest(4866)
		mm.MaximizeButton:Click()
		ns.MapDock.Tick() -- another request in the same frame must not put it back in the slot
		settle()
		T.ok(w:IsShown() and w.maxed and not ns.frame:IsShown() and not ns.MapDock.Docked())
		T.eq(mm:GetParent(), w.BorderFrame)
		T.eq(select(2, mm:GetPoint(1)), w.BorderFrame)
		T.eq(w:GetWidth(), 1703)
		T.eq(select(2, w:GetPoint(1)), UIParent)
		T.eq(w.SidePanelToggle:IsShown(), false)
		for i = 1, w.NavBar and w.NavBar:GetNumPoints() or 0 do -- the crumbs whole on the big map, none left on our band
			T.ok(select(2, w.NavBar:GetPoint(i)) ~= ns.F.mmCrumbSlot, "nav point " .. i)
		end
		T.eq(w:GetScale(), 1, "the game's own scale")
	end
end)

local function dockedLarge()
	local ns, w = load()
	WOW.cvars.miniWorldMap = "0"
	ToggleWorldMap()
	settle()
	ns.Show()
	settle()
	T.ok(ns.MapDock.Docked() and w.maxed, "fixture: docked large")
	return ns, w
end

T.test("shut in a fight over a large map, then '!' (the game makes it small, its list open): the log back, the map docked at once", function()
	local ns, w = dockedLarge()
	WOW.EnterCombat()
	ns.Hide()
	WOW.now = WOW.now + 1
	WOW.Secure(ToggleQuestLog)
	settle()
	ours(ns, nil, "'!'")
	T.eq(w.maxed, false)
	T.eq(ns.F.mmMap.note:IsShown(), false)
	T.eq(WOW.blockedPanels or 0, 0, "no refused call")
end)
-- the map still to be shut, though the window is back
T.catches("at.back, at.shut = true, nil", "at.back = true")

T.test("our own arrow on a large docked map, a quest selected just before: the log steps aside and stays away", function()
	local ns, w = dockedLarge()
	C_QuestLog.SetSelectedQuest(4866)
	ns.F.maxBtn:Click()
	settle()
	T.ok(w:IsShown() and w.maxed and not ns.frame:IsShown(), "the game's large map alone")
end)
-- our own set of the map taken for a tracker's request
T.catches("\tns.Redirect.MapReleased() -- (a quest", "\t-- (a quest")

-- As MapUtils does (1.10.100): each point the map is given and each change of its size is answered with a size of its own, the map hung on the
-- screen where it lies. As in the game, a change of size is told of at the frame's end, or once someone asks where the map is. answer: another's.
local function resizer(w, answer)
	local busy, told = false, w:GetWidth()
	local function tell()
		local width, height = w:GetSize()
		if width ~= told then
			told = width
			WOW.RunScript(w, "OnSizeChanged", width, height)
		end
	end
	local function own()
		if busy or not w:IsShown() then
			return
		end
		busy = true
		w:SetSize(1480, 1028)
		local x, y = w:GetLeft(), w:GetTop()
		w:ClearAllPoints()
		w:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
		busy = false
	end
	hooksecurefunc(w, "SetPoint", answer or own)
	w:HookScript("OnSizeChanged", answer or own)
	CreateFrame("Frame"):SetScript("OnUpdate", tell)
	local left = w.GetLeft
	w.GetLeft = function(...)
		tell()
		return left(...)
	end
end

for _, size in ipairs({ "large", "small" }) do
	T.test(("another add-on with a size of its own for the map, L over the game's %s one: in our slot all the same, and at rest"):format(size), function()
		local ns, w = load()
		resizer(w)
		WOW.cvars.miniWorldMap, WOW.cvars.questLogOpen = size == "large" and "0" or "1", "0"
		ToggleWorldMap()
		settle()
		T.eq(w:GetWidth(), 1480, "fixture: its size")
		local point, on, to, x, y = w:GetPoint(1)
		local was = ("%s %s %s %d %d"):format(point, tostring(on), to, x, y)
		for i = 1, 2 do
			ns.Show()
			settle()
			T.ok(ns.MapDock.Docked(), "docked")
			T.eq(select(2, w:GetPoint(1)), ns.F.mmMap, "on the slot")
			T.near(w:GetWidth(), ns.F.mmMap:GetWidth() + 5, 1, "of its width")
			T.near(w:GetHeight(), ns.F.mmMap:GetHeight() + 69, 1, "and height")
			local n, set = 0, w.SetSize
			w.SetSize = function(...)
				n = n + 1
				return set(...)
			end
			WOW.Advance(1)
			T.eq(n, 0, "nobody at odds over it")
			w.SetSize = set
			local left, top = w:GetLeft(), w:GetTop() -- hung on the screen as it lies: no place of the game's
			w:ClearAllPoints()
			w:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
			WOW.Advance(1)
			T.eq(select(2, w:GetPoint(1)), ns.F.mmMap, "on the slot again")
			ns.MapDock.Leave(false)
			point, on, to, x, y = w:GetPoint(1)
			T.eq(("%s %s %s %d %d"):format(point, tostring(on), to, x, y), was, "back where the game had it, time " .. i)
			w:GetLeft()
			T.eq(w:GetWidth(), 1480, "at its size")
			ns.Hide()
			settle()
			if not w:IsShown() then
				ToggleWorldMap()
				settle()
			end
		end
	end)
end
-- its size left to stand, its place too; its hook set off by our place; the slot's corner kept as the game's place
T.catches("\t\tw:SetSize(put[1], put[2])\n", "")
T.catches("\t\tw:GetLeft()\n", "")
T.catches("\tif not D.OnSlot(w, F.mmMap) then\n\t\tpin(w)", "\tif false then\n\t\tpin(w)")
T.catches("\town.SetPoint(f, ...)", "\tf:SetPoint(...)")
T.catches(" or D.IsOff(w) or atSlot(w)", " or D.IsOff(w)")

T.test("an add-on that answers every size of the map's, ours too: no endless round, the window stays", function()
	local ns, w = load()
	local n = 0
	local function answer()
		n = n + 1
		if n < 90 and w:GetWidth() ~= 1480 then
			w:SetSize(1480, 1028)
			w:GetLeft()
		end
	end
	resizer(w, answer)
	ns.Show()
	WOW.NextFrame()
	T.ok(ns.frame:IsShown() and ns.MapDock.Docked(), "docked")
	T.ok(n < 30, "asked " .. n .. " times")
end)
T.catches("if put[3] > 0 and (", "if (")

T.test("a map whose functions an add-on has wrapped in one of its own: docked all the same", function()
	local ns, w = load()
	local game = getmetatable(w).__index
	setmetatable(w, { __index = function(_, key)
		return game[key]
	end })
	ns.Show()
	settle()
	T.ok(ns.MapDock.Docked() and select(2, w:GetPoint(1)) == ns.F.mmMap)
	T.eq(#ns.errors, 0)
end)
T.catches('type(own) == "table" and own or f', "own")

-- The map's own OnShow, in our open's call or once all our window's OnShow does is over (WOW.nested): the player's map and settings put back.
for _, nested in ipairs({ "after", "at once" }) do
	T.test(("the map's own OnShow run %s: the quest's map all the same, and its quest list left shut"):format(nested), function()
		WOW.nested = nested
		local w, p = game()
		WOW.playerMap = 1453
		T.MockLog()
		T.FakeQuestie({ zones = { ui = { [28] = 1422 } } })
		local ns = T.Load({ cdb = { selected = 6184 } })
		for _, what in ipairs({ "the first show after the login", "a later one" }) do
			ns.OpenQuest(6184)
			WOW.NextFrame()
			ours(ns, 6184, what)
			T.eq(w:GetMapID(), 1422, what .. ": the quest's map")
			T.eq(p:IsShown(), false, what .. ": no quest list, not even one put away")
			ns.Hide()
			WOW.NextFrame()
			T.eq(GetCVar("miniWorldMap") .. GetCVar("questLogOpen"), "11", "the player's settings theirs again")
		end
	end)

	T.test(("the map set to open large, its own OnShow run %s: L opens the log, the small map in it"):format(nested), function()
		WOW.nested = nested
		local ns, w = load()
		WOW.cvars.miniWorldMap = "0"
		for _, what in ipairs({ "the first show after the login", "a later one" }) do
			ns.Show()
			WOW.NextFrame()
			ours(ns, 6184, what)
			T.eq(w.maxed, false, what .. ": small, in its slot")
			ns.Hide()
			WOW.NextFrame()
			T.eq(GetCVar("miniWorldMap"), "0", "the player's setting theirs again")
		end
	end)
end
-- the map taken in the middle of its own opening
T.catches("w:IsShown() and (at.shown or GetTime() > at.since)", "w:IsShown()",
	"the map's own OnShow run after: the quest's map all the same, and its quest list left shut")
T.catches("w:IsShown() and (at.shown or GetTime() > at.since)", "w:IsShown()",
	"the map set to open large, its own OnShow run after: L opens the log, the small map in it")
-- our own open, heard by our own hook, taken for the player's asking for a map
T.catches("if asking then\n\t\treturn -- (by us)\n\tend", "",
	"the map's own OnShow run after: the quest's map all the same, and its quest list left shut")

T.test("the game asked for its map while the log's is still on its way: whoever asked last has it", function()
	WOW.playerMap = 1453
	local ns, w = load()
	ns.Show()
	T.eq(ns.MapDock.Stands(), "opening", "fixture: on its way")
	OpenWorldMap(1429)
	settle()
	ours(ns, 6184, "a map link")
	T.eq(w:GetMapID(), 1429, "the link's map")
	ns.Hide()
	settle()

	ns.Show()
	ToggleWorldMap()
	settle()
	T.ok(not (ns.frame:IsShown() or w:IsShown()), "M: the log and its map shut as one")

	ns.Show()
	WOW.PressEscape()
	T.eq(ns.MapDock.Stands(), "opening cancel", "fixture: shut before its map came")
	ToggleWorldMap()
	settle()
	T.ok(w:IsShown() and not ns.frame:IsShown(), "shut, then M: the game's map, and it stays")
end)
T.catches('elseif at.is == "opening" or at.is == "waiting"', 'elseif at.is == "waiting"')
T.catches('\telseif at.cancel then\n\t\tD.To("away")\n', "")
T.catches('\telseif at.shown then\n\t\tD.To("away")\n\t\tns.Hide()\n', "")

T.test("a quest opened in a fight, then a map link: once the fight ends the link's map is docked, though the slot was drawn again", function()
	T.FakeQuestie({ zones = { ui = { [28] = 1422 } } })
	local ns, w = load()
	WOW.EnterCombat()
	CleanQuestLog.OpenQuest(6184)
	T.eq(ns.MapContext().ui .. " " .. ns.MapDock.Stands(), "1422 waiting fight", "fixture: its own map would join as the fight ends")
	OpenWorldMap(1429)
	settle()
	ns.Redraw({ chain = true })
	WOW.LeaveCombat()
	settle()
	ours(ns, 6184, "the fight over")
	T.eq(w:GetMapID(), 1429, "the link's map")
end)
T.catches("local view = D.Wanted(ctx) or asked", "local view = D.Wanted(ctx)")

T.test("a game rule switches its map off: the log opens without it, the slot saying so, by every way in", function()
	local ns, w = load()
	C_GameRules.IsGameRuleActive = function(rule)
		return rule == Enum.GameRule.WorldMapDisabled
	end
	ns.Show()
	settle()
	T.ok(ns.frame:IsShown() and not w:IsShown())
	T.eq(ns.F.mmMap.note:GetText(), "The game's map can't open here.")
	QuestUtil.OpenQuestDetails(4866)
	settle()
	T.ok(ns.frame:IsShown() and ns.S.sel == 4866 and not QuestLogPopupDetailFrame:IsShown(), "the game's popup: ours in its place")
	ns.Hide()
end)
T.catches("\t\tand not C_GameRules.IsGameRuleActive(Enum.GameRule.WorldMapDisabled)\n", "")
T.catches("EACH[D.at.is]\n\tif run then\n", "EACH[D.at.is]\n\tif true then\n")

T.test("OpenQuestLog from anyone (no hook of its own) is caught on the next frame", function()
	local ns = load()
	OpenQuestLog(1429)
	settle()
	ours(ns, 6184, "OpenQuestLog")
	T.eq(WorldMapFrame.mapID, 1429, "at the map asked for")
end)

----------------------------------------
-- What stays the game's, and combat
----------------------------------------
T.test("a plain map (Show on map, a waypoint) stays the game's", function()
	local ns, w = load()
	WOW.cvars.questLogOpen = "0"
	OpenWorldMap(1429)
	settle()
	T.ok(w:IsShown() and not ns.frame:IsShown(), "the map alone")
	ns.Snapshot.WithSelected(4866, function() end)
	C_Map.OpenWorldMap(1428)
	settle()
	T.ok(not ns.frame:IsShown(), "after the add-on's select-read-restore")
	T.ok(not ns.Snapshot.selecting, "the flag is down again")
end)

T.test("a quest the list leaves out opens the window as it was (never the game's log)", function()
	local ns = load()
	WOW.quests[4866].hidden = true
	WOW.Fire("QUEST_LOG_UPDATE")
	QuestMapFrame_OpenToQuestDetails(4866)
	ours(ns, 6184, "hidden quest")
	ns.Hide()
	WOW.now = WOW.now + 1
	QuestUtil.OpenQuestDetails(123456)
	T.ok(ns.frame:IsShown() and not QuestLogPopupDetailFrame:IsShown(), "not in the log: the window, no popup")
end)

T.test("in combat: a click opens the window with the map docked; the popup stays the game's; nothing refused", function()
	local ns, w = load()
	WOW.EnterCombat()
	QuestMapFrame_OpenToQuestDetails(4866)
	T.ok(ns.frame:IsShown() and ns.MapDock.Docked() and not ns.MapDock.PanelShown(), "ours, docked")
	QuestUtil.OpenQuestDetails(4729)
	settle()
	T.ok(QuestLogPopupDetailFrame:IsShown(), "the popup can't be shut in combat: the game's")
	T.eq(WOW.blockedPanels or 0, 0, "no refused call")
	WOW.LeaveCombat()
	HideUIPanel(QuestLogPopupDetailFrame)
	ns.Hide()
	-- a protected map in combat is left to the game
	WOW.now = WOW.now + 1
	function w.IsProtected()
		return true
	end
	WOW.EnterCombat()
	QuestMapFrame_OpenToQuestDetails(4866)
	settle()
	T.ok(w:IsShown() and not ns.frame:IsShown(), "protected: the game's")
	WOW.LeaveCombat()
end)

T.test("with a controller: the log's too; the game's where the player keeps that, and in a fight, unless the log is open", function()
	local ns, w = load()
	GAME.gamepad = true
	ns.KeepSettings({ padStock = true })
	T.eq(ns.Redirect.CanTake(), false, "kept: the game's")
	ns.KeepSettings({ padStock = false })
	QuestMapFrame_OpenToQuestDetails(4866)
	settle()
	T.ok(w:IsShown() and ns.frame:IsShown(), "ours")
	WOW.EnterCombat()
	T.eq(ns.Redirect.CanTake(), true, "open: ours to read")
	ns.Hide()
	T.eq(ns.Redirect.CanTake(), false, "shut: the game's own")
	WOW.LeaveCombat()
	T.eq(ns.Redirect.CanTake(), true)
	GAME.gamepad = false
end)
-- a controller always gets the game's log, or in a fight one of ours it can't be handed to
T.catches("ns.PadWanted() and (ns.frame:IsShown()", "false and (ns.frame:IsShown()")
T.catches("(ns.frame:IsShown() or not ns.Pad.Restricted())", "true")

----------------------------------------
-- Installing
----------------------------------------
T.test("installed once at login: six hooks, three OnShow watches; a client without the world map hooks nothing", function()
	local ns = load()
	T.eq(WOW.calls.hooksecurefunc, 6)
	ns.Redirect.Install()
	T.eq(WOW.calls.hooksecurefunc, 6, "a second Install adds none")
end)

T.test("without WorldMapFrame (the other suites' stub) nothing is hooked", function()
	T.MockLog()
	local ns = T.Load({ cdb = { selected = 6184 } })
	T.eq(WOW.calls.hooksecurefunc, nil)
	T.eq(ns.Redirect.installed, nil)
end)
