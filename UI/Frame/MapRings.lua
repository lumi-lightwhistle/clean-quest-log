-- Clean Quest Log: the rings round a goal's places, or one line round the whole crowd, closing in once and then at rest
-- (the pings' review, 23 Dec 2026, docs/decisions/map-light.md): on the docked map (MapLamp.lua), the small one
-- (MapSmall.lua) and the map-icons question's cards (MapAskArt.lua). One line whatever its shape, always as thin: a
-- grid (Logic.RingGrid) whose pieces each read the person's own ring art (Media/MapRing) straight across its line, at their
-- corners' distance from it. Moving in, only the pieces the line crosses are touched. Pieces are kept and reused.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local Logic = ns.Logic

local max, min = math.max, math.min

local R = L.mm.light.around
local EDGE = 1 / 256 -- half a texel in from the art's end

----------------------------------------
-- One: { f (its frame), G (the grid), n (its shown pieces, textures from 1), cell (each one's in the grid), left (the next of
-- G.head to light), v (how far out the line is), at (it closes in since; nil: at rest) }
----------------------------------------
local Rings = {}
Rings.__index = Rings

-- On frame `on`, in its units, from its top left.
function ns.Rings(on)
	local f = CreateFrame("Frame", nil, on)
	f:EnableMouse(false)
	f:SetAllPoints(on)
	return setmetatable({ f = f, G = {}, n = 0, cell = {}, left = 0, v = 0 }, Rings)
end

local function make(s, i)
	local t = s.f:CreateTexture(nil, "ARTWORK")
	ns.Media(t, "MapRing")
	t:SetSnapToPixelGrid(false)
	t:SetTexelSnappingBias(0)
	t:SetVertexColor(C.mapRing[1], C.mapRing[2], C.mapRing[3])
	s[i] = t
	return t
end

-- Across the art's line: a corner d outside it.
local function across(d)
	return max(EDGE, min(0.5, R.mid - d / L.mm.light.ring.size))
end

-- The line v outside the rings: no further out than the last time (each cell is lit once and let go once).
local function cross(s, v)
	local G, cell = s.G, s.cell
	local f, row, n = G.f, G.row, s.n
	while s.left > 0 and s.left > v do
		local at = G.head[s.left]
		while at do
			n = n + 1
			cell[n] = at
			local t = s[n] or make(s, n)
			local x0, y0, x1, y1 = Logic.RingCell(G, at)
			t:SetPoint("TOPLEFT", s.f, "TOPLEFT", x0, -y0)
			t:SetPoint("BOTTOMRIGHT", s.f, "TOPLEFT", x1, -y1)
			t:Show()
			at = G.after[at]
		end
		s.left = s.left - 1
	end
	local i = 1
	while i <= n do
		local at, t = cell[i], s[i]
		if G.lo[at] - v >= R.soft then -- the line is past it
			t:Hide()
			cell[i], s[i], s[n] = cell[n], s[n], t
			n = n - 1
		else
			t:SetTexCoord(across(f[at] - v), 0.5, across(f[at + row] - v), 0.5, across(f[at + 1] - v), 0.5,
				across(f[at + row + 1] - v), 0.5)
			i = i + 1
		end
	end
	s.n, s.v = n, v
end

function Rings:Clear()
	for i = 1, self.n do
		self[i]:Hide()
	end
	self.n, self.left, self.at = 0, 0, nil
end

-- Round `list` ({ x, y, r }; crowd: one line round them all), whole on the box B ({ x0, y0, x1, y1 }), where the line stands.
function Rings:Lay(list, crowd, B)
	local at = self.at
	self:Clear()
	Logic.RingGrid(self.G, list, crowd, B, R)
	self.left, self.at = self.G.top, at
	cross(self, self.v)
end

----------------------------------------
-- Closing in
----------------------------------------
-- Strength a (0..1) of its rest and its way in.
local function strong(s, a)
	s.f:SetAlpha(C.mapRing[4] * a)
end

-- From wide, from now on.
function Rings:Play(now)
	local G = self.G
	self:Clear()
	self.left, self.at = G.top or 0, now
	self:Tick(now)
end

-- Each frame while it closes in: as the person's ring does (MapLightParts.lua), bright at first, then at rest.
function Rings:Tick(now)
	if not self.at then
		return
	end
	local T = L.mm.light.ring
	local p = min(1, (now - self.at) / T.secs)
	strong(self, p < 0.4 and p / 0.4 or 1 - (1 - T.a) * (p - 0.4) / 0.6)
	cross(self, R.travel * (1 - p) ^ 2)
	if p == 1 then
		self.at = nil
	end
end
