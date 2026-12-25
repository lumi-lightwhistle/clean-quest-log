-- Clean Quest Log: a zone map's own art drawn in a frame of ours, from the client's tiles: Map mode's slot while the
-- game's map isn't in it (UI/Map/MapPlace.lua), and the small map of a place in another zone (MapSmall.lua; there with
-- what you have explored over it, as Blizzard's MapExplorationPinMixin:RefreshOverlays lays it). Its files also make a
-- heading's slice of its zone (UI/List/HeadMap.lua).
local _, ns = ...

----------------------------------------
-- The client's own art of a map
----------------------------------------
-- Map ui's art layer and its tiles, or nil (a dungeon has none).
function ns.MapArt(ui)
	if not ui then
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

-- A part's last file is cut to the next power of two, 16 at least.
local function fileSize(n)
	local s = 16
	while s < n do
		s = s * 2
	end
	return s
end

-- Map ui's files in its art's own pixels, and its art's size: { file, sub, x, y, w, h, u, v } each, u and v the shares of the
-- file its art fills, sub its layer (0 the base, 1 and 2 what you have explored, over it; base: the base alone). Or nil. Asked of the game
-- once a map, and again once you explore more: not to be changed by who asks.
local kept = {}
ns.On("MAP_EXPLORATION_UPDATED", function() -- (before the ones that draw again: this file loads first)
	kept = {}
end)

local function mapFiles(ui, base)
	local info, tex = ns.MapArt(ui)
	if not info then
		return nil
	end
	local out, tw, th = {}, info.tileWidth, info.tileHeight or info.tileWidth
	local cols = math.ceil(info.layerWidth / tw)
	for i, file in ipairs(tex) do
		local x, y = ((i - 1) % cols) * tw, math.floor((i - 1) / cols) * th
		local w, h = math.min(tw, info.layerWidth - x), math.min(th, info.layerHeight - y) -- the art's edge tiles cut
		if w > 0 and h > 0 then
			out[#out + 1] = { file = file, sub = 0, x = x, y = y, w = w, h = h, u = w / tw, v = h / th }
		end
	end
	local ok, list = false, nil
	if not base then
		ok, list = pcall(C_MapExplorationInfo.GetExploredMapTextures, ui)
	end
	for _, e in ipairs(ok and type(list) == "table" and list or {}) do
		local wide, tall = math.ceil(e.textureWidth / tw), math.ceil(e.textureHeight / th)
		for i = 1, e.isShownByMouseOver and 0 or wide * tall do
			local c, r = (i - 1) % wide, math.floor((i - 1) / wide)
			local w, h = math.min(tw, e.textureWidth - c * tw), math.min(th, e.textureHeight - r * th)
			out[#out + 1] = { file = e.fileDataIDs[i], sub = e.isDrawOnTopLayer and 2 or 1, x = e.offsetX + c * tw,
				y = e.offsetY + r * th, w = w, h = h, u = w / (c + 1 < wide and tw or fileSize(w)),
				v = h / (r + 1 < tall and th or fileSize(h)) }
		end
	end
	return out, info.layerWidth, info.layerHeight
end

function ns.MapFiles(ui, base)
	if base then
		return mapFiles(ui, base)
	end
	local k = ui and kept[ui]
	if not k then
		k = { mapFiles(ui) }
		if not k[1] then
			return nil
		end
		kept[ui] = k
	end
	return unpack(k)
end

----------------------------------------
-- Drawing it
----------------------------------------
-- Tile i of a host's pool: file f, a pixel of the map kx x ky; grey: its brightness, grey (nil: as it is).
local function tile(pool, i, host, f, kx, ky, grey)
	local t = pool[i] or host:CreateTexture(nil, "BORDER", nil, f.sub)
	pool[i] = t
	if t.sub ~= f.sub then -- another map's tile may have lain over or under it
		t.sub = f.sub
		t:SetDrawLayer("BORDER", f.sub)
	end
	t:SetTexture(f.file)
	t:SetTexCoord(0, f.u, 0, f.v)
	t:SetDesaturated(grey ~= nil)
	t:SetVertexColor(grey or 1, grey or 1, grey or 1)
	t:ClearAllPoints()
	t:SetPoint("TOPLEFT", host, "TOPLEFT", f.x * kx, -f.y * ky)
	t:SetSize(f.w * kx, f.h * ky)
	t:Show()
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
	local files, mw, mh = ns.MapFiles(ui, grey ~= nil)
	if not files then
		return false
	end
	local n = { 0, 0 }
	for _, f in ipairs(files) do
		local p = f.sub == 0 and 1 or 2
		n[p] = n[p] + 1
		tile(p == 1 and host.tiles or host.explored, n[p], host, f, w / mw, h / mh, grey)
	end
	return true
end
