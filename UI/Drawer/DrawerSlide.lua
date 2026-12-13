-- Clean Quest Log: opening and closing the chain pane (build 2: the window widens at once, ns.SetWide; no slide and
-- no tab), the wish (S.want), the picked step (S.pick) and the map's view state (build 3: S.obj, S.mapZ, S.mapShut)
-- the pane owns, and Show on map.
local _, ns = ...
local F = ns.F
local Logic = ns.Logic

------------------------------------------------------------------------------------------------------------------------
-- Easing (CSS `ease`, cubic-bezier(.25, .1, .25, 1)); the pane opens at once since build 2, kept for its users
------------------------------------------------------------------------------------------------------------------------
local function ease(x)
	if x <= 0 then
		return 0
	elseif x >= 1 then
		return 1
	end
	local x1, y1, x2, y2 = 0.25, 0.1, 0.25, 1
	local t = x
	for _ = 1, 8 do
		local mt = 1 - t
		local bx = 3 * mt * mt * t * x1 + 3 * mt * t * t * x2 + t * t * t
		local dx = 3 * mt * mt * x1 + 6 * mt * t * (x2 - x1) + 3 * t * t * (1 - x2)
		if math.abs(dx) < 1e-6 then
			break
		end
		t = math.max(0, math.min(1, t - (bx - x) / dx))
	end
	local mt = 1 - t
	return 3 * mt * mt * t * y1 + 3 * mt * t * t * y2 + t * t * t
end
ns.Ease = ease

------------------------------------------------------------------------------------------------------------------------
-- Opening and closing (setDrawer / syncDrawer)
------------------------------------------------------------------------------------------------------------------------
-- Opens (true) or shuts the pane: the window widens or narrows at once and the pane and tray show or hide.
function ns.SlideDrawer(open)
	local D = F.drawerState
	if open and not D.open then
		ns.JumpChain() -- opening shows the quest you are on
	end
	D.open = open and true or false
	F.drawer:SetShown(D.open)
	F.tray:SetShown(D.open)
	ns.SetWide(D.open)
	if ns.RenderPageHead then
		ns.RenderPageHead() -- the Map button shows the pane's state
	end
end

function ns.DrawerIsOpen()
	return F.drawerState ~= nil and F.drawerState.open == true
end

-- The selected quest's chain, or nil.
function ns.SelectedChain()
	local S = ns.S
	return S.sel and ns.Questie.Chain(S.sel) or nil
end

function ns.HasChain()
	return ns.SelectedChain() ~= nil
end

-- The one gate for the pane (the Map button, the page's chain link and turn-in line, syncDrawer): Questie itself is
-- ready and a quest is selected. Since build 3 a quest with no chain opens it too: its map and the selection panel.
function ns.PaneCan()
	return ns.Questie.QuestieReady() and ns.S.sel ~= nil or false
end

function ns.SetDrawer(on)
	ns.S.want = on and true or false
	ns.SaveDrawerWant(ns.S.want)
	ns.RenderDrawer()
end

-- A new selection starts with no step or place picked and the map on the quest's own zone (UI/List/Selection.lua's
-- SelectQuest).
function ns.ResetStep()
	local S = ns.S
	S.pick, S.obj, S.mapZ = nil, nil, nil
end

------------------------------------------------------------------------------------------------------------------------
-- The map's view state (build 3): the picked place (S.obj: an objective's index or "end"), the zone chosen (S.mapZ)
-- and the fold (S.mapShut, view state: the map is open by default)
------------------------------------------------------------------------------------------------------------------------
-- Picks a place (a pin on the map) or lets it go on a second click; a pick lets the picked step go. z: the
-- row's zone, which the map then shows.
function ns.PickPlace(key, z)
	local S = ns.S
	if S.obj == key then
		S.obj = nil
	else
		S.obj = key
		if z then
			S.mapZ = z
		end
	end
	S.pick = nil
	ns.RenderDrawer()
end

-- Shows zone z on the map (a chip).
function ns.ChooseMapZone(z)
	ns.S.mapZ = z
	ns.RenderDrawer()
end

-- Folds the map to its strip (true) or opens it.
function ns.FoldMap(shut)
	ns.S.mapShut = shut and true or false
	ns.RenderDrawer()
end

-- The page's turn-in line: opens the pane with the turn-in picked, its zone on the map. Returns true when it opened.
function ns.PickTurnin()
	local S = ns.S
	if not ns.PaneCan() then
		ns.Toast("The map needs Questie")
		return false
	end
	local t = S.sel and ns.Questie.Turnin(S.sel)
	S.pick, S.obj, S.mapZ = nil, t and "end" or nil, t and t.zoneID or nil
	ns.SetDrawer(true)
	return true
end

-- The saved pane wish, restored at login (App/Boot.lua).
function ns.RestoreDrawerWant()
	ns.S.want = ns.cdb.drawerWant
end

function ns.SyncDrawer()
	ns.SlideDrawer(Logic.DrawerOpen(ns.S.want, ns.PaneCan()))
end

------------------------------------------------------------------------------------------------------------------------
-- Show on map: opens the game's world map at a zone, nothing more. The user asked (M3 in-game check) for no
-- waypoint, no TomTom and no route.
------------------------------------------------------------------------------------------------------------------------
-- Opens the world map at a place ({ name, zone, zoneID, x, y }). Returns the uiMapID shown, or nil with a toast when
-- the place has no map.
function ns.ShowOnMap(p)
	local map = p and p.zoneID and ns.Questie.MapFor(p.zoneID) -- a dungeon with no map: its entrance zone's
	local open = rawget(_G, "OpenWorldMap")
	if map and type(open) == "function" and pcall(open, map) then
		return map
	end
	ns.Toast("No map position for " .. (p and p.name or "?"))
	return nil
end
