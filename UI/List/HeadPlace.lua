-- Clean Quest Log: what a heading's picture is of (round 46, 23 Dec 2026, docs/decisions/zone-headings.md): its zone's map,
-- or a dungeon's or raid's own painting and which of the two it is. A heading with neither (a class, a profession): nil.
-- Drawn by HeadMap.lua, its kind's mark by HeadMark.lua; the pictures, by area: L.headPlace (Core/Layout/Textures.lua).
local _, ns = ...
local L = ns.Layout
local Logic = ns.Logic
local K = ns.ListKit

----------------------------------------
-- By name, in the client's language
----------------------------------------
-- Every zone's map by its name, asked for once.
local byName
local function zoneMaps()
	if byName then
		return byName
	end
	-- 3: Enum.UIMapType.Zone, all the way down from Azeroth's map
	local ok, list = pcall(C_Map.GetMapChildrenInfo, C_Map.GetFallbackWorldMapID(), 3, true)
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

-- The area of that name among a list's (by area: the dungeons and raids, the towns), or nil; the list's names asked for once.
local names = {}
local function areaIn(list, zone)
	local areas = names[list]
	if not areas then
		areas = {}
		for area in pairs(list) do
			local ok, name = pcall(C_Map.GetAreaInfo, area)
			if ok and type(name) == "string" then
				areas[name] = area
			end
		end
		names[list] = areas
	end
	return areas[zone]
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
-- a map { ui, at = where its slice was picked to start (L.headMap.at), or nil }: the zone of that name, else the one the
-- town of that name is in (Data/Towns.lua: no Questie needed), else what Questie says of its quests, or of its name.
local places, none = {}, {}
function ns.HeadPlace(zone)
	local p = places[zone]
	local ready = p == nil and ns.Questie.Ready()
	if p == nil and (ready or none[zone] ~= ns.M) then
		local ui, P = zoneMaps()[zone], L.headPlace
		local area = areaIn(P.at, zone)
		if not (area or ui) then
			local town = areaIn(ns.TOWNS, zone)
			if town then
				ui = ns.TOWNS[town]
			else
				area = filed(zone) or ns.Questie.AreaNamed(zone)
			end
		end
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
