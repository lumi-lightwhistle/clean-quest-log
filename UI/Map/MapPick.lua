-- Clean Quest Log: a place on the page clicked, its giver, its taker or a goal: the docked map turned to its zone (S.panel.mapZ) and the
-- place lit there, and "Back to <zone>" (S.panel.home: the map it was turned from; UI/Map/MapBack.lua). S.panel.mapZ, S.panel.home and S.panel.obj are set
-- by ns.SetPick (UI/Drawer/Pane/ChainState.lua).
local _, ns = ...
local F = ns.F

----------------------------------------
-- The picked place: S.panel.mapZ (its zone, the docked map's), S.panel.home (the map it was turned from)
----------------------------------------
-- The place no longer picked, the map left as it shows (what the draw asks for counts as shown).
local function leave()
	ns.SetPick(ns.S.panel.pick, ns.S.panel.obj, nil)
	ns.MapDock.Keep(ns.Redraw, { chain = true })
end

-- The user turned the map away from a clicked place's zone: it stays where they turned it (UI/Map/MapBack.lua).
function ns.LeavePlace()
	if ns.S.panel.home then
		leave()
	end
end

-- "Back to <zone>": the map a click on the page turned away from, as it was (UI/Map/MapBack.lua).
function ns.GoHome()
	local home = ns.S.panel.home
	if not home then
		return
	end
	if ns.InCombat() then
		ns.Print("The map can't turn in combat.")
		return
	end
	ns.MapLight.Drop()
	leave()
	ns.MapDock.Focus({ ui = home })
end

-- A place on the page clicked (owner: its line; who, o: ns.MapLight.Place's): the docked map turned to its zone (again when
-- the user browsed away; whole again when their zoom or drag hid it), the place lit there, then let go
-- (UI/Map/MapGo.lua). The chain's drawer shuts when it covers the place, and at your turn-in always (the user, 14 Dec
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
	local shown, off, under = D.Showing(), nil, nil
	if known then
		off, under = Li.Hidden(p, shown == p.ui)
		if ns.InCombat() and (off or shown ~= p.ui) then
			return
		end
	end
	if S.want and (under or mine) then
		ns.WantChain(false)
	end
	if known then
		ns.SetPick(not mine and S.panel.pick or nil, mine and who or S.panel.obj, p.z, S.panel.home or shown or p.ui)
	end
	ns.Redraw({ chain = true })
	if not known then
		return
	end
	if F.mapCtx and F.mapCtx.ui == p.ui then
		D.Focus({ ui = p.ui }) -- back at the zone the draw asked for, when the user had browsed away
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
