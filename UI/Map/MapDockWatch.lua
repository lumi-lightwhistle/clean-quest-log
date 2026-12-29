-- Clean Quest Log: the docked map's life (UI/Map/MapDock.lua: its states): what each state does each frame (the game's own window layout
-- moving or resizing the map, the game shutting or maximising it, a request opening its quest panel, a fight ending), the window opening
-- and shutting, and the draw of the map's slot.
local _, ns = ...
local F = ns.F
local D = ns.MapDock

----------------------------------------
-- Into the slot, and out of it in a fight
----------------------------------------
local EACH = {} -- what each state does each frame (below)

-- The shown map into the slot (windowed or maximised, its quest panel parked if a request left it open), at the view's map (none: the one it
-- shows), the game making its zoom levels for the slot's size (D.Refresh: none when the game's own show made them, one when that put the
-- player's map over the view's). ours: our own open showed it.
local function take(w, view, ours)
	if ns.Locked(w) then -- the window opens without it; docked once combat ends (the user's pick, 15 Dec 2026)
		D.To("waiting", { view = view, ours = ours })
		ns.Redraw({ rest = true }) -- the slot's note
		return
	end
	D.Dock(w)
	D.Refresh(D.MapOf(view))
end

-- The game's map showing: all its own OnShow does (the player's map and state put back, by the CVars) is over, and it may be taken. That is
-- inside our open's call, or after it when that is made in another frame's OnShow, as our window's (docs/agents/quirks/drawing.md).
local heard
local function listen(w)
	if not heard then
		heard = true
		w:HookScript("OnShow", function()
			D.at.shown = D.at.is == "opening" or nil
		end)
	end
end

-- Opens the game's map at the view's map, or takes it when it shows already. In a fight a locked map can't be moved, nor a shut one opened
-- (the game refuses that): it joins once the fight ends.
function D.Open(view)
	local w = D.Map()
	local shown = w:IsShown()
	local refused = not shown and ns.InCombat()
	if refused or ns.Locked(w) then
		D.To("waiting", { view = view, fight = refused })
	elseif shown then
		take(w, view)
	else
		listen(w)
		D.To("opening", { since = GetTime(), view = view, cvars = D.HoldCVars() })
		D.SecureMap() -- at no map: whatever is asked for here the game's own OnShow puts the player's over, so the view's is set after it (take)
		D.Tick() -- shown already (WORLD_MAP_OPEN is a synchronous event), all of it: in its slot before it is drawn; else in the next look
	end
end

-- The one way out of the slot: the map put back as the game has it, now, or as the fight ends. shut: and shut, out of sight till then; else
-- it stays in view, the player's.
function D.Leave(shut)
	D.To("leaving", { had = D.at.had, shut = shut })
	D.HoldShut(false)
	D.Tick()
end

-- The docked map given to the player, in view: this window goes.
local function give()
	D.Leave(false)
	ns.Hide()
end

-- The map opened, or taken, by a draw: at the view asked for meanwhile (nil: the one of what is open).
local function again(view)
	D.Anew(view)
	ns.Redraw({ chain = true })
end

----------------------------------------
-- Docked: the map kept in its slot
----------------------------------------
-- Its panel parked, its chrome hidden, its size and zoom levels the slot's.
local function follow(w, had)
	D.Park()
	D.Unpark() -- the game shut the parked panel (M): back in its place, unseen
	D.HideChrome(w)
	local _, rel = w:GetPoint(1)
	local width, height = w:GetSize()
	local s, c, stale = had.size, had.canvas, had.stale
	if stale or rel ~= F.mmMap or D.FilterGone(w) or w:GetNumPoints() ~= 1 or not s or math.abs(width - s[1]) > 0.5
		or math.abs(height - s[2]) > 0.5 then
		D.Place(w) -- the game's panel layout moved or resized it, or the window's size or scale changed
		if stale or not c or math.abs(had.canvas[1] - c[1]) > 0.5 or math.abs(had.canvas[2] - c[2]) > 0.5 then
			D.Refresh() -- zoom levels for the canvas's new size (not for the frame's: the panel's gap changes it)
		end
	end
end

-- When the docked map is looked at whole: each frame for SETTLE s after anything of it moved, as the game lays out the rest late; else, at
-- rest, every REST s. What moves is read each frame, so nothing of the game's is seen out of place.
local REST, SETTLE = 0.1, 0.5
local seen = {} -- what `moved` read last

