-- Clean Quest Log: the scroll bars' thread (round 92, docs/decisions/scroll-bar.md): a piece of string sewn along the groove as the pane
-- scrolls. Its front end goes with the pane in whole notches, never one back: it comes up out of a hole, goes over and down the next, and the
-- loops behind are pulled tight one after another. Its tail drags behind, the further the faster, and snaps in, through the same holes. Straight up and
-- down: how far a stitch is off the page shows by its size, its light and its shade (its pictures: ScrollStitch.lua).
-- The groove, and which look is picked: ScrollBar.lua; sizes and times: L.scroll; each state of a stitch is a cell of the pictures (tools/scroll_art.py).
local _, ns = ...
local L = ns.Layout
local T, S = L.scroll.thread, ns.Stitches
local abs, ceil, exp, floor, max, min, pi = math.abs, math.ceil, math.exp, math.floor, math.max, math.min, math.pi

local thread = {}
ns.ScrollLooks.thread = thread

----------------------------------------
-- The stitches of a track
----------------------------------------
-- How many holes' pairs a track `run` long has, how far apart, and how many of them the thread is long.
local function seams(run)
	local n = max(2, floor((run + T.gap) / T.pitch + 0.5))
	return n, (run + T.gap) / n, min(T.long, max(1, floor(n * T.share + 0.5)))
end

function thread.length(run)
	local _, st, long = seams(run)
	return long * st - T.gap
end

----------------------------------------
-- How it goes
----------------------------------------
-- The notch (a whole stitch down the track) for a pane at `to`; the track's ends are only for the pane's.
local function nearest(p, to)
	local most, edge = p.n - p.long, T.edge
	if to <= edge then
		return 0
	elseif to >= most - edge then
		return most
	end
	return ns.Clamp(floor(to + 0.5), min(1, most - 1), max(1, most - 1))
end

-- The notch its front goes for as where the pane is going went `by` on: the next one that way, never one back. In the hand, the nearest.
local function aim(bar, p, by)
	local most, edge, to = p.n - p.long, T.edge, p.ending
	if bar.grip and bar.grip.dragging then
		return (abs(to - p.goal) > 0.6 or to <= 0 or to >= most) and nearest(p, to) or p.goal
	elseif by > 0 then
		return max(p.goal, to >= most - edge and most or min(ceil(to - T.slack), most - 1))
	end
	return min(p.goal, to <= edge and 0 or max(floor(to + T.slack), 1))
end

-- How far its front goes in this frame: as much of its way as the pane of its own in a glide, so that they land as one; else (in the hand)
-- at a pace of its own.
local function go(p, dt)
	local by, left, far = p.to - p.seen, p.ending - p.seen, p.goal - p.at
	local gliding = p.gliding or p.ending ~= p.to
	p.gliding = p.ending ~= p.to
	if gliding and by ~= 0 then
		return far * ns.Clamp(by / left, 0, 1)
	elseif p.gliding and p.still < 0.05 then
		return 0
	end
	local most = max(T.sew, abs(far) * T.chase) * dt
	return ns.Clamp(far, -most, most)
end

-- How far a pull of `gap` draws it out: freely at first, hardly more near T.most.
local function drawn(gap)
	local g = T.taut * gap
	return g / (1 + (g / T.most) ^ 4) ^ 0.25
end

-- Where its ends are: `low` and `high` are how far each is pulled from its place.
local function lie(p)
	p.lo, p.hi = max(0, p.at + drawn(p.low.gap)), min(p.n, p.at + p.long + drawn(p.high.gap))
end

-- There, flat, and off the clock.
local function rest(bar)
	local p = bar.looks.thread
	p.run, p.pull, p.still, p.speed, p.turn, p.at = 0, 0, 1, 0, 0, p.goal
	p.seen, p.bound, p.gliding = p.to, p.ending, false
	for _, e in ipairs({ p.low, p.high }) do
		e.gap, e.v = 0, 0
	end
	wipe(p.h)
	wipe(p.hv)
	wipe(p.tug)
	p.clock:Stop()
	if p.n then
		lie(p)
	end
end

-- One of its ends as its place went `went` on: in front it goes with that; else (behind is side -`way`) it holds, is pulled after it, the
-- further off the harder, and stops dead as it is home.
local function drag(e, way, went, dt)
	local parts, u = ceil(dt / 0.005), went / dt
	local part = dt / parts
	for _ = 1, parts do
		e.v = e.v - (T.pull * T.pull * e.gap + 2 * T.give * T.pull * e.v) * part
		e.gap = e.gap + (e.v - u) * part
		if e.gap * way <= 0 then
			e.gap, e.v = 0, -way * max(0, min(-way * e.v, -way * u)) -- home: no faster than its place goes, never past
		end
	end
	e.gap = way * min(abs(e.gap), T.far)
end

