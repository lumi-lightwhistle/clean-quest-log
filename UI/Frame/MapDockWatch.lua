-- Clean Quest Log: Map mode's docked map (UI/Frame/MapDock.lua), its life: a pick's map (the quest's zone, whole),
-- opening through the game, the watch while docked (the game's panel layout moving or resizing it, the game shutting
-- or maximising it, a request opening its quest panel: parked, MapDockPanel.lua), the render's entry. Why: MapDock.lua.
local _, ns = ...
local F = ns.F
local D = ns.MapDock

----------------------------------------
-- Focus: the quest's map
----------------------------------------
-- The map a pick asks for (ctx: ns.MapContext's; nil or no map: the player's, nil).
function D.ViewFor(ctx)
	return { ui = ctx and ctx.ui or nil }
end

-- Turns the docked map to the view's map (the user's own zoom and drag stay while it is the same map).
function D.Focus(view)
	local w = D.Map()
	if D.saved and w and w:IsShown() and view.ui and w:GetMapID() ~= view.ui then -- shut (a panel pushed it out): D.Redock
		D.SecureMap(view.ui)
	end
end

----------------------------------------
-- Opening and the watch (a driver frame's OnUpdate while opening or docked)
----------------------------------------
local driver

local function watching(on)
	if not driver then
		driver = CreateFrame("Frame")
		D.driver = driver
	end
	driver:SetScript("OnUpdate", on and D.Tick or nil)
end

-- The shown map into the slot (windowed or maximised, its quest panel parked if a request left it open), the game making
-- its zoom levels for the slot's size (D.Refresh: none when the game's own show made them), at the view's map; at the
-- map the game shows after D.KeepView (a request for the map itself, App/Redirect.lua). The map's OnShow may run after
-- our open's set and show the player's map (in game 16 Dec 2026): the refresh then sets the quest's once.
local function take(w, view, ours)
	if D.Locked(w) then -- the window opens without it; docked once combat ends (D.Tick; the user's pick, 15 Dec 2026)
		D.lockWait = { take = true, ours = ours } -- ours: our own open showed it (shut after combat if the window goes)
		watching(true)
		ns.RenderMapBand(F.mapCtx) -- the slot's note
		return
	end
	local keep = D.keepView
	D.keepView = nil
	D.Dock(w)
	watching(true)
	D.Refresh(not keep and view and view.ui or w:GetMapID())
end

-- The next take keeps the map the game shows (not the quest's).
function D.KeepView()
	D.keepView = true
end

-- Opens (or takes, when it shows already) the game's map for Map mode, at view.ui.
function D.Open(view)
	local w = D.Map()
	if not w or D.saved then
		return
	end
	D.closed = nil
	local refused = ns.InCombat() and not w:IsShown() -- the game refuses our open in combat (D.SecureMap)
	if D.lockWait or D.Locked(w) or refused then -- a locked map is neither opened nor taken in combat, nor a shut one
		D.lockWait = D.lockWait or {} -- opened: it joins once combat ends
		D.lockWait.take = true
		D.lockWait.combat = D.lockWait.combat or refused or nil
		watching(true)
		return
	end
	if w:IsShown() then
		take(w, view)
		return
	end
	if D.opening then
		D.opening.cancel, D.opening.view = nil, view
		return
	end
	D.HoldCVars()
	D.opening = { at = GetTime(), view = view }
	watching(true)
	D.SecureMap(view and view.ui)
end

-- Our window closed or left Map mode: the map put back and (out of combat) shut, unless D.keep (maximise).
function D.Close()
	local w, keep = D.Map(), D.keep
	if keep then
		ns.Redirect.MapReleased()
	end
	D.keep, D.keepView, D.atPlayer = nil, nil, nil
	D.broken = nil -- a past open that timed out (the Game Menu up, say): the next open tries again
	if D.opening then
		D.opening.cancel = true -- the game's open is already on its way: shut it when it shows (D.Tick)
		ns.MapMarks.Clear(true) -- a tracker click's pulse waiting on it: none when the window opens again
		return
	end
	local docked, waited = D.saved ~= nil, D.lockWait
	if not docked then
		D.lockWait = nil -- a take waiting on combat: the window went first
	elseif D.Locked(w) then -- it can't be moved in combat: put back (and shut) once combat ends, by D.Tick
		D.lockWait = { release = true, asIs = keep, shut = not keep }
		ns.MapMarks.Clear(true)
		D.key, D.closed = nil, nil
		watching(true)
		return
	end
	if docked and ns.InCombat() then
		D.Park() -- a panel the game opened this very frame: out of sight too while the map can't be shut
	end
	D.Release()
	watching(false)
	D.key, D.closed = nil, nil
	if docked and not keep and w and w:IsShown() then
		if ns.InCombat() then
			D.shutAfterCombat = true -- refused now: shut once combat ends, the panel parked till then (D.Tick)
			watching(true)
		else
			HideUIPanel(w)
		end
	end
	D.Unpark()
	if waited and waited.ours and not docked and w and w:IsShown() then
		D.shutAfterCombat = true -- the map our own open showed in combat: shut once combat ends, as a docked one is
		watching(true)
	end
end

-- After a close in combat: the map shut once combat ends (unless docked again first), then its panel put back.
local function shutAfterCombat(w)
	if D.saved or not w:IsShown() then
		D.shutAfterCombat = nil
	elseif not ns.InCombat() then
		D.shutAfterCombat = nil
		HideUIPanel(w)
	end
	if not D.shutAfterCombat then
		D.Unpark()
		if not D.saved then
			watching(false)
		end
	end
end

-- A locked map in combat (D.Locked: a secure frame hung on it by someone) is never opened, moved or shut by us: what
-- the window wants waits here for combat's end (D.lockWait): take (the window shows: the map joins then), release (the
-- window went while it was docked: put back, as D.Close does, asIs and shut as there), or both (the window back after
-- the game shut or maximised it). Out of combat the map isn't locked (in game, 15 Dec 2026).
local function lockWait(w, t)
	if D.Locked(w) or (t.combat and ns.InCombat()) then -- t.combat: a shut map our open can't open till then
		return
	end
	D.lockWait = nil
	if t.release then
		if ns.InCombat() then
			D.Park()
		end
		D.Release(t.asIs)
		if t.shut and not t.take and w:IsShown() then
			if ns.InCombat() then
				D.shutAfterCombat = true -- refused now (D.Close)
			else
				HideUIPanel(w)
			end
		end
		D.Unpark()
	end
	if t.take and ns.frame and ns.frame:IsShown() then
		D.key = nil
		ns.RenderDrawer() -- D.Render opens or takes the map now
	end
	if not (D.Busy() or D.shutAfterCombat) then
		watching(false)
	end
end

-- Docked and free to move: the map kept in its slot, its panel parked, its chrome hidden, its size and zoom levels
-- the slot's.
local function follow(w)
	D.Park()
	D.Unpark() -- the game shut the parked panel (M): back in its place, unseen
	D.HideChrome(w)
	local _, rel = w:GetPoint(1)
	local width, height = w:GetSize()
	local s = D.size
	local stale = D.stale and not ns.InCombat() -- the window rescaled while the map was locked (ns.ApplyScale)
	if stale or rel ~= F.mmMap or w:GetNumPoints() ~= 1 or not s or math.abs(width - s[1]) > 0.5
		or math.abs(height - s[2]) > 0.5 then
		local c = D.canvas
		D.Place(w) -- the game's panel layout moved or resized it, or the window's size changed
		if not c or math.abs(D.canvas[1] - c[1]) > 0.5 or math.abs(D.canvas[2] - c[2]) > 0.5 then
			D.Refresh() -- zoom levels for the canvas's new size (not for the frame's: the panel's gap changes it)
		end
	end
end

-- The game opening its map: shown, it is taken (or shut again: the open was cancelled; in combat, once it ends); past
-- D.WAIT, the slot's note until the window closes (D.Close) or a request redocks (D.Redock).
local function opening(w, o)
	if w:IsShown() then
		D.opening = nil
		D.FreeCVars()
		if o.cancel then
			watching(false)
			if ns.InCombat() then
				D.shutAfterCombat = true -- refused now: once combat ends
				watching(true)
			else
				HideUIPanel(w)
			end
			return
		end
		take(w, o.view, true)
	elseif GetTime() - o.at > D.WAIT then
		D.opening = nil
		D.FreeCVars()
		watching(false)
		D.broken = not o.cancel -- the game didn't open its map: the slot's note until the window closes
		ns.RenderDrawer()
	end
end

-- The game shut it (M, Esc, another panel): the window goes with it, as one piece.
local function shutByGame(w)
	if D.Locked(w) then
		ns.Hide() -- D.Close puts the map back once combat ends
		return
	end
	D.Release()
	D.Unpark()
	watching(false)
	ns.Hide()
end

-- The game changed the map's size. Maximised (M on a windowed map): this window steps aside, and true (the tick ends
-- here). Shrunk for its quest panel (a request): it stays docked, the panel parked.
local function resized(w)
	if not D.Maxed(w) then
		if not D.Locked(w) and select(2, w:GetPoint(1)) ~= F.mmMap and w:GetNumPoints() > 0 then
			D.saved.points = D.Points(w)
		end
		D.LendArrow(w)
		D.saved.max = false
		return false
	end
	D.keep = true
	if D.Locked(w) then
		ns.Hide() -- D.Close lets it go as the game placed it, once combat ends
		return true
	end
	D.Release(true)
	D.Unpark() -- the game hid its panel to maximise
	watching(false)
	ns.Hide()
	return true
