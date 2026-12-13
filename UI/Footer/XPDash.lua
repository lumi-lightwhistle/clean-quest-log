-- Clean Quest Log: the XP bar's flowing dashes: a path (Logic.RoundPath) laid as textures running the xp_dash tile
-- (Logic.Stripe), scrolled together. No line regions: this client draws short slanted lines as specks.
local _, ns = ...
local L = ns.Layout
local Logic = ns.Logic

local DASH = ns.MEDIA .. "Themes\\default\\xp_dash"

----------------------------------------
-- The stroke, the pieces, the motion
----------------------------------------
-- The stroke for a box f tall: s in whole screen pixels near L.xpf.dash, e the inset that keeps its rows whole pixels
-- apart. Without the screen's size: dash and 0.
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

-- One screen pixel in layout units at the bar; L.xpf.post.unit without the screen's size.
function ns.XPPixel()
	local ok, _, ph = pcall(GetPhysicalScreenSize)
	local uh = UIParent:GetHeight() * UIParent:GetEffectiveScale()
	if ok and ph and ph > 0 and uh > 0 then
		return uh / (L.k * ns.frame:GetEffectiveScale() * ph)
	end
	return L.xpf.post.unit
end

-- Lays the tile along path (layout units less ox, oy): a texture a segment in `list` on `parent` at layer / sub;
-- per: the tile's period; s: stroke; rgb: colour. list.n is the pieces shown.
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

function ns.XPDashMarch(list, k)
	for i = 1, list.n or 0 do
		local t = list[i]
		local c = t.c
		t:SetTexCoord(c[1] - k, c[2], c[3] - k, c[4], c[5] - k, c[6], c[7] - k, c[8])
	end
end
