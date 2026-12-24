-- Clean Quest Log: what a heading's picture is of (round 46, 23 Dec 2026, docs/decisions/zone-headings.md): its zone's map,
-- or a dungeon's or raid's own painting and which of the two it is. A heading with neither (a class, a profession): nil.
-- Drawn by HeadMap.lua, its kind's mark by HeadMark.lua; the pictures, by area: L.headPlace (Core/Layout/Textures.lua). And the headings with no picture at all,
-- "Carved stone" (round 70, 24 Dec 2026).
local _, ns = ...
local L, C = ns.Layout, ns.C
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

----------------------------------------
-- Carved stone
----------------------------------------
-- What of the list's ground a carved heading's colour comes from, as one number: another, and it is drawn again (K.FillMap).
function K.ListGround()
	return ns.Tex("list", "dark") + (ns.Tex("list", "look") == "smooth" and 1000 or 0)
end

-- The list's own ground under m's heading as the eye adds it up: its stone as dark as picked, on your card the card's.
local function stone(m)
	local light, T = Logic.ListLight(ns.Tex("list", "dark")), L.tex.tile.coll
	local c, k = C.surfMid, light
	if ns.Tex("list", "look") ~= "smooth" then
		c, k = Logic[m.mine and "CardTint" or "TileTint"](T, ns.SurfaceArt.Tones(), light), T.mean
	end
	return { c[1] * k, c[2] * k, c[3] * k }
end

-- How far along the stone's marks a zone's piece of them starts, and in which row: always the same for one.
local function spot(zone)
	local function pick(s, of)
		local n = 7
		for i = 1, #s do
			n = (n * 31 + s:byte(i)) % 100003
		end
		return n % of / of
	end
	return pick(zone, 400), pick(zone .. "v", 6)
end