end

-- Docked: the window follows the map, raises its stack and syncs our path and marks.
local function docked(w)
	ns.Try("map path", ns.SyncPath, w.NavBar, w:GetMapID()) -- UI/Frame/MapPath.lua
	if D.Locked(w) then -- a secure frame hung on the map by someone: not moved in combat
		ns.MapMarks.Sync(F.mapCtx) -- our marks still follow the hover
		return
	end
	ns.Try("map place", follow, w) -- an error there still raises the stack and syncs the marks (ST1)
	D.PayOwed() -- a map set in combat (refused then, D.SecureMap): set once it ends
	D.SizeArrow() -- once the game has laid out its arrow (MapDockPanel.lua)
	ns.Stack() -- the game raises its map when it sets it: the window's one stack again (UI/Frame/Window.lua)
	ns.MapMarks.Sync(F.mapCtx) -- our marks: hidden while the user browses another map, back with the quest's
end

-- The watch's steps, in order: a combat wait, a shut owed after combat, the opening, then the docked map's changes.
local function tick()
	local w = D.Map()
	if D.lockWait then
		lockWait(w, D.lockWait)
		return
	end
	if D.shutAfterCombat then
		shutAfterCombat(w)
	end
	if D.opening then
		opening(w, D.opening)
		return
	end
	if not D.saved then
		if not D.shutAfterCombat then
			watching(false)
		end
		return
	end
	if not w:IsShown() then
		shutByGame(w)
		return
	end
	if D.Maxed(w) ~= D.saved.max and resized(w) then
		return
	end
	docked(w)
