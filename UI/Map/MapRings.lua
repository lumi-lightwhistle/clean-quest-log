-- Clean Quest Log: the rings round a goal's places, or one line round the whole crowd, closing in once and then at rest
-- (the pings' review, 23 Dec 2026, docs/decisions/map-light.md): on the docked map (MapLamp.lua), the small one
-- (MapSmall.lua) and the map-icons question's cards (MapAskArt.lua). One line whatever its shape, always as thin: a
-- grid (Logic.RingGrid) whose pieces each read the person's own ring art (Media/MapRing) straight across its line, at their
-- corners' distance from it. Moving in, only the pieces the line crosses are touched. Pieces are kept and reused.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local Logic = ns.Logic

local min = math.min

local R = L.mm.light.around
local EDGE = 1 / 256 -- half a texel in from the art's end

----------------------------------------
-- One: { f (its frame), list, crowd, B (a line asked for, its grid not worked out yet), G (the grid), n (its shown pieces,
-- textures from 1), cell (each one's in the grid), left (the next of G.head to light; nil: from the first), v (how far out
-- the line is; nil: not on its way yet), at (it closes in since; nil: at rest) }
----------------------------------------
local Rings = {}
Rings.__index = Rings

-- On frame `on`, in its units, from its top left.
function ns.Rings(on)
	local f = CreateFrame("Frame", nil, on)
	f:EnableMouse(false)
	f:SetAllPoints(on)
	return setmetatable({ f = f, G = {}, n = 0, cell = {}, v = 0 }, Rings)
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

-- The line v outside the rings: no further out than the last time (each cell is lit once and let go once).
local function cross(s, v)
	local G, cell = s.G, s.cell
	local f, lo, row, n = G.f, G.lo, G.row, s.n
	local left = s.left or G.top or 0
	while left > 0 and left > v do
		local at = G.head[left]
		while at do
			if lo[at] - v < R.soft then -- (else the line is past it already: laid at rest)
				n = n + 1
				cell[n] = at
				local t = s[n] or make(s, n)
				local x0, y0, x1, y1 = Logic.RingCell(G, at)
				t:SetPoint("TOPLEFT", s.f, "TOPLEFT", x0, -y0)
				t:SetPoint("BOTTOMRIGHT", s.f, "TOPLEFT", x1, -y1)
				t:Show()
			end
			at = G.after[at]
		end
		left = left - 1
	end
	-- each corner's place across the art's line, d outside it: R.mid - d / size, held to the art (worked here, not in a
	-- function: it runs for each piece of a crowd, each frame)
	local per = 1 / L.mm.light.ring.size
	local mid, i = R.mid + v * per, 1
	while i <= n do
		local at, t = cell[i], s[i]
		if lo[at] - v >= R.soft then -- the line is past it
			t:Hide()
			cell[i], s[i], s[n] = cell[n], s[n], t
			n = n - 1
		else
			local a, b = mid - f[at] * per, mid - f[at + row] * per
			local c, d = mid - f[at + 1] * per, mid - f[at + row + 1] * per
			t:SetTexCoord(a < EDGE and EDGE or a > 0.5 and 0.5 or a, 0.5, b < EDGE and EDGE or b > 0.5 and 0.5 or b, 0.5,
				c < EDGE and EDGE or c > 0.5 and 0.5 or c, 0.5, d < EDGE and EDGE or d > 0.5 and 0.5 or d, 0.5)
			i = i + 1
		end
	end
	s.n, s.left, s.v = n, left, v
end

local function hide(s)
	for i = 1, s.n do
		s[i]:Hide()
	end
	s.n, s.left = 0, nil
end

function Rings:Clear()
	hide(self)
	self.list, self.at = nil, nil
end

-- Round `list` ({ x, y, r }; crowd: one line round them all, from left to right), whole on the box B ({ x0, y0, x1, y1 }):
-- drawn at the next Tick, where the line stands.
function Rings:Lay(list, crowd, B)
	self.list, self.crowd, self.B = list, crowd, B
end

-- From wide, from the next frame on: it starts from nothing, and this frame has a page to open and a map to turn.
function Rings:Play(now)
	hide(self)
	self.at, self.v = now, nil
end

-- Each frame. While it closes in: as the person's ring does (MapLightParts.lua), bright at first, then at rest.
function Rings:Tick(now)
	local at = self.at
	if at == now or not (at or self.list) then
		return
	end
	if self.list then
		hide(self)
		Logic.RingGrid(self.G, self.list, self.crowd, self.B, R)
		self.list = nil
		if at and not self.v then -- a new line: this frame was its grid's, its way in starts with the next
			self.at, self.v = now, R.travel
			return
		end
	end
	if not at then
		cross(self, self.v)
		return
	end
	local T = L.mm.light.ring
	local p = min(1, (now - at) / T.secs)
	self.f:SetAlpha(C.mapRing[4] * (p < 0.4 and p / 0.4 or 1 - (1 - T.a) * (p - 0.4) / 0.6))
	cross(self, R.travel * (1 - p) ^ 2)
	if p == 1 then
		self.at = nil
	end
end