-- m's heading (K.FillMap), w wide: solid (Logic.CarvedGround), so nothing of the list's texture or picture shows through it; on your card its
-- corners round where the card's are, in the art the card's own are. On it the stone's marks and a soft shade, a thin line over and under
-- it (a dungeon's, a raid's or a battleground's in its kind's colour). At its foot a groove in the list's stone, edge to edge, but none where
-- it ends your card (r.foot); under another zone's quests (r.below) the same dark line over it, as a folded heading's groove is.
local WHITE, BLACK, ROUND = "Interface\\Buttons\\WHITE8X8", { 0, 0, 0 }, 0.25 -- the art's corner, of its side (UI/Frame/Round.lua)
function K.DrawCarved(m, w)
	local V, A, h, r, min = L.headCarve, ns.HeadArt, m.h, m.mine and L.here.card.round or 0, math.min
	local k, groove, lip = m.strong / ns.NUMS.texHeadsStrong.default, K.Whole(V.groove), K.Whole(V.lip)
	local top, foot = m.mine and m.r.cap and r or 0, m.r.foot and r or 0
	local deep, soft = m.r.foot and h or h - groove - lip, min(1, k)
	local left, right = Logic.CarvedGround(V, stone(m), L.headPlace.tint[m.kind], m.cut.carved == 2, m.mine, soft)
	m.maps, m.lines, m.dim = {}, {}, 1 -- nothing that lights itself (K.LightMap)
	local function put(file, x, y, pw, ph, v0, v1, u, v) -- v0 to v1 of the way from its left's colour to its right's
		local t = A.piece(m, file, -8, x, y, pw, ph, u, u and u + ROUND, v, v and v + ROUND)
		local a, b = Logic.Between(left, right, v0), Logic.Between(left, right, v1)
		t.lit = nil -- (A.across keeps it)
		ns.Gradient(t, "HORIZONTAL", a[1], a[2], a[3], 1, b[1], b[2], b[3], 1)
	end
	local stops = { { V.from * w, 1 }, { V.to * w, 2 } } -- (a part of 0 would be left out)
	local function strip(x0, x1, y, ph)
		for _, p in ipairs(Logic.FadeParts(stops, x0, x1)) do
			put(WHITE, p[1], y, p[2] - p[1], ph, p[3] - 1, p[4] - 1)
		end
	end
	strip(0, w, top, deep - top - foot)
	for _, at in ipairs({ { top, 0, 0 }, { foot, deep - foot, 1 - ROUND } }) do
		if at[1] > 0 then -- its corners, and what is between them
			put(ns.MEDIA .. "BadgePill", 0, at[2], r, r, 0, 0, 0, at[3])
			strip(r, w - r, at[2], r)
			put(ns.MEDIA .. "BadgePill", w - r, at[2], r, r, 1, 1, 1 - ROUND, at[3])
		end
	end
	local S, u, v = V.marks, spot(m.r.zone or "")
	u, v = min(u * S.over, S.w - w), min(v * S.rows * S.row, S.h - h)
	local t, f, in1, in2 = top / 3, foot / 3, r * 0.5, r * 0.17 -- round its corners in two steps, in1 in, then in2
	for _, p in ipairs({ { 0, 2 * t, deep - 2 * (t + f) }, { in1, 0, t }, { in2, t, t }, { in2, deep - 2 * f, f }, { in1, deep - f, f } }) do
		local x, y, pw, ph = p[1], p[2], w - 2 * p[1], p[3]
		if ph > 0 then
			A.across(A.piece(m, ns.MEDIA .. "HeadStone", -6, x, y, pw, ph, (u + x) / S.w, (u + x + pw) / S.w, (v + y) / S.h, (v + y + ph) / S.h),
				C.boxLip, 1, S.a * soft, S.a * soft)
			A.across(A.piece(m, ns.MEDIA .. "CornerShade", -5, x, y, pw, ph, x / w, (x + pw) / w, y / deep, (y + ph) / deep),
				BLACK, 1, V.shade * soft, V.shade * soft)
		end
	end
	local a, thick, dark = min(1, V.line.a[m.cut.carved] * k), K.Whole(L.headMap.line.h), min(1, V.dark * k)
	for _, p in ipairs(Logic.FadeParts({ { 0, V.line.low * a }, { V.line.to * w, a } }, 0, w)) do
		for _, y in ipairs({ m.mine and -1 or 0, m.r.foot and -1 or deep - thick }) do
			if y >= 0 then
				A.across(A.piece(m, WHITE, -3, p[1], y, p[2] - p[1], thick), L.headPlace.line[m.kind] or C.zoneRule, 1, p[3], p[4])
			end
		end
	end
	if not m.r.foot then
		A.across(A.piece(m, WHITE, -4, 0, h - lip - groove, w, groove), BLACK, 1, dark, dark)
		A.across(A.piece(m, WHITE, -4, 0, h - lip, w, lip), C.boxLip, 1, V.light * k, V.light * k)
	end
	if m.r.below then
		A.across(A.piece(m, WHITE, -4, 0, -groove, w, groove), BLACK, 1, dark, dark)
	end
end

-- Row's count, lighter on a carved heading's ground (`carved`: 1 folded, 2 open); any other's as it is.
function K.InkCount(row, carved)
	local k = carved and L.headCarve.count[carved] or 1
	local c = carved and C.zone or C.count
	row.count:SetTextColor(c[1] * k, c[2] * k, c[3] * k, 1)
end

-- The settings picture of them (UI/Options/ListTiles.lua), on frame `on`, w x h: a zone's heading in its middle, the ones `step` over and
-- under it for their grooves, that under it a dungeon's. No rows: drawn right on it, over its ground.
function ns.CarvedPicture(on, w, h, step)
	on.carved = on.carved or {}
	for i = 1, 3 do
		local m = on.carved[i] or { row = on, pool = {}, r = {}, x = 0, lift = 6, cut = { carved = 2 }, kind = i == 3 and 1 or nil }
		on.carved[i] = m
		m.n, m.h, m.strong = 0, L.zone.base + 2 * L.headMap.over, ns.Tex("heads", "strong")
		m.top = (m.h - h) / 2 - (i - 2) * step
		K.DrawCarved(m, w)
	end
end

-- A heading for a settings picture: `zone`'s, as with `look` (Logic.TEX_HEADS) picked, without
-- its words; `row`: the one made before, for another zone. Placed by its owner.
function ns.HeadingPicture(on, look, zone, row)
	if not row then
		row = K.MakeRow(on)
		row.heads = look
		row:EnableMouse(false)
	end
	K.FillRow(row, { kind = "zone", zone = zone, open = true, h = L.zone.base }, L.ls.w)
	for _, part in ipairs({ row.name, row.fold, row.foldShade }) do
		part:Hide()
	end
	return row
end
