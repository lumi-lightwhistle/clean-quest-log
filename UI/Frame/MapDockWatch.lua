-- Clean Quest Log: Map mode's docked map (UI/Frame/MapDock.lua), its life: a pick's map (the quest's zone, whole),
-- opening through the game, the watch while docked (the game's panel layout moving or resizing it, the game shutting
-- or maximising it, a request opening its quest panel: parked, MapDockPanel.lua), and the render's entry. The why of each
-- step: MapDock.lua's header.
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
-- its zoom levels for the slot's size, at the view's map; at the map the game shows after D.KeepView (a request for the
-- map itself, App/Redirect.lua).
local function take(w, view)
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
	if w:IsShown() then
		take(w, view)
		return
	end
	if D.opening then
		D.opening.view = view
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
	D.keep, D.keepView = nil, nil
	if D.opening then
		D.opening.cancel = true -- the game's open is already on its way: shut it when it shows (D.Tick)
		return
	end
	local docked = D.saved ~= nil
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

function D.Tick()
	local w = D.Map()
	if D.shutAfterCombat then
		shutAfterCombat(w)
	end
	local o = D.opening
	if o then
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
			take(w, o.view)
		elseif GetTime() - o.at > D.WAIT then
			D.opening = nil
			D.FreeCVars()
			watching(false)
			D.broken = not o.cancel -- the game didn't open its map: the slot's note from now on
			ns.RenderDrawer()
		end
		return
	end
	if not D.saved then
		if not D.shutAfterCombat then
			watching(false)
		end
		return
	end
	if not w:IsShown() then -- the game shut it (M, Esc, another panel): the window goes with it, as one piece
		D.Release()
		D.Unpark()
		watching(false)
		ns.Hide()
		return
	end
	if D.Maxed(w) ~= D.saved.max then
		if D.Maxed(w) then -- the game maximised it (M on a windowed map): this window steps aside
			D.keep = true
			D.Release(true)
			D.Unpark() -- the game hid its panel to maximise
			watching(false)
			ns.Hide()
			return
		end
		D.saved.max = false -- the game shrank it for its quest panel (a request): it stays docked, the panel parked
	end
	if D.Locked(w) then -- a secure frame hung on the map by someone: not moved in combat
		return
	end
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
	ns.Stack() -- the game raises its map when it sets it: the window's one stack again (UI/Frame/Window.lua)
	ns.MapMarks.Sync(F.mapCtx) -- our marks: hidden while the user browses another map, back with the quest's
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
	local view
	if key ~= D.key then
		D.key = key
		view = D.ViewFor(ctx)
	end
	if D.saved then
		if view then
			D.Focus(view)
		end
	elseif D.opening then
		if view then
			D.opening.view = view
		end
	elseif not D.closed then
		D.Open(view or D.ViewFor(ctx))
	end
	ns.MapMarks.Sync(ctx) -- our marks on the docked map (UI/Frame/MapMarks.lua)
	return true
end

-- The words on the slot while the game's map isn't in it (nil when it is).
function D.Note()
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
	if D.saved and not w:IsShown() then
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
