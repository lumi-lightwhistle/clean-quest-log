-- Clean Quest Log: the places in the chain's panel (round 49, 23 Dec 2026, docs/decisions/chain-panel.md): the steps are
-- listed under the place they are done in (Logic.ChainParts), under a heading as the quest list's (UI/List/HeadMap.lua), edge
-- to edge: its name over its own map; a dungeon's, a raid's or a battleground's over its painting, in its kind's colour, with
-- its kind's icon. Yours is the brightest, those behind you the darkest. Only headings: nothing under the pointer, no click (the
-- user, 23 Dec 2026). A chain done all in one place is that place: its map goes on down behind the steps. The Rewards view's
-- headings are the same with no picture.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local Logic = ns.Logic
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

-- The two thin lines, `top` and `foot` strong, stronger to the right.
local function lines(s, w, h, top, foot)
	local N = L.chainPlace.line
	for _, e in ipairs({ { 0, top }, { h - N.h, foot } }) do
		A.Line(s, 3, e[1], N.h, C.chainLine, { { 0, N.from }, { 0.25 * w, e[2] * N.share }, { w, e[2] } })
	end
end

-- A map from the name's end (`to`) on, lit from its top.
local function mapPart(s, p, w, h, to, state, k)
	local P = L.chainPlace
	local from = min(P.most, max(P.least, to / w - P.before))
	local stops = { { from * w, 0 }, { (from + P.come[1]) * w, P.half * k }, { min(0.94, from + P.come[2]) * w, k }, { w, k } }
	if A.Map(s, p, { sub = -7, w = w, h = h, size = P.size, at = P.at * w, dim = P.bright[state], stops = stops }) then
		A.Across(s, { file = ns.MEDIA .. "HereFade", sub = 0, stops = stops, h = h, rgb = BLACK, still = true, strong = P.foot,
			v0 = 1, v1 = 0 })
	end
end

-- A dungeon's, a raid's or a battleground's: its painting, its kind's colour over its right side and in the lines.
local function kindPart(s, p, w, h, to, state, k)
	local Q, G = L.chainPlace.paint, L.headPlace
	local dim, line = Q[state][1], G.line.a * Q[state][2]
	local x1 = w - Q.right
	local x0 = x1 - Q.w
	if p.pic then
		local come = { { max(Q.line.from * w, to + Q.name[1]), 0 }, { to + Q.name[2], Q.half }, { to + Q.name[3], 1 } }
		local stops = Logic.FadeUnder(come, x0, x0 + Q.come, x1)
		A.Painting(s, p, { sub = -7, x = x0, w = Q.w, size = Q.size, h = h, dim = dim, stops = stops, grey = Q.grey, strong = k })
		local T = L.tex.tile
		A.Across(s, { file = ns.MEDIA .. T.sand.file, sub = -5, stops = { { x1 - Q.turn, 0 }, { x1 + Q.past, 1 }, { w, 1 } }, h = h,
			rgb = K.Lit(G.tint[p.k], G.dim * dim), u = 0, du = 1 / T.size, v0 = 0, v1 = h / T.size, wrap = "REPEAT", strong = k })
	end
	local N = Q.line
	for _, e in ipairs({ { 0, line }, { h - N.h, line * N.foot } }) do
		A.Line(s, 3, e[1], N.h, G.line[p.k], { { N.from * w, 0 }, { N.to * w, e[2] }, { w, e[2] } })
	end
end

-- Its kind's icon at its right, as strong as its state; none: k nil.
local function mark(b, k, w, h, state)
	local Q = L.chainPlace.paint
	if k and not b.icon then
		b.icon = b:CreateTexture(nil, "ARTWORK")
	end
	if b.icon then
		b.icon:SetShown(k ~= nil)
		if k then
			ns.SetIcon(b.icon, MARK[k])
			b.icon:SetAlpha(Q[state][3])
			ns.Place(b.icon, b, w - Q.iconR - Q.icon / 2, (h - Q.icon) / 2, Q.icon, Q.icon)
		end
	end
end

