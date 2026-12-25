-- Clean Quest Log: Map mode's map is Blizzard's own world map, docked into Map mode's map slot (the user's Option B,
-- docs/decisions.md "Map mode: the map is Blizzard's own"). Questie's pins, Blizzard's markers, zoom and drag all come
-- from the game. Nothing of the game's is hooked or replaced; the dock only moves and sizes WorldMapFrame:
--   opening    C_Map.OpenWorldMap (the game's own WORLD_MAP_OPEN runs it, so the map's state is never ours), with
--              the CVars miniWorldMap 1 and questLogOpen 0 held until its own OnShow is over (the windowed map, no quest
--              panel); then set again only when the game's view doesn't fit the slot already (UI/Map/MapDockOnce.lua);
--   placing    anchors, scale (the window's), size, strata and hit insets: the canvas fills L.mmBox.map,
--              Blizzard's nav bar and filter button sit in the band over the map (the nav bar clear, our path
--              under it: UI/Map/MapPath.lua), the map's own border, title and side-panel toggle hidden (all put
--              back on release);
--   layering   the map and its filter button (HIGH by its template) in this window's strata, raised after the
--              window and before the layer over the map: one stack with the window (ns.Stack, UI/Frame/Window.lua),
--              so another window covers all of it or none (the user, 14 Dec 2026);
--   a pick     the quest's map through C_Map.OpenWorldMap: the whole zone; the user zooms and drags it themselves.
--              Never zoomed from here: a scale written by add-on code taints the canvas for the session (the game's
--              own zoom reset reads it before writing; checked in game 14 Dec), and pins acquired in combat then call
--              SetPassThroughButtons tainted. Nor minimised or maximised, nor its quest panel shut from here (same
--              reason). The game opens it as it was last shown, whatever miniWorldMap says since (docs/agents/quirks/map.md),
--              so it docks windowed or maximised (the full-screen blackout hidden). With its quest panel open (a tracker's
--              request, App/Redirect.lua) it docks all the same: the panel is parked out of sight while docked
--              (UI/Map/MapDockPanel.lua), never shut from here.
-- Kept from the game: Esc shuts the map and this window together, in one press (App/Keys.lua); M maximises it (this window steps aside), or with a windowed map shuts it;
-- a map the game shuts (M, a panel) takes the window with it, as one piece. In combat the window never shows or hides the
-- map itself (C_Map.OpenWorldMap and HideUIPanel are refused then): opened with the map shut, the window waits for
-- combat's end to open it; the close box and L have the game shut it (D.BuildShut, UI/Map/MapDockPanel.lua); closed
-- any other way, the map goes out of sight and is shut once combat ends.
-- This file: where the map is, one state at a time, and what the rest of the add-on may ask: by its functions alone (D.Here, D.Showing,
-- D.Next ...), never by its notes (tools/prereview.py, "kits"). MapDockWant.lua: which map it shows, and the game's way to set it;
-- MapDockParts.lua: each thing changed of the game's map, and its way back; MapDockWatch.lua: what each state does.
-- Without WorldMapFrame / C_Map.OpenWorldMap, or when the map won't open, the slot says so (D.Note).
local _, ns = ...

local D = {}
ns.MapDock = D

D.WAIT = 1.5 -- seconds the game may take to open the map before the slot gives up (its note)

function D.Map()
	return rawget(_G, "WorldMapFrame")
end

function D.QuestPanel()
	return rawget(_G, "QuestMapFrame")
end

----------------------------------------
-- The CVars held while the game opens the map
----------------------------------------
local HELD = { miniWorldMap = "1", questLogOpen = "0" }
D.HELD = HELD -- read at load by Settings/Settings.lua (a /reload while they were held)

-- Held; returns the player's own.
function D.HoldCVars()
	local own = {}
	for k, v in pairs(HELD) do
		own[k] = GetCVar(k)
		SetCVar(k, v)
	end
	ns.SaveHeldCVars(own) -- a /reload before the map shows: put back at the next load
	return own
