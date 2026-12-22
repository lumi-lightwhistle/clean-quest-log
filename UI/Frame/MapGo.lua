-- Clean Quest Log: a place of the page, clicked (ns.PickTurnin, ns.PickStepPlace, ns.PickGoal: UI/Drawer/Pane/DrawerSlide.lua
-- turns the map to it): lit as under the pointer (MapLight.lua), the quest's ping on it (MapPing.lua's P.Ring), then the
-- light goes by itself and the map is the user's again (the user, 22 Dec 2026, docs/decisions/map-light.md: dark 1 s,
-- gone over 2 s, two pings, no pins). It lets go at once when the user moves, zooms or turns the map, hides the list,
-- picks another quest or step; another click takes it over. Pointing at another line shows that one; the time runs on.
-- Its time runs in Li.Sync, each docked frame.
local _, ns = ...
local L = ns.Layout
local Li = ns.MapLight
local V = Li.view
local A = L.mm.light

-- Li.go: { p, at (the click), sel, pick, on (its light came on: its map shows it), from (its ping: its time runs from
-- there), left (how much of its light is), cut (let go at), x, y, w (the map's view it was lit in) }

----------------------------------------
-- The click, and letting go
----------------------------------------
-- The click on `owner` (its line): p, once the map shows it.
function Li.Go(owner, p)
	local S = ns.S
	Li.EndGo()
	ns.MapPing.Stop() -- a tracker click's pulse gives way too
	Li.hush, Li.peek = { owner = owner, key = p.key }, nil
	Li.go = #p.pts > 0 and { p = p, at = GetTime(), sel = S.sel, pick = S.pick, left = 1 } or nil
	Li.Refresh()
end

function Li.EndGo()
	local G = Li.go
	if G then
		Li.go = nil
		if not G.cut then -- let go: its rings went then, any now are a tracker click's
			ns.MapPing.Stop()
		end
		ns.LightLine(nil) -- UI/Page/PageLamp.lua
	end
end

-- Lets go of it: quickly out, its ping gone.
function Li.Drop()
	local G = Li.go
	if G and not G.on then
		Li.EndGo()
	elseif G and not G.cut then
		G.cut, G.full = GetTime(), G.left
		ns.MapPing.Stop()
	end
end

----------------------------------------
-- Its time
----------------------------------------
-- Whether the user did something else meanwhile. The map's own view settles for a moment after the game set it.
local function over(G, now)
	local S = ns.S
	if now - G.on < A.settle then
		G.x, G.y, G.w = V.x, V.y, V.w
	end
	return S.sel ~= G.sel or S.pick ~= G.pick or ns.SwapView() == "list" or L.mmBox.hidden
		or math.abs(V.x - G.x) + math.abs(V.y - G.y) + math.abs(V.w - G.w) > A.stir
end

-- The clicked place while it is lit on the docked map (child, w, showing map), and how much of its light is left.
function Li.Going(child, w, map)
	local G, now = Li.go, GetTime()
	if not G then
		return nil
	end
	local here = child and map == G.p.ui
	if not G.on then
		if not (here and Li.InSight(G.p, true)) then
			if now - G.at > L.mm.ping.wait then
				Li.EndGo() -- its map didn't come in time: no light out of the blue
			end
			return nil
		end
		G.on = now
	end
	if not here then
		Li.EndGo()
		return nil
	end
	if not G.cut and over(G, now) then
		Li.Drop()
	end
	if not (G.from or G.cut) and ns.MapPing.Ring(child, w, G.p, now - G.on >= A.seek) then
		G.from = now
	end
	G.left = G.cut and G.full * (1 - (now - G.cut) / A.cut) or ns.Logic.LightLeft(now - (G.from or now), A)
	if G.left <= 0 then
		Li.EndGo()
		return nil
	end
	ns.LightLine(G.p, G.left)
	return G.p, G.left
end
