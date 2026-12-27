-- Clean Quest Log: all roads lead here (the user, 15 Dec 2026). Whatever opens the game's quest log (Forever's is the
-- world map's quest panel, QuestMapFrame, or the quest popup, QuestLogPopupDetailFrame) opens this window instead: at
-- the quest, with the map docked (UI/Map/MapDock*.lua). One router, R.Route; each way in is one line to it:
--   QuestMapFrame_OpenToQuestDetails(id)  the trackers' clicks (Blizzard's, Clean Quest Tracker), "Show quest map",
--                                         the quest timer, the popup's map button
--   QuestUtil.OpenQuestDetails(id)        "View in quest log" (the popup)
--   ToggleQuestLog()                      the "!" micro button, the game's own L binding, other add-ons: a toggle
--   ToggleWorldMap()                      M with this window open: the window and its map shut together (shut in a fight,
--                                         its map still out of sight: M gets it back, as a map link does)
--   C_QuestLog.SetSelectedQuest, then OpenWorldMap within R.WINDOW: Questie's tracker
-- Those are post-hooks (hooksecurefunc: the game's call runs first, untouched; the hook gives the quest and the intent the
-- same frame). Behind them, the choke point: OnShow on the panel, the map and the popup (HookScript) marks a check for
-- the next frame, which routes whatever still shows the game's log, so a caller no hook knows (M or the map's
-- shrink button with the game's "quest log open" setting, the side-panel button, OpenQuestLog from the bonus tracker or
-- another add-on) still ends here.
-- The game's map is left open for the dock to take (its panel parked out of sight, MapDockPanel.lua); the popup is shut
-- with HideUIPanel (the panel manager's secure delegate). Nothing of the game's is replaced. Left to the game: with a
-- controller, what padRefuses says; in combat, the popup (HideUIPanel is refused then) and a map or panel that is protected.
local _, ns = ...

local R = {}
ns.Redirect = R
R.WINDOW = 0.5 -- seconds from a quest's selection to the map opening that still counts as one request

----------------------------------------
-- The game's frames, read when needed (absent ones are skipped)
----------------------------------------
local function map()
	return rawget(_G, "WorldMapFrame")
end

local function panel()
	return rawget(_G, "QuestMapFrame")
end

local function popup()
	return rawget(_G, "QuestLogPopupDetailFrame")
end

-- With the game's controller interface on: its own log where the player keeps that, and in a fight, when the controller can't be handed
-- to a window of ours; one that is open stays, to be read (UI/Pad/PadHand.lua).
local function padRefuses()
	return ns.Pad.On() and not (ns.PadWanted() and (ns.frame:IsShown() or not ns.Pad.Restricted()))
end

-- The quest the game's panel shows on its details page (its own field), else none: the list.
local function panelQuest()
	local details = panel() and panel().DetailsFrame
	local id = details and details.IsShown and details:IsShown() and tonumber(details.questID)
	return id and id > 0 and id or nil
end

----------------------------------------
-- The router
----------------------------------------
-- A request this window can take now: not in combat when a frame it moves is protected.
function R.CanTake()
	if not ns.frame or padRefuses() then
		return false
	end
	local D = ns.MapDock
	return not (ns.Locked(map()) or ns.Locked(panel()))
end

local function shutPopup()
	local p = popup()
	if p and p:IsShown() then
		HideUIPanel(p)
	end
end

-- The window at the quest, its map docked. True when it shows.
local function open(id)
	local opened = id and id > 0 and ns.OpenQuest(id)
	if not opened then
		ns.Show() -- no quest, or one the list leaves out: the window as it was
	end
	shutPopup()
	ns.MapDock.Redock() -- the popup pushed the docked map out of its slot, or the map is open but not docked
	ns.MapDock.Tick() -- a map docked already: the game's panel parked now, before it draws
	if opened and not ns.MapLight.go then
		ns.LightQuest(id) -- the redock let the click's light go with the old dock: it waits for the new one
	end
	return ns.frame:IsShown()
end

local function take(questID, how)
	if how == "toggle" and R.before then
		R.shutAt = GetTime() -- this frame's check leaves a panel the game opened on the way to the dock's Close
		ns.Hide() -- the window and its docked map, as one piece
		return true
	elseif how == "map" then
		return ns.MapDock.Keep(open) -- the map the game was asked for stays in view
	end
	return open(tonumber(questID))
end

-- The one way in. how: "open" (the default), "toggle" (shuts the window when it was open before this frame's first
-- request), "map" (the map itself was asked for: the docked map keeps what the game shows). True when this window took
-- it; false leaves the game's window as it is.
function R.Route(questID, how)
	local now = GetTime()
	if R.at ~= now then
		R.at, R.before = now, ns.frame and ns.frame:IsShown() or false
	end
	R.sel = nil
	if R.busyAt == now or not R.CanTake() then -- re-entered by our own opening (the dock's map), or not now
		return false
	end
	if how ~= "toggle" and popup() and popup():IsShown() and ns.InCombat() then
		return false -- the popup can't be shut in combat: it stays the game's
	end
	R.busyAt = now
	local took = take(questID, how)
	R.busyAt = nil
	return took
end

----------------------------------------
-- The choke point: whatever still shows the game's log in the next frame
----------------------------------------
function R.Check()
	if R.shutAt == GetTime() then
		return -- "!" shut the window this frame (in combat the game's map stays open till combat ends)
	end
	local p = popup()
	if p and p:IsShown() then
		R.Route(p.questID)
	elseif ns.MapDock.PanelShown() then
		if ns.frame and ns.frame:IsShown() and ns.MapDock.Busy() then -- (no ns.frame: the window stood down at login)
			return -- our own map, opening or docked: the dock parks the panel (D.Tick)
		end
		local id = panelQuest()
		R.Route(id, not id and "map" or nil)
	end
end

local checking = ns.EachFrame("redirect", function()
	R.Check()
end)

local function pend()
	checking:Go()
end

----------------------------------------
-- The ways in
----------------------------------------
local function onDetails(questID)
	R.Route(questID)
end

local function onToggle()
	R.Route(nil, "toggle")
end

-- M with this window open: the game shut the map (the dock's watch closes the window), maximised it (the window steps
-- aside), or left it windowed and docked (shutting its parked panel): then the window and the map shut here. A map M
-- opens in a fight, this window waiting for it or gone, is the player's (D.AskedFor).
local function onMapKey()
	local w, D = map(), ns.MapDock
	if not (w and w:IsShown()) then
		return
	elseif not (ns.frame and ns.frame:IsShown() and D.Docked()) then
		D.AskedFor()
	elseif not D.Maxed(w) and not D.PanelShown() and R.at ~= GetTime() then
		ns.Hide()
	end
end

-- A quest selected by someone else is remembered for R.WINDOW (Snapshot.WithSelected's select-read-restore is ours: it
-- neither sets nor clears it).
local function onSelect(questID)
	if ns.Snapshot.selecting then
		return
	end
	questID = tonumber(questID)
	if questID and questID > 0 then
		R.sel, R.selAt = questID, GetTime()
	else
		R.sel = nil
	end
end

-- A manual maximise ends any pending tracker request before the dock refreshes the map.
function R.MapReleased()
	R.sel = nil
end

local function onWorldMap()
	local id, at = R.sel, R.selAt
	R.sel = nil
	if id and GetTime() - at <= R.WINDOW and C_QuestLog.GetSelectedQuest() == id then
		R.Route(id)
	else
		ns.MapDock.AskedFor()
	end
end

----------------------------------------
-- Installing, once at login (App/Boot.lua)
----------------------------------------
-- fn after each call of the game's function `name` (of: the table it is in).
local function hook(name, fn, of)
	if not pcall(hooksecurefunc, of or _G, name, fn) then
		ns.Refused(name)
	end
end

local function watchShow(frame)
	if frame and frame.HookScript then
		frame:HookScript("OnShow", pend)
	end
end

function R.Install()
	if R.installed or not (map() or popup()) then
		return
	end
	R.installed = true
	hook("QuestMapFrame_OpenToQuestDetails", onDetails)
	hook("OpenQuestDetails", onDetails, QuestUtil)
	hook("ToggleQuestLog", onToggle)
	hook("ToggleWorldMap", onMapKey)
	hook("SetSelectedQuest", onSelect, C_QuestLog)
	hook("OpenWorldMap", onWorldMap)
	watchShow(panel())
	watchShow(map())
	watchShow(popup())
end
