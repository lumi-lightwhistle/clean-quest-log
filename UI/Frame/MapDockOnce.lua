-- Clean Quest Log: whether the docked map's view is already what a fresh set would make (lean-down SP1, the user's
-- "skip when unchanged", 16 Dec 2026). D.Refresh (UI/Frame/MapDock.lua) sets the map so the game makes its zoom levels
-- for the slot: 20 to 48 ms a set in game. The slot is the game's own windowed canvas at the map's docked scale
-- (Core/Layout/MapMode.lua, MapDock.lua's D.Place), so the view the game's own show or set made usually fits it
-- already (D.Fits) and the refresh sets nothing. Blizzard's view is only read, never written (zoom, scale and pan stay
-- the game's: MapDock.lua's header).
local _, ns = ...
local D = ns.MapDock

----------------------------------------
-- The game's view, read
----------------------------------------
-- The game's view as a fresh set of ui would leave it for the canvas's size now: ui shown with its art now (phasing
-- changes it under the same ID: MapCanvasMixin's mapArtID), its zoom levels made for this size (CreateZoomLevels'
-- baseScale), at its least zoom and centred (ResetZoom), settled (no zoom or pan still on its way: the targets are
-- where the view is), no inset expanded. Blizzard's fields and methods are only read;
-- anything missing or odd is false (the full refresh then, as before).
local function fits(w, ui)
	local sc = w.ScrollContainer
	if w:GetMapID() ~= ui or not (sc and sc.baseScale and sc.zoomLevels and sc.zoomLevels[1]) then
		return false
	end
	if C_Map.GetMapArtID and w.mapArtID ~= C_Map.GetMapArtID(ui) then
		return false
	end
	local insets = w.expandedMapInsetsByMapID
	if type(insets) ~= "table" then -- can't tell an inset is open: not provably fresh
		return false
	end
	for _, open in pairs(insets) do
		if open then
			return false
		end
	end
	local a = C_Map.GetMapArtLayers and C_Map.GetMapArtLayers(ui)
	a = a and a[1]
	if not (a and a.layerWidth and a.layerHeight and a.layerWidth > 0 and a.layerHeight > 0) then
		return false
	end
	local base = math.min(sc:GetWidth() / a.layerWidth, sc:GetHeight() / a.layerHeight)
	local s, tx, ty = sc:GetCanvasScale(), sc.targetScrollX, sc.targetScrollY
	return base > 0 and math.abs(sc.baseScale - base) <= base * 1e-4 and s == sc:GetScaleForMinZoom()
		and sc.targetScale == s and type(tx) == "number" and type(ty) == "number"
		and math.abs(tx - 0.5) < 1e-4 and math.abs(ty - 0.5) < 1e-4
		and (sc.currentScrollX or tx) == tx and (sc.currentScrollY or ty) == ty
		and math.abs(sc:GetNormalizedHorizontalScroll() - 0.5) < 1e-4
		and math.abs(sc:GetNormalizedVerticalScroll() - 0.5) < 1e-4
end

function D.Fits(w, ui)
	local ok, yes = pcall(fits, w, ui)
	return ok and yes == true
end
