-- Clean Quest Log: a zone's heading as a slice of that zone's own map (Settings > Textures > Zone headings, "Zone map"; the
-- textures round, 23 Dec 2026, docs/decisions/panel-texture.md): what you have explored on it, darker, coming in from the
-- panel after the name, a shade under the count, a thin line over and under it, in the place of the thin line from the name.
-- A dungeon has no map: its entrance's zone's (Questie). A heading with none (a class, a profession): the thin line.
-- Under the row's lights (RowArt.lua). Rules: HeadRules.lua; sizes: L.headMap.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local Logic = ns.Logic
local U = ns.U
local K = ns.ListKit

local WHITE = "Interface\\Buttons\\WHITE8X8"
local WORLD = 947 -- Azeroth's map: every zone's lies under it (C_Map.GetFallbackWorldMapID says so too, where there is one)
local BASE, DARK, LINE = -8, -5, -4 -- sublevels: the map's files from BASE up (a file's own `sub` over it)
local INK = { 6 / 255, 5 / 255, 4 / 255 }

----------------------------------------
-- A heading's map
----------------------------------------
-- Every zone's map by its name in the client, asked for once.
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

-- A heading's map and where its slice was picked to start (L.headMap.at), or nil: the zone of that name, else (a dungeon) the
-- one its quests' own zone shows on.
local places, none = {}, {}
local function place(zone)
	local p, ready = places[zone], ns.Questie.Ready()
	if p == nil and (ready or none[zone] ~= ns.M) then
		local ui, area = zoneMaps()[zone], nil
		if not ui then
			for _, q in ipairs(ns.M and ns.M.byZone[zone] or {}) do
				area = ns.QuestZone(q)
				if area then
					ui = ns.ZoneMap(area)
					break
				end
			end
		end
		p = ui and { ui = ui, at = L.headMap.at[area] or L.headMap.at[ui] } or false
		if p or ready then
			places[zone] = p
		else -- none yet: asked again once Questie's data is in, or as the log changes
			none[zone] = ns.M
		end
	end
	return p or nil
end

-- Whether a zone's heading has a map to show (the settings' picture of them).
function ns.HasHeadMap(zone)
	local p = place(zone)
	return p ~= nil and ns.MapArt(p.ui) ~= nil
end

----------------------------------------
-- A slice's pieces
----------------------------------------
-- What of the zone's map a heading w units wide shows, kept until more of a map is explored.
local cuts = {}
ns.On("MAP_EXPLORATION_UPDATED", function()
	cuts = {}
	if ns.frame and ns.frame:IsShown() then
		ns.RenderList()
	end
end)

local function slice(zone, w)
	local p = place(zone)
	if not p then
		return nil
	end
	local key = p.ui .. ":" .. w
	local cut = cuts[key]
	if cut == nil then
		local M = L.headMap
		local files, mw, mh = ns.MapFiles(p.ui)
		cut = false
		if files then
			local k = M.w / mw -- units a pixel of the map
			local bw, bh = w / k, (L.zone.h + 2 * M.over) / k
			local at = p.at and { p.at[1] * mw / M.px, p.at[2] * mw / M.px }
			local x, y = Logic.SliceAt(mw, mh, bw, bh, at)
			cut = { k = k, pieces = Logic.CutMap(files, x, y, bw, bh) }
		end
		cuts[key] = cut
	end
	return cut or nil
end

----------------------------------------
-- Drawing it on a row
----------------------------------------
-- The row's next texture: `file` at sublevel sub, x from the slice's left, y from its top, w x h.
local function piece(m, file, sub, x, y, w, h)
	m.n = m.n + 1
	local t = m.pool[m.n]
	if not t then
		t = m.row:CreateTexture(nil, "BACKGROUND", nil, sub)
		m.pool[m.n] = t
	end
	t:SetDrawLayer("BACKGROUND", sub)
	t:SetTexture(file)
	t:SetTexCoord(0, 1, 0, 1)
	t:SetSize(U(w), U(h))
	t:SetPoint("TOPLEFT", m.row, "TOPLEFT", U(m.x + x), U(L.headMap.over - y))
	t:Show()
	return t
end

local function across(t, c, dim, a0, a1)
	ns.Gradient(t, "HORIZONTAL", c[1] * dim, c[2] * dim, c[3] * dim, a0, c[1] * dim, c[2] * dim, c[3] * dim, a1)
end

-- The map's own light: `dim`, brighter under the pointer.
local function tint(m)
	for _, p in ipairs(m.maps) do
		across(p[1], C.white, m.dim * (m.hot and C.lightBright or 1), p[2], p[3])
	end
end

local function stopsOf(shares, w, half)
	return { { shares[1] * w, 0 }, { shares[2] * w, half }, { shares[3] * w, 1 } }
end

