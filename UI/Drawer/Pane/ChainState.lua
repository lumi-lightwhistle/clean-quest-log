-- Clean Quest Log: the chain panel's state: which chain it shows, whether it is open (the wish, S.want, and all that asks for it), and
-- where it stands (S.panel: one table, a new one for each quest). It lies over the map (MapChain.lua); its draw: ChainRender.lua.
local _, ns = ...

----------------------------------------
-- The chain it shows
----------------------------------------
-- The selected quest's chain, or the settings' example in its place (UI/Page/PageExample.lua).
function ns.SelectedChain()
	local S = ns.S
	return ns.ExampleChain() or S.sel and ns.Questie.Chain(S.sel) or nil
end

function ns.HasChain()
	return ns.SelectedChain() ~= nil
end

-- The one gate for the pane: Questie is ready and a quest is selected; the settings' example needs neither.
function ns.PaneCan()
	return ns.ExampleChain() ~= nil or ns.Questie.QuestieReady() and ns.S.sel ~= nil
end

----------------------------------------
-- Open or shut
----------------------------------------
-- The one way the chain is asked open or shut (S.want): for whatever quest is shown, and saved; not where the settings show it their
-- way (lent), nor for their example chain. Nothing is drawn.
function ns.WantChain(on, lent)
	ns.S.want = on
	if not lent and not ns.ExampleChain() then
		ns.SaveDrawerWant(on)
	end
end

-- Whether it is to show: wished, and there is a chain to show.
function ns.MapChainOpen()
	return ns.PaneCan() and ns.HasChain() and ns.S.want == true
end

-- Whether it shows, as last drawn.
function ns.DrawerIsOpen()
	return ns.S.panel.open == true
end

-- Shut, the chain takes its picked step and place along: the page and the map are your quest's again.
function ns.SetDrawer(on)
	ns.WantChain(on and true or false)
	if not on then
		ns.DropStep()
	end
	ns.Redraw({ chain = true })
end

-- Every "show the chain": the page's chain header, the row menu.
function ns.ShowChain()
	if not ns.PaneCan() then
		ns.Print("The quest chain needs Questie.")
		return
	end
	ns.SetDrawer(true)
end

function ns.HideChain()
	ns.SetDrawer(false)
end

-- The chain shut with Swap's page (its Back), not drawn: a picked step, a clicked place and your turn-in's mark go with it.
function ns.ShutChainWithPage()
	if ns.S.want then -- (shut already by a view the settings lent: nothing of theirs to save)
		ns.WantChain(false)
	end
	ns.ResetStep()
end

-- Auto-open chains (the user, 17 Dec 2026, docs/decisions/chain.md): with the switch on, every quest the player opens or steps to
-- (ns.PickQuest, Up / Down) shows its chain, not one selected on the way (the Ready tab, an abandon: the user, 25 Dec 2026); a quest
-- with none shows none. Shutting it (the chain header, the turn-in line, Back) holds for that quest only: the next one opens it again.
-- Not drawn (the caller draws).
function ns.AutoOpenChain()
	if ns.Setting("autoChain") and ns.HasChain() then
		ns.WantChain(true)
	end
end

