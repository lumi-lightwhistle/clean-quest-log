-- Clean Quest Log: the docked map set once per open (lean-down SP1, the user's "skip when unchanged", 16 Dec 2026).
-- D.Refresh (UI/Frame/MapDock.lua) sets the map twice so the game makes its zoom levels for the slot: about 45 ms in
-- game, on every open. A reopen with the same map, art and slot (D.Same) is sized for the slot before our open
-- (D.Presize), so the game's own show resets its view there; take (UI/Frame/MapDockWatch.lua) then skips the refresh
-- when the game's view is provably what it would make (D.Fits), or sets the map once when the show left another map's
-- fresh view (in this client the map's OnShow runs after our open's set and shows the player's map). Blizzard's view is only read, never written (zoom,
-- scale and pan stay the game's: MapDock.lua's header). A presized map that isn't docked gets its own size back.
local _, ns = ...
local F = ns.F
local D = ns.MapDock

----------------------------------------
-- The last docked view, and the game's view read
----------------------------------------
local function artOf(ui)
	return ui and C_Map.GetMapArtID and C_Map.GetMapArtID(ui) or nil
end

-- The slot in our units and its scale over the map's (the map's units = ours x k).
local function slot(w)
	local host = F.mmMap
	return host:GetWidth(), host:GetHeight(), host:GetEffectiveScale() / w:GetEffectiveScale()
end

-- The map, art and slot of the game's last docked view (set by every refresh or skip).
function D.Remember(w, ui)
	if w and ui and F.mmMap then
		local cw, ch, k = slot(w)
		D.last = { ui = ui, art = artOf(ui), cw = cw, ch = ch, k = k }
	end
end

-- True when ui, its art and the slot (live) are those of the last docked view.
function D.Same(w, ui)
	local l = D.last
	if not (l and w and ui and F.mmMap and l.ui == ui and l.art == artOf(ui)) then
		return false
	end
	local cw, ch, k = slot(w)
	return math.abs(cw - l.cw) < 1e-3 and math.abs(ch - l.ch) < 1e-3 and math.abs(k - l.k) < 1e-6
end

-- ui's least zoom shows the whole map (its art layer's minScale at most 1): its reset view is centred whatever came
-- before. Above 1 the game's reset keeps some of the last pan, clamped at the size then, so a presize could move it.
local function whole(ui)
	local a = C_Map.GetMapArtLayers and C_Map.GetMapArtLayers(ui)
	a = type(a) == "table" and a[1]
	return type(a) == "table" and type(a.minScale) == "number" and a.minScale <= 1 or false
end

-- Our open may size the hidden map for the slot (D.Open): windowed, nothing changed since the last dock, whole.
function D.Presizable(w, ui)
	return not D.Maxed(w) and D.Same(w, ui) and select(2, pcall(whole, ui)) == true
end

-- The game's view as a fresh set of ui would leave it for the canvas's size now: ui shown, its zoom levels made for
-- this size (CreateZoomLevels' baseScale), at its least zoom and centred (ResetZoom), settled (no zoom or pan still on
-- its way: the targets are where the view is), no inset expanded. Blizzard's fields and methods are only read;
-- anything missing or odd is false (the full refresh then, as before).
local function fits(w, ui)
	local sc = w.ScrollContainer
	if w:GetMapID() ~= ui or not (sc and sc.baseScale and sc.zoomLevels and sc.zoomLevels[1]) then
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

----------------------------------------
-- The presize, and putting it back
----------------------------------------
-- Before our own open of the hidden, windowed map (D.Open, when D.Presizable): its size for the slot, so the game's show
-- resets its view for the slot's canvas and the dock's resize changes nothing. Size only: the game's panel layout
-- places it. Its own size is kept (a second presize keeps it, or the game's since where it changed one) until the
-- dock takes it or D.Unsize puts it back.
function D.Presize(w)
	local width, height = D.Geometry(w, F.mmMap, D.RightGap(w))
	local p = D.presized
	local ow, oh = D.OwnSize(w, p)
	p = p or {}
	D.presized = p
	p.w, p.h, p[1], p[2] = ow, oh, width, height
	w:SetSize(width, height)
end

-- The map's own size, each side on its own: the presize's remembered one where the map still has ours, else the
-- game's now (it sized it since, as on its first show, or its quest panel's width alone).
function D.OwnSize(w, p)
	local width, height = w:GetWidth(), w:GetHeight()
	if not p then
		return width, height, false, false
	end
	local kw, kh = math.abs(width - p[1]) <= 0.5, math.abs(height - p[2]) <= 0.5
	return kw and p.w or width, kh and p.h or height, kw, kh
end

-- A presized map that wasn't docked (an open cancelled or timed out, a take dropped in combat): its own size back
-- (D.Tick, on the first frame it isn't locked).
function D.Unsize(w)
	local p = D.presized
	D.presized = nil
	local width, height, kw, kh = D.OwnSize(w, p)
	if kw or kh then
		w:SetSize(width, height)
	end
end
