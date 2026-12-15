-- Clean Quest Log: the chain pane's state: open or shut (over the map, UI/Frame/MapChain.lua), the wish (S.want),
-- S.pick, and the picked place (S.obj, S.mapZ: the docked map turns to its zone).
local _, ns = ...
local F = ns.F

----------------------------------------
-- Open or shut
----------------------------------------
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

-- Opens or shuts the chain over the map (a frozen name, tools/names-frozen.txt; the dispatch trace records it).
function ns.SlideDrawer(open)
	ns.SlideMapChain(open)
end

-- A frozen name: opens the game's world map at a place ({ name, zone, zoneID, x, y }); returns the uiMapID, or nil
-- with a toast. Nothing calls it since the drawn map went (Map mode's map is Blizzard's).
function ns.ShowOnMap(p)
	local map = p and p.zoneID and ns.Questie.MapFor(p.zoneID) -- a dungeon with no map: its entrance zone's
	local open = rawget(_G, "OpenWorldMap")
	if map and type(open) == "function" and pcall(open, map) then
		return map
	end
	ns.Toast("No map position for " .. (p and p.name or "?"))
	return nil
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
-- The picked place: S.obj (objective index or "end"), S.mapZ (its zone, the docked map's)
----------------------------------------
-- Picks a place (an objective's row) or lets it go on a second click; z: the row's zone.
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

-- The page's turn-in line: the turn-in picked, the chain's drawer shut so the whole map shows (the user, 14 Dec 2026:
-- "whenever they click that one ... it just makes it close the quest chain box"; the wish saved, as the button does),
-- the docked map turned to its zone (again when the user browsed away; opened again when the game shut it) and the NPC
-- marked and pinged there (UI/Frame/MapPing.lua; a dungeon's turn-in at its door on the entrance's map); true when it
-- could.
function ns.PickTurnin()
	local S = ns.S
	if not ns.PaneCan() then
		ns.Toast("The map needs Questie")
		return false
	end
	local t = S.sel and ns.Questie.Turnin(S.sel)
	S.pick, S.obj, S.mapZ = nil, t and "end" or nil, t and t.zoneID or nil
	if S.want and ns.MapChainPlace() ~= "tab" then
		S.want = false
		ns.SaveDrawerWant(false)
	end
	ns.RenderDrawer()
	local ctx, D = F.mapCtx, ns.MapDock
	if t and ctx and ctx.obj == "end" and ctx.ui then
		if D.saved then
			D.Focus(D.ViewFor(ctx))
		elseif D.closed then
			D.Reopen()
		end
		ns.PingTurnin(ctx.artZ and ctx.door or t, ctx.ui)
	end
	return true
end

function ns.RestoreDrawerWant()
	ns.S.want = ns.cdb.drawerWant
end

function ns.SyncDrawer()
	ns.SlideDrawer(ns.MapChainOpen())
	ns.SyncChainLink() -- the page's chain link shows open or shut (UI/Page/PageBlocks.lua)
end
