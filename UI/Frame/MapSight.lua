-- Clean Quest Log: what of the docked map is in sight, for the map highlight (UI/Frame/MapLight.lua): where Blizzard's
-- canvas stands in the map's slot at the user's zoom and drag (Li.view, read by Li.Look when something is lit), the open
-- chain panel's box over it, and whether a place shows between them.
local _, ns = ...
local L = ns.Layout
local F = ns.F
local Li = ns.MapLight

----------------------------------------
-- The map's view, the chain panel over it
----------------------------------------
-- The canvas in the slot, in the window's units: its left and top, its size, the units a canvas unit is.
local V = { x = 0, y = 0, w = 1, h = 1, k = 1 }
Li.view = V

-- Reads it from the canvas's child; true when it changed.
function Li.Look(child)
	local slot = F.mmMap
	local cs, ws = child:GetEffectiveScale(), slot:GetEffectiveScale()
	local k = cs > 0 and ws > 0 and cs / ws or 1
	local l, t, sl, st = child:GetLeft(), child:GetTop(), slot:GetLeft(), slot:GetTop()
	local x, y = 0, 0
	if l and t and sl and st then
		x, y = l * k - sl, st - t * k
	end
	local w, h = child:GetWidth() * k, child:GetHeight() * k
	local same = math.abs(x - V.x) + math.abs(y - V.y) + math.abs(w - V.w) + math.abs(h - V.h) < 0.01 and k == V.k
	V.x, V.y, V.w, V.h, V.k = x, y, w, h, k
	return not same
end

-- The open chain panel's box in the slot (left, right, foot), or nil.
function Li.ChainBox()
	if not (ns.DrawerIsOpen() and ns.MapChainPlace() ~= "tab") then
		return nil
	end
	local W, m = L.wing, L.mmBox.map
	return W.x - m.x, W.x - m.x + W.w, W.y - m.y + W.h
end

-- The name of map ui, or nil; the world's as the path over the map has it (UI/Frame/MapPath.lua), not "Azeroth".
function Li.MapName(ui)
	local ok, info = false, nil
	if C_Map and C_Map.GetMapInfo then
		ok, info = pcall(C_Map.GetMapInfo, ui)
	end
	if not (ok and type(info) == "table") then
		return nil
	end
	return info.mapType == 1 and (rawget(_G, "WORLD") or "World") or info.name -- Enum.UIMapType.World
end

----------------------------------------
-- What shows between them
----------------------------------------
-- Whether a point is on the slot, whether the chain panel covers it, where it is. whole: on a map shown whole.
local function spot(p, whole)
	local m = L.mmBox.map
	local X, Y = p[1] / 100 * m.w, p[2] / 100 * m.h
	if not whole then
		X, Y = V.x + p[1] / 100 * V.w, V.y + p[2] / 100 * V.h
	end
	local l, r, foot = Li.ChainBox()
	return X >= 0 and Y >= 0 and X <= m.w and Y <= m.h, l ~= nil and X >= l and X <= r and Y <= foot, X, Y
end

-- Whether a point shows, and where.
function Li.Sees(p, whole)
	local on, under, X, Y = spot(p, whole)
	return on and not under, X, Y
end

-- Whether any of place p's points is in sight on its map: the one shown as it stands, another as it would open, whole.
function Li.InSight(p, shown)
	for _, pt in ipairs(p.pts) do
		if Li.Sees(pt, not shown) then
			return true
		end
	end
	return false
end

-- Whether a map would show place p: the docked one as it stands, else the small one (MapSmall.lua).
function Li.Shows(p)
	local D = ns.MapDock
	local w = D.saved and D.Map()
	return w and w:IsShown() and w:GetMapID() == p.ui and Li.InSight(p, true)
		or L.mmBox.map ~= nil and ns.InMapMode() and ns.MapArt(p.ui) ~= nil
end

-- What hides place p from a click on it, its map shown or not: the user's own zoom or drag holds all of it out of view
-- (the click shows the map whole again); the open chain panel would cover it there (the click shuts it).
function Li.Hidden(p, shown)
	local off = shown == true and #p.pts > 0
	for _, pt in ipairs(p.pts) do
		off = off and not spot(pt)
	end
	return off, #p.pts > 0 and not Li.InSight(p, shown and not off)
end
