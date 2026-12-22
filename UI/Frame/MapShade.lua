-- Clean Quest Log: a soft shade over a map with clear holes round what is lit (or, flipped, a soft light on it), any
-- number of places, as one smooth sheet (round 44 part 5, 22 Dec 2026, docs/decisions/map-light.md). The client has no
-- blur and at most three masks a texture, so the sheet is a grid (Logic.ShadeGrid): each piece a texture whose four
-- corners read Media/ShadeRamp at that corner's darkness, straight between. Its pieces share their edges exactly and
-- are never snapped to the screen's pixels: no seams (as the map's own tiles). Pieces are kept and reused.
local _, ns = ...

----------------------------------------
-- A sheet: { on, c, sub, n (its shown pieces), grid (Logic.ShadeGrid's numbers) }, its textures from 1
----------------------------------------
local Shade = {}
Shade.__index = Shade

local EDGE = 1 / 128 -- half a texel in from the ramp's ends: never its other end's

-- Where darkness t (-0.5 to 1.5) lies along the ramp.
local function at(t)
	return math.max(EDGE, math.min(1 - EDGE, (t + 0.5) / 2))
end

local function make(s, i)
	local t = s.on:CreateTexture(nil, "ARTWORK", nil, s.sub)
	ns.Media(t, "ShadeRamp")
	t:SetSnapToPixelGrid(false)
	t:SetTexelSnappingBias(0)
	t:SetVertexColor(s.c[1], s.c[2], s.c[3], s.c[4])
	s[i] = t
	return t
end

-- A shade on frame `on` (its art's sublevel `sub`) in colour c, its strength c[4].
function ns.Shade(on, c, sub)
	local s = setmetatable({ on = on, c = c, sub = sub, n = 0, grid = {} }, Shade)
	ns.Paint(function()
		for _, t in ipairs(s) do
			t:SetVertexColor(c[1], c[2], c[3], c[4])
		end
	end)
	return s
end

----------------------------------------
-- Drawing it
----------------------------------------
-- Laid over a w x h map drawn k times its size from the frame's top left, round pts ({ x, y }, 0..100); S, flip: as
-- Logic.ShadeGrid.
function Shade:Draw(pts, w, h, k, S, flip)
	local g = self.grid
	local n = ns.Logic.ShadeGrid(g, pts, w, h, S, flip)
	for i = 1, n do
		local o = (i - 1) * 8
		local t = self[i] or make(self, i)
		t:SetPoint("TOPLEFT", self.on, "TOPLEFT", g[o + 1] * k, -g[o + 2] * k)
		t:SetPoint("BOTTOMRIGHT", self.on, "TOPLEFT", g[o + 3] * k, -g[o + 4] * k)
		t:SetTexCoord(at(g[o + 5]), 0, at(g[o + 7]), 1, at(g[o + 6]), 0, at(g[o + 8]), 1)
		t:Show()
	end
	for i = n + 1, self.n do
		self[i]:Hide()
	end
	self.n = n
end

function Shade:Clear()
	for i = 1, self.n do
		self[i]:Hide()
	end
	self.n = 0
end
