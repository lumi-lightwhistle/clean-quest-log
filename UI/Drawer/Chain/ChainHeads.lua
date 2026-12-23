-- Clean Quest Log: the places in the chain's panel (round 49, 23 Dec 2026, docs/decisions/chain-panel.md): the steps are
-- listed under the place they are done in (Logic.ChainParts), its name over its own map, which goes on down behind its steps to
-- the next place's ("Whole stretch", round 59); a dungeon's, a raid's or a battleground's over its painting, in its kind's
-- colour, with its kind's icon. Yours is the brightest, its name in the line's gold, those behind you the darkest. Only headings: nothing under the pointer,
-- no click (the user, 23 Dec 2026). The Rewards view's headings have no picture: a darker band between two thin lines.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local A = ns.ChainArt
local K = ns.DrawerKit

local U = ns.U
local max, min = math.max, math.min

local BLACK = { 0, 0, 0 }
local MARK = { "DungeonMark", "RaidMark", "PvPBadge" }

local looks = 0 -- another look worn: every heading drawn again
ns.Paint(function()
	looks = looks + 1
end)

-- Colour c, k times as bright.
function K.Lit(c, k)
	return { min(1, c[1] * k), min(1, c[2] * k), min(1, c[3] * k) }
end

----------------------------------------
-- Drawing one
----------------------------------------
local function pictured()
	return ns.Tex("heads", "look") ~= "line" -- Settings > Textures > Zone headings: "line" has no pictures
end

-- What place pt's heading has behind it (ns.ChainPlace), or nil.
local function pictureOf(pt)
	return pt and pictured() and ns.ChainPlace(pt) or nil
end

-- A plain heading's two thin lines, stronger to the right.
local function lines(s, w, h)
	local N = L.chainPlace.line
	for _, e in ipairs({ { 0, N.top }, { h - N.h, N.foot } }) do
		A.Line(s, 3, e[1], N.h, C.chainLine, { { 0, N.from }, { 0.25 * w, e[2] * N.share }, { w, e[2] } })
	end
end

-- Place p's map behind its name and its steps, `tall` down, the name of its place there half way. Returns how high it is, or nil
-- with none.
local function mapPart(s, p, w, tall, state, k)
	local P = L.chainPlace
	local spot, dim, stops = L.headSpots[p.ui] or P.none, P.bright[state], {}
	for i, q in ipairs(P.come) do
		stops[i] = { q[1] * w, min(1, q[2] * k) }
	end
	return A.Map(s, p, { sub = -7, w = w, h = tall, size = P.size, spot = spot, at = P.wide[p.ui] or P.at, mid = tall / 2, dim = dim,
		stops = stops, edge = P.edge, all = true, over = dim * spot[3] > 1 })
end

