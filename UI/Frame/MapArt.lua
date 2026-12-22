-- Clean Quest Log: a zone map's own art drawn in a frame of ours, from the client's tiles: Map mode's slot while the
-- game's map isn't in it (UI/Frame/MapPlace.lua), and the small map of a place in another zone (MapSmall.lua; there with
-- what you have explored over it, as Blizzard's MapExplorationPinMixin:RefreshOverlays lays it).
local _, ns = ...

----------------------------------------
-- The client's own art of a map
----------------------------------------
-- Map ui's art layer and its tiles, or nil (a dungeon has none).
function ns.MapArt(ui)
	if not (ui and C_Map and C_Map.GetMapArtLayers and C_Map.GetMapArtLayerTextures) then
		return nil
	end
	local ok, layers = pcall(C_Map.GetMapArtLayers, ui)
	local info = ok and type(layers) == "table" and layers[1]
	if type(info) ~= "table" or not (info.layerWidth and info.layerWidth > 0 and info.tileWidth) then
		return nil
	end
	local ok2, tex = pcall(C_Map.GetMapArtLayerTextures, ui, 1)
	if not (ok2 and type(tex) == "table" and #tex > 0) then
		return nil
	end
	return info, tex
end

----------------------------------------
-- Drawing it
----------------------------------------
-- Tile t of a host's pool: the part u x v of `file`, at x, y and w x h; grey: its brightness, grey (nil: as it is).
local function tile(pool, i, host, sub, file, x, y, w, h, u, v, grey)
	local t = pool[i] or host:CreateTexture(nil, "BORDER", nil, sub)
	pool[i] = t
	if t.sub ~= sub then -- another map's tile may have lain over or under it
		t.sub = sub
		t:SetDrawLayer("BORDER", sub)
	end
	t:SetTexture(file)
	t:SetTexCoord(0, u, 0, v)
	t:SetDesaturated(grey ~= nil)
	t:SetVertexColor(grey or 1, grey or 1, grey or 1)
	t:ClearAllPoints()
	t:SetPoint("TOPLEFT", host, "TOPLEFT", x, -y)
	t:SetSize(w, h)
	t:Show()
end

-- A part's last file is cut to the next power of two, 16 at least.
local function fileSize(n)
	local s = 16
	while s < n do
		s = s * 2
	end
	return s
end

-- The explored areas over the base tiles.
local function explored(host, ui, tw, th, kx, ky)
	local get = C_MapExplorationInfo and C_MapExplorationInfo.GetExploredMapTextures
	local ok, list = false, nil
	if get then
		ok, list = pcall(get, ui)
	end
	local n = 0
	for _, e in ipairs(ok and type(list) == "table" and list or {}) do
		local wide, tall = math.ceil(e.textureWidth / tw), math.ceil(e.textureHeight / th)
		for i = 1, e.isShownByMouseOver and 0 or wide * tall do
			local c, r = (i - 1) % wide, math.floor((i - 1) / wide)
			local pw, ph = math.min(tw, e.textureWidth - c * tw), math.min(th, e.textureHeight - r * th)
			n = n + 1
			tile(host.explored, n, host, e.isDrawOnTopLayer and 2 or 1, e.fileDataIDs[i], (e.offsetX + c * tw) * kx,
				(e.offsetY + r * th) * ky, pw * kx, ph * ky, pw / (c + 1 < wide and tw or fileSize(pw)),
				ph / (r + 1 < tall and th or fileSize(ph)))
		end
	end
end

-- Map ui's art over all of host, w x h (nil or a map with none: nothing); grey: its brightness, all grey, the base
-- alone; else in its colours, what you have explored over it. True when drawn.
function ns.DrawMapArt(host, ui, w, h, grey)
	host.tiles, host.explored = host.tiles or {}, host.explored or {}
	for _, pool in ipairs({ host.tiles, host.explored }) do
		for _, t in ipairs(pool) do
			t:Hide()
		end
	end
	local info, tex = ns.MapArt(ui)
	if not info then
		return false
	end
	local tw, th = info.tileWidth, info.tileHeight or info.tileWidth
	local cols = math.ceil(info.layerWidth / tw)
	local kx, ky = w / info.layerWidth, h / info.layerHeight
	for i, file in ipairs(tex) do
		local x, y = ((i - 1) % cols) * tw, math.floor((i - 1) / cols) * th
		local cw, ch = math.min(tw, info.layerWidth - x), math.min(th, info.layerHeight - y) -- the art's edge tiles cut
		if cw > 0 and ch > 0 then
			tile(host.tiles, i, host, 0, file, x * kx, y * ky, cw * kx, ch * ky, cw / tw, ch / th, grey)
		end
	end
	if not grey then
		explored(host, ui, tw, th, kx, ky)
	end
	return true
end
