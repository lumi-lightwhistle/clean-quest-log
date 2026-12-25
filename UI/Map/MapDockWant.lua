-- Clean Quest Log: which map the docked one shows (UI/Map/MapDock.lua): the player's own on the list, a quest's zone on its page, one
-- asked for in their place; and the game's way to set it. One is wanted at a time, the last asked for: the game refuses every set from
-- add-on code in a fight, so then it is owed and comes as the fight ends, unless something else was asked for since.
local _, ns = ...
local D = ns.MapDock

----------------------------------------
-- What is asked for
----------------------------------------
-- The player's own map, for the window opened on the list (the user, 17 Dec 2026: where the character is now, not
-- the last quest's or the last browsed map): the best map for the player that has art, walking up its parents as the
-- game's own open does (MapUtil.GetDisplayableMapForPlayer); none (an instance with no map here): nil, the game's
-- own pick (C_Map.OpenWorldMap with no map: its OnShow shows the player's map, else its fallback).
function D.PlayerMap()
	local ui = C_Map.GetBestMapForUnit("player")
	for _ = 1, 8 do -- a map's parents: a few levels at most
		if not ui or ui == 0 then
			break
		end
		if C_Map.MapHasArt(ui) then
			return ui
		end
		local info = C_Map.GetMapInfo(ui)
		ui = info and info.parentMapID
	end
	return nil
end

-- A view, what is asked for: { ui (a map's ID; nil: none known, the map stays as it is) }, or one of these two.
local PLAYER = {} -- the player's own map, wherever they are by the time it shows
local AS_SHOWN = {} -- whatever map it shows, if it shows

-- The map a view means now; nil: none.
function D.MapOf(view)
	if view == PLAYER then
		return D.PlayerMap()
	end
	return view.ui
end

local last -- what the last draw asked for: "list", or a page's quest, zone and picked place or step
local instead -- the view the next draw asks for in its own's place
local keeping -- in D.Keep
local late -- a draw is put off to the next frame (D.Later)
local kept -- what is open whose late draw leaves the map as it shows
local asking -- in D.SecureMap

-- What is open: a quest's page, or the list (false).
local function viewed()
	return ns.SwapOpen() and ns.S.sel
end

-- The next draw turns the map to this one (ui nil, or the window shut: it doesn't).
function D.Next(ui)
	instead = ns.frame:IsShown() and ui and { ui = ui } or nil
end

-- fn run, the map left as it shows whatever the draws in it ask for: the map itself was asked for (App/Redirect.lua), or clicked. Returns
-- what fn does.
function D.Keep(fn, ...)
	keeping = true
	local ok, out = ns.Try("docked map", fn, ...)
	keeping = false
	return ok and out
end

-- The map isn't drawn in this frame, but in the next (Core/Draw.lua): what is asked of the draw now holds for that one, which asks anew:
-- by then the list may be back, its map not looked at since.
function D.Later()
	last, late, kept = nil, true, keeping and viewed() or nil
end

-- The next draw's own view is new, whatever the last one's was. view: and this one is asked for in its place.
function D.Anew(view)
	last, instead = nil, view or instead
end

-- The window has gone: nothing is asked for.
function D.Forget()
	last, instead, late, kept = nil, nil, nil, nil
end

-- The view a draw asks for, nil: the same as the last one, so the map is the player's to browse. The list shows the player's map, set as it
-- opens or comes back (Back); a quest's page its quest's (the user, 17 Dec 2026, docs/decisions/map-view.md). ctx: ns.MapContext's.
function D.Wanted(ctx)
	local P, list, view = ns.S.panel, not ns.SwapOpen(), nil
	local now = list and "list"
		or ctx and table.concat({ tostring(ctx.sel), tostring(ctx.ui), tostring(P.obj), tostring(P.pick) }, ":") or "-"
	if now ~= last then
		last = now
		view = list and PLAYER or { ui = ctx and ctx.ui or nil }
	end
	local other, keep = instead, keeping or kept and kept == viewed()
	instead, late, kept = nil, nil, nil
	local ask = other ~= AS_SHOWN and other or view
	if (other == AS_SHOWN or ask and keep) and D.Map():IsShown() then
		return AS_SHOWN
	end
	return ask
end

-- The player asked the game for its map, by M or a map link (App/Redirect.lua), or clicked on it: later than all we were asked for, so it
-- stays at the map it shows. Out of sight till the fight ends, or our own open still on its way, the window gone: theirs, in its own place now.
function D.AskedFor()
	local at = D.at
	if asking then
		return -- (by us)
	end
	kept = late and viewed() or kept
	if at.is == "leaving" and not at.back then
		at.shut = false
		D.Tick()
	elseif at.cancel then
		D.To("away")
	elseif at.is == "docked" then
		at.owed = nil
	elseif at.is == "opening" or at.is == "waiting" or at.back then
		at.view = AS_SHOWN
	end
end

----------------------------------------
-- Setting the map: always the game's own way in
----------------------------------------
-- The map the game shows for uiMapID (nil: the player's), set by the game's WORLD_MAP_OPEN on its way. Never in combat:
-- the game refuses C_Map.OpenWorldMap from add-on code then ("Interface action failed", taint.log 21 Dec 2026).
function D.SecureMap(ui)
	asking = true
	if ui then
		ns.Try("docked map", C_Map.OpenWorldMap, ui)
	else
		ns.Try("docked map", C_Map.OpenWorldMap)
	end
	asking = false
end

-- Turns the docked map to the view's map, the only one wanted from then on. In combat, or with the map shut for now (a panel pushed it out),
-- it is owed (D.at.owed) till that is over (D.PayOwed). It shows it already: nothing is asked of it (the user's own zoom and drag stay).
function D.Focus(view)
	local w, at = D.Here(), D.at
	local shown = w and w:IsShown() and w:GetMapID() or nil
	local ui = view == AS_SHOWN and shown or w and D.MapOf(view)
	if ui then
		at.owed = nil
		if ui == shown then
			return
		elseif not shown or ns.InCombat() then
			at.owed = ui
		else
			D.SecureMap(ui)
		end
	end
end

-- A map other than ui, for setting ui afresh (the game rebuilds its zoom levels and resets the view on a change): its
-- parent, but not a world map's (the cosmic map, 946, which Forever lacks: setting it errors in the game's canvas, in
-- game 16 Dec 2026), else Azeroth, else Eastern Kingdoms.
local WORLD = 1 -- Enum.UIMapType.World

local function another(ui)
	local info = C_Map.GetMapInfo(ui)
	local p = info and info.mapType ~= WORLD and info.parentMapID
	if p and p ~= 0 and p ~= ui then
		return p
	end
	return ui == 947 and 1415 or 947
end

-- The game's zoom levels and view for ui at the docked size (a resize alone doesn't make them): none set when its view
-- is already that (D.Fits: UI/Map/MapDockOnce.lua), one when it shows another map (a change of map makes them), two
-- when it shows ui with an older view (another map first). In combat both wait: the map (D.at.owed), and that the view is still to be made
-- (had.unfit), whatever map it is then. ui nil: the map owed, else the one it shows.
function D.Refresh(ui)
	local w, at = D.Map(), D.at
	local shown, had = w:GetMapID(), at.had or {}
	ui = ui or at.owed or shown
	at.owed, had.unfit = nil, nil
	if not ui or shown == ui and D.Fits(w, ui) then
		return
	elseif ns.InCombat() then
		at.owed, had.unfit = ui ~= shown and ui or nil, true
		return
	end
	if shown == ui then
		D.SecureMap(another(ui))
	end
	D.SecureMap(ui)
end

-- The docked watch, each frame: what combat held back, once it ends.
function D.PayOwed()
	if (D.at.owed or D.at.had.unfit) and not ns.InCombat() then
		D.Refresh()
	end
end
