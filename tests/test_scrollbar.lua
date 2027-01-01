-- - scrollbar: the scroll bars in both looks (Core/ScrollBar.lua, ScrollThread.lua): the thread's front with the pane, its tail snapping in, in
-- the hand and at rest; the plain bar's light and groove; the setting; the colours on the page and the panels.
local function open(look, sel)
	T.MockLog()
	local ns = T.Load({ db = { scrollLook = look }, cdb = { selected = sel or 7261 } })
	ns.Show()
	WOW.Advance(1)
	return ns, ns.F.listThumb
end

local function wheel(ns, n)
	for _ = 1, math.abs(n) do
		WOW.RunScript(ns.F.list, "OnMouseWheel", n > 0 and -1 or 1)
	end
end

-- What shows of each stitch's own picture.
local function stitches(bar)
	local out = {}
	for _, s in ipairs(bar.looks.thread.slots) do
		if s.body:IsShown() then
			out[#out + 1] = s
		end
	end
	return out
end

T.test("sewn along: a loop stands off the page in front, in a track's own stitches, never back or sideways", function()
	local ns, bar = open("thread")
	local p = bar.looks.thread
	T.eq(ns.ScrollLooks.thread.length(bar.run), p.long * p.st - ns.Layout.scroll.thread.gap, "as long as its stitches")
	T.ok(p.long < p.n, "with room to go")
	wheel(ns, 3)
	local most, was = 0, p.lo
	for _ = 1, 90 do
		WOW.Advance(1 / 60)
		T.ok(p.lo >= was - 1e-9, "never back")
		T.ok(p.lo >= 0 and p.hi <= p.n + 1e-9, "on its track")
		was = p.lo
		for _, s in ipairs(stitches(bar)) do
			for _, t in ipairs(s.parts) do
				T.ok(t:GetNumPoints() == 0 or select(4, t:GetPoint(1)) == bar.x, "straight up and down")
			end
			most = math.max(most, p.h[s.i] or 0)
		end
	end
	T.ok(most > 0.8, "a loop stood off the page")
	T.ok(was > 0, "it went")
end)

T.test("its front goes with the pane from notch to notch, never back; its tail drags behind and snaps in", function()
	local ns, bar = open("thread")
	local p, limit = bar.looks.thread, ns.Layout.scroll.thread.most
	local function go(n)
		local way = n > 0 and 1 or -1
		wheel(ns, n)
		local most, last, landed, was, off, shut, close = 0, 0, 0, p.to, 0, 0, 0
		local front, sewn = n > 0 and p.hi or p.lo, 0
		for i = 1, 60 do
			WOW.Advance(1 / 60)
			if i == 1 then
				T.ok((p.ending - p.to) * way > 0, "it knows where the pane is going")
			end
			local now = n > 0 and p.hi or p.lo
			T.ok((now - front) * way >= 0, "its front never comes back, frame " .. i)
			sewn = now ~= front and i or sewn
			front = now
			if p.to ~= was then
				last, was = i, p.to
				T.ok(math.abs(p.at - p.to) <= 1.1, "its front with the pane: " .. p.at - p.to)
			end
			local gap = p.hi - p.lo - p.long
			T.ok(gap >= -1e-9 and gap < limit, "its tail behind, never past, and drawn out no further than it gives: " .. gap)
			most = math.max(most, gap)
			if gap < most / 3 and off >= most / 3 then
				close = off - gap
			elseif gap < off then
				shut = math.max(shut, off - gap)
			end
			off = gap
			if gap > 0.05 then
				landed = i
			end
		end
		T.ok(most > 0.8, "it drags: " .. most)
		T.ok(close > 0.6 * shut, "still at speed as it comes home: " .. close .. " of " .. shut)
		T.ok(landed - last <= 9, "in within 0.15 s: " .. landed - last)
		T.near(p.hi - p.lo, p.long, 1e-9, "its own length again")
		T.ok(math.abs(p.at - p.to) < 1, "in the pane's own notch")
		T.eq(p.at, math.floor(p.at), "a whole one")
		T.ok(sewn <= last + 1, "no stitch once the pane is still: " .. sewn - last)
	end
	go(4)
	go(-4)
end)
T.catches("drag(p.high, 1, went, dt)", "drag(p.high, -1, went, dt)")
T.catches("T.pull * T.pull * e.gap + 2 * T.give", "T.pull * T.pull * e.gap + 5 * T.give")
T.catches("e.gap, e.v = 0, -way * max(0, min(-way * e.v, -way * u))", "e.v = e.v")
T.catches("max(0, p.at + drawn(p.low.gap))", "max(0, p.at - drawn(p.low.gap))")
T.catches("return g / (1 + (g / T.most) ^ 4) ^ 0.25", "return g")
T.catches("return max(p.goal, to >= most - edge and most or min(ceil(to - T.slack), most - 1))", "return to")
T.catches("g.to - v\n\t\t\tg.at = g.set(v)", "0\n\t\t\tg.at = g.set(v)")

T.test("dragged, its front stays with the mouse, in the nearest notch, and doesn't shake between two", function()
	local ns, bar = open("thread")
	local p = bar.looks.thread
	local scale = ns.F.listArea:GetEffectiveScale()
	local function hand(y)
		WOW.cursorY = 1000 - ns.U(y) * scale
		WOW.Advance(1 / 60)
		WOW.Advance(1 / 60)
	end
	WOW.cursorY = 1000
	WOW.RunScript(ns.F.listGrip, "OnMouseDown", "LeftButton")
	for y = 10, 60, 10 do
		hand(y)
		WOW.Advance(0.1)
		T.ok(math.abs((p.hi - p.long) * p.st - y) <= 0.75 * p.st, "under it at " .. y)
	end
	local half = (p.goal + 0.5) * p.st
	hand(half)
	local goal = p.goal
	for _, y in ipairs({ -1, 1, -1, 1 }) do
		hand(half + y)
		T.eq(p.goal, goal, "a shake of the hand")
	end
	WOW.RunScript(ns.F.listGrip, "OnMouseUp", "LeftButton")
end)
T.catches("abs(to - p.goal) > 0.6", "abs(to - p.goal) > 0")

T.test("at rest it lies flat and off the clock, both ends in a hole; at the track's end only when the pane is", function()
	local ns, bar = open("thread")
	local p = bar.looks.thread
	for _, n in ipairs({ 1, 2, -1, 3, -2, 1, 20, -1, -20, 1 }) do
		wheel(ns, n)
		WOW.Advance(1 / 60)
		T.ok(p.clock.on, "on its way")
		for _ = 1, 120 do
			WOW.Advance(1 / 60)
		end
		T.eq(p.run, 0, "no light, no loops")
		T.eq(next(p.h), nil, "flat")
		T.eq(p.lo, math.floor(p.lo), "in a hole")
		T.eq(p.hi, p.lo + p.long, "its own length")
		local most, edge = p.n - p.long, ns.Layout.scroll.thread.edge
		T.eq(p.lo == 0, p.to <= edge, "at the top")
		T.eq(p.hi == p.n, p.to >= most - edge, "at the foot")
		T.ok(not p.clock.on, "off the clock")
	end
	local most = p.n - p.long
	for _, to in ipairs({ 2, 0.6, 0, most - 2, most - 0.6, most }) do -- just short of an end: not in its notch
		bar.ending = to / most
		ns.MoveBar(bar, bar.right, bar.top, bar.run, bar.th, to / most, true)
		WOW.Advance(1)
		T.eq(p.lo == 0, to == 0, "at the top, at " .. to)
		T.eq(p.hi == p.n, to == most, "at the foot, at " .. to)
	end
end)
T.catches("or max(floor(to + T.slack), 1))", "or floor(to + T.slack))")

T.test("no sewing but by a scroll in sight: not for a pane of another size, nor as it comes back", function()
	local ns, bar = open("thread")
	local p = bar.looks.thread
	wheel(ns, 3)
	WOW.Advance(1 / 60)
	T.ok(p.run > 0)
	ns.Hide()
	WOW.Advance(1)
	ns.Show()
	T.eq(p.run, 0, "at rest as it comes back")
	T.ok(math.abs(p.lo - p.to) < 1, "where the list is")
	T.near(p.hi - p.lo, p.long, 1e-9, "no tail behind")
	ns.MoveBar(bar, bar.right, bar.top, bar.run, bar.th, 1, false)
	T.ok(not p.clock.on, "moved out of sight: no sewing")
	T.near(p.hi, p.n, 0.2, "there at once")
	ns.MoveBar(bar, bar.right, bar.top, bar.run - 40, ns.BarLength(bar.run - 40, 0.5), 1, true)
	T.eq(p.run, 0, "another track: there at once")
	T.near(p.hi, p.n, 0.2, "at its end")
end)
T.catches("local same = seen and bar.look == picked() and bar.run == run and", "local same = bar.look == picked() and")

T.test("every track has room for it to go, however short", function()
	local ns = open("thread")
	for run = 4, 800, 7 do
		local long = ns.ScrollLooks.thread.length(run)
		T.ok(long > 0 and long < run, run .. " long: " .. long)
	end
end)
T.catches("local n = max(2, floor((run", "local n = max(1, floor((run")

T.test("the plain bar: half as long as what is seen, always; its glow goes to where it goes and goes out there, never back", function()
	local ns, bar = open("bar")
	local p, B = bar.looks.bar, ns.Layout.scroll.bar
	T.near(ns.BarLength(200, 0.5), 50, 1e-6)
	T.eq(ns.BarLength(200, 0.01), ns.Layout.thumb.minH, "never too short to take")
	for _, n in ipairs({ 3, -3 }) do
		wheel(ns, n)
		local way, most, was, bright = n > 0 and 1 or -1, 0, 0, 0
		for _ = 1, 180 do
			WOW.Advance(1 / 60)
			if p.light:GetAlpha() > 0 then
				T.near(p.light:GetHeight(), ns.U(bar.th - 2 * B.inset - 2 * B.edge), 1e-6, "never longer")
				T.near(-select(5, p.light:GetPoint(1)), ns.U(bar.top + bar.head + B.inset + B.edge), 1e-6, "on its place")
				T.near(-select(5, p.tips[2]:GetPoint(1)) + p.tips[2]:GetHeight(), ns.U(bar.top + bar.head + bar.th - B.inset), 1e-6, "to its round end")
				T.near(p.tips[2]:GetAlpha(), p.light:GetAlpha(), 1e-9, "as one")
			end
			local off = (p.mid - 0.5) * way
			T.ok(off >= -1e-9 and off <= B.drift + 1e-9, "the way it goes, not all the way: " .. off)
			T.ok(off - was < 0.35 * B.drift, "softly")
			T.ok(off >= was - 1e-9 or p.light:GetAlpha() == 0, "never back while it is seen")
			most, was, bright = math.max(most, off), off, math.max(bright, p.light:GetAlpha())
		end
		T.ok(most > 0.7 * B.drift, "seen to drift: " .. most)
		T.ok(bright > 0.5, "strong as it goes: " .. bright)
		T.eq(p.light:GetAlpha(), 0, "out at rest")
		ns.ScrollLooks.bar.paint(bar)
		T.eq(p.light:GetAlpha(), 0, "and in other colours")
		T.ok(not p.clock.on, "off the clock")
	end
	wheel(ns, 3)
	WOW.Advance(0.1)
	T.ok(-select(5, bar.wide[1].head:GetPoint(1)) < ns.U(bar.top + bar.head), "the groove wider from before its start")
end)
T.catches("p.at + (p.way - p.at) * part", "p.at + (p.way * p.warm - p.at) * part")
T.catches("run * share * B.share", "run * share")
T.catches("\t\t\tp.alpha or 0)", "\t\t\t1)")
T.catches("glow(bar, p.tips[2], b, y1,", "glow(bar, p.tips[2], y0, a,")
T.catches("ns.Smooth(p.lit) ^ 2", "0")
T.catches("p.at < 0 and -off or off", "off")

T.test("the plain bar on the page: sepia, still, no light; it goes with the page; the thread's groove as it was", function()
	local ns = open("bar")
	local bar, C = ns.F.pageThumb, ns.C
	ns.MoveBar(bar, 0, 0, 200, 60, 0)
	local p = bar.looks.bar
	T.ok(p and not p.light and not p.clock, "no light")
	local r, g, b = p.body.mid:GetVertexColor()
	T.ok(r == C.scrollSepia[1] and g == C.scrollSepia[2] and b == C.scrollSepia[3], "sepia")
	T.near(select(4, bar.wide[1].mid:GetVertexColor()), ns.Layout.scroll.bar.shade, 1e-6, "softer round it")
	local was = select(5, p.body.head:GetPoint(1))
	ns.MoveBar(bar, bar.right, bar.top, bar.run, bar.th, 1, true)
	T.near(was - select(5, p.body.head:GetPoint(1)), ns.U(bar.run - bar.th), 1e-6, "at once")
	ns.KeepSettings({ scrollLook = "thread" })
	ns.MoveBar(bar, 0, 0, 200, 60, 0)
	T.near(select(4, bar.wide[1].mid:GetVertexColor()), ns.Layout.scroll.groove.paper.shade, 1e-6, "the thread's")
	T.eq(#ns.errors, 0)
end)
T.catches("tint(p.body, C.scrollSepia, 1)", "tint(p.body, C.scrollInk, 1)")
T.catches("\t\tbar.looks[name].frame:Show()\n\t\tpaintGroove(bar)\n", "\t\tbar.looks[name].frame:Show()\n")

T.test("the setting: every bar changes at once, one look at a time; the plain bar unless picked", function()
	local ns, bar = open(nil)
	T.eq(ns.Setting("scrollLook"), "bar")
	T.ok(bar.looks.bar.frame:IsVisible() and not bar.looks.thread, "the thread not even made")
	wheel(ns, 2)
	WOW.Advance(1)
	local at, long = ns.S.listPos, bar.th
	ns.KeepSettings({ scrollLook = "thread" })
	T.ok(bar.looks.thread.frame:IsVisible() and not bar.looks.bar.frame:IsVisible(), "the thread alone")
	T.eq(ns.S.listPos, at, "the list where it was")
	T.near(bar:GetHeight(), ns.U(bar.th), 1e-6, "its grip with it")
	T.ok(bar.th ~= long, "of its own length")
	ns.KeepSettings({ scrollLook = "bar" })
	T.ok(bar.looks.bar.frame:IsVisible() and not bar.looks.thread.frame:IsVisible())
	T.eq(#ns.errors, 0)
end)
T.catches("\t\t\tnow.frame:Hide()\n", "")

T.test("the settings' page shows a list that scrolls, so that the bar is there to see; a choice changes it", function()
	local ns, bar = open("thread", 7261)
	ns.ToggleOptions()
	for _, b in ipairs(ns.F.options.nav) do
		if b.label:GetText() == "Window" then
			b:Click()
		end
	end
	WOW.Advance(1)
	T.ok(ns.ListSampled() and bar:IsVisible(), "the example list has a bar")
	T.eq(#ns.errors, 0)
end)
T.catches('long = { sample = "long" }', 'long = { sample = "kinds" }')

T.test("ink on the page's paper, gold in the panels; its middle in the middle of a pixel", function()
	local ns, bar = open("thread")
	local C, page = ns.C, ns.F.pageThumb
	local gold, warm = ns.ScrollGold(bar)
	T.ok(gold == C.scrollGold and warm == C.scrollWarm)
	T.ok(ns.ScrollGold(page) == C.scrollInk, "the page's")
	local at = (bar.area:GetRight() + bar.x) / ns.U(ns.Pixel())
	T.near(at % 1, 0.5, 1e-3, "sharp on both sides")
end)
T.catches("return bar.paper and C.scrollInk or C.scrollGold", "return C.scrollGold")
T.catches("- px / 2, (bar.area:GetRight() or 0) / L.k) + px / 2)", ", (bar.area:GetRight() or 0) / L.k))")
