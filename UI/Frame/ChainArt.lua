-- Clean Quest Log: the pictures behind the quest chain's header, its panel's strip and its places (round 49, 23 Dec 2026,
-- docs/decisions/chain-panel.md): a place's own map or painting, the ones its heading has in the quest list, laid piece by
-- piece as the list lays them (UI/List/HeadMap.lua: ns.HeadArt), and lit together. What a place shows: ns.ChainPlace.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local Logic = ns.Logic
local max, min = math.max, math.min

local BLACK = { 0, 0, 0 }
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
local cuts, art = {}, {} -- art: each map's files and size, asked of the game once: a cut is made again as its steps take more room
ns.On("MAP_EXPLORATION_UPDATED", function()
	cuts, art, A.seen = {}, {}, A.seen + 1
end)

-- The middle of what a map's slice was picked for, in the page's pixels (of 1004) right of where the list's starts, and a map
-- with none picked: its middle.
local SPOT, PLAIN = 447, { 55, 311 }

-- The middle of a named place's name on the map, right of and under where its slice starts (L.headSpots).
local NAME = { 430, 21 }

-- What of map p.ui shows in a box w x h: `size` units the whole map's width, what it was picked for `at` from the box's left;
-- out: a map whose right side comes inside the box ends there, or (nil) it is moved along to fill it;
-- spot: the named place (L.headSpots) whose name's middle lies at `at`, `mid` down, instead (nearer the top when the map starts
-- there): it may start inside the box, and goes down as far as its torn edge.
local function cutOf(p, o)
	local key = table.concat({ p.ui, o.w, o.h, o.size, o.at, o.mid or "-" }, ":")
	local cut = cuts[key]
	if cut == nil then
		art[p.ui] = art[p.ui] or { ns.MapFiles(p.ui) }
		local files, mw, mh = unpack(art[p.ui])
		cut = false
		if files then
			local at, page, k = o.spot or p.at or PLAIN, mw / L.headMap.px, o.size / mw
			local left = (at[1] + (o.spot and NAME[1] or SPOT)) * page - o.at / k
			local h, x, y = o.h, Logic.SliceAt(mw, mh, o.w / k, o.h / k, { left, at[2] * page })
			if o.spot then
				x, y = min(left, mw - o.w / k), max(0, (at[2] + NAME[2]) * page - o.mid / k)
				h = max(0, min(h, (mh - L.headMap.torn - y) * k))
			elseif o.out then -- it may end inside the box
				x = max(0, left)
			end
			cut = { k = k, h = h, from = x < 0 and (L.headMap.torn - x) * k or nil, ends = (mw - x) * k, pieces = Logic.CutMap(files, x, y, o.w / k, h / k) }
		end
		cuts[key] = cut
	end
	return cut or nil
end

-- "Old paper" (Settings > Quest list > Zone headings): a map with little of its colour, as in the list.
local function paper()
	return ns.Tex("heads", "look") == "paper" and L.headMap.paper or nil
end

-- The stops for each of the two a map lies in where you explored (over the bare one), as strong together as `stops` say.
local function eachOfTwo(stops)
	local out = {}
	local function stop(x, a)
		out[#out + 1] = { x, 1 - math.sqrt(1 - min(1, a)) }
	end
	for i, s in ipairs(stops) do
		local b = stops[i - 1]
		for k = 1, b and 3 or 0 do -- (two half-strong ones aren't as strong as one between two stops: a few more)
			stop(b[1] + (s[1] - b[1]) * k / 4, b[2] + (s[2] - b[2]) * k / 4)
		end
		stop(s[1], s[2])
	end
	return out
end

-- Lays it, `dim` times as bright as in the list (where all are about alike: round 55), strong as the stops say; o.out { clear, go }: where it ends, gone over `go`, `clear` before its edge;
-- o.edge: one that starts inside the box comes in over that, past its torn edge; o.y: that far down the sheet; o.over: it can be lit past its own light; o.all: the stops say how strong it is in all, where it
-- lies there twice too.
-- Returns how high it is, or nil with no map to lay.
function A.Map(s, p, o)
	local cut = cutOf(p, o)
	if not cut then
		return nil
	end
	local old, k = paper(), o.dim * (o.spot and o.spot[3] or p.at and p.at[4] or L.headMap.dim)
	local rgb, step = { k, k, k }, o.over and 2 or 1
	if old then
		rgb = { old.tone[1] * k, old.tone[2] * k, old.tone[3] * k }
	end
	local E, stops = o.out, o.stops
	if cut.from and o.edge then
		stops = Logic.FadeUnder(stops, cut.from, cut.from + o.edge, o.w)
	end
	stops = o.all and Logic.Explored(cut.pieces) and eachOfTwo(stops) or stops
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

-- Place p's painting (ns.ChainPlace: pic), `size` units its whole width, its middle w of that from x on, `dim` as a map's;
-- o.tall: it goes on down that far, to its own foot at most. Returns how high it is.
function A.Painting(s, p, o)
	local pic = p.pic
	local art = L.headPlace.art[pic.art]
	local a = art[3] / o.size -- the painting's pixels a unit
	local top = art[2] + max(0, min(art[4] - o.h * a, pic.y * art[4] - o.h * a / 2))
	local h = o.tall and min(o.tall, (art[2] + art[4] - top) / a) or o.h
	local k = pic.list * L.headPlace.dim * o.dim
	A.Across(s, { file = pic.file or ns.MEDIA .. pic.media, sub = o.sub, stops = o.stops, h = h, rgb = { k, k, k },
		u = (art[1] + (art[3] - o.w * a) / 2 - o.x * a) / art[5], du = a / art[5], v0 = top / art[6], v1 = (top + h * a) / art[6],
		grey = o.grey, strong = o.strong, over = o.over or k > 1 })
	return h
end

-- A shade in black, h high and w wide: in over the first o.come, o.a strong there and o.full at `from`, then gone at `to`; its two
-- ends eased (Media/ShadeRamp).
local RAMP = { 0.25, 0.5 } -- where its rise starts, how much of the art it takes
function A.Shade(s, sub, w, h, o, from, to, strong)
	local across, art = kit().across, ns.MEDIA .. "ShadeRamp"
	local a, full = o.a * strong, (o.full or o.a) * strong
	across(kit().piece(s, art, sub, 0, 0, o.come, h, RAMP[1], RAMP[1] + RAMP[2]), BLACK, 1, a, a)
	across(kit().piece(s, WHITE, sub, o.come, 0, from - o.come, h), BLACK, 1, a, full)
	local x = min(to, w)
	across(kit().piece(s, art, sub, from, 0, x - from, h, RAMP[1] + RAMP[2], RAMP[1] + RAMP[2] * (to - x) / (to - from)), BLACK, 1, full, full)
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
