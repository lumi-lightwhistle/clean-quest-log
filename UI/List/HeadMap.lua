-- Clean Quest Log: a zone's heading as a slice of that zone's own map (Settings > Quest list; docs/decisions/zone-headings.md): what you
-- have explored on it, darker, coming in from the heading's left end, a shade under the count, a thin line over and under it. A
-- dungeon's, a raid's or a battleground's: its own painting, its kind's colour over its right side and in its lines, and its kind's mark
-- (HeadMark.lua). In the list all are about as bright; "Old map": little colour until pointed at. On your zone's card a line under it
-- alone, no map brighter than another, a dungeon's big painting; map and painting carry on down behind the quests, drawn in brown
-- (HereMap.lua). A heading with neither (a class, a profession): the thin line. Under the row's lights (RowArt.lua). What each shows,
-- and "Carved stone": HeadPlace.lua; "Simple", with none: Simple.lua; rules: HeadRules.lua; sizes: L.headMap, L.headPlace.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local Logic = ns.Logic
local U = ns.U
local K = ns.ListKit
local max, min = math.max, math.min

local WHITE = "Interface\\Buttons\\WHITE8X8"
local BASE, DARK, LINE = -8, -5, -4 -- sublevels: the map's files from BASE up (a file's own `sub` over it)
local INK = { 6 / 255, 5 / 255, 4 / 255 }

----------------------------------------
-- A slice's pieces
----------------------------------------
-- What of map p (ns.HeadPlace) heading r, w units wide, shows, kept until more of it is explored: in the list its named place
-- (L.headSpots). On your zone's card, open or folded, p.at from higher up: its tag hides what that was picked for, which lies
-- under it, on the map's way down (HereMap.lua). A group's in the sort panel, a settings picture's (r.place): p.at as it is.
local function high(r)
	return (r.h or L.zone.h) + 2 * L.headMap.over
end

local cuts = {}
ns.On("MAP_EXPLORATION_UPDATED", function()
	cuts = {}
	ns.Redraw({ list = true })
end)

local function slice(p, w, r)
	local M, spot = L.headMap, not (r.here or r.place) and L.headSpots[p.ui] or nil
	-- higher or lower than it comes: as much more or less at its top and its foot
	local at, h = spot or p.at, high(r)
	local up = (r.here and M.mineUp or 0) + (h - L.zone.base - 2 * M.over) / 2 * M.px / M.w
	local key = table.concat({ p.ui, w, h, up, spot and 1 or 0 }, ":")
	local cut = cuts[key]
	if cut == nil then
		local files, mw, mh = ns.MapFiles(p.ui)
		cut = false
		if files then
			local k, px = M.w / mw, mw / M.px -- units a pixel of the map; its pixels one of the page's
			local bw, bh = w / k, h / k
			local x, y = Logic.SliceAt(mw, mh, bw, bh, at and { at[1] * px, (at[2] - up) * px }, not r.here)
			cut = { k = k, pieces = Logic.CutMap(files, x, y, bw, bh), files = files, x = x, y = y, w = bw, h = bh, mh = mh,
				dim = spot and spot[3] or at and at[4] or M.dim, to = spot and spot.to,
				from = spot and spot.from or x < 0 and (M.torn * px - x) / bw or nil } -- past the map's torn edge
			cut.once = spot and not Logic.Explored(cut.pieces)
		end
		cuts[key] = cut
	end
	return cut or nil
end

----------------------------------------
-- Drawing it on a row
----------------------------------------
local function up(t, on)
	if t.up ~= on then
		t.up = on
		t:SetShown(on)
	end
end

-- Texture t with `grey` of its colour gone.
local function greyed(t, grey)
	if t.grey ~= grey then
		t.grey = grey
		t:SetDesaturation(grey)
	end
end

