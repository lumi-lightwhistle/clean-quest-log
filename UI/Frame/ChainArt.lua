-- Clean Quest Log: the pictures behind the quest chain's header, its panel's strip and its places (round 49, 23 Dec 2026,
-- docs/decisions/chain-panel.md): a place's own map or painting, the ones its heading has in the quest list, laid piece by
-- piece as the list lays them (UI/List/HeadMap.lua: ns.HeadArt), and lit together. What a place shows: ns.ChainPlace.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local Logic = ns.Logic
local max, min = math.max, math.min

local WHITE = "Interface\\Buttons\\WHITE8X8"

local A = { seen = 0 } -- seen: counts up as you explore: a map has more to show
ns.ChainArt = A

local function kit()
	return ns.HeadArt -- (UI/List/HeadMap.lua: loaded after this file)
end

----------------------------------------
-- What a place shows
----------------------------------------
-- Place { name, z (its zone), k (1 a dungeon, 2 a raid) } (Logic.ChainParts): { ui, at } its map, { pic, k } its painting (a
-- quest list heading's: ns.HeadPlace), or nil.
local function placeOf(pt)
	local p, P = ns.HeadPlace(pt.name), L.headPlace
	if not p and pt.z then -- its name is not a map's, nor one of theirs: by its zone
		local pic = P.at[pt.z] or pt.k > 0 and P.plain
		local ui = not (pic and not pic.none) and ns.ZoneMap(pt.z)
		p = ui and { ui = ui, at = L.headMap.at[ui] } or not ui and pic and { pic = pic, k = Logic.PlaceKind(pic.k) } or nil
	end
	if p and p.pic and pt.k > 0 and not p.pic.k then
		return { pic = p.pic, k = pt.k }
	end
	return p
end

local places = {} -- kept (false: a place with neither): the same place is the same table, so what shows it is not drawn again
function ns.ChainPlace(pt)
	if not (pt and pt.name) then
		return nil
	end
	local key = pt.name .. ":" .. (pt.z or 0) .. ":" .. pt.k
	local p = places[key]
	if p == nil then
		p = placeOf(pt) or false
		places[key] = p
	end
	return p or nil
end

----------------------------------------
-- A sheet: the pieces on one frame, used again at each draw
----------------------------------------
-- lift: how far up its layer's sublevels.
function A.Sheet(on, lift)
	return { row = on, pool = {}, n = 0, x = 0, top = 0, lift = lift or 0, lights = {} }
end

function A.Begin(s)
	s.n, s.lights, s.px = 0, {}, nil
end

function A.Done(s)
	for i = s.n + 1, #s.pool do
		kit().up(s.pool[i], false)
	end
end

-- A lit piece: t in `rgb` times the sheet's light, from a0 strong at its left to a1; over: a second one that adds what is over
-- its full light.
local function lit(s, t, rgb, a0, a1, over)
	s.lights[#s.lights + 1] = { t = t, rgb = rgb, a0 = a0, a1 = a1, over = over }
end

-- The whole sheet k times as bright.
function A.Light(s, k)
	local across = kit().across
	for _, p in ipairs(s.lights) do
		across(p.t, p.rgb, k, p.a0, p.a1)
		if p.over then
			local more = max(p.rgb[1], p.rgb[2], p.rgb[3]) * k > 1
			kit().up(p.over, more)
			if more then
				across(p.over, p.rgb, k, p.a0, p.a1, true)
			end
		end
	end
end

-- `file` (nil: plain) in strips between the stops { x, strength } (units from the sheet's left), y down, h high, in rgb: lit
-- with the sheet, or (still) as it is. u, du: its art's share at 0 and a unit on; v0, v1; wrap: it repeats; grey: how much of
-- its colour is gone.
function A.Across(s, o)
	for _, part in ipairs(Logic.FadeParts(o.stops, o.stops[1][1], o.stops[#o.stops][1])) do
		local u, du = o.u or 0, o.du or 0
		local function one(add)
			return kit().piece(s, o.file or WHITE, o.sub + (add and 1 or 0), part[1], o.y or 0, part[2] - part[1], o.h,
				u + part[1] * du, o.du and u + part[2] * du or 1, o.v0, o.v1, o.wrap, o.grey, add)
		end
		local t, k = one(false), o.strong or 1
		if o.still then
			kit().across(t, o.rgb, 1, part[3] * k, part[4] * k)
		else
			lit(s, t, o.rgb, part[3] * k, part[4] * k, o.over and one(true) or nil)
		end
	end
end

-- A thin line across, its top y down, in c, between the stops; in whole screen pixels, or the game draws it one thick here and
-- two there.
function A.Line(s, sub, y, h, c, stops)
	s.px = s.px or ns.XPPixel() -- a screen pixel (units)
	h = max(1, math.floor(h / s.px + 0.5)) * s.px
	A.Across(s, { sub = sub, y = y, h = h, rgb = c, still = true, stops = stops })
end

-- One plain piece shaded from a0 strong at its top to a1 at its foot, as it is whatever the light.
function A.Down(s, sub, x, y, w, h, c, a0, a1)
	local t = kit().piece(s, WHITE, sub, x, y, w, h)
	t.lit = nil -- (across's own memory of it)
	ns.Gradient(t, "VERTICAL", c[1], c[2], c[3], a1, c[1], c[2], c[3], a0)
	return t
end

-- The Collections stone over x to x + w, from at { x, y } (units) of it, `k` bright.
function A.Stone(s, sub, x, w, h, at, k)
	local T = L.tex.tile
	A.Across(s, { file = ns.MEDIA .. T.coll.file, sub = sub, stops = { { x, 1 }, { x + w, 1 } }, h = h,
		rgb = Logic.TileTint(T.coll, ns.SurfaceArt.Tones(), k), u = (at[1] - x) / T.size, du = 1 / T.size, v0 = at[2] / T.size,
		v1 = (at[2] + h) / T.size, wrap = "REPEAT" })
end

----------------------------------------
-- A place's map, and its painting
----------------------------------------
local cuts = {}
ns.On("MAP_EXPLORATION_UPDATED", function()
	cuts, A.seen = {}, A.seen + 1
end)

-- The middle of what a map's slice was picked for, in the page's pixels (of 1004) right of where the list's starts, and a map
-- with none picked: its middle.
local SPOT, PLAIN = 447, { 55, 311 }

-- What of map p.ui shows in a box w x h: `size` units the whole map's width, what it was picked for `at` from the box's left;
-- out: a map whose right side comes inside the box ends there, or (nil) it is moved along to fill it;
-- under: what lies that far under the box's own (a heading's map going on down), as far as the map's torn edge.
local function cutOf(p, o)
	local key = table.concat({ p.ui, o.w, o.h, o.size, o.at, o.under or 0 }, ":")
	local cut = cuts[key]
	if cut == nil then
		local files, mw, mh = ns.MapFiles(p.ui)
		cut = false
		if files then
			local at, page, k = p.at or PLAIN, mw / L.headMap.px, o.size / mw
			local h, x, y = o.h, Logic.SliceAt(mw, mh, o.w / k, (o.under or o.h) / k, { (at[1] + SPOT) * page - o.at / k,
				at[2] * page })
			if o.out then -- it may end inside the box
				x = max(0, (at[1] + SPOT) * page - o.at / k)
			end
			if o.under then
				y = y + o.under / k
				h = max(0, min(h, (mh - L.headMap.torn - y) * k))
			end
			cut = { k = k, h = h, ends = (mw - x) * k, pieces = Logic.CutMap(files, x, y, o.w / k, h / k) }
		end
		cuts[key] = cut
	end
	return cut or nil
end

-- "Old paper" (Settings > Textures > Zone headings): a map with little of its colour, as in the list.
local function paper()
	return ns.Tex("heads", "look") == "paper" and L.headMap.paper or nil
end

-- Lays it, `dim` times as bright as in the list (where all are about alike: round 55), strong as the stops say; o.out { clear, go }: where it ends, gone over `go`, `clear` before its edge;
-- o.y: that far down the sheet; o.over: it can be lit past its own light.
-- Returns how high it is, or nil with no map to lay.
function A.Map(s, p, o)
	local cut = cutOf(p, o)
	if not cut then
		return nil
	end
	local old, k = paper(), o.dim * (p.at and p.at[4] or L.headMap.dim)
	local rgb, step = { k, k, k }, o.over and 2 or 1
	if old then
		rgb = { old.tone[1] * k, old.tone[2] * k, old.tone[3] * k }
	end
	local E, stops = o.out, o.stops
	if E and cut.ends < o.w then
		stops = Logic.FadeOut(stops, cut.ends - E.clear - E.go, cut.ends - E.clear)
	end
	for _, q in ipairs(cut.pieces) do
		local x, w = q.x * cut.k, q.w * cut.k
		local du = (q.u1 - q.u0) / w
		for _, part in ipairs(Logic.FadeParts(stops, x, x + w)) do
			local function one(add)
				return kit().piece(s, q.file, o.sub + q.sub * step + (add and 1 or 0), part[1], (o.y or 0) + q.y * cut.k,
					part[2] - part[1], q.h * cut.k, q.u0 + (part[1] - x) * du, q.u0 + (part[2] - x) * du, q.v0, q.v1, nil,
					old and old.grey, add)
			end
			lit(s, one(false), rgb, part[3], part[4], o.over and one(true) or nil)
		end
	end
	return cut.h
end

-- Place p's painting (ns.ChainPlace: pic), `size` units its whole width, its middle w of that from x on, `dim` as a map's.
function A.Painting(s, p, o)
	local pic = p.pic
	local art = L.headPlace.art[pic.art]
	local a = art[3] / o.size -- the painting's pixels a unit
	local top = art[2] + max(0, min(art[4] - o.h * a, pic.y * art[4] - o.h * a / 2))
	local k = pic.list * L.headPlace.dim * o.dim
	A.Across(s, { file = pic.file or ns.MEDIA .. pic.media, sub = o.sub, stops = o.stops, h = o.h, rgb = { k, k, k },
		u = (art[1] + (art[3] - o.w * a) / 2 - o.x * a) / art[5], du = a / art[5], v0 = top / art[6], v1 = (top + o.h * a) / art[6],
		grey = o.grey, over = o.over or k > 1 })
end

-- Everything on the sheet fades to nothing from y down over h, w wide: a soft mask over it (Media/HereFade).
function A.Fade(s, y, w, h)
	local m = s.mask
	if not m then
		m = s.row:CreateMaskTexture()
		m:SetTexture(ns.MEDIA .. "HereFade", "CLAMP", "CLAMP")
		s.mask = m
	end
	m:SetPoint("TOPLEFT", s.row, "TOPLEFT", 0, -ns.U(y))
	m:SetSize(ns.U(w), ns.U(h))
	for _, t in ipairs(s.pool) do
		if not t.fades then
			t.fades = true
			t:AddMaskTexture(m)
		end
	end
end
