-- Clean Quest Log: the little pictures of the quest list (round 66, docs/decisions/settings.md) in Edit mode's boxes and, its background's,
-- on Settings > Quest list: each choice is a piece of the real list wearing it, in the look worn: all of its ground, small
-- (UI/Frame/Surface.lua), or a zone's heading (UI/List/HeadPlace.lua) on some of it. Drawn again with the page, so a theme or a
-- strength tried shows on them too.
local _, ns = ...
local L, C = ns.Layout, ns.C
local Logic = ns.Logic
local px = ns.Px
local K = ns.Opt
local P = K.P
local T = L.opt.list

-- What the headings' pictures lie on, and how light every picture here is: the same whatever the list comes with.
local PLAIN = { look = "coll", strong = 100 }
local LIGHT = Logic.ListLight(T.dark)

----------------------------------------
-- A piece of the list's panel in tile b
----------------------------------------
local function piece(b)
	local p = CreateFrame("Frame", nil, b.pic)
	p:SetPoint("TOPLEFT")
	local s = ns.Surface(p, "BACKGROUND", -8, "list")
	s.still = true
	function p.Draw(pick)
		local w, h = b.pic:GetWidth() / L.k, b.pic:GetHeight() / L.k
		p:SetSize(ns.U(w), ns.U(h))
		s.pick, s.k = pick, nil -- drawn afresh, in these
		ns.PlaceSurface(s, L.list.w, L.list.h, 0, w, 0, h)
	end
	b.surf = s
	return p
end

----------------------------------------
-- Each kind: K.Paint.<kind>(b, v): b's picture of choice v
----------------------------------------
K.Paint = {}

-- The list's ground, all of it: as wide as the tile, `w` px. v: a look, or what says which.
function K.Paint.back(b, v, w)
	local p = CreateFrame("Frame", nil, b.pic)
	p:SetPoint("TOPLEFT")
	p:SetSize(1, 1)
	p:SetScale(px(w) / L.list.w)
	local s = ns.Surface(p, "BACKGROUND", -8, "list")
	s.still = true
	s.pick = { strong = 100, light = LIGHT * T.back.lift }
	b.surf = s
	function b.Draw()
		local look = type(v) == "function" and v() or v
		s.pick.look, s.pick.light = look, look == "smooth" and T.back.smooth or LIGHT * T.back.lift
		s.k = nil -- drawn afresh, in the look worn
		ns.PlaceSurface(s, L.list.w, L.list.h)
	end
end

-- The first of the player's zones that isn't a dungeon (else Moonglade): its heading's right end, without its words.
local function sampleZone()
	for _, zone in ipairs(ns.M and ns.M.zones or {}) do
		local p = ns.HeadPlace(zone)
		if p and not p.pic then
			return zone
		end
	end
	local info = C_Map.GetMapInfo(1450)
	return info and info.name
end

-- "Simple": the line between two zones, under it a short bare name.
local function bareHeading(b, p, w)
	local B = T.bare
	if not b.name then
		b.over = K.Put(p:CreateTexture(nil, "ARTWORK"), p, B.x, B.line, w - 2 * B.x, B.thick)
		ns.PaintSolid(b.over, C.boxLip, B.a)
		b.name = ns.Text(p, B.font, C.zone)
		b.name:SetText("Uldaman")
		b.name:SetPoint("LEFT", p, "TOPLEFT", P(B.x), -P(B.mid))
	end
end

function K.Paint.head(b, v, w, h)
	local p, row = piece(b), nil
	local pick = { look = PLAIN.look, strong = PLAIN.strong, light = LIGHT }
	function b.Draw()
		p.Draw(pick)
		if v == "carve" then
			return ns.CarvedPicture(p, b.pic:GetWidth() / L.k, b.pic:GetHeight() / L.k, px(T.step))
		end
		if v == "line" then
			return bareHeading(b, p, w)
		end
		local zone = sampleZone()
		if zone and b.zone ~= zone then
			b.zone = zone
			row = ns.HeadingPicture(p, v, zone, row)
			row:ClearAllPoints()
			row:SetPoint("RIGHT", p, "RIGHT", P(T.head - w / 2), 0) -- what the zone is known by in the middle
		end
	end
end
