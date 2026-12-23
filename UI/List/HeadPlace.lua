-- Clean Quest Log: what a heading's picture is of (round 46, 23 Dec 2026, docs/decisions/zone-headings.md): its zone's map,
-- or a dungeon's or raid's own painting and which of the two it is. A heading with neither (a class, a profession): nil.
-- Drawn by HeadMap.lua; the pictures, by area: L.headPlace (Core/Layout/Textures.lua).
local _, ns = ...
local L = ns.Layout
local Logic = ns.Logic
local U = ns.U
local K = ns.ListKit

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

-- Its kind's icon in the quests' column of chain icons ("You are here" before it: K.FillHere, HereArt.lua), or none. `mine`: in
-- your zone's card, whose headings' middle is a little higher (L.here.up).
local ICON = { "DungeonMark", "RaidMark", "PvPBadge" }
function K.MarkPlace(row, k, mine)
	local t, I, Q = row.placeIcon, L.headPlace.icon, L.quest
	if k and not t then
		t = row:CreateTexture(nil, "ARTWORK")
		row.placeIcon = t
	end
	if t then
		if k and (t.k ~= k or t.scale ~= L.k or t.mine ~= mine) then
			t.k, t.scale, t.mine = k, L.k, mine
			ns.SetIcon(t, ICON[k])
			t:SetSize(U(I.size[k]), U(I.size[k]))
			t:SetPoint("CENTER", row, "RIGHT", -U(Q.padR + Q.box.w + Q.box.gap + Q.chain / 2), mine and U(L.here.up) or 0)
		end
		if t.up ~= (k ~= nil) then
			t.up = k ~= nil
			t:SetShown(t.up)
		end
	end
end

-- A heading for a settings picture: `zone`'s with n quests, as with `look` ("map", "paper", "line") picked, on a list `less`
-- (0 or under) narrower; placed by its owner.
function ns.HeadingPicture(on, look, zone, n, less)
	local row = K.MakeRow(on)
	row.heads = look
	row:EnableMouse(false)
	local p, M = ns.HeadPlace(zone), L.headMap
	local at = p and p.ui and L.headSpots[p.ui] -- the map cut at its left, so its place is in sight
	K.FillRow(row, { kind = "zone", zone = zone, open = true, count = n, w = L.ls.w + less,
		place = at and { ui = p.ui, at = { at[1] - less * M.px / M.w, at[2], nil, at[3] } } }, L.row.wScroll + less)
	return row
end