-- What is behind heading b (its place, state, width, name's end: K.FillHead), laid again when any of it changed.
local function draw(b)
	local P, h, s, w, pt = L.chainPlace, L.chainPlace.h, b.sheet, b.w, b.part
	local strong, p, kind = ns.Tex("heads", "strong"), b.pic, b.kind
	local key = table.concat({ pt.name, b.state, w, b.to, L.k, looks, A.seen, strong, ns.Tex("heads", "look"), tostring(p),
		tostring(kind) }, "|")
	if b.key == key then
		return
	end
	b.key = key
	A.Begin(s)
	A.Across(s, { sub = -8, h = h, rgb = BLACK, still = true, strong = P.base, stops = { { 0, 1 }, { w, 1 } } })
	if kind then
		kindPart(s, p and p.pic and p or { k = kind }, w, h, b.to, b.state, strong / 100)
	else
		if p then
			mapPart(s, p, w, h, b.to, b.state, strong / 100)
		end
		local N, mine = P.line, b.state == "cur"
		lines(s, w, h, mine and N.mineTop or N.top, mine and N.mineFoot or N.foot)
	end
	A.Done(s)
	A.Light(s, 1)
	mark(b, kind, w, h, b.state)
	local c = C.placeName[b.state]
	b.name:SetTextColor(c[1], c[2], c[3])
end

----------------------------------------
-- Making and filling one
----------------------------------------
-- A heading with no place: a plain one (the Rewards view's).
function K.MakePlainHead(parent)
	local P = L.chainPlace
	local b = CreateFrame("Frame", nil, parent)
	b.sheet = A.Sheet(b)
	b.name = ns.Text(b, P.font, C.placeName.ahead)
	b.more = ns.Text(b, P.more.font, C.prizeSub)
	b.more:SetJustifyH("RIGHT")
	ns.LevelNew(b)
	return b
end

function K.FillPlainHead(b, parent, y, name, more)
	local P, w = L.chainPlace, L.wing.w
	ns.Place(b, parent, 0, y, w, P.h)
	b.name:SetText(name)
	b.name:SetPoint("LEFT", b, "TOPLEFT", U(L.chainGains.x), -U(P.h / 2 + L.head.ink * P.font))
	b.more:SetText(more or "")
	b.more:SetPoint("RIGHT", b, "TOPLEFT", U(w - P.more.r), -U(P.h / 2 + L.head.ink * P.more.font))
	local key = table.concat({ w, L.k, looks }, "|")
	if b.key ~= key then
		b.key = key
		A.Begin(b.sheet)
		A.Across(b.sheet, { sub = -8, h = P.h, rgb = BLACK, still = true, strong = P.base, stops = { { 0, 1 }, { w, 1 } } })
		lines(b.sheet, w, P.h, P.line.top, P.line.foot)
		A.Done(b.sheet)
	end
end

function K.MakeHead(parent)
	local b = CreateFrame("Frame", nil, parent)
	b.sheet = A.Sheet(b)
	b.name = ns.Text(b, L.chainPlace.font, C.placeName.ahead)
	ns.LevelNew(b)
	return b
end

-- Fills and places place pt (Logic.ChainParts) at y in the rows' content, w wide.
function K.FillHead(b, pt, parent, y, w)
	local P, h = L.chainPlace, L.chainPlace.h
	b.part, b.state, b.w = pt, P.bright[pt.state] and pt.state or "ahead", w
	ns.Place(b, parent, 0, y, w, h)
	b.pic = pictureOf(pt)
	b.kind = b.pic and b.pic.k or pt.k > 0 and pt.k or nil
	b.name:SetPoint("LEFT", b, "TOPLEFT", U(P.x), -U(h / 2 + L.head.ink * P.font))
	b.to = P.x + K.Fit(b.name, pt.name, w - P.x - (b.kind and P.paint.right or P.r))
	draw(b)
	b:Show()
end

----------------------------------------
-- A chain in one place: the place is the whole panel
----------------------------------------
-- Behind the steps from the panel's top to `foot`: a little darker, place pt's map going on down from its heading. pt nil: not.
function K.DrawOne(pt, foot)
	local O, P, w = L.chainPlace.one, L.chainPlace, L.wing.w
	local on = F.drawerContent
	local s = F.chainOne
	if not s then
		s = { base = A.Sheet(on), down = A.Sheet(on) }
		F.chainOne = s
	end
	local p = pictureOf(pt)
	local strong = ns.Tex("heads", "strong")
	local key = pt and table.concat({ pt.name, foot, w, L.k, looks, A.seen, strong, tostring(p) }, "|") or "none"
	if s.key == key then
		return
	end
	s.key = key
	A.Begin(s.base)
	A.Begin(s.down)
	if pt then
		A.Across(s.base, { sub = -8, h = foot, rgb = BLACK, still = true, strong = O.base, stops = { { 0, 1 }, { w, 1 } } })
		if p and p.ui and on.CreateMaskTexture then
			local k = strong / 100
			local high = A.Map(s.down, p, { sub = -7, y = P.h, w = w, h = min(O.down, foot - P.h), under = P.h, size = P.size,
				at = P.at * w, dim = O.dim, stops = { { 0, 0 }, { O.come[1] * w, O.half * k }, { O.come[2] * w, O.near * k },
				{ w, k } } })
			if high then
				A.Fade(s.down, P.h, w, high)
			end
		end
	end
	A.Done(s.base)
	A.Done(s.down)
	A.Light(s.down, 1)
end
