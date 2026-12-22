-- Clean Quest Log: the chain pane's state: open or shut (over the map, UI/Frame/MapChain.lua), the wish (S.want),
-- S.pick (the step on the page, UI/Page/PageStep.lua), and the picked place (S.obj, S.mapZ: the docked map turns to its
-- zone), all three set by ns.SetPick.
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

-- Shut, the chain takes its picked step and place along: the page and the map are your quest's again.
function ns.SetDrawer(on)
	ns.S.want = on and true or false
	ns.SaveDrawerWant(ns.S.want)
	if not on then
		ns.DropStep()
	end
	ns.RenderDrawer()
end

-- The drawer's wish off and saved, not drawn (the turn-in click, Swap's Back); the Chain tab is the page's own.
function ns.DropDrawerWant()
	local S = ns.S
	ns.DropStep()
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

----------------------------------------
-- The picked step (S.pick) and place
----------------------------------------
-- The one setter for the pick and its place (CO5): pick, the picked chain row's index; obj, who is marked on the map
-- ("end": your turn-in; "from", "to": who gives the picked step, who takes it); mapZ, the zone the docked map shows. A
-- caller changing one passes the others' current values. Nothing is redrawn here.
function ns.SetPick(pick, obj, mapZ)
	local S = ns.S
	S.pick, S.obj, S.mapZ = pick, obj, mapZ
end

function ns.ResetStep()
	ns.SetPick(nil, nil, nil)
end

-- The picked step let go, and the place the chain turned the map to (your turn-in's mark stays); not drawn.
function ns.DropStep()
	local S = ns.S
	local own = S.obj == "end"
	ns.SetPick(nil, own and S.obj or nil, own and S.mapZ or nil)
end

-- The chain row standing on the page in your quest's place: the picked one, while the chain shows (its drawer; the Chain
-- tab gives the page back) and it isn't your own step; else nil.
function ns.StepOnPage()
	local S = ns.S
	local chain = S.pick and ns.SelectedChain()
	local r = chain and chain.rows[S.pick]
	if not r or r.state == "current" or ns.SwapView() ~= "page" then
		return nil
	end
	return (ns.MapChainPlace() == "tab" or ns.MapChainOpen()) and r or nil
end

-- A click on row i of the chain: its step on the page, the map at its place; your own step, or the same one again: your
-- quest's page. From the list the page opens; from the Chain tab the Quest tab does.
function ns.PickStep(i)
	local chain = ns.SelectedChain()
	local r = chain and chain.rows[i]
	local on = r and r.state ~= "current" and ns.S.pick ~= i
	ns.SetPick(on and i or nil, nil, nil)
	ns.TurnToQuestTab()
	if not (ns.SwapView() == "list" and ns.OpenSwap()) then
		ns.RenderDrawer()
	end
end

-- "Back to your step", and Back while a step stands on the page: your quest's page. True when there was one.
function ns.LeaveStep()
	if not ns.StepOnPage() then
		return false
	end
	ns.DropStep()
	ns.RenderDrawer()
	return true
end

-- Before the page or the pane is drawn: another quest starts with no pick, on the Steps view at your step; a chain whose
-- rows changed drops the pick (compared by ranges and titles; the table is rebuilt every time).
local function chainSig(chain)
	local parts = {}
	for i, r in ipairs(chain.rows) do
		parts[i] = (r.range or "") .. ":" .. (r.title or "")
	end
	return table.concat(parts, "|")
end

function ns.SettlePick()
	local S = ns.S
	if F.drawerFor ~= S.sel then
		F.drawerFor = S.sel
		ns.SetPick(nil, nil, nil)
		S.chainView, S.drawerOff, S.tabOff = "steps", 0, 0
		ns.JumpChain()
	end
	local chain = ns.SelectedChain()
	local sig = chain and chainSig(chain) or false
	if F.drawerChainSig ~= sig then
		F.drawerChainSig = sig
		ns.SetPick(nil, S.obj, S.mapZ)
		ns.JumpChain()
	end
	if S.pick and not (chain and chain.rows[S.pick]) then
		ns.SetPick(nil, S.obj, S.mapZ)
	end
end

----------------------------------------
-- The picked place: S.obj (who is marked), S.mapZ (its zone, the docked map's)
----------------------------------------
-- The docked map back at the zone the pane's last draw asked for, when the user browsed away or the game shut it.
local function turnMap()
	local ctx, D = F.mapCtx, ns.MapDock
	if D.saved then
		D.Focus(D.ViewFor(ctx))
	elseif D.closed then
		D.Reopen()
	end
end

-- True while the docked map shows zone z because the quest, a step or a place asked for it.
function ns.MapShowsZone(z)
	local ctx, D = F.mapCtx, ns.MapDock
	local w = D.saved and D.Map()
	return ctx ~= nil and z ~= nil and ctx.z == z and not (w and w:GetMapID() ~= ctx.ui)
end

-- A click on a place in the chain's panel: the map turned to it; the same one again: back to the quest's (or the picked
-- step's) own.
function ns.PickPlace(z)
	local S = ns.S
	if not z then
		return
	end
	local shown = ns.MapShowsZone(z)
	if shown and S.mapZ ~= z then
		return -- already the quest's own place
	end
	ns.SetPick(S.pick, nil, not shown and z or nil)
	ns.RenderDrawer()
	if F.mapCtx and F.mapCtx.ui then
		turnMap()
	end
end

-- A person the page's chain step names (t: the row's start or end): their zone's map, and them marked and pinged there;
-- the chain and the step stay.
function ns.PickStepPlace(t)
	local r = ns.StepOnPage()
	if not (r and t) then
		return false
	end
	local obj = t == r.start and "from" or "to"
	ns.SetPick(ns.S.pick, obj, t.zoneID)
	ns.RenderDrawer()
	local ctx = F.mapCtx
	if ctx and ctx.obj == obj and ctx.ui then
		turnMap()
		ns.PingTurnin(ctx.artZ and ctx.door or t, ctx.ui)
	end
	return true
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
	ns.SetPick(nil, t and "end" or nil, t and t.zoneID or nil)
	ns.DropDrawerWant()
	ns.RenderDrawer()
	local ctx = F.mapCtx
	if t and ctx and ctx.obj == "end" and ctx.ui then
		turnMap()
		ns.PingTurnin(ctx.artZ and ctx.door or t, ctx.ui)
	end
	return true
end

function ns.RestoreDrawerWant()
	ns.S.want = ns.cdb.drawerWant
end

function ns.SyncDrawer()
	ns.SlideDrawer(ns.MapChainOpen())
	ns.SyncChainPage() -- the page's chain header, and the step on it (UI/Page/PageChain.lua)
end
