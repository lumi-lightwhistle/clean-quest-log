-- Clean Quest Log: the chain pane's state: open or shut (over the map, UI/Frame/MapChain.lua), the wish (S.want),
-- S.pick (the step on the page, UI/Page/PageStep.lua), and the picked place (S.mapZ: the docked map turns to its zone;
-- S.home: the map it was turned from by a click on the page; S.obj: your turn-in was clicked), all set by ns.SetPick.
local _, ns = ...
local F = ns.F

----------------------------------------
-- Open or shut
----------------------------------------
function ns.DrawerIsOpen()
	return F.drawerState ~= nil and F.drawerState.open == true
end

-- The selected quest's chain, or the settings' example in its place (UI/Page/PageExample.lua).
function ns.SelectedChain()
	local S = ns.S
	return ns.ExampleChain() or S.sel and ns.Questie.Chain(S.sel) or nil
end

function ns.HasChain()
	return ns.SelectedChain() ~= nil
end

-- The one gate for the pane: Questie is ready and a quest is selected (a quest with no chain opens it too).
function ns.PaneCan()
	return ns.Questie.QuestieReady() and (ns.S.sel or ns.ExampleChain()) ~= nil
end

-- Opens or shuts the chain over the map (a frozen name, tools/names-frozen.txt; the dispatch trace records it).
function ns.SlideDrawer(open)
	ns.SlideMapChain(open)
end

-- The wish saved; the settings' example chain's never is.
local function save(on)
	if not ns.ExampleChain() then
		ns.SaveDrawerWant(on)
	end
end

-- Shut, the chain takes its picked step and place along: the page and the map are your quest's again.
function ns.SetDrawer(on)
	ns.S.want = on and true or false
	save(ns.S.want)
	if not on then
		ns.DropStep()
	end
	ns.RenderDrawer()
end

-- The drawer's wish off and saved, not drawn (the turn-in click, Swap's Back).
function ns.DropDrawerWant()
	local S = ns.S
	ns.DropStep()
	if S.want then
		S.want = false
		save(false)
	end
end

-- The wish as asked, neither saved nor drawn: the settings window's pages (UI/Options/OptionsShow.lua).
function ns.ShowWant(on)
	ns.S.want = on
end

-- The drawer's wish on and saved, not drawn (Auto-open chains, UI/Frame/MapChain.lua).
function ns.WantDrawer()
	local S = ns.S
	if not S.want then
		S.want = true
		save(true)
	end
end

----------------------------------------
-- The picked step (S.pick) and place
----------------------------------------
-- The one setter for the pick and its place (CO5): pick, the picked chain row's index; obj, "end" once your turn-in was
-- clicked (its mark stays on the map, UI/Frame/MapLight.lua); mapZ, the zone the docked map shows; home, the map ID a click
-- on the page turned it from (kept while mapZ is the same). A caller changing one passes the others' current values.
-- Nothing is redrawn here.
function ns.SetPick(pick, obj, mapZ, home)
	local S = ns.S
	S.home = home or mapZ and mapZ == S.mapZ and S.home or nil
	S.pick, S.obj, S.mapZ = pick, obj, mapZ
end

function ns.ResetStep()
	ns.SetPick(nil, nil, nil)
end

-- The picked step let go, and the place its page turned the map to; one your quest's own page turned it to stays, and your
-- turn-in's mark. Not drawn.
function ns.DropStep()
	local S = ns.S
	ns.SetPick(nil, S.obj, S.home and not S.pick and S.mapZ or nil)
end

-- The chain row standing on the page in your quest's place: the picked one, unless it is your own step; else nil. The
-- chain's drawer shut takes it along (ns.SetDrawer), but for a click on a person of the step under it (goTo, below). None on
-- the settings' example quest, which has no chain.
function ns.StepOnPage()
	local S = ns.S
	local chain = S.pick and (ns.ExampleChain() or not ns.ExampleQuest()) and ns.SelectedChain()
	local r = chain and chain.rows[S.pick]
	return r and r.state ~= "current" and ns.SwapView() == "page" and r or nil
end

-- The picked step's person lit on the map (the user, 23 Dec 2026): who took a done step, who gives a later one, else the
-- other, on the map the step turned it to.
local function lightStep(r)
	local Li, ctx = ns.MapLight, F.mapCtx
	for _, who in ipairs(r.state == "done" and { "to", "from" } or { "from", "to" }) do
		local p = Li.Place(who)
		if p and p.pts[1] and ctx and p.ui == ctx.ui then
			Li.Go(nil, p)
			return
		end
	end
end

-- A click on row i of the chain: its step on the page, the map at its place, its person lit there; your own step, or the
-- same one again: your quest's page. Your turn-in's mark stays. From the list the page opens.
function ns.PickStep(i)
	local chain = ns.SelectedChain()
	local r = chain and chain.rows[i]
	local on = r and r.state ~= "current" and ns.S.pick ~= i
	ns.SetPick(on and i or nil, ns.S.obj, nil)
	if not (ns.SwapView() == "list" and ns.OpenSwap()) then
		ns.RenderDrawer()
	end
	if on and ns.StepOnPage() then
		lightStep(r)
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
-- The settings' example chain (UI/Page/PageExample.lua): what is the player's of the pane put by while it shows
----------------------------------------
local kept

