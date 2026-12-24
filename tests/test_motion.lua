-- motion: the settings' one kind of movement (Core/Motion.lua; round 75, "Crisp", 24 Dec 2026, docs/decisions/settings-feel.md): there in
-- about a tenth of a second with no bounce, sent elsewhere at any moment without a stop or a jump; and nothing runs while nothing
-- moves or waits.

local function load()
	T.MockLog()
	local ns = T.Load({ cdb = {} })
	WOW.Advance(1)
	return ns
end

-- How many frames have an OnUpdate the game would run now.
local function running()
	local n = 0
	for _, f in ipairs(WOW.frames) do
		n = n + (f._scripts and f._scripts.OnUpdate and f:IsVisible() and 1 or 0)
	end
	return n
end

T.test("a value on its way: most of it gone in a tenth of a second, there soon after, never past it", function()
	local ns = load()
	local s = ns.Spring(0, nil, 0.002)
	T.ok(s:Go(1), "on its way")
	local last, at = 0, nil
	for i = 1, 60 do
		WOW.Advance(0.01)
		T.ok(s.x >= last and s.x <= 1, "forward, never past: " .. s.x)
		last = s.x
		if i == 10 then
			T.ok(s.x > 0.9, "a tenth of a second: " .. s.x)
		end
		at = at or not s:Moving() and i or nil
	end
	T.eq(s.x, 1)
	T.ok(at and at <= 30, "there, and still, within 0.3 s: " .. tostring(at))
end)

T.test("turned on its way: it goes on from where it is at the speed it has", function()
	local ns = load()
	local s = ns.Spring(0, nil, 0.002)
	s:Go(1)
	WOW.Advance(0.04)
	local x, v = s.x, s.v
	T.ok(x > 0.3 and x < 0.9 and v > 0, "half way")
	s:Go(0)
	T.eq(s.x .. " " .. s.v, x .. " " .. v, "no jump, no stop")
	WOW.Advance(0.6)
	T.eq(s.x, 0)
	s:Go(1, true)
	T.ok(s.x == 1 and not s:Moving(), "snap: at once")
end)

T.test("nothing runs while nothing moves or waits; a wait runs once, a dropped one never; out of sight there is no motion", function()
	local ns = load()
	local rest = running()
	T.ok(ns.Resting(), "at rest after the login")
	local s, n, dropped = ns.Spring(0), 0, 0
	s:Go(1)
	T.ok(not ns.Resting() and running() == rest + 1, "one script, whatever moves")
	ns.Spring(0):Go(1)
	T.eq(running(), rest + 1)
	WOW.Advance(1)
	T.ok(ns.Resting() and running() == rest, "asleep again")
	ns.Wait(0.2, function()
		n = n + 1
	end)
	local w = ns.Wait(0.2, function()
		dropped = dropped + 1
	end)
	T.eq(ns.Drop(w), nil)
	WOW.Advance(0.1)
	T.eq(n, 0, "not yet")
	WOW.Advance(1)
	T.eq(n .. " " .. dropped, "1 0")
	T.eq(running(), rest, "asleep after the wait")
	local f = CreateFrame("Frame", nil, UIParent)
	f:Hide()
	local hid = ns.Spring(0, nil, 0.002, 1, f)
	T.ok(not hid:Go(1) and hid.x == 1 and ns.Resting(), "nobody sees it: there")
end)

T.test("several values with one draw: drawn once a frame; a draw that fails stops the clock with everything at its end", function()
	local ns = load()
	local n = 0
	local function draw()
		n = n + 1
	end
	local a, b = ns.Spring(0, draw), ns.Spring(0, draw)
	a:Go(1)
	b:Go(1)
	WOW.Advance(0.01)
	T.eq(n, 1)
	WOW.Advance(1)
	T.ExpectErrors()
	local c = ns.Spring(0, function()
		error("draw probe", 0)
	end)
	local d = ns.Spring(0)
	c:Go(1)
	d:Go(1)
	WOW.Advance(0.05)
	T.eq(#ns.errors, 1, "kept once")
	T.ok(ns.Resting() and c.x == 1 and d.x == 1, "at their ends, asleep")
	d:Go(0)
	WOW.Advance(1)
	T.eq(d.x, 0, "and it runs again")
end)
