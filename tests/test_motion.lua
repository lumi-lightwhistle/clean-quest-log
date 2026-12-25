-- motion: the one clock (Core/Clock.lua): what runs each frame is on it in the order it was set off, and nothing runs while nothing moves or
-- waits; and the settings' one kind of movement (Core/Motion.lua; round 75, "Crisp", 24 Dec 2026, docs/decisions/settings-feel.md): there in
-- about a tenth of a second with no bounce, sent elsewhere at any moment without a stop or a jump.

local function load()
	T.MockLog()
	local ns = T.Load({ cdb = {} })
	WOW.Advance(2) -- (past the preloading)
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
-- the settings glide slowly
T.catches("local SPEED = 45\n", "local SPEED = 15\n")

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
-- a value sent elsewhere on its way stops first
T.catches("self.to = to\n\tif abs(", "self.to, self.v = to, 0\n\tif abs(")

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
	ns.Wait(0.2, "probe", function()
		n = n + 1
	end)
	local w = ns.Wait(0.2, "probe", function()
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
-- the clock runs on with nothing to move
T.catches('\tif not (moves[1] or eyes[1] or waits[1]) then\n\t\tself:SetScript("OnUpdate", nil)\n\tend\n', "")

T.test("several values with one draw: drawn once a frame", function()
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
end)

T.test("a draw or a wait that fails: kept once, its values where they were going; the others, and what waits, go on", function()
	T.ExpectErrors()
	local ns = load()
	local tries, n, waited = 0, 0, 0
	local bad = ns.Spring(0, function()
		tries = tries + 1
		error("draw probe", 0)
	end)
	local good = ns.Spring(0, function()
		n = n + 1
	end)
	ns.Wait(0.3, "waited", function()
		waited = waited + 1
	end)
	ns.Wait(0.2, "bad wait", function()
		error("wait probe", 0)
	end)
	bad:Go(1)
	good:Go(1)
	WOW.Advance(0.01)
	T.eq(tries, 2, "tried, and once more at its end")
	T.ok(bad.x == 1 and not bad:Moving(), "there")
	T.ok(n == 1 and good:Moving() and good.x < 1, "the other on its way")
	WOW.Advance(1)
	T.eq(tries, 2, "not every frame")
	T.eq(good.x, 1)
	T.eq(waited, 1, "what waited came")
	T.ok(ns.Resting(), "asleep")
	T.eq(#ns.errors, 2)
	T.eq(ns.errors[1].area .. ", " .. ns.errors[2].area, "bad wait, motion", "each by its name")
	T.eq(ns.errors[1].count + ns.errors[2].count, 2, "and once")
	bad:Go(0)
	WOW.Advance(0.01)
	T.eq(tries, 4, "sent elsewhere: asked again")
end)
-- a failing draw's values stay half way
T.catches("\t\t\tfor _, s in ipairs(g) do\n\t\t\t\tland(s)\n\t\t\tend\n", "")
-- a failing draw stops everybody's
T.catches("local ok, more = ns.Try(r.area, r.fn, dt, el)", "local ok, more = true, r.fn(dt, el)")
-- a failing wait stops everybody's
T.catches("ns.Try(w.area, w.fn)", "w.fn()")

----------------------------------------
-- The clock itself (Core/Clock.lua)
----------------------------------------
T.test("on the clock: in the order set off, once a frame; one set off meanwhile from the next frame on; its own Go or Stop counts", function()
	local ns = load()
	local said = {}
	local function say(w, more)
		return function()
			said[#said + 1] = w
			return more
		end
	end
	local a, b, late = ns.EachFrame("a", say("a", true)), nil, ns.EachFrame("late", say("late"))
	b = ns.EachFrame("b", function()
		late:Go()
		return say("b", true)()
	end)
	b:Go()
	a:Go()
	b:Go()
	local function frame()
		said = {}
		WOW.NextFrame()
		return table.concat(said, " ")
	end
	T.eq(frame(), "b a", "in the order set off, each once")
	T.eq(frame(), "b a late", "what one of them set off: a frame later")
	b:Stop()
	T.eq(frame(), "a", "stopped")
	b:Go()
	T.eq(frame(), "a b", "again: behind those that run")
	a:Stop()
	b:Stop()
	T.eq(frame(), "late")
	T.eq(frame(), "")
	local n = 0
	local own
	own = ns.EachFrame("own", function()
		n = n + 1
		if n < 3 then
			own:Go() -- as good as returning true
		else
			own:Stop()
			return true -- it stopped itself: that counts
		end
	end)
	own:Go()
	WOW.Advance(1)
	T.eq(n, 3)
	T.ok(ns.Resting())
end)
-- one set off meanwhile runs in the same frame
T.catches("for i = 1, #list do -- (one set off meanwhile: from the next frame on)\n", "local i = 0\n\twhile i < #list do\n\t\ti = i + 1\n")
-- a run that stops itself runs on
T.catches("elseif r.on == nil then\n\t\tr.on = more", "else\n\t\tr.on = more")

T.test("on the clock: what follows something looks after all that moves has moved, whichever was set off first", function()
	local ns = load()
	local x, seen = 0, nil
	ns.Watch("eye", function()
		seen = x
	end):Go()
	ns.EachFrame("mover", function()
		x = x + 1
		return x < 3
	end):Go()
	WOW.NextFrame()
	T.eq(seen, 1, "not a frame behind")
	T.ok(not ns.Resting(), "on its way")
	WOW.Advance(1)
	T.eq(x .. " " .. seen, "3 3")
	T.ok(ns.Resting(), "what only follows is no movement")
end)
-- the map docks at one place, then a request of the same frame turns it to another
T.catches("\tr.list = eyes\n", "")

T.test("a frame in which the game stood still: nothing on its way jumps; at a steady low rate all keep their time", function()
	local ns = load()
	local got, el = {}, nil
	local function probe(dt, all)
		T.eq(all, el, "with the standstill")
		got[#got + 1] = ("%.3f"):format(dt)
		return true
	end
	local function frames(list)
		got = {}
		for _, seconds in ipairs(list) do
			el = seconds
			for _, f in ipairs(WOW.frames) do
				if f._scripts and f._scripts.OnUpdate and f:IsVisible() then
					WOW.RunScript(f, "OnUpdate", seconds)
				end
			end
		end
		return table.concat(got, ", ")
	end
	local r = ns.EachFrame("probe", probe)
	r:Go()
	T.eq(frames({ 0.02, 0.4, 0.02 }), "0.020, 0.040, 0.020", "a stutter: twice the frame before")
	r:Stop()
	frames({ 0.02 })
	r:Go()
	T.eq(frames({ 0.08, 0.08, 0.08, 0.08 }), "0.032, 0.064, 0.080, 0.080", "a steady 12 a second, set off anew")
	r:Stop()
	local f = CreateFrame("Frame", nil, UIParent)
	ns.WhileShown(f, "probe", function(dt)
		got[#got + 1] = ("%.3f"):format(dt)
	end)
	T.eq(frames({ 0.08, 0.08, 0.08 }), "0.032, 0.064, 0.080", "what runs while a frame shows")
	f:Hide()
	f:Show()
	T.eq(frames({ 0.08 }), "0.032", "and shown anew")
end)
-- a standstill makes what moves jump
T.catches("return el > STALL and min(el, 2 * (before or FRAME)) or el", "return el")
-- at a low rate all of it moves at a fifth of its speed
T.catches("min(el, 2 * (before or FRAME))", "FRAME")

T.test("the log open and at rest, each frame: the scroll bars that show and the docked map, and nothing else", function()
	T.MockLog()
	T.FakeQuestie()
	local w = T.FakeMap()
	local ns = T.Load({ cdb = { selected = 6184 } })
	local function runs()
		WOW.Advance(2)
		T.ok(ns.Resting(), "at rest")
		return table.concat(ns.Running(), ", ")
	end
	ns.Show()
	w.deliver()
	w.deliver()
	T.ok(ns.MapDock.Docked(), "docked")
	T.eq(runs(), "map watch, scroll bar, title bar", "the list")
	ns.PickQuest(6184)
	T.eq(runs(), "map watch, scroll bar, scroll bar, scroll bar, title bar", "a quest's page, and its chain's two views")
	ns.Hide()
	T.eq(runs(), "", "shut: nothing")
end)
-- the watch over the docked map goes on with the window shut
T.catches("\t\tD.watch:Stop()\n", "")

T.test("run while a frame is in sight: however it comes there and leaves; failed, again from its next show", function()
	T.ExpectErrors()
	local ns = load()
	local n, bad = 0, false
	local there, away = CreateFrame("Frame", nil, UIParent), CreateFrame("Frame", nil, UIParent)
	away:Hide()
	local f = CreateFrame("Frame", nil, away)
	ns.WhileShown(f, "probe", function()
		n = n + 1
		if bad then
			error("probe")
		end
	end)
	local function in2()
		n = 0
		WOW.NextFrame()
		WOW.NextFrame()
		return n
	end
	T.eq(in2(), 0, "out of sight")
	f:SetParent(there)
	T.eq(in2(), 2, "another parent, in sight")
	T.ok(ns.Resting(), "nothing is on its way by it")
	f:Hide()
	T.eq(in2(), 0, "hidden")
	f:Show()
	T.eq(in2(), 2)
	bad = true
	T.eq(in2(), 1, "failed: no more of it")
	T.eq(#ns.errors, 1)
	bad = false
	T.eq(in2(), 0)
	f:Hide()
	f:Show()
	T.eq(in2(), 2, "shown anew: again")
end)
-- what failed while its frame showed never runs again
T.catches("r.on, first, gone = true, true, nil", "first = true")
