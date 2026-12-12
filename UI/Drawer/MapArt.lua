-- Clean Quest Log: the zone map's game art (build 3): the map's art-layer tiles and the player's explored overlays,
-- drawn as Blizzard's world map draws them (Blizzard_MapCanvasDetailLayer, MapExplorationDataProvider; WoW Forever's
-- C_Map.GetMapArtLayers / GetMapArtLayerTextures and C_MapExplorationInfo.GetExploredMapTextures) scaled to the map's
-- canvas; the continent a map lies on (the zone chips); the player's arrow. Extends ns.DrawerKit (UI/Drawer/MapView.lua).
local _, ns = ...
local L = ns.Layout
local F = ns.F
local Logic = ns.Logic
local K = ns.DrawerKit -- created in UI/Drawer/DrawerFrame.lua

local U = ns.U
local ceil = math.ceil

------------------------------------------------------------------------------------------------------------------------
-- The game's map art: the art layer's tiles and the explored overlays (Blizzard_MapCanvasDetailLayer and
-- MapExplorationDataProvider, scaled to the canvas)
------------------------------------------------------------------------------------------------------------------------
local function artLayer(ui)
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

-- True when map ui has an art layer to draw.
function K.HasArt(ui)
	return artLayer(ui) ~= nil
end

local function tile(n)
	return K.Pooled(F.mapTiles, n, function()
		return F.mapCanvas:CreateTexture(nil, "BACKGROUND", nil, 1)
	end)
end

-- Draws map `ui` over a canvas iw x ih units; returns true when it has art.
function K.DrawArt(ui, iw, ih)
	local info, tex = artLayer(ui)
	local n = 0
	if info then
		local sx, sy = iw / info.layerWidth, ih / info.layerHeight
		local tw, th = info.tileWidth, info.tileHeight
		local cols, rows = ceil(info.layerWidth / tw), ceil(info.layerHeight / th)
		for r = 1, rows do
			for c = 1, cols do
				local id = tex[(r - 1) * cols + c]
				if id then
					n = n + 1
					local t = tile(n)
					t:SetDrawLayer("BACKGROUND", 1)
					t:SetTexture(id)
					t:SetTexCoord(0, 1, 0, 1)
					t:ClearAllPoints()
					t:SetPoint("TOPLEFT", F.mapCanvas, "TOPLEFT", U((c - 1) * tw * sx), -U((r - 1) * th * sy))
					t:SetSize(U(tw * sx), U(th * sy))
					t:Show()
				end
			end
		end
		local get = C_MapExplorationInfo and C_MapExplorationInfo.GetExploredMapTextures
		local ok, ex = false, nil
		if get then
			ok, ex = pcall(get, ui)
		end
		for _, e in ipairs(ok and type(ex) == "table" and ex or {}) do
			if not e.isShownByMouseOver and type(e.fileDataIDs) == "table" then
				local wide, tall = ceil(e.textureWidth / tw), ceil(e.textureHeight / th)
				for j = 1, tall do
					local ph, fh = th, th
					if j == tall then
						ph = e.textureHeight % th
						ph = ph == 0 and th or ph
						fh = 16
						while fh < ph do
							fh = fh * 2
						end
					end
					for k = 1, wide do
						local pw, fw = tw, tw
						if k == wide then
							pw = e.textureWidth % tw
							pw = pw == 0 and tw or pw
							fw = 16
							while fw < pw do
								fw = fw * 2
							end
						end
						local id = e.fileDataIDs[(j - 1) * wide + k]
						if id then
							n = n + 1
							local t = tile(n)
							t:SetDrawLayer("BACKGROUND", e.isDrawOnTopLayer and 3 or 2)
							t:SetTexture(id)
							t:SetTexCoord(0, pw / fw, 0, ph / fh)
							t:ClearAllPoints()
							t:SetPoint("TOPLEFT", F.mapCanvas, "TOPLEFT", U((e.offsetX + tw * (k - 1)) * sx),
								-U((e.offsetY + th * (j - 1)) * sy))
							t:SetSize(U(pw * sx), U(ph * sy))
							t:Show()
						end
					end
				end
			end
		end
	end
	K.HideFrom(F.mapTiles, n + 1)
	return info ~= nil
end


------------------------------------------------------------------------------------------------------------------------
-- Where the player and a map are
------------------------------------------------------------------------------------------------------------------------
function K.Continent(ui)
	if not (ui and C_Map and C_Map.GetMapInfo) then
		return nil
	end
	for _ = 1, 8 do
		local ok, info = pcall(C_Map.GetMapInfo, ui)
		if not (ok and type(info) == "table") then
			return nil
		end
		if info.mapType == 2 then
			return info
		end
		ui = info.parentMapID
		if not ui or ui == 0 then
			return nil
		end
	end
	return nil
end

function K.PlayerContinent()
	local best = C_Map and C_Map.GetBestMapForUnit
	if not best then
		return nil
	end
	local ok, ui = pcall(best, "player")
	return ok and K.Continent(ui) or nil
end


-- The player's arrow, when they stand on the map shown (every L.map.tick s while the map is shown).
function ns.PlaceMe()
	local me, v, ui = F.mapMe, F.mapView, F.mapUi
	local x, y
	if v and ui and C_Map and C_Map.GetPlayerMapPosition then
		local ok, pos = pcall(C_Map.GetPlayerMapPosition, ui, "player")
		if ok and pos and pos.GetXY then
			x, y = pos:GetXY()
		end
	end
	if not (x and y and x > 0 and y > 0 and x < 1 and y < 1) then
		me:Hide()
		return
	end
	local px, py = Logic.MapPoint(v, x * 100, y * 100)
	if px < 0 or py < 0 or px > v.w or py > v.h then
		me:Hide()
		return
	end
	me:ClearAllPoints()
	me:SetPoint("CENTER", F.mapPins, "TOPLEFT", U(px), -U(py))
	local face = rawget(_G, "GetPlayerFacing")
	local ok, a = false, nil
	if type(face) == "function" then
		ok, a = pcall(face)
	end
	me:SetRotation(ok and type(a) == "number" and a or 0)
	me:Show()
end