local function drawMap(m, cut, w, mine, k)
	local M = L.headMap
	local stops = stopsOf(mine and M.mine or M.shares, w, M.half)
	m.maps, m.dim = {}, mine and M.mineDim or M.dim
	for _, p in ipairs(cut.pieces) do
		local x, pw, s = p.x * cut.k, p.w * cut.k, (p.u1 - p.u0) / (p.w * cut.k)
		for _, part in ipairs(Logic.FadeParts(stops, x, x + pw)) do
			local t = piece(m, p.file, BASE + p.sub, part[1], p.y * cut.k, part[2] - part[1], p.h * cut.k)
			t:SetTexCoord(p.u0 + (part[1] - x) * s, p.u0 + (part[2] - x) * s, p.v0, p.v1)
			m.maps[#m.maps + 1] = { t, part[3] * k, part[4] * k }
		end
	end
	tint(m)
end

-- The shade under the count and the two thin lines, none where the map fills your card to its own (r.cap, r.foot).
local function drawTrim(m, w, mine, k)
	local M, h = L.headMap, L.zone.h + 2 * L.headMap.over
	local D, stops = mine and M.mineDark or M.dark, {}
	for i = #D, 1, -1 do
		stops[#stops + 1] = { w - D[i][1], D[i][2] }
	end
	for _, part in ipairs(Logic.FadeParts(stops, stops[1][1], w)) do
		across(piece(m, WHITE, DARK, part[1], 0, part[2] - part[1], h), INK, 1, part[3] * k, part[4] * k)
	end
	local N = M.line
	local thick = K.pixel and math.max(1, math.floor(N.h / K.pixel + 0.5)) * K.pixel or N.h -- whole screen pixels (K.FitRule)
	for _, part in ipairs(Logic.FadeParts({ { N.from * w, 0 }, { N.to * w, N.a } }, N.from * w, w)) do
		for _, y in ipairs({ m.r.cap and -1 or 0, m.r.foot and -1 or h - thick }) do
			if y >= 0 then
				across(piece(m, WHITE, LINE, part[1], y, part[2] - part[1], thick), C.zoneRule, 1, part[3] * k, part[4] * k)
			end
		end
	end
end

-- Your card's round corners at the map's right end, cut out of every piece: a mask over each, its edge carried on over
-- the rest of the map (CLAMP); a corner that isn't the card's: a white one, which cuts nothing.
local CORNERS = { cap = "CardCornerTop", foot = "CardCornerFoot" }
local function cutCorners(m, w)
	local row, r, M = m.row, m.r, L.headMap
	if not (m.cuts or r.cap or r.foot) or not row.CreateMaskTexture then
		return
	end
	m.cuts = m.cuts or { cap = row:CreateMaskTexture(), foot = row:CreateMaskTexture() }
	for at, c in pairs(m.cuts) do
		c:SetTexture(r[at] and ns.MEDIA .. CORNERS[at] or WHITE, "CLAMP", "CLAMP")
		c:SetSize(U(M.corner), U(M.corner))
		c:SetPoint("TOPLEFT", row, "TOPLEFT", U(m.x + w - M.corner),
			U(M.over - (at == "foot" and L.zone.h + 2 * M.over - M.corner or 0)))
	end
	for _, t in ipairs(m.pool) do
		if not t.cornered then
			t.cornered = true
			t:AddMaskTexture(m.cuts.cap)
			t:AddMaskTexture(m.cuts.foot)
		end
	end
end

-- Every row that ever had a map.
local mapped = {}

-- Row `row` with r's map behind it, or (r nil, or none for it) without: then its thin line. As it already is: nothing.
function K.FillMap(row, r)
	local m, cut, w, mine = row.map, nil, nil, r and r.here and true or false
	if r and (row.heads or ns.Tex("heads", "look")) == "map" then -- row.heads: a settings picture's own
		-- to the list's sides; your zone's to its card's
		w = mine and L.list.w - 2 * L.here.card.pad or L.ls.w
		cut = slice(r.zone, w)
	end
	if not cut then
		if m and m.cut then
			m.cut = nil
			for _, t in ipairs(m.pool) do
				t:Hide()
			end
		end
		row.rule:SetShown(r ~= nil)
		return
	end
	local strong = ns.Tex("heads", "strong")
	row.rule:Hide()
	if m and m.cut == cut and m.mine == mine and m.strong == strong and m.k == L.k and m.r.cap == r.cap and m.r.foot == r.foot then
		return
	end
	if not m then
		m = { row = row, pool = {} }
		row.map = m
		mapped[#mapped + 1] = m
	end
	m.cut, m.mine, m.strong, m.k, m.n, m.r = cut, mine, strong, L.k, 0, r
	m.x = mine and L.here.card.pad - (L.ls.x - L.list.x) or 0
	drawMap(m, cut, w, mine, strong / 100)
	drawTrim(m, w, mine, strong / 100)
	cutCorners(m, w)
	for i = m.n + 1, #m.pool do
		m.pool[i]:Hide()
	end
end

-- The map brighter under the pointer (RowInput.lua).
function K.LightMap(row, hot)
	local m = row.map
	if m and (m.hot or false) ~= hot then
		m.hot = hot
		if m.cut then
			tint(m)
		end
	end
end

-- Another strength picked (Settings/Textures.lua), or another look's gold: the headings shown, again.
function ns.RenderHeadMaps()
	for _, m in ipairs(mapped) do
		if m.cut then
			m.cut = nil
			K.FillMap(m.row, m.r)
		end
	end
end
ns.Paint(ns.RenderHeadMaps)

-- A heading for a settings picture: `zone`'s with n quests, as with `look` ("map", "line") picked; placed by its owner.
function ns.HeadingPicture(on, look, zone, n)
	local row = K.MakeRow(on)
	row.heads = look
	row:EnableMouse(false)
	K.FillRow(row, { kind = "zone", zone = zone, open = true, count = n }, L.row.wScroll)
	return row
end