-- A dungeon's, a raid's or a battleground's: its painting likewise, its kind's colour coming in under it and whole at its right.
local function kindPart(s, p, w, tall, state, k)
	local P, G = L.chainPlace, L.headPlace
	local Q = P.paint
	local dim, x1 = Q[state][1], w - Q.right
	local x0 = x1 - Q.w
	local function from(x, stops)
		local out = {}
		for i, q in ipairs(stops) do
			out[i] = { x + q[1], q[2] }
		end
		return out
	end
	local stops = from(x0, Q.come)
	stops[#stops + 1] = { x1 - Q.go, 1 }
	stops[#stops + 1] = { x1 + Q.past, 0 }
	local h = A.Painting(s, p, { sub = -7, x = x0, w = Q.w, size = Q.size, h = P.h, tall = min(Q.down, tall), dim = dim, stops = stops, grey = Q.grey,
		strong = k })
	if not p.k then
		return h
	end
	local T = L.tex.tile
	stops = from(x0, Q.tint)
	table.insert(stops, 1, { 0, Q.tint.left })
	stops[#stops + 1] = { x1 - Q.turn, Q.tint.over }
	stops[#stops + 1] = { x1 - Q.whole, 1 }
	stops[#stops + 1] = { w, 1 }
	A.Across(s, { file = ns.MEDIA .. T.sand.file, sub = -5, stops = stops, h = h, rgb = K.Lit(G.tint[p.k], G.dim * dim), u = 0, du = 1 / T.size,
		v0 = 0, v1 = h / T.size, wrap = "REPEAT", strong = k })
	return h
end

-- Its kind's icon at its right, as strong as its state; none: k nil.
local function mark(b, k, w, mid, state)
	local Q = L.chainPlace.paint
	if k and not b.icon then
		b.icon = b:CreateTexture(nil, "ARTWORK")
	end
	if b.icon then
		b.icon:SetShown(k ~= nil)
		if k then
			ns.SetIcon(b.icon, MARK[k])
			b.icon:SetAlpha(Q[state][2])
			ns.Place(b.icon, b, w - Q.iconR - Q.icon / 2, mid - Q.icon / 2, Q.icon, Q.icon)
		end
	end
end

-- The thin line over heading b; first: none, the strip's own is there.
local function drawRule(b, first)
	local N, w = L.chainPlace.line, b.w
	local key = table.concat({ w, L.k, looks, tostring(b.kind), tostring(first) }, "|")
	if b.ruleKey == key then
		return
	end
	b.ruleKey = key
	A.Begin(b.rule)
	if not first then
		A.Line(b.rule, 3, 0, N.h, b.kind and L.headPlace.line[b.kind] or C.chainLine, { { 0, N.over * N.from }, { N.full * w, N.over },
			{ w, N.over } })
	end
	A.Done(b.rule)
end

-- What is behind heading b (its place, state, width, how far down the next place is: K.FillHead), laid again when any of it
-- changed: gone at the picture's own foot, or a little past the next place.
local function draw(b)
	local P, s, w, pt = L.chainPlace, b.sheet, b.w, b.part
	local strong, p, kind = ns.Tex("heads", "strong"), b.pic, b.kind
	local key = table.concat({ pt.name, b.state, w, b.tall, L.k, looks, A.seen, strong, ns.Tex("heads", "look"),
		tostring(p), tostring(kind) }, "|")
	if b.key == key then
		return
	end
	b.key, b.laid = key, nil
	A.Begin(s)
	if p and b.CreateMaskTexture then
		local high = (p.pic and kindPart or mapPart)(s, p, w, b.tall, b.state, min(1, P.strong[b.state] * strong / 100))
		b.laid = high and p or nil
		if high then
			local from = p.pic and 0 or b.tall / 2 + P.keep
			A.Fade(s, from, w, (high < b.tall - 0.5 and high or high * P.past) - from)
		end
	end
	A.Done(s)
	A.Light(s, 1)
	mark(b, kind, w, P.mid, b.state)
	local c = C.placeName[b.state]
	b.name:SetTextColor(c[1], c[2], c[3])
end

-- The shade over heading b's picture, behind its name and its steps' words, the longest of which ends at `far`: the words stay
-- easy to read, the map opens after them.
function K.ShadeHead(b, far)
	local Q, s, strong = L.chainPlace.shade, b.shade, ns.Tex("heads", "strong") / 100
	far = max(far, b.far)
	local key = table.concat({ b.w, b.tall, L.k, far, strong, tostring(b.laid) }, "|")
	if b.shadeKey == key then
		return
	end
	b.shadeKey = key
	A.Begin(s)
	if b.laid and b.laid.pic then
		A.Shade(s, -1, b.w, b.tall, Q.kind, Q.kind.from, Q.kind.to, strong)
	elseif b.laid then
		local to = max(Q.least, far + Q.past)
		A.Shade(s, -1, b.w, b.tall, Q, to - Q.over, to, strong)
	end
	A.Done(s)
end

----------------------------------------
-- Making and filling one
----------------------------------------
-- A heading with no place: a plain one (the Rewards view's).
function K.MakePlainHead(parent)
	local P = L.chainPlace
	local b = CreateFrame("Frame", nil, parent)
	b.sheet = A.Sheet(b)
	b.name = ns.Text(b, P.plain, C.chainInk)
	b.more = ns.Text(b, P.more.font, C.prizeSub)
	b.more:SetJustifyH("RIGHT")
	ns.LevelNew(b)
	return b
end

function K.FillPlainHead(b, parent, y, name, more)
	local P, w = L.chainPlace, L.wing.w
	ns.Place(b, parent, 0, y, w, P.h)
	b.name:SetText(name)
	b.name:SetPoint("LEFT", b, "TOPLEFT", U(L.chainGains.x), -U(P.h / 2 + L.head.ink * P.plain))
	b.more:SetText(more or "")
	b.more:SetPoint("RIGHT", b, "TOPLEFT", U(w - P.more.r), -U(P.h / 2 + L.head.ink * P.more.font))
	local key = table.concat({ w, L.k, looks }, "|")
	if b.key ~= key then
		b.key = key
		A.Begin(b.sheet)
		A.Across(b.sheet, { sub = -8, h = P.h, rgb = BLACK, still = true, strong = P.base, stops = { { 0, 1 }, { w, 1 } } })
		lines(b.sheet, w, P.h)
		A.Done(b.sheet)
	end
end

function K.MakeHead(parent)
	local b = CreateFrame("Frame", nil, parent)
	b.raise = 0 -- its picture lies under the rows: at the level of what they stand on (kept by ns.SetTreeLevel)
	b:SetFrameLevel(parent:GetFrameLevel())
	b.sheet, b.shade, b.rule = A.Sheet(b), A.Sheet(b), A.Sheet(b)
	b.name = ns.Text(b, L.chainPlace.font, C.placeName.ahead)
	return b
end

-- Fills and places place pt (Logic.ChainParts) at y in the rows' content, w wide; tall: how far down the next place, or the
-- steps' end, is.
function K.FillHead(b, pt, parent, y, w, tall)
	local P, h = L.chainPlace, L.chainPlace.h
	b.part, b.state, b.w, b.tall = pt, P.bright[pt.state] and pt.state or "ahead", w, tall
	ns.Place(b, parent, 0, y, w, h)
	b.pic = pictureOf(pt)
	b.kind = b.pic and b.pic.k or pt.k > 0 and pt.k or nil
	b.name:SetPoint("LEFT", b, "TOPLEFT", U(P.x), -U(P.mid + L.head.ink * P.font))
	b.far = P.x + K.Fit(b.name, pt.name, w - P.x - (b.kind and P.paint.right or P.r)) -- where its name ends
	draw(b)
	drawRule(b, y == 0)
	b:Show()
end
