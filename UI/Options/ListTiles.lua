-- Clean Quest Log: the little pictures on Settings > Quest list (round 66, docs/decisions/settings.md): each choice is a piece
-- of the real list wearing it, in the look worn: all of its ground, small (UI/Frame/Surface.lua), or a zone's heading
-- (UI/List/HeadPlace.lua) on some of it. Drawn again with the page, so a theme or a strength tried shows on them too. And what the
-- page and Edit mode's boxes say alike of the headings and of what is inside a zone (K.HEADS, K.INSIDE).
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

-- The list's ground, all of it: as wide as the tile, `w` px.
function K.Paint.back(b, v, w)
	local p = CreateFrame("Frame", nil, b.pic)
	p:SetPoint("TOPLEFT")
	p:SetSize(1, 1)
	p:SetScale(px(w) / L.list.w)
	local s = ns.Surface(p, "BACKGROUND", -8, "list")
	s.pick = { look = v, strong = 100, light = v == "smooth" and T.back.smooth or LIGHT * T.back.lift }
	b.surf = s
	function b.Draw()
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
	local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(1450)
	return info and info.name
end

-- "Simple": the line between two zones, under it a raid's bare name with the mark picked, where it is picked to be. In Edit mode's
-- narrow one there is only room for a short name.
local function bareHeading(b, p, w)
	local B = T.bare
	local right, mid, narrow = P(w - B.x), -P(B.mid), w < B.wide
	local x = narrow and B.near or B.x
	if not b.name then
		b.over = K.Put(p:CreateTexture(nil, "ARTWORK"), p, x, B.line, w - 2 * x, B.thick)
		ns.PaintSolid(b.over, C.boxLip, B.a)
		b.name, b.word = ns.Text(p, B.font, C.zone), ns.Text(p, B.word, C.count)
		b.name:SetText(narrow and "Uldaman" or "Molten Core")
		b.name:SetPoint("LEFT", p, "TOPLEFT", P(x), mid)
		b.word:SetText("Raid")
		b.icon = p:CreateTexture(nil, "ARTWORK")
		ns.SetIcon(b.icon, "RaidMark")
		b.icon:SetSize(P(B.icon), P(B.icon))
	end
	local as, at = ns.KeptSetting("headMark"), ns.KeptSetting("headMarkAt")
	for i, mark in ipairs({ b.icon, b.word }) do
		local up = i == 1 and P(B.up) or 0
		mark:SetShown(not narrow and (i == 1) == (as == "icon"))
		mark:ClearAllPoints()
		if at == "name" then
			mark:SetPoint("LEFT", b.name, "RIGHT", P(B.gap[i]), up)
		else
			mark:SetPoint("RIGHT", p, "TOPLEFT", right, mid + up)
		end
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

----------------------------------------
-- What Settings > Quest list and Edit mode's boxes have alike (round 74): a control's field, its choices, what it needs
----------------------------------------
-- "Simple" headings have no picture and no ground: what that leaves with nothing to do is faint, and says so.
local function pictured()
	return ns.KeptSetting("texHeads") ~= "line"
end

K.HEADS = {
	mark = { field = "headMark", label = "Dungeon, raid and PvP mark", o = { { "icon", "Icon" }, { "word", "Word" } } },
	at = { field = "headMarkAt", label = "Mark position", o = { { "name", "By the name" }, { "right", "At the right" } } },
	strong = { gate = pictured, needs = "Simple has no picture in its headings" },
}

K.INSIDE = {
	maps = { field = "openMaps", label = "Zone maps" },
	pics = { field = "openPics", label = "Dungeons, raids and PvP" },
	dark = { gate = pictured, needs = "Simple lies straight on the list's background" },
	strong = { gate = function()
		return ns.KeptSetting("openMaps") or ns.KeptSetting("openPics")
	end, needs = "Turn on one of the two first" },
}
