-- Clean Quest Log: opening and closing the chain pane, the wish (S.want), S.pick, the map's view state and Show on map.
local _, ns = ...
local F = ns.F
local Logic = ns.Logic

----------------------------------------
-- Opening and closing (setDrawer / syncDrawer)
----------------------------------------
function ns.SlideDrawer(open)
	if ns.InMapMode() then -- over the map, the window's width kept (UI/Frame/MapChain.lua)
		ns.SlideMapChain(open)
		return
	end
	if F.overMap then
		ns.OverMap(false)
	end
	F.wingHead:Show()
	local D = F.drawerState
	if open and not D.open then
		ns.JumpChain()
	end
	D.open = open and true or false
	F.drawer:SetShown(D.open)
	F.tray:SetShown(D.open)
	ns.SetWide(D.open)
	if ns.RenderPageHead then
		ns.RenderPageHead()
	end
end

function ns.DrawerIsOpen()
	return F.drawerState ~= nil and F.drawerState.open == true
end

function ns.SelectedChain()
	local S = ns.S
	return S.sel and ns.Questie.Chain(S.sel) or nil
end

function ns.HasChain()
	return ns.SelectedChain() ~= nil
end

-- The one gate for the pane: Questie is ready and a quest is selected (a quest with no chain opens it too).
function ns.PaneCan()
	return ns.Questie.QuestieReady() and ns.S.sel ~= nil or false
end

function ns.SetDrawer(on)
	ns.S.want = on and true or false
	ns.SaveDrawerWant(ns.S.want)
	ns.RenderDrawer()
end

function ns.ResetStep()
	local S = ns.S
	S.pick, S.obj, S.mapZ = nil, nil, nil
end

----------------------------------------
-- The map's view state: S.obj (objective index or "end"), S.mapZ (zone chosen), S.mapShut (fold; open by default)
----------------------------------------
-- Picks a place (a pin) or lets it go on a second click; z: the row's zone.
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

function ns.ChooseMapZone(z)
	ns.S.mapZ = z
	ns.RenderDrawer()
end

function ns.FoldMap(shut)
	ns.S.mapShut = shut and true or false
	ns.RenderDrawer()
end

-- The page's turn-in line: opens the pane with the turn-in picked; returns true when it opened.
function ns.PickTurnin()
	local S = ns.S
	if not ns.PaneCan() then
		ns.Toast("The map needs Questie")
		return false
	end
	local t = S.sel and ns.Questie.Turnin(S.sel)
	S.pick, S.obj, S.mapZ = nil, t and "end" or nil, t and t.zoneID or nil
	if ns.InMapMode() then -- the map is already in view: it turns to the turn-in, the pane's wish stays
		ns.RenderDrawer()
	else
		ns.SetDrawer(true)
	end
	return true
end

function ns.RestoreDrawerWant()
	ns.S.want = ns.cdb.drawerWant
end

function ns.SyncDrawer()
	if ns.InMapMode() then
		ns.SlideDrawer(ns.MapChainOpen())
	else
		ns.SlideDrawer(Logic.DrawerOpen(ns.S.want, ns.PaneCan()))
	end
end

----------------------------------------
-- Show on map: opens the game's world map at a zone, nothing more (no waypoint, no TomTom, no route)
----------------------------------------
-- Opens the world map at a place ({ name, zone, zoneID, x, y }); returns the uiMapID, or nil with a toast.
function ns.ShowOnMap(p)
	local map = p and p.zoneID and ns.Questie.MapFor(p.zoneID) -- a dungeon with no map: its entrance zone's
	local open = rawget(_G, "OpenWorldMap")
	if map and type(open) == "function" and pcall(open, map) then
		return map
	end
	ns.Toast("No map position for " .. (p and p.name or "?"))
	return nil
end