-- on: the example comes, afresh; else it goes, and the player's pick, view, scroll and fold are as they were.
function ns.KeepChain(on)
	local S, K = ns.S, ns.DrawerKit
	ns.StopGlide("chain")
	if on then
		K.EndFold()
		kept = { S.pick, S.obj, S.mapZ, S.home, view = S.chainView, off = S.drawerOff, tabOff = S.tabOff, sel = F.drawerFor,
			sig = F.drawerChainSig, stand = { K.ChainStand() }, fold = K.FoldOpen(), open = F.drawerState.open }
		ns.ResetStep()
		S.chainView, S.drawerOff, S.tabOff = "steps", 0, 0
		ns.JumpChain()
		return
	end
	ns.ResetStep()
	ns.SetPick(unpack(kept, 1, 4))
	S.chainView, S.drawerOff, S.tabOff = kept.view, kept.off, kept.tabOff
	F.drawerFor, F.drawerChainSig = kept.sel, kept.sig
	F.drawerState.open = kept.open -- opened again where it was, not at your step
	K.SetChainStand(kept.stand[1], kept.stand[2])
	K.ShutFold(kept.fold)
	kept = nil
end

----------------------------------------
-- The picked place: S.mapZ (its zone, the docked map's), S.home (the map it was turned from)
----------------------------------------
-- The docked map turned to view's map; it shows it already: one an older place is still owed from combat is off.
local function focus(view)
	local D = ns.MapDock
	local w = D.saved and D.Map()
	if w and view.ui and w:GetMapID() == view.ui then
		D.owed = nil
	else
		D.Focus(view)
	end
end

-- The docked map back at the zone the pane's last draw asked for, when the user browsed away or the game shut it.
local function turnMap()
	local ctx, D = F.mapCtx, ns.MapDock
	if D.saved then
		focus(D.ViewFor(ctx))
	elseif D.closed then
		D.Reopen()
	end
end

-- The map in the slot now (its map ID; none docked: nil), and the one the next draw turns it to in its view's place: the player's
-- own, as they had it (UI/Options/OptionsShow.lua).
function ns.DockedMap()
	local D = ns.MapDock
	local w = D.saved and D.Map()
	return w and w:GetMapID() or nil
end

function ns.NextMap(ui)
	ns.MapDock.nextMap = ns.frame:IsShown() and ui or nil
end

-- The place no longer picked, the map left as it shows (the key it was drawn for is as if it had turned).
local function leave()
	ns.SetPick(ns.S.pick, ns.S.obj, nil)
	ns.MapClick.Hold(ns.S.sel)
	ns.RenderDrawer()
	ns.MapClick.Hold(nil)
end

-- The user turned the map away from a clicked place's zone: it stays where they turned it (UI/Frame/MapBack.lua).
function ns.LeavePlace()
	if ns.S.home then
		leave()
	end
end

-- "Back to <zone>": the map a click on the page turned away from, as it was (UI/Frame/MapBack.lua).
function ns.GoHome()
	local home = ns.S.home
	if not home then
		return
	end
	if ns.InCombat() then
		ns.Print("The map can't turn in combat.")
		return
	end
	ns.MapLight.Drop()
	leave()
	focus({ ui = home })
end

-- A place on the page clicked (owner: its line; who, o: ns.MapLight.Place's): the docked map turned to its zone (again when
-- the user browsed away; whole again when their zoom or drag hid it), the place lit there, then let go
-- (UI/Frame/MapGo.lua). The chain's drawer shuts when it covers the place, and at your turn-in always (the user, 14 Dec
-- 2026: "whenever they click that one ... it just makes it close the quest chain box"; the wish saved, as the button
-- does); a step stays on the page. A place with no known map turns nothing; one the map must turn to in combat does nothing
-- at all (the game refuses it then, and nothing waits for its end).
local function goTo(owner, who, o)
	local D, S, Li = ns.MapDock, ns.S, ns.MapLight
	if ns.SwapView() == "list" and ns.SwapMoving() then
		return -- the page is sliding away
	end
	local p, mine = Li.Place(who, o), who == "end"
	local known = p and p.ui and (#p.pts > 0 or who ~= "goal")
	local w = D.saved and D.Map()
	local shown, off, under = w and w:GetMapID() or nil, nil, nil
	if known then
		off, under = Li.Hidden(p, shown == p.ui)
		if ns.InCombat() and (off or shown ~= p.ui) then
			return
		end
	end
	if S.want and (under or mine) then
		S.want = false
		save(false)
	end
	if known then
		ns.SetPick(not mine and S.pick or nil, mine and who or S.obj, p.z, S.home or shown or p.ui)
	end
	ns.RenderDrawer()
	if not known then
		return
	end
	if F.mapCtx and F.mapCtx.ui == p.ui then
		turnMap()
		if off then
			D.Refresh(p.ui)
		end
	end
	Li.Go(owner, p)
end

-- A person the page's chain step names (who: "from", its giver, or "to", its taker), clicked on `owner`.
function ns.PickStepPlace(who, owner)
	if not ns.StepOnPage() then
		return false
	end
	goTo(owner, who)
	return true
end

-- The page's turn-in, clicked on `owner`. True when it could.
function ns.PickTurnin(owner)
	if not ns.PaneCan() then
		ns.Print("The map needs Questie.")
		return false
	end
	goTo(owner, "end")
	return true
end

-- A goal of the page (o: its place, ns.QuestPlaces), clicked on `owner`.
function ns.PickGoal(o, owner)
	goTo(owner, "goal", o)
end

function ns.RestoreDrawerWant()
	ns.S.want = ns.cdb.drawerWant
end

function ns.SyncDrawer()
	ns.SlideDrawer(ns.MapChainOpen())
	ns.SyncChainPage() -- the page's chain header, and the step on it (UI/Page/PageChain.lua)
end
