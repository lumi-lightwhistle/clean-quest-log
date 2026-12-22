-- Clean Quest Log: a rounded box: nine pieces of Media/BadgePill (filled) or BadgePillEdge (its outline), any size, its
-- corners as round as asked, its sides square where asked, its colour a shade from top to foot. The chain header's bar
-- (UI/Page/PageChain.lua) and the chain panel's bands (UI/Drawer/Chain/ChainRows.lua; round 44 part 2, 22 Dec 2026,
-- docs/decisions/chain-panel.md).
local _, ns = ...
local max, min = math.max, math.min

----------------------------------------
-- Making and placing
----------------------------------------
local CUT = { 0, 0.25, 0.75, 1 } -- the art's corners: a quarter of it, 8 px of 32

-- A box on `on` (layer, sublevel); art "BadgePillEdge": its outline; "SoftBoxGlow": a glow round it (its corners `cut`
-- of that art's side).
function ns.Round(on, layer, sub, art, cut)
	local b = { on = on, cut = cut and { 0, cut, 1 - cut, 1 } or CUT }
	for i = 1, 9 do
		local t = on:CreateTexture(nil, layer, nil, sub)
		ns.Media(t, art or "BadgePill")
		b[i] = t
	end
	return b
end

-- Shades a placed box: shade(share) gives r, g, b, a at that share of its height (0 the top). Each row of pieces runs
-- straight between its two ends.
function ns.ShadeRound(b, shade)
	b.shade = shade or b.shade
	if not (b.rows and b.shade) then
		return
	end
	for row = 1, 3 do
		local r0, g0, b0, a0 = b.shade(b.rows[row])
		local r1, g1, b1, a1 = b.shade(b.rows[row + 1])
		for col = 1, 3 do
			ns.Gradient(b[(row - 1) * 3 + col], "VERTICAL", r1, g1, b1, a1, r0, g0, b0, a0)
		end
	end
end

-- Places the box in `rel` (default the frame it is on) and shows it: x, y, w, h and the corners' radius r in units;
-- flatL / flatR: that side square.
function ns.PlaceRound(b, rel, x, y, w, h, r, flatL, flatR)
	rel = rel or b.on
	r = min(r, w / 2, h / 2)
	local l, e = flatL and 0 or r, flatR and 0 or r
	local xs, ys = { x, x + l, x + w - e, x + w }, { y, y + r, y + h - r, y + h }
	for row = 1, 3 do
		for col = 1, 3 do
			local t = b[(row - 1) * 3 + col]
			local pw, ph = xs[col + 1] - xs[col], ys[row + 1] - ys[row]
			local on = pw > 0.001 and ph > 0.001 -- a size of 0 is no size to the client: hidden instead
			t:SetShown(on)
			if on then
				t:SetTexCoord(b.cut[col], b.cut[col + 1], b.cut[row], b.cut[row + 1])
				ns.Place(t, rel, xs[col], ys[row], pw, ph)
			end
		end
	end
	b.shown = true
	b.rows = { 0, r / max(h, 0.001), 1 - r / max(h, 0.001), 1 }
	ns.ShadeRound(b)
end

function ns.HideRound(b)
	if b and b.shown then
		b.shown = nil
		for i = 1, 9 do
			b[i]:Hide()
		end
	end
end
