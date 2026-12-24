-- redirect: all roads lead here (App/Redirect.lua, 15 Dec 2026). Every way the game opens its quest log (the world
-- map's quest panel, the quest popup) opens this window at the quest with the map docked and the game's panel parked
-- (UI/Frame/MapDockPanel.lua): the trackers' clicks and "Show quest map", "View in quest log", Questie, the "!" button,
-- M and the map's shrink and side-panel buttons with the panel's setting on, OpenQuestLog from anyone; what stays the
-- game's: a plain map, the gamepad UI, the popup in combat, a protected map in combat.
local GAME = { gamepad = false }
local LOG_W, MINI_W = 333, 702

-- The game's side as Forever's UI has it (Blizzard_WorldMap QuestLogOwnerMixin's display states, Blizzard_WorldMap.lua's
-- globals, QuestMapFrame.lua, QuestUtils.lua). The game's own selection calls are secure (allowed in combat), so these
-- set WOW.selected directly.
local function game()
	SetCVar = function(k, v)
		WOW.cvars[k] = v ~= nil and tostring(v) or nil
	end
	WOW.cvars.miniWorldMap, WOW.cvars.questLogOpen = "1", "1"
	local w = CreateFrame("Frame", "WorldMapFrame", UIParent)
	w:Hide()
	w:SetSize(MINI_W, 534)
	w:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, 0)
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
	local p = CreateFrame("Frame", "QuestMapFrame", w)
	p:Hide()
	p:SetSize(LOG_W, 500)
	p:SetPoint("TOPRIGHT", w, "TOPRIGHT", -3, -25)
	p:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", -3, 3)
	p.DetailsFrame = CreateFrame("Frame", nil, p)
	p.DetailsFrame:Hide()

	local function panelShown(shown)
		if shown ~= p:IsShown() then
			w:SetWidth(MINI_W + (shown and LOG_W or 0))
			p:SetShown(shown)
		end
	end
	function w.SetDisplayState(self, state)
		if state == "closed" then
			HideUIPanel(self)
			return
		end
		ShowUIPanel(self)
		if state == "max" then
			if not self.maxed then
				panelShown(false)
				self.maxed = true
			end
		else
			self.maxed = false
			panelShown(state == "log")
		end
		self.SidePanelToggle:SetShown(not self.maxed)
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
		self:ClearAllPoints()
		self:SetPoint("TOP", UIParent, "TOP", 0, 0)
		self:SetSize(1703, 1200)
		if self.NavBar then
			self.NavBar:SetPoint("TOPLEFT", self, "TOPLEFT", 8, -25) -- the game moves its TOPLEFT only
		end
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
	w:SetScript("OnShow", function(self) -- WorldMapMixin:OnShow
		if self.needUpdate then
			self.needUpdate = nil
			self:SetDisplayState(openState())
		end
		-- Later shows keep the last mode even after a CVar change (Forever, 18 Dec).
	end)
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
	function C_Map.OpenWorldMap(mapID) -- the client's WORLD_MAP_OPEN, handled by the map with OpenWorldMap
		OpenWorldMap(mapID)
	end
	QuestModelScene = CreateFrame("Frame", "QuestModelScene", UIParent)
	QuestModelScene:Hide()
	function QuestMapFrame_OpenToQuestDetails(id)
		OpenQuestLog()
		WOW.selected = id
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
		WOW.selected = id
		if w:IsShown() then -- both are the panel manager's "left" panels (pushable 0): the popup replaces the map
			w:Hide() -- the panel manager's own (secure) hide, allowed in combat
		end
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
	local function wear(key)
		ns.WearLook(ns.Logic.LookPicks(key))
		ns.Repaint()
	end
	WOW.cvars.miniWorldMap = "0"
	ToggleWorldMap()
	settle()
	w:Minimize()
	settle()
	local cover = ns.F.maxCover
	T.ok(ns.F.arrow == mm and cover:IsShown() and cover.glyph:IsShown() and mm:GetAlpha() == 0, "Game classic: ours")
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
		ns.MapDock.Sync() -- another request in the same frame must not put it back in the slot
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

T.test("with the gamepad UI on, requests stay the game's", function()
	local ns, w = load()
	GAME.gamepad = true
	QuestMapFrame_OpenToQuestDetails(4866)
	settle()
	GAME.gamepad = false
	T.ok(w:IsShown() and not ns.frame:IsShown())
end)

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