end

function D.FreeCVars(own)
	for k, v in pairs(own) do
		SetCVar(k, v)
	end
	ns.SaveHeldCVars(nil)
end

----------------------------------------
-- Where the map is: one state at a time, with what belongs to it (D.at)
----------------------------------------
-- away      the game's own, nothing of ours on it
-- opening   the game was asked to open it: { since, view, cvars (the player's, while ours are held), shown (its own OnShow is over), cancel
--           (the window shut meanwhile: shut it as it shows) }
-- docked    in the slot: { had (what it was like, to put back, and how it is now: MapDockParts.lua), owed (the map asked for in a fight) }
-- waiting   the window shows, the map joins once the fight ends: { view, ours (our open showed it), fight (not before, locked or not) }
-- leaving   on its way out of the slot: put back at once, or in a fight as that ends: { had, shut (and shut then, out of sight meanwhile),
--           or back (the window shows again: docked anew once put back), view }
-- shutting  our open showed it once the window had gone: shut as the fight ends
-- broken    the game didn't open it: the slot's note, till the window shuts
-- view: what it is to show once docked, the last asked for (MapDockWant.lua).
D.at = { is = "away" }

local MOVES = {
	away = { opening = true, docked = true, waiting = true, shutting = true },
	opening = { away = true, broken = true },
	docked = { leaving = true },
	waiting = { away = true, shutting = true },
	leaving = { away = true, docked = true, leaving = true },
	shutting = { away = true, waiting = true },
	broken = { away = true },
}

-- What each state does each frame: MapDockWatch.lua.
D.watch = ns.Watch("map watch", function()
	D.Tick()
end)

-- The one way from a state to another: what the old one had is gone with it, unless `holds`, what the new one has, takes it along.
-- Returns that. One that MOVES hasn't is a mistake of ours: kept for /cql check, and done all the same.
function D.To(is, holds)
	local was, now = D.at, holds or {}
	if not MOVES[was.is][is] then
		ns.Try("docked map", error, "from " .. was.is .. " to " .. is)
	end
	now.is = is
	D.at = now
	if was.cvars then
		D.FreeCVars(was.cvars)
	end
	if is == "away" or is == "broken" then
		D.watch:Stop()
	else
		D.watch:Go()
	end
	return now
end

-- In words, for /cql check and the tests: the state, and what is so in it.
function D.Stands()
	local out = { D.at.is }
	for _, k in ipairs({ "cancel", "ours", "fight", "shut", "back", "owed" }) do
		if D.at[k] then
			out[#out + 1] = k
		end
	end
	if D.at.had and D.at.had.unfit then
		out[#out + 1] = "unfit"
	end
	return table.concat(out, " ")
end

----------------------------------------
-- What may be asked of it
----------------------------------------
-- Whether the map can dock: the client's map and the way to open it.
function D.Can()
	local w = D.Map()
	return D.at.is ~= "broken" and w ~= nil and w.ScrollContainer ~= nil
		and not C_GameRules.IsGameRuleActive(Enum.GameRule.WorldMapDisabled)
end

-- True while the map is in the slot. (One still to be put back as the fight ends isn't: it is the game's, or out of sight.)
function D.Docked()
	return D.at.is == "docked"
end

-- The same, or opening to dock.
function D.Busy()
	return D.Docked() or D.at.is == "opening"
end

-- The game's map while it is docked, else nil.
function D.Here()
	return D.Docked() and D.Map() or nil
end

-- The map it shows while docked (its map ID; nil: none docked).
function D.Showing()
	local w = D.Here()
	return w and w:GetMapID() or nil
end

function D.Maxed(w)
	return w.IsMaximized and w:IsMaximized() and true or false
end

-- The words on the slot while the game's map isn't in it (nil when it is).
function D.Note()
	if D.at.is == "waiting" or D.at.back then
		return "The map joins once combat ends."
	elseif not (D.at.had or D.Can()) then
		return "The game's map can't open here."
	end
	return nil
end
