-- Clean Quest Log: what a heading's picture is of (round 46, 23 Dec 2026, docs/decisions/panel-texture.md): its zone's map,
-- or a dungeon's or raid's own painting and which of the two it is. A heading with neither (a class, a profession): nil.
-- Drawn by HeadMap.lua; the pictures, by area: L.headPlace (Core/Layout/Textures.lua).
local _, ns = ...
local L = ns.Layout
local Logic = ns.Logic

local WORLD = 947 -- Azeroth's map: every zone's lies under it (C_Map.GetFallbackWorldMapID says so too, where there is one)

----------------------------------------
-- By name, in the client's language
----------------------------------------
-- Every zone's map by its name, asked for once.
local byName
local function zoneMaps()
	local get = C_Map and C_Map.GetMapChildrenInfo
	if byName or not get then
		return byName or {}
	end
	local world = C_Map.GetFallbackWorldMapID and C_Map.GetFallbackWorldMapID() or WORLD
	local ok, list = pcall(get, world, 3, true) -- 3: Enum.UIMapType.Zone, all the way down
	if not (ok and type(list) == "table") then
		return {}
	end
	byName = {}
	for _, m in ipairs(list) do
		if m.name and not byName[m.name] then
			byName[m.name] = m.mapID
		end
	end
	return byName
end

-- Every listed dungeon's and raid's area by its name, likewise.
local areas
local function placeAreas()
	local get = C_Map and C_Map.GetAreaInfo
	if areas or not get then
		return areas or {}
	end
	areas = {}
	for area in pairs(L.headPlace.at) do
		local ok, name = pcall(get, area)
		if ok and type(name) == "string" then
			areas[name] = area
		end
	end
	return areas
end

----------------------------------------
-- A heading's picture
----------------------------------------
-- The area a heading's quests are filed under (Questie), or nil.
local function filed(zone)
	for _, q in ipairs(ns.M and ns.M.byZone[zone] or {}) do
		local area = ns.QuestZone(q)
		if area then
			return area
		end
	end
	return nil
end

-- What `zone`'s heading shows, or nil: a dungeon or raid { k = 1 a dungeon, 2 a raid, pic = its row of L.headPlace.at };
-- a map { ui, at = where its slice was picked to start (L.headMap.at), or nil }: the zone of that name, else the one its
-- quests' own zone shows on.
local places, none = {}, {}
function ns.HeadPlace(zone)
	local p, ready = places[zone], ns.Questie.Ready()
	if p == nil and (ready or none[zone] ~= ns.M) then
		local ui, P = zoneMaps()[zone], L.headPlace
		local area = placeAreas()[zone] or not ui and filed(zone) or nil
		local pic = area and (P.at[area] or ns.Questie.IsDungeon(area) and P.plain)
		if pic and not pic.none then
			p = { pic = pic }
		else
			ui = ui or area and ns.ZoneMap(area)
			p = ui and { ui = ui, at = L.headMap.at[ui] } or false
		end
		if p or ready then
			places[zone] = p
		else -- none yet: asked again once Questie's data is in, or as the log changes
			none[zone] = ns.M
		end
	end
	if p and p.pic and p.of ~= ns.M then
		p.of, p.k = ns.M, Logic.PlaceKind(p.pic.k, ns.M and ns.M.byZone[zone])
	end
	return p or nil
end

-- A heading's kind: 1 a dungeon, 2 a raid, 3 a battleground, nil any other (the list's sorting: SortRules.lua).
function ns.HeadKind(zone)
	local p = ns.HeadPlace(zone)
	return p and p.k
end

-- Whether a zone's heading has a map or a painting to show (the settings' picture of them).
function ns.HasHeadMap(zone)
	local p = ns.HeadPlace(zone)
	return p ~= nil and (p.pic ~= nil or ns.MapArt(p.ui) ~= nil)
end