-- The loops: the one in front whole, those behind pulled tight, each with a little quiver; the last, as the tail comes up out of its hole,
-- goes over as the front did.
local function loops(p, dt, moving)
	local d, full = p.way, 1 - T.gap / p.st
	local front, tail = p.lo, p.hi
	if d > 0 then
		front, tail = tail, front
	end
	local now = ns.Clamp(d > 0 and ceil(front) - 1 or floor(front), 0, p.n - 1)
	local from = p.now or now
	p.now = now
	local done = d > 0 and front - now or now + 1 - front
	local parts = ceil(dt / 0.005)
	local part = dt / parts
	local busy = false
	for i = max(0, floor(p.lo) - 1), min(p.n - 1, ceil(p.hi)) do
		local h, v = p.h[i] or 0, p.hv[i] or 0
		if i + full <= p.lo or i >= p.hi then
			h, v = 0, 0
		else
			local far = max(0, (now - i) * d + done - 0.25) / T.tight
			local want = p.run * exp(-far * far)
			local w, z = 2 * pi * (want > h and T.up or T.down), want > h and 1 or T.quiver
			for _ = 1, parts do
				v = v + ((want - h) * w * w - 2 * z * w * v) * part
				h = h + v * part
			end
			if moving and (i - from) * d >= 0 and (now - i) * d >= 0 then -- sewn since the last frame: it stood up already
				h, v = max(h, min(i == now and p.run or want, p.turn > 0 and h + dt / 0.05 or 1)), max(0, v)
			end
		end
		p.h[i], p.hv[i] = ns.Clamp(h, -0.05, 1.1), v
		busy = busy or abs(h) > 0.01 or abs(v) > 0.05
	end
	local last = ns.Clamp(d > 0 and floor(tail) or ceil(tail) - 1, 0, p.n - 1)
	local gone = d > 0 and (tail - last) / full or 1 - (tail - last) / full
	if gone > 0 and gone < 1 and last ~= now then
		local h, flat = p.pull * T.tail * ns.Smooth(min(1, gone / 0.3)), p.h[last]
		p.h[last], p.hv[last] = p.turn > 0 and min(h, flat + dt / 0.05) or h, 0
	end
	return busy
end

-- The holes that an end went through, from a to b.
local function tug(p, a, b)
	local full = 1 - T.gap / p.st
	a, b = min(a, b), max(a, b)
	for i = max(0, floor(a)), min(p.n - 1, floor(b)) do
		if i > a and i <= b then
			p.tug[2 * i] = 0.45
		end
		if i + full > a and i + full <= b then
			p.tug[2 * i + 1] = 0.45
		end
	end
end

local function step(bar, dt)
	local p = bar.looks.thread
	if dt <= 0 then
		return
	end
	local lo, hi = p.lo, p.hi
	if p.ending ~= p.bound then
		p.goal, p.bound = aim(bar, p, p.ending - p.bound), p.ending
	end
	local went = go(p, dt)
	p.at, p.seen = p.at + went, p.to
	if abs(p.goal - p.at) < 1e-6 then
		p.at = p.goal
	end
	local moving = went ~= 0
	if moving then
		local way = went > 0 and 1 or -1
		p.way, p.still, p.turn = way, 0, way ~= p.way and 0.1 or p.turn -- (turned round, what was the tail comes up in a few frames)
	else
		p.still = p.still + dt
	end
	p.turn = max(0, p.turn - dt)
	local still = p.still >= 0.05
	drag(p.low, -1, went, dt)
	drag(p.high, 1, went, dt)
	lie(p)
	local behind = p.low.gap ~= 0 or p.high.gap ~= 0
	p.speed = abs(went) * p.st / dt
	p.run = p.run + ((still and 0 or 1) - p.run) * (1 - exp(-dt / (still and 0.06 or 0.015)))
	p.pull = p.pull + ((behind and 1 or 0) - p.pull) * (1 - exp(-dt / (behind and 0.03 or 0.06)))
	for j, k in pairs(p.tug) do
		p.tug[j] = k > 0.02 and k * exp(-dt / 0.09) or nil
	end
	tug(p, lo, p.lo)
	tug(p, hi, p.hi)
	local busy = loops(p, dt, moving)
	if still and not (busy or behind) and max(p.run, p.pull) < 0.01 then
		rest(bar)
	end
	S.draw(bar, p)
end

----------------------------------------
-- The look (ns.ScrollLooks)
----------------------------------------
function thread.build(bar)
	local f = CreateFrame("Frame", nil, bar)
	local p = { frame = f, slots = {}, holes = {}, h = {}, hv = {}, tug = {}, low = {}, high = {}, way = 1 }
	bar.looks.thread = p
	p.clock = ns.Watch("scroll thread", function(dt)
		step(bar, dt)
	end, function()
		rest(bar)
	end)
	rest(bar)
end

-- For another track, or as the pane was put elsewhere: there at once.
function thread.lay(bar)
	local p = bar.looks.thread
	p.n, p.st, p.long = seams(bar.run)
	p.now = nil
	local new = S.lay(bar, p)
	p.to = bar.at * (p.n - p.long)
	p.ending = p.to
	if not p.goal or p.goal > p.n - p.long or abs(p.goal - p.to) >= 1 then -- (else it stays in the notch it is in)
		p.goal = nearest(p, p.to)
	end
	rest(bar)
	if new then
		S.paint(bar) -- it draws
	else
		S.draw(bar, p)
	end
end

function thread.move(bar)
	local p = bar.looks.thread
	p.to, p.ending = bar.at * (p.n - p.long), (bar.ending or bar.at) * (p.n - p.long)
	p.clock:Go()
end

thread.rest, thread.paint = rest, S.paint
