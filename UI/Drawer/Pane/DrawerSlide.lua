-- Clean Quest Log: the chain pane's state: open or shut (over the map, UI/Frame/MapChain.lua), the wish (S.want),
-- S.pick, and the picked place (S.obj, S.mapZ: the docked map turns to its zone), all three set by ns.SetPick.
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

function ns.SetDrawer(on)
	ns.S.want = on and true or false
	ns.SaveDrawerWant(ns.S.want)
	ns.RenderDrawer()
end

-- The drawer's wish off and saved, not drawn (the turn-in click, Swap's Back); the Chain tab is the page's own.
function ns.DropDrawerWant()
	local S = ns.S
	if S.want and ns.MapChainPlace() ~= "tab" then
		S.want = false
		ns.SaveDrawerWant(false)
	end
end

-- The drawer's wish on and saved, not drawn (Auto-open chains, UI/Frame/MapChain.lua).
function ns.WantDrawer()
	local S = ns.S
	if not S.want then
		S.want = true
		ns.SaveDrawerWant(true)
	end
end

-- The one setter for the pick and its place (CO5): pick, the picked chain row's index; obj, the picked place ("end":
-- the turn-in, else an objective's index); mapZ, its zone (the docked map's). A caller changing one passes the others'
-- current values. Nothing is redrawn here.
function ns.SetPick(pick, obj, mapZ)
	local S = ns.S
	S.pick, S.obj, S.mapZ = pick, obj, mapZ
end

function ns.ResetStep()
	ns.SetPick(nil, nil, nil)
end

----------------------------------------
-- The picked place: S.obj ("end": the turn-in), S.mapZ (its zone, the docked map's)
----------------------------------------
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
	ns.SetPick(nil, t and "end" or nil, t and t.zoneID or nil)
	ns.DropDrawerWant()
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