-- The row's next texture: `file` at sublevel sub, x from the slice's left, y from its top, w x h, cut to u0 to u1 across
-- and v0 to v1 down (left out: whole); `wrap`: it repeats; grey: how much of its colour is gone; add: it lights what is
-- under it. Only what differs from the texture's last use is set: a search draws the headings at every letter. m: a row's, or
-- a card's (HereMap.lua): the slice's top `m.top` over the row's, its sublevels `m.lift` up.
local function piece(m, file, sub, x, y, w, h, u0, u1, v0, v1, wrap, grey, add)
	m.n, sub = m.n + 1, sub + (m.lift or 0)
	local t = m.pool[m.n]
	if not t then
		t = m.row:CreateTexture(nil, "BACKGROUND", nil, sub)
		m.pool[m.n], t.sub, t.grey, t.add, t.at = t, sub, 0, false, {}
	end
	add = add or false
	if t.add ~= add then
		t.add = add
		t:SetBlendMode(add and "ADD" or "BLEND")
	end
	if t.sub ~= sub then
		t.sub = sub
		t:SetDrawLayer("BACKGROUND", sub)
	end
	if t.file ~= file or t.wrap ~= wrap then
		t.file, t.wrap = file, wrap
		t:SetTexture(file, wrap, wrap)
	end
	u0, u1, v0, v1 = u0 or 0, u1 or 1, v0 or 0, v1 or 1
	if t.u0 ~= u0 or t.u1 ~= u1 or t.v0 ~= v0 or t.v1 ~= v1 then
		t.u0, t.u1, t.v0, t.v1 = u0, u1, v0, v1
		t:SetTexCoord(u0, u1, v0, v1)
	end
	greyed(t, grey or 0)
	local at = t.at
	x, y, w, h = U(m.x + x), U((m.top or L.headMap.over) - y), U(w), U(h)
	if at.w ~= w or at.h ~= h then
		at.w, at.h = w, h
		t:SetSize(w, h)
	end
	if at.x ~= x or at.y ~= y then
		at.x, at.y = x, y
		t:SetPoint("TOPLEFT", m.row, "TOPLEFT", x, y)
	end
	up(t, true)
	return t
end

-- t in colour c, `dim` bright, a0 strong at its left to a1 at its right; past: only what of that light is over whole (the
-- texture lies on itself, adding it).
local function across(t, c, dim, a0, a1, past)
	local less = past and 1 or 0
	local r, g, b = min(1, c[1] * dim - less), min(1, c[2] * dim - less), min(1, c[3] * dim - less)
	if past then
		r, g, b = max(0, r), max(0, g), max(0, b)
	end
	local o = t.lit or {}
	if o[1] ~= r or o[2] ~= g or o[3] ~= b or o[4] ~= a0 or o[5] ~= a1 then
		t.lit, o[1], o[2], o[3], o[4], o[5] = o, r, g, b, a0, a1
		ns.Gradient(t, "HORIZONTAL", r, g, b, a0, r, g, b, a1)
	end
end

-- A colour with m.washed of it gone to grey (K.WashMap).
local function washed(m, c)
	local k, r, g, b = m.washed or 0, c[1], c[2], c[3]
	if k == 0 then
		return c
	end
	local grey = (r + g + b) / 3
	return { r + (grey - r) * k, g + (grey - g) * k, b + (grey - b) * k }
end

-- The map's own light: `dim`, brighter under the pointer (more so in the list than on your card); a dungeon's stone and
-- painting each in their own. m.paper: little of its colour, until pointed at. m.hot: how much of the pointer's light, 0 to 1.
local function tint(m)
	local P, v = L.headMap.paper, m.hot or 0
	local dim = m.dim * (1 + ((m.mine or m.low) and C.lightBright - 1 or L.headMap.hot - 1) * v)
	local tone = m.paper and Logic.Between(P.tone, C.white, v) or C.white
	for _, p in ipairs(m.maps) do
		if m.paper then
			greyed(p[1], P.grey * (1 - v))
		end
		across(p[1], washed(m, p[4] or tone), dim, p[2], p[3], p[5])
	end
end

