-- Clean Quest Log: one kind of movement for the settings and the log behind them (round 75, "Crisp", 24 Dec 2026,
-- docs/decisions/settings-feel.md): a value on its way somewhere, there in about a tenth of a second with no bounce, which can be sent
-- elsewhere at any moment and goes on from where it is at the speed it has. On the clock (Core/Clock.lua) while one moves.
local _, ns = ...
local abs, exp = math.abs, math.exp

local SPEED = 45

----------------------------------------
-- A spring
----------------------------------------
local Spring = {}
Spring.__index = Spring

-- There, and still. Its group's frames stop with the last of them.
local function land(s)
	s.x, s.v, s.moves = s.to, 0, false
	for _, other in ipairs(s.group) do
		if other.moves then
			return
		end
	end
	s.group.run:Stop()
end

local function step(s, dt)
	local w, d = s.w, s.x - s.to
	local b, e = s.v + w * d, exp(-w * dt)
	s.x, s.v = s.to + (d + b * dt) * e, (b - w * (d + b * dt)) * e
	if abs(s.x - s.to) < s.near and abs(s.v) < s.near * w * 1.5 then
		land(s)
	end
end

local groups = {} -- by draw: the springs it shows, drawn once a frame however many of them move
local function groupOf(draw)
	local g = groups[draw]
	if not g then
		g = {}
		groups[draw] = g
		g.run = ns.EachFrame("motion", function(dt)
			for _, s in ipairs(g) do
				if s.moves then
					step(s, dt)
				end
			end
			draw()
			return true -- (land has stopped it when nothing moves any more)
		end, function() -- a draw that fails: its values where they were going, till one of them is sent somewhere
			for _, s in ipairs(g) do
				land(s)
			end
			pcall(draw)
		end)
	end
	return g
end

-- At x; draw(): shows it, once a frame while it moves (its other springs' too). near: how near counts as there. pace: a share of the
-- speed. on: the frame it is seen on (nil: always): while that is out of sight it is there at once.
function ns.Spring(x, draw, near, pace, on)
	local g = groupOf(draw or function() end)
	local s = setmetatable({ x = x, to = x, v = 0, moves = false, draw = draw, group = g, near = near or 0.002,
		w = SPEED * (pace or 1), on = on }, Spring)
	g[#g + 1] = s
	return s
end

-- Sent to `to`; snap: there at once, drawn by the caller. kick: the speed it starts with when it stands still, a share of its own.
-- True when it moves.
function Spring:Go(to, snap, kick)
	if snap or self.on and not self.on:IsVisible() then
		self.to = to
		land(self)
		return false
	end
	if kick and self.v == 0 and to ~= self.to then
		self.v = self.w * kick * (to - self.x)
	end
	self.to = to
	if abs(self.x - to) < 1e-6 and self.v == 0 then
		return false
	end
	self.moves = true
	self.group.run:Go()
	return true
end

function Spring:Moving()
	return self.moves
end

----------------------------------------
-- Between two values, two colours
----------------------------------------
function ns.Mix(a, b, k)
	return a + (b - a) * k
end

-- Colour a to b at k, as three numbers.
function ns.MixRGB(a, b, k)
	return a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k
end

function ns.Clamp(v, lo, hi)
	return v < lo and lo or v > hi and hi or v
end

-- v on its way to `to`, by at most `by`.
function ns.Toward(v, to, by)
	return v < to and math.min(to, v + by) or math.max(to, v - by)
end
