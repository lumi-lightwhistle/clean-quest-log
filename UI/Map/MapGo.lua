-- Clean Quest Log: what lights up on the map by itself, once: a place of the page clicked (ns.PickTurnin, ns.PickStepPlace,
-- ns.PickGoal: UI/Map/MapPick.lua turns the map to it), a step of the chain picked (ns.PickStep), a quest
-- opened (ns.LightQuest). Lit as under the pointer (MapLight.lua), its ring closing in on it (once more, when it was lit
-- already), then the light goes by itself and the map is the user's again (the user, 22 and 23 Dec 2026,
-- docs/decisions/map-light.md: whole 1 s, gone over 1 s). It lets go at once when the user moves, zooms or turns the map,
-- hides the list, picks another quest or step; another click takes it over. Pointing at another line shows that one; the
-- time runs on. Its time runs in Li.Sync, each docked frame.
local _, ns = ...
local L = ns.Layout
local Li = ns.MapLight
local V = Li.view
local A = L.mm.light

-- Li.go: { p (nil: a quest's, found once its map shows), at (the click), sel, pick, owner (its line on the page), bright (the
-- map not darker), here (on whatever map shows), cx, cy (where the pointer was), ring (it closes in anew), on (its light
-- came on: its map shows it), left (how much of its light is), cut (let go at), x, y, w (the map's view it was lit in) }

----------------------------------------
-- The click, and letting go
----------------------------------------
local function start(G)
	Li.EndGo()
	G.at, G.left, G.ring = GetTime(), 1, true
	Li.go = G
end

-- The click on `owner` (its line; nil: a step of the chain): p, once the map shows it.
function Li.Go(owner, p)
	Li.EndGo()
	if owner then
		Li.hush, Li.peek = { owner = owner, key = p.key }, nil
	end
	Li.Forget()
	if #p.pts > 0 then
		start({ p = p, sel = ns.S.sel, pick = ns.S.panel.pick, owner = owner })
	end
	Li.Refresh()
end

-- Quest id opened, in Map mode: its places lit once its map shows (Li.Opened, MapLight.lua). bright: only their ring and the
-- name, the map as bright as it was (opened from the list or its icon on the map; a tracker's click darkens it); here: on
-- the map as it shows (a click on it). The game's PingQuestID / PingPin would taint the map (docs/decisions.md): never
-- called. True when it could.
function ns.LightQuest(id, bright, here)
	if not (ns.M and ns.M.byId and ns.M.byId[id]) then
		return false
	end
	Li.Forget()
	local cx, cy = GetCursorPosition()
	start({ sel = id, pick = ns.S.panel.pick, bright = bright or false, here = here, cx = cx, cy = cy })
	return true
end

-- Whether the pointer on `owner` (place p's line) lights nothing: it rests there since its click, or since a quest's page
-- opened under it (it never moved).
function Li.Hushed(owner, p)
	local G, h = Li.go, Li.hush
	if G and G.cx and not G.cut then
		local x, y = GetCursorPosition()
		if x == G.cx and y == G.cy then
			h = { owner = owner, key = p.key }
			Li.hush = h
		end
	end
	return h ~= nil and h.owner == owner and h.key == p.key
end

function Li.EndGo()
	local G = Li.go
	if G then
		Li.go = nil
		ns.LightLine(nil) -- UI/Page/PageLamp.lua
	end
end

-- Lets go of it: quickly out.
function Li.Drop()
	local G = Li.go
	if G and not G.on then
		Li.EndGo()
	elseif G and not G.cut then
		G.cut, G.full = GetTime(), G.left
	end
end

----------------------------------------
-- Its time
----------------------------------------
local function other(G)
	return ns.S.sel ~= G.sel or ns.S.panel.pick ~= G.pick
end

-- Whether the user did something else meanwhile. The map's own view settles for a moment after the game set it.
local function over(G, now)
	if now - G.on < A.settle then
		G.x, G.y, G.w = V.x, V.y, V.w
	end
	return other(G) or ns.SwapView() == "list" or L.mmBox.hidden
		or math.abs(V.x - G.x) + math.abs(V.y - G.y) + math.abs(V.w - G.w) > A.stir
end

-- An opened quest's places, once the map shows its zone (G.here: any).
local function find(G, w, map)
	local ctx = ns.F.mapCtx
	return (G.here or ctx and ctx.sel == G.sel and ctx.ui == map) and Li.Opened(G.sel, map, w) or nil
end

-- The clicked place while it is lit on the docked map (child, w, showing map), and how much of its light is left.
function Li.Going(child, w, map)
	local G, now = Li.go, GetTime()
	if not G then
		return nil
	end
	if not G.on then
		if now - G.at > A.wait or other(G) then
			Li.EndGo() -- its map didn't come in time: no light out of the blue
			return nil
		end
		G.p = G.p or child and find(G, w, map)
		if not G.p and child and ns.F.mapCtx and ns.F.mapCtx.sel == G.sel and ns.F.mapCtx.ui == map then
			G.there = G.there or now -- its map shows, and none of its places on it: once it has settled, there is nothing to light
			if now - G.there > A.settle then
				Li.EndGo()
				return nil
			end
		end
		if not (child and G.p and map == G.p.ui and Li.InSight(G.p, true)) then
			return nil
		end
		G.on = now
	end
	if not (child and map == G.p.ui) then
		Li.EndGo()
		return nil
	end
	if not G.cut and over(G, now) then
		Li.Drop()
	end
	G.left = G.cut and G.full * (1 - (now - G.cut) / A.cut) or ns.Logic.LightLeft(now - G.on, A)
	if G.left <= 0 then
		Li.EndGo()
		return nil
	end
	if G.owner then
		ns.LightLine(G.p, G.left)
	end
	return G.p, G.left
end