-- The shade under the count and "You are here".
local function shade(m, w, mine, k, h)
	local D, stops = (m.kind and L.headPlace or L.headMap)[mine and "mineDark" or "dark"], {}
	for i = #D, 1, -1 do
		stops[#stops + 1] = { w - D[i][1], D[i][2] }
	end
	for _, part in ipairs(Logic.FadeParts(stops, stops[1][1], w)) do
		across(piece(m, WHITE, DARK, part[1], 0, part[2] - part[1], h), INK, 1, part[3] * k, part[4] * k)
	end
end

-- What your card's picture is drawn in behind the quests: its own brown, `lit` bright (Logic.CardInk).
local function ink(lit)
	local c = Logic.CardInk(ns.SurfaceArt.Tones())
	return { c[1] * lit, c[2] * lit, c[3] * lit }
end

-- `dim` bright; cut.from, cut.to: L.headSpots; m.low: a card's, behind its quests, all of it in that brown (L.headMap.drawn).
local function drawMap(m, cut, w, mine, k, dim)
	local M, D = L.headMap, m.low and L.headMap.drawn
	local stops, rgb = Logic.FadeSpot(mine and M.mine or m.r.place and M.short or M.shares, w, cut, M, k), D and ink(D.lit) or nil
	k = D and k * D.a or k
	m.maps, m.dim = {}, dim
	for _, p in ipairs(cut.pieces) do
		local x, pw, s = p.x * cut.k, p.w * cut.k, (p.u1 - p.u0) / (p.w * cut.k)
		for _, part in ipairs(Logic.FadeParts(stops, x, x + pw)) do
			local t = piece(m, p.file, BASE + p.sub, part[1], p.y * cut.k, part[2] - part[1], p.h * cut.k,
				p.u0 + (part[1] - x) * s, p.u0 + (part[2] - x) * s, p.v0, p.v1, nil, D and 1 or nil)
			m.maps[#m.maps + 1] = { t, part[3] * k, part[4] * k, rgb }
		end
	end
	tint(m)
end

-- The big painting of a dungeon on your card (pic.big), at its right end: what of it lies `from` units under the heading's top,
-- `h` high; m.low: behind the quests, in the card's brown. Brighter than it is: once more, lighting itself.
local function drawBig(m, pic, w, k, from, h)
	local M, B, big, low = L.headMap, L.headPlace.big, pic.big, m.low
	local A, x0 = B.art, w - B.art[3] * B.k
	local come = Logic.FadeUnder(Logic.FadeAcross(M.mine, w), x0, x0 + B.come, w)
	local lit, rgb = low and big.low or big.lit, low and ink(1) or C.white
	local v0 = (A[2] + big.y + from / B.k) / A[6]
	k = low and k * B.low or k
	for pass = 1, lit > 1 and 2 or 1 do
		local light = (pass == 2 and lit - 1 or min(1, lit)) / m.dim
		for _, part in ipairs(Logic.FadeParts(come, x0, w)) do
			local t = piece(m, big.file, BASE + pass - 1, part[1], 0, part[2] - part[1], h, (A[1] + (part[1] - x0) / B.k) / A[5],
				(A[1] + (part[2] - x0) / B.k) / A[5], v0, v0 + h / B.k / A[6], nil, low and 1 or B.grey, pass == 2)
			m.maps[#m.maps + 1] = { t, part[3] * k, part[4] * k, { rgb[1] * light, rgb[2] * light, rgb[3] * light } }
		end
	end
end

-- A dungeon's, a raid's or a battleground's (ns.HeadPlace): its painting; its kind's colour over its right side and on to the
-- heading's end, and (not on your card) from the heading's left end until the painting is in.
local function drawPlace(m, p, w, mine, k)
	local M, P, pic = L.headMap, L.headPlace, p.pic
	local W, A, tile = mine and P.mine or P.win, P.art[pic.art], L.tex.tile
	local h, x1 = high(m.r), w - W.right
	local x0 = x1 - W.w
	m.maps, m.dim = {}, mine and P.mineDim or P.dim * M.bright
	local function strip(file, sub, stops, rgb, u, du, v0, v1, wrap, past)
		for _, part in ipairs(Logic.FadeParts(stops, stops[1][1], stops[#stops][1])) do
			local t = piece(m, file, sub, part[1], 0, part[2] - part[1], h, u + part[1] * du, u + part[2] * du, v0, v1,
				wrap, not wrap and W.grey or nil, past)
			m.maps[#m.maps + 1] = { t, part[3] * k, part[4] * k, rgb, past }
		end
	end
	local tint0 = { { x1 - W.turn, 0 }, { x1, 1 }, { w, 1 } }
	local come = { { x0, 0 }, { x0 + W.come, 1 }, { x1, 1 } }
	if mine or m.r.place then
		come = Logic.FadeUnder(Logic.FadeAcross(mine and M.mine or M.short, w), x0, x0 + W.come, x1)
	else
		tint0 = { { 0, W.left[1] }, { x0, W.left[2] }, { x0 + W.come, 0 }, tint0[1], tint0[2], tint0[3] }
	end
	strip(ns.MEDIA .. tile.sand.file, BASE + 2, tint0, (mine and P.mineTint or P.tint)[p.k], 0,
		1 / tile.size, 0, h / tile.size, "REPEAT")
	if mine and pic.big then
		drawBig(m, pic, w, k, 0, h)
	else
		local a = A[3] / W.w -- the painting's pixels a unit
		local top = A[2] + max(0, min(A[4] - h * a, pic.y * A[4] - h * a / 2))
		local lit = mine and pic.lit or pic.list
		for pass = 1, not mine and lit * m.dim * M.hot > 1 and 2 or 1 do -- brighter than whole, if only under the pointer: on itself
			strip(pic.file or ns.MEDIA .. pic.media, BASE + pass - 1, come, { lit, lit, lit }, (A[1] - x0 * a) / A[5], a / A[5],
				top / A[6], (top + h * a) / A[6], nil, pass == 2 or nil)
		end
	end
	tint(m)
end

-- The two thin lines in its kind's colour, a map's in the look's, on a row now without them too; brighter under the pointer (m.hot; not a
-- group's in the sort panel).
local function tintLines(m)
	local c, H = m.kind and L.headPlace.line[m.kind] or C.zoneRule, L.rowLight.lines
	local v = not (m.r and m.r.place) and m.hot or 0
	local dim, a = 1 + (H.dim - 1) * v, 1 + (H.a - 1) * v
	for _, p in ipairs(m.lines) do
		across(p[1], washed(m, c), dim, min(1, p[2] * a), min(1, p[3] * a))
	end
end

-- The shade under the count and the two thin lines; your zone's: one under it, none where it ends the card (r.foot).
local function drawTrim(m, w, mine, k)
	local h, N = high(m.r), L.headMap[mine and "mineLine" or m.r.place and "shortLine" or "line"]
	local P, high = L.headPlace.line, L.headMap.line.h
	local a, thick = m.kind and (mine and P.mine or P.a) or N.a, ns.Thick(high)
	shade(m, w, mine, k, h)
	m.lines = {}
	for _, part in ipairs(Logic.FadeParts({ { N.from * w, N.low * a }, { N.to * w, a } }, N.from * w, w)) do
		for _, y in ipairs({ mine and -1 or 0, m.r.foot and -1 or h - thick }) do
			if y >= 0 then
				m.lines[#m.lines + 1] = { piece(m, WHITE, LINE, part[1], y, part[2] - part[1], thick), part[3] * k, part[4] * k }
			end
		end
	end
	tintLines(m)
end

-- Your card's round corners at the map's right end, cut out of every piece: a mask over each, its edge carried on over
-- the rest of the map (CLAMP); a corner that isn't the card's, or a carved heading's: a white one, which cuts nothing.
local CORNERS, SQUARE = { cap = "CardCornerTop", foot = "CardCornerFoot" }, {}
local function cutCorners(m, w)
	local row, r, M = m.row, m.cut.carved and SQUARE or m.r, L.headMap
	if not (m.cuts or r.cap or r.foot) or not row.CreateMaskTexture then
		return
	end
	m.cuts = m.cuts or { cap = row:CreateMaskTexture(), foot = row:CreateMaskTexture() }
	for at, c in pairs(m.cuts) do
		c:SetTexture(r[at] and ns.MEDIA .. CORNERS[at] or WHITE, "CLAMP", "CLAMP")
		c:SetSize(U(M.corner), U(M.corner))
		c:SetPoint("TOPLEFT", row, "TOPLEFT", U(m.x + w - M.corner),
			U(M.over - (at == "foot" and high(m.r) - M.corner or 0)))
	end
	for _, t in ipairs(m.pool) do
		if not t.cornered then
			t.cornered = true
			t:AddMaskTexture(m.cuts.cap)
			t:AddMaskTexture(m.cuts.foot)
		end
	end
end

-- Every row that had a map; a carved heading's `cut`: folded, open.
local mapped, SHUT, OPEN = {}, { carved = 1 }, { carved = 2 }

-- Row `row` with r's map or painting behind it, or (r nil, none for it) its thin line. As it is: nothing.
function K.FillMap(row, r)
	local m, p, cut, w, mine = row.map, nil, nil, nil, r and r.here and true or false
	local look = row.heads or ns.Setting("texHeads") -- row.heads: a settings picture's own
	if r and look ~= "line" then
		-- to the list's sides; your zone's to its card's
		w = mine and L.list.w - 2 * L.here.card.pad or r.w or L.ls.w
		p = r.place or ns.HeadPlace(r.zone) -- r.place, r.w: a group's in the sort panel (SortPanel.lua)
		cut = look == "carve" and (r.open and OPEN or SHUT) or p and (p.pic or slice(p, w, r))
	end
	local kind = cut and p and p.k or nil
	if not cut then
		if m and m.cut then
			m.cut = nil
			K.InkCount(row)
			for _, t in ipairs(m.pool) do
				up(t, false)
			end
		end
		row.rule:SetShown(r ~= nil and not row.simple)
		return
	end
	local strong, paper = ns.Setting("texHeadsStrong"), look == "paper" and not kind and not mine
	local on = cut.carved and K.ListGround()
	row.rule:Hide()
	if m and m.cut == cut and m.kind == kind and m.w == w and m.mine == mine and m.strong == strong and m.k == L.k and m.paper == paper
		and m.r.cap == r.cap and m.r.foot == r.foot and m.r.below == r.below and m.h == high(r) and m.on == on
		and m.px == ns.Pixel() and m.worn == C.worn and (not cut.carved or m.r.zone == r.zone) then
		return
	end
	if not m then
		m = { row = row, pool = {} }
		row.map = m
		mapped[#mapped + 1] = m
	end
	m.cut, m.kind, m.w, m.h, m.mine, m.strong, m.k, m.n, m.r = cut, kind, w, high(r), mine, strong, nil, 0, r
	m.paper, m.on, m.px, m.worn = paper, on, ns.Pixel(), C.worn
	m.x = mine and L.here.card.pad - (L.ls.x - L.list.x) or 0
	-- a hair up, off the half pixels
	m.top = cut.carved and L.headMap.over + ns.Pixel() / 20 or nil
	if cut.carved then
		K.DrawCarved(m, w)
	else
		drawTrim(m, w, mine, strong / 100) -- first: the same textures on every heading
		if kind then
			drawPlace(m, p, w, mine, strong / 100)
		else
			local M = L.headMap
			drawMap(m, cut, w, mine, strong / 100, mine and min(M.mineDim, M.calm / (p.at and p.at[3] or M.light)) or cut.dim * M.bright)
		end
	end
	K.InkCount(row, cut.carved)
	cutCorners(m, w)
	for i = m.n + 1, #m.pool do
		up(m.pool[i], false)
	end
	m.k = L.k
end

-- Another strength, or look's gold: the headings shown, again.
function ns.RenderHeadMaps()
	for _, m in ipairs(mapped) do
		if m.row.still and not m.row:IsVisible() then -- (a setting's)
			m.k = nil
		elseif m.cut then
			K.FillMap(m.row, m.r)
		else
			tintLines(m)
		end
	end
	if K.RenderDowns then -- (HereMap.lua loads later)
		K.RenderDowns()
	end
end
ns.Paint(ns.RenderHeadMaps)

-- For your card's (HereMap.lua) and the quest chain's (UI/Frame/ChainArt.lua).
ns.HeadArt = { slice = slice, map = drawMap, big = drawBig, tint = tint, lines = tintLines, up = up, piece = piece, across = across }