-- The switch flipped (the Back bar's tick box): on, the chain opens for the quest shown; both agree.
function ns.AutoChainChanged()
	if ns.Lent("want") ~= nil then
		ns.RenderSwapBar() -- shown for the settings, open or shut whatever this says: nothing of the player's own changes
	elseif ns.frame and ns.frame:IsShown() and ns.Setting("autoChain") then
		ns.AutoOpenChain()
		ns.Redraw({ chain = true })
	end
	ns.RenderSwapBar()
	if ns.RefreshOptions then
		ns.RefreshOptions()
	end
end

-- Opens or shuts it, as it comes into view at your step. Shut by Back, it goes with the page it leaves with (UI/Frame/SwapGlide.lua).
function ns.SlideDrawer(open)
	local P = ns.S.panel
	if open and not P.open then
		ns.JumpChain()
	end
	P.open = open and true or false
	if P.open or not ns.SwapTakesChain() then
		ns.ShowMapChain()
	end
end

-- As it will be, before it is drawn (Core/Draw.lua): the page's chain header goes by it.
function ns.ReadyDrawer()
	ns.SettlePick()
	local open, P = ns.MapChainOpen(), ns.S.panel
	if open and not P.open then
		ns.JumpChain()
	end
	P.open = open
end

function ns.SyncDrawer()
	ns.SlideDrawer(ns.MapChainOpen())
	ns.SyncChainPage() -- the page's chain header, and the step on it (UI/Page/PageChain.lua)
end

----------------------------------------
-- Where it stands: S.panel
----------------------------------------
-- sel, chain, sig: the quest it is for, its chain and that one's rows (ns.SettlePick); open: as last drawn
-- view: "steps" or "rewards"; off, gainsOff: how far each is scrolled; fold: the finished steps unfolded
-- more: { [a step's quest] = whether its many side quests are open } (UI/Drawer/Chain/ChainMore.lua)
-- jump: to your step at the next draw; kept: the picked step it was last scrolled to (ChainRender.lua)
-- pick, the picked row's index; obj, "end" once your turn-in was clicked (its mark stays on the map, UI/Map/MapLight.lua); mapZ, the
-- zone the docked map shows; home, the map ID a click on the page turned it from: all four by ns.SetPick only
local function fresh(sel)
	return { sel = sel, view = "steps", off = 0, gainsOff = 0, more = {} }
end
ns.S.panel = fresh()

-- home is kept while mapZ is the same. A caller changing one passes the others' current values. Nothing is redrawn here.
function ns.SetPick(pick, obj, mapZ, home)
	local P = ns.S.panel
	P.home = home or mapZ and mapZ == P.mapZ and P.home or nil
	P.pick, P.obj, P.mapZ = pick, obj, mapZ
end

function ns.ResetStep()
	ns.SetPick(nil, nil, nil)
end

-- The picked step let go, and the place its page turned the map to; one your quest's own page turned it to stays, and your
-- turn-in's mark. Not drawn.
function ns.DropStep()
	local P = ns.S.panel
	ns.SetPick(nil, P.obj, P.home and not P.pick and P.mapZ or nil)
end

-- At your step at the next draw, the finished ones folded again.
function ns.JumpChain()
	ns.S.panel.jump = true
	ns.DrawerKit.ShutFold()
end

-- Before the page or the pane is drawn: another quest's panel starts anew; a chain whose rows changed drops the pick (one read anew is
-- compared by its quests and their numbers).
local function chainSig(chain)
	local parts = {}
	for i, r in ipairs(chain.rows) do
		parts[i] = (r.range or "") .. ":" .. (r.id or "")
	end
	return table.concat(parts, "|")
end

-- Whether one of `ids` ({ [id] = true }) is on the selected quest's chain.
function ns.ChainHas(ids)
	local chain = ns.SelectedChain()
	for _, r in ipairs(chain and chain.rows or {}) do
		if ids[r.id] == true then
			return true
		end
	end
	return false
end

function ns.SettlePick()
	local S = ns.S
	if S.panel.sel ~= S.sel then
		S.panel = fresh(S.sel)
		ns.JumpChain()
	end
	local P, chain = S.panel, ns.SelectedChain()
	if P.chain ~= chain then
		P.chain = chain
		local sig = chain and chainSig(chain)
		if P.sig ~= sig then
			P.sig = sig
			ns.SetPick(nil, P.obj, P.mapZ)
			ns.JumpChain()
		end
	end
	if P.pick and not (chain and chain.rows[P.pick]) then
		ns.SetPick(nil, P.obj, P.mapZ)
	end
end

-- Another panel in its place: a new one, for the settings' example chain (nil), or the player's own again. Returns the one that was there.
function ns.TurnPanel(to)
	local S = ns.S
	local was = S.panel
	ns.StopGlide("chain")
	ns.DrawerKit.EndFold()
	S.panel = to or fresh(S.sel)
	if not to then
		ns.JumpChain()
	end
	return was
end

----------------------------------------
-- The picked step
----------------------------------------
-- The chain row standing on the page in your quest's place: the picked one, unless it is your own step; else nil. The
-- chain's drawer shut takes it along (ns.SetDrawer), but for a click on a person of the step under it (UI/Map/MapPick.lua). None on
-- the settings' example quest, which has no chain.
function ns.StepOnPage()
	local pick = ns.S.panel.pick
	local chain = pick and ns.SelectedChain()
	local r = chain and chain.rows[pick]
	return r and r.state ~= "current" and ns.SwapView() == "page" and r or nil
end

-- The picked step's person lit on the map (the user, 23 Dec 2026): who took a done step, who gives a later one, else the
-- other, on the map the step turned it to.
local function lightStep(r)
	local Li, ctx = ns.MapLight, ns.F.mapCtx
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
	local on = r and r.state ~= "current" and ns.S.panel.pick ~= i
	ns.SetPick(on and i or nil, ns.S.panel.obj, nil)
	if not (ns.SwapView() == "list" and ns.OpenSwap()) then
		ns.Redraw({ chain = true })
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
	ns.Redraw({ chain = true })
	return true
end