end

-- The watch's tick, the driver's OnUpdate while opening or docked. An error is kept (ST1) and the watch goes on: it
-- is how the window follows the map, so it isn't stopped (a repeat is counted, sent on to the error handler once).
function D.Tick()
	ns.Try("map watch", tick)
end

----------------------------------------
-- From the map's render (UI/Drawer/Chain/ChainRender.lua) and the window's life
----------------------------------------
-- Map mode's map for ctx: true when the game's map takes the slot (opening, docked, or shut by the game with a note),
-- false when it can't (no WorldMapFrame: the slot shows its note). A new quest, place or step sets its zone's map (the user's own pan and zoom stay otherwise).
function D.Render(ctx)
	if not (D.Can() and ns.frame and ns.frame:IsShown()) then
		return false
	end
	local S = ns.S
	local key = ctx and table.concat({ tostring(ctx.sel), tostring(ctx.ui), tostring(S.obj), tostring(S.pick) }, ":")
		or "-"
	-- The list shows the player's map (D.PlayerView), set as it opens or comes back (Back), then left to the user;
	-- a quest's page shows its quest's map (the user, 17 Dec 2026, docs/decisions/map-view.md).
	local list = not ns.SwapOpen()
	local turned = (D.atPlayer == true) ~= list
	D.atPlayer = list or nil
	local view
	if list then
		D.key = key
		view = turned and D.PlayerView() or nil
	elseif turned or key ~= D.key then
		D.key = key
		view = not ns.MapClick.Held(ctx) and D.ViewFor(ctx) or nil -- a map click: the map as it shows
	end
	local t, w = D.lockWait, D.Map()
	if t and t.release and D.saved and w and w:IsShown() and D.Maxed(w) == D.saved.max then
		D.lockWait, t = nil, nil -- the window back before combat ended, the map still in its slot: it stays
	end
	if t then
		t.take = true -- waiting for combat's end: the map (put back first if the game shut or maximised it) joins then
	elseif D.saved then
		if view then
			D.Focus(view)
		end
	elseif D.opening then
		D.opening.cancel = nil -- the window reopened before the game's show arrived
		if view then
			D.opening.view = view
		end
	elseif not D.closed then
		D.Open(view or (list and D.PlayerView() or D.ViewFor(ctx)))
	end
	ns.MapMarks.Sync(ctx) -- our marks on the docked map (UI/Frame/MapMarks.lua)
	return true
end

-- The words on the slot while the game's map isn't in it (nil when it is).
function D.Note()
	if D.lockWait and D.lockWait.take then
		return "The map joins once combat ends."
	end
	if D.saved then
		return nil
	end
	if not D.Can() then
		return "The game's map can't open here."
	end
	if D.closed then
		return "The map is shut. Click to open it."
	end
	return nil
end

-- A request for the game's log (App/Redirect.lua) while the window is open: the map docks again if the game's own
-- panel layout pushed it out (the quest popup takes the same left slot) or a past open timed out (D.broken).
function D.Redock()
	local w = D.Map()
	if not (w and ns.frame and ns.frame:IsShown()) then
		return
	end
	D.broken = nil
	if D.saved and not w:IsShown() and not D.Locked(w) then
		D.Release()
		D.Unpark()
	end
	if not D.Busy() then
		D.key, D.closed = nil, nil
		ns.RenderDrawer() -- D.Render: opens or takes the map
	end
end

-- A click on the slot's note: the map again.
function D.Reopen()
	if D.closed then
		D.closed, D.key = nil, nil
		ns.RenderDrawer()
	end
end