local function put(k, v)
	if seen[k] ~= v then
		seen[k], seen.new = v, true
	end
end

-- True when the game's map isn't as it was a frame ago: another map or size, moved, raised, a fight begun or over, its chrome or its quest
-- panel shown again, art to be read.
local function moved(w)
	local p, m = D.QuestPanel(), rawget(_G, "QuestModelScene")
	local toggle, black = w.SidePanelToggle, w.BlackoutFrame
	local _, rel, _, x, y = w:GetPoint(1)
	local width, height = w:GetSize()
	seen.new = false
	put("map", w:GetMapID())
	put("rel", rel)
	put("x", x)
	put("y", y)
	put("width", width)
	put("height", height)
	put("level", ns.Raised(w))
	put("ours", ns.Raised(ns.frame))
	put("fight", ns.InCombat())
	put("panel", p and p:IsShown() and (D.IsOff(p) and "off" or "on"))
	put("portrait", m and m:IsShown() and (D.IsOff(m) and "off" or "on"))
	put("filter", D.FilterGone(w))
	put("chrome", toggle and toggle:IsShown() or black and black:IsShown())
	return seen.new or ns.MapHold.Reading()
end

----------------------------------------
-- What each state does each frame (away, broken: nothing)
----------------------------------------
-- A locked map (ns.Locked: a secure frame hung on it by someone) is never opened, moved or shut by us in a fight; out of one it isn't locked
-- (in game, 15 Dec 2026).

-- The game opening its map: shown (a frame on, with an OnShow that failed too), it is taken, or shut again when the window has gone. Shown
-- and shut since (M, Esc, another panel): the window goes with it. Not in time: the slot's note.
function EACH.opening(w, at)
	if w:IsShown() and (at.shown or GetTime() > at.since) then
		D.To("away") -- (whatever fails from here, it is open)
		if not at.cancel then
			take(w, at.view, true)
		elseif ns.Locked(w) then
			D.To("shutting")
		elseif ns.InCombat() then
			D.Dock(w)
			D.Leave(true)
		else
			HideUIPanel(w)
		end
	elseif at.shown then
		D.To("away")
		ns.Hide()
	elseif GetTime() - at.since > D.WAIT then
		D.To(at.cancel and "away" or "broken")
		ns.Redraw({ chain = true })
	end
end

-- The window follows the map, raises its stack and syncs our path and marks.
function EACH.docked(w, at)
	local had = at.had
	if not w:IsShown() then
		ns.Hide() -- the game shut it (M, Esc, another panel): the window goes with it, as one piece
		return
	elseif D.Maxed(w) and not had.max then
		give() -- the game made it large (M on a windowed map): this window steps aside
		return
	elseif had.max and not D.Maxed(w) then
		had.max = false -- shrunk for its quest panel (a request): it stays, the panel parked
		D.LendArrow(w)
	end
	ns.Try("map path", ns.SyncPath, w.NavBar, w:GetMapID()) -- UI/Map/MapPath.lua
	local now = GetTime()
	if moved(w) or had.stale or not had.still then
		had.still = now + SETTLE
	elseif now >= had.still and now < had.due then
		ns.MapMarks.Light(w) -- what is lit moves by itself
		return
	end
	had.due = now + REST
	local locked = ns.Locked(w)
	if locked ~= had.locked then
		had.locked = locked
		D.HoldShut(true)
	end
	if not locked then
		ns.Try("map place", follow, w, had) -- an error there still raises the stack and syncs the marks (ST1)
		D.PayOwed() -- a map asked for in combat: set once it ends (MapDockWant.lua)
		D.KeepArrow()
		D.SizeArrow() -- once the game has laid out its arrow (MapDockPanel.lua)
		ns.Stack() -- the game raises its map when it sets it: the window's one stack again (UI/Frame/Window.lua)
	end
	ns.Try("map guests", D.PutGuests, w, had.guests, now) -- what other add-ons have hung on it since (MapGuests.lua)
	ns.Try("map hold", ns.MapHold.Look, w) -- the last zone's art in view till a new one's is read (MapHold.lua)
	ns.MapMarks.Sync(F.mapCtx) -- our marks: hidden while the user browses another map, back with the quest's
