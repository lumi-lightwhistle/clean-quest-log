-- Clean Quest Log: the painted XP bar's flowing dashes (UI/Footer/XPFinal.lua), as the user asked after seeing the
-- bar in game (12 Dec): a path (Logic.RoundPath) laid in pieces, each an ordinary texture running the xp_dash tile
-- along it (Logic.Stripe: wrapped along, clamped across), all scrolled together so the dashes flow on round corners.
-- Line regions are not used: this client draws short slanted lines as specks or not at all. Used for the selected
-- quest's part and the crest's diamond when that quest would level you.
local _, ns = ...
local L = ns.Layout
local Logic = ns.Logic

local DASH = ns.MEDIA .. "Themes\\default\\xp_dash" -- the dash tile

------------------------------------------------------------------------------------------------------------------------
-- The stroke, the pieces, the motion
------------------------------------------------------------------------------------------------------------------------
-- The stroke for a box f tall at the bar: s, a whole number of screen pixels near L.xpf.dash, and e, the inset (under
-- half a pixel) at the box's top and bottom that leaves them a whole number of pixels apart, so the two rows meet the
-- pixel grid alike (the user saw the bottom a pixel thinner, 12 Dec). Without the screen's size: dash and 0.
function ns.XPStroke(f)
	local s, e = L.xpf.dash, 0
	local ok, _, ph = pcall(GetPhysicalScreenSize)
	local uh = UIParent:GetHeight() * UIParent:GetEffectiveScale()
	if ok and ph and uh > 0 then
		local q = L.k * ns.frame:GetEffectiveScale() * ph / uh -- screen pixels per layout unit
		s = math.max(1, math.floor(s * q + 0.5)) / q
		e = (f * q - math.floor(f * q + 1e-6)) / (2 * q)
	end
	return s, e
end

-- One screen pixel in layout units at the bar (the posts' whole pixels); L.xpf.post.unit without the screen's size.
function ns.XPPixel()
	local ok, _, ph = pcall(GetPhysicalScreenSize)
	local uh = UIParent:GetHeight() * UIParent:GetEffectiveScale()
	if ok and ph and ph > 0 and uh > 0 then
		return uh / (L.k * ns.frame:GetEffectiveScale() * ph)
	end
	return L.xpf.post.unit
end

-- Lays the tile along path (Logic.RoundPath's points, layout units from the window's top-left less ox, oy): one
-- texture a segment, made in `list` on `parent` at layer / sub as needed, the rest hidden. per: the tile's period;
-- s: the stroke; rgb: its colour. list.n is the pieces shown.
function ns.XPDashPath(list, parent, layer, sub, path, ox, oy, s, per, rgb)
	local n = 0
	for i = 1, #path - 1 do
		local a, b = path[i], path[i + 1]
		if b.s - a.s > 1e-3 then
			n = n + 1
			local t = list[n]
			if not t then
				t = parent:CreateTexture(nil, layer, nil, sub)
				list[n] = t
			end
			local box, c = Logic.Stripe(a.x, a.y, b.x, b.y, s / 2, 2 * s, per, a.s)
			t:SetTexture(DASH, "REPEAT", "CLAMP")
			t:SetVertexColor(rgb[1], rgb[2], rgb[3], 1)
			t:SetTexCoord(c[1], c[2], c[3], c[4], c[5], c[6], c[7], c[8])
			ns.Place(t, ns.frame, ox + box.x, oy + box.y, box.w, box.h)
			t.c = c
			t:Show()
		end
	end
	for i = n + 1, #list do
		list[i]:Hide()
	end
	list.n = n
end

-- Moves every shown piece's tile k periods along its path (Logic.XPMotion's march).
function ns.XPDashMarch(list, k)
	for i = 1, list.n or 0 do
		local t = list[i]
		local c = t.c
		t:SetTexCoord(c[1] - k, c[2], c[3] - k, c[4], c[5] - k, c[6], c[7] - k, c[8])
	end
end
