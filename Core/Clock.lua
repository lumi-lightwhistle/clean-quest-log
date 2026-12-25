-- Clean Quest Log: the one clock. What of ours runs each frame, once in the next one, or a moment later is on it: first what moves, in
-- the order it was set off, then what follows something, so it is never a frame behind. Each is guarded: an error ends that one alone,
-- is kept once, and what it left half done is put right. The clock itself stands still while nothing is on it. What waits longer, or
-- for good, has the game's timers (ns.After, ns.Every: Core/Core.lua).
local _, ns = ...
local min = math.min

local moves, eyes = {}, {} -- what runs, in the order set off (eyes: what follows); one that ended keeps its place till the frame is over
local shows = {} -- what the game runs while a frame of ours is in sight (ns.WhileShown)
local waits = {} -- what is to run once, later: { at, area, fn }, off once it has or was dropped
local driver = CreateFrame("Frame")

----------------------------------------
-- A frame
----------------------------------------
-- The list without those that are over.
local function sweep(list, over)
	local n = 0
	for i = 1, #list do
		local r = list[i]
		if over(r) then
			r.listed = nil
		else
			n = n + 1
			list[n] = r
		end
	end
	for i = #list, n + 1, -1 do
		list[i] = nil
	end
end

local function ended(r)
	return not r.on
end

local function off(w)
	return w.off
end

-- One frame of r. What it does itself about going on (r:Go, r:Stop) counts before what it returns.
local function run(r, dt, el)
	r.on = nil
	local ok, more = ns.Try(r.area, r.fn, dt, el)
	if not ok then
		r.on = false
		if r.mend then
			ns.Try(r.area, r.mend)
		end
	elseif r.on == nil then
		r.on = more and true or false
	end
end

local function all(list, dt, el)
	for i = 1, #list do -- (one set off meanwhile: from the next frame on)
		if list[i].on then
			run(list[i], dt, el)
		end
	end
end

-- What a frame counts as: a long one (the game stood still) as twice the one before it at most, so nothing on its way jumps, and at a
-- steady low rate each soon in full.
local STALL, FRAME = 0.06, 0.016
local function counts(el, before)
	return el > STALL and min(el, 2 * (before or FRAME)) or el
end

local dt -- the last one's
local function tick(self, el)
	dt = counts(el, dt)
	all(moves, dt, el)
	all(eyes, dt, el)
	local now = waits[1] and GetTime()
	for i = 1, #waits do
		local w = waits[i]
		if not w.off and w.at <= now then
			w.off = true
			ns.Try(w.area, w.fn)
		end
	end
	sweep(moves, ended)
	sweep(eyes, ended)
	sweep(waits, off)
	if not (moves[1] or eyes[1] or waits[1]) then
		self:SetScript("OnUpdate", nil)
	end
end

local function start()
	if not driver:GetScript("OnUpdate") then
		dt = nil
		driver:SetScript("OnUpdate", tick)
	end
end

----------------------------------------
-- Each frame
----------------------------------------
local Run = {}
Run.__index = Run

function Run:Go()
	self.on = true
	if not self.listed then
		self.listed = true
		self.list[#self.list + 1] = self
	end
	start()
end

function Run:Stop()
	self.on = false
end

-- fn(dt, el) in the next frame once r:Go() was called (however often), and in each one after that for as long as it returns true, or till
-- r:Stop(). dt: the seconds gone (el: with all of the game's standstill in them); r.on: whether it is to run; mend(): after an error in fn.
function ns.EachFrame(area, fn, mend)
	return setmetatable({ area = area, fn = fn, mend = mend, on = false, list = moves }, Run)
end

-- The same till r:Stop(), after all that moves: it follows something (the pointer, the game's map), nothing is on its way by it.
function ns.Watch(area, fn, mend)
	local r = ns.EachFrame(area, function(dt)
		fn(dt)
		return true
	end, mend)
	r.list = eyes
	return r
end

-- fn(dt, first) in each frame in which f is in sight (first: it has just come); after an error: again from when it shows anew. The game runs
-- it, by a frame of its own on f: it alone knows every way in which a frame leaves sight, or comes back (its parent swapped for another).
function ns.WhileShown(f, area, fn, mend)
	local eye, first = CreateFrame("Frame", nil, f), true -- (f's own scripts are its own)
	local r = ns.Watch(area, function(gone)
		local new = first
		first = false
		fn(gone, new)
	end, mend)
	r.on, r.eye = true, eye
	local gone
	eye:SetScript("OnShow", function()
		r.on, first, gone = true, true, nil
	end)
	eye:SetScript("OnUpdate", function(_, el)
		gone = counts(el, gone)
		if r.on then
			run(r, gone, el)
		end
	end)
	shows[#shows + 1] = r
end

----------------------------------------
-- A moment later
----------------------------------------
-- fn() in the frame in which `seconds` have gone; returns what ns.Drop takes.
function ns.Wait(seconds, area, fn)
	local w = { at = GetTime() + seconds, area = area, fn = fn }
	waits[#waits + 1] = w
	start()
	return w
end

-- Not after all (nil: nothing waited). Returns nil.
function ns.Drop(w)
	if w then
		w.off = true
	end
end

-- The areas of what runs now, in order. moving: without what only follows.
function ns.Running(moving)
	local list = {}
	for _, runs in ipairs(moving and { moves } or { moves, eyes, shows }) do
		for _, r in ipairs(runs) do
			if r.on and (not r.eye or r.eye:IsVisible()) then
				list[#list + 1] = r.area
			end
		end
	end
	return list
end

function ns.Resting() -- test hook: nothing is on its way, nothing waits
	for _, w in ipairs(waits) do
		if not w.off then
			return false
		end
	end
	return #ns.Running(true) == 0
end
