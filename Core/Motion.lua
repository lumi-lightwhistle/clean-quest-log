-- Clean Quest Log: one clock and one kind of movement for the settings and the log behind them (round 75, "Crisp", 24 Dec 2026,
-- docs/decisions/settings-feel.md): a value on its way somewhere, there in about a tenth of a second with no bounce, which can be sent
-- elsewhere at any moment and goes on from where it is at the speed it has. Nothing runs while nothing moves or waits.
local _, ns = ...
local abs, exp = math.abs, math.exp

local SPEED = 45
local STALL, FRAME = 0.06, 0.016 -- a frame longer than that (the game stood still) counts as an ordinary one

local live, count = {}, 0 -- the springs on their way
local waits = {} -- what is to run later: { at, fn }
local due, drawn = {}, {} -- the draws asked for this frame, in order; those already in it
local driver

----------------------------------------
-- The clock
----------------------------------------
local function ask(draw)
	if draw and not drawn[draw] then
		drawn[draw] = true
		due[#due + 1] = draw
	end
end

-- Each draw once a frame, however many of its values moved.
local function flush()
	local list = due
	due, drawn = {}, {}
	for _, draw in ipairs(list) do
		draw()
	end
end

local function ring()
	local now = GetTime()
	for i = #waits, 1, -1 do
		local w = waits[i]
		if w.off or w.at <= now then
			table.remove(waits, i)
			if not w.off then
				w.off = true
				w.fn()
			end
		end
	end
end

local function step(s, dt)
	local w, d = s.w, s.x - s.to
	local b, e = s.v + w * d, exp(-w * dt)
	s.x, s.v = s.to + (d + b * dt) * e, (b - w * (d + b * dt)) * e
	if abs(s.x - s.to) < s.near and abs(s.v) < s.near * w * 1.5 then
		s.x, s.v = s.to, 0
		live[s], count = nil, count - 1
	end
	ask(s.draw)
end

local function tick(self, dt)
	dt = dt > STALL and FRAME or dt
	for s in pairs(live) do
		step(s, dt)
	end
	ring()
	flush()
	if count == 0 and #waits == 0 then
		self:SetScript("OnUpdate", nil)
	end
end

-- After an error: everything at its end, what waits dropped.
local function stopped()
	local list = live
	live, count, waits, due, drawn = {}, 0, {}, {}, {}
	for s in pairs(list) do
		s.x, s.v = s.to, 0
		if s.draw then
			pcall(s.draw)
		end
	end
end
local guarded = ns.Guard("motion", tick, stopped)

local function run()
	driver = driver or CreateFrame("Frame")
	if not driver:GetScript("OnUpdate") then
		driver:SetScript("OnUpdate", guarded)
	end
end

----------------------------------------
-- A spring
----------------------------------------
local Spring = {}
Spring.__index = Spring

-- At x; draw(): shows it, once a frame while it moves (its other springs' too). near: how near counts as there. pace: a share of the
-- speed. on: the frame it is seen on (nil: always): while that is out of sight it is there at once.
function ns.Spring(x, draw, near, pace, on)
	return setmetatable({ x = x, to = x, v = 0, draw = draw, near = near or 0.002, w = SPEED * (pace or 1), on = on }, Spring)
end

-- Sent to `to`; snap: there at once, drawn by the caller. kick: the speed it starts with when it stands still, a share of its own.
-- True when it moves.
function Spring:Go(to, snap, kick)
	if snap or self.on and not self.on:IsVisible() then
		if live[self] then
			live[self], count = nil, count - 1
		end
		self.x, self.to, self.v = to, to, 0
		return false
	end
	if kick and self.v == 0 and to ~= self.to then
		self.v = self.w * kick * (to - self.x)
	end
	self.to = to
	if abs(self.x - to) < 1e-6 and self.v == 0 then
		return false
	end
	if not live[self] then
		live[self], count = true, count + 1
	end
	run()
	return true
end

function Spring:Moving()
	return live[self] ~= nil
end

----------------------------------------
-- Waiting
----------------------------------------
-- fn() once `seconds` have gone, on the frame then; returns what ns.Drop takes.
function ns.Wait(seconds, fn)
	local w = { at = GetTime() + seconds, fn = fn }
	waits[#waits + 1] = w
	run()
	return w
end

-- Not after all (nil: nothing waited). Returns nil.
function ns.Drop(w)
	if w then
		w.off = true
	end
end

function ns.Resting() -- test hook: whether nothing moves or waits
	return count == 0 and #waits == 0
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