end

function EACH.waiting(w, at)
	if not (ns.Locked(w) or at.fight and ns.InCombat()) then
		D.To("away")
		again(at.view)
	end
end

-- Let go before the fight ends once the game shuts it (Esc, M), or in view as the player's own when they asked for it (D.AskedFor).
function EACH.leaving(w, at)
	if ns.Locked(w) then
		return
	elseif at.shut and w:IsShown() and ns.InCombat() then
		D.PutAway(w)
		return
	end
	D.Release()
	if at.shut and w:IsShown() then
		HideUIPanel(w)
	end
	D.Unpark(true)
	if at.back then
		again(at.view)
	end
end

function EACH.shutting(w)
	if not (ns.Locked(w) or ns.InCombat()) then
		D.To("away")
		if w:IsShown() then
			HideUIPanel(w)
		end
	end
end

local function tick()
	local run = EACH[D.at.is]
	if run then
		run(D.Map(), D.at)
	end
end

-- One look of the watch, the only one that places the docked map: in each frame after all else, before it is drawn, or at once. An error is
-- kept (ST1) and the watch goes on: it is how the window follows the map, so it isn't stopped (a repeat is counted, sent on to the error
-- handler once).
function D.Tick()
	ns.Try("map watch", tick)
end

----------------------------------------
-- The draw of the slot (UI/Drawer/Chain/ChainRender.lua), and the window's life
----------------------------------------
-- The game's map for ctx in the slot: opened, taken or turned to the draw's view (D.Wanted), or on its way there once the fight ends. None
-- when it can't be (the slot shows its note).
function D.Render(ctx)
	if not (D.Can() and ns.frame and ns.frame:IsShown()) then
		return
	end
	local w, at = D.Map(), D.at
	local asked = at.view -- before, and still to come
	if at.is == "leaving" and w:IsShown() and D.Maxed(w) == at.had.max then
		at = D.To("docked", { had = at.had }) -- the window back before combat ended, the map still ours: it stays (its place: follow)
		D.HoldShut(true)
	elseif at.is == "shutting" then
		at = D.To("waiting", { ours = true, fight = true })
	end
	local view = D.Wanted(ctx) or asked
	if at.is == "away" then
		D.Open(view)
	elseif at.is == "docked" then
		if view then
			D.Focus(view)
		end
	else -- on its way: it comes at the last view asked for
		at.view = view
		at.cancel = nil -- (the window back before the game's show)
		if at.is == "leaving" then
			at.back, at.shut = true, nil -- (the game shut it, or made it large or small since) put back first, then it joins
		end
	end
	ns.MapMarks.Sync(ctx) -- our marks on the docked map (UI/Map/MapMarks.lua)
end

-- The window closed: its map put back and shut. In a fight only the game may shut it (it does for the close box, L and Esc): out of sight
-- meanwhile.
function D.Close()
	local at = D.at
	D.Forget()
	ns.MapMarks.Clear(true) -- and a tracker click's light waiting on a map still to open: none when the window opens again
	if at.is == "opening" then
		at.cancel = true -- the game's open is already on its way: shut it when it shows
	elseif at.is == "docked" or at.back then
		D.Leave(true)
	elseif at.is == "waiting" then
		D.To(at.ours and D.Map():IsShown() and "shutting" or "away")
	elseif at.is == "broken" then
		D.To("away") -- an open that timed out (the Game Menu up, say): the next one tries again
	end
end

-- The docked map given to the player as large as the game has it (our own arrow: UI/Frame/Mode.lua).
function D.HandOver()
	give()
	ns.Redirect.MapReleased() -- (a quest selected a moment ago: our set below isn't its tracker's request)
	D.Refresh() -- zoom levels for its own size again
end

-- A request for the game's log (App/Redirect.lua) while the window is open: the map docks again if the game's own
-- panel layout pushed it out (the quest popup takes the same left slot) or a past open timed out.
function D.Redock()
	if D.at.is == "broken" then
		D.To("away")
	elseif D.at.had and not D.Map():IsShown() then
		D.Leave(true)
	end
	if not D.Busy() then
		again()
	end
end

-- The window has a new scale: the docked map takes it on in the watch's next look, a locked one once the fight ends (follow).
function D.Fit()
	if D.at.had then
		D.at.had.stale = true
	end
end
