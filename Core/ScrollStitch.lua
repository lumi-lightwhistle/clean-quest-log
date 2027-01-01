-- Clean Quest Log: the pictures of the scroll bars' thread (round 92, docs/decisions/scroll-bar.md): a stitch's shade, itself, its twist and its
-- light, each state of it a cell of the pictures (tools/scroll_art.py), and the holes it goes through. Only what changed is touched, as it is
-- drawn in every frame of a scroll. How it goes: ScrollThread.lua; sizes: L.scroll.thread.
local _, ns = ...
local L, C, U = ns.Layout, ns.C, ns.U
local T = L.scroll.thread
local ceil, exp, floor, max, min, abs = math.ceil, math.exp, math.floor, math.max, math.min, math.abs

local S = {}
ns.Stitches = S

----------------------------------------
-- Its pictures
----------------------------------------
-- One stitch's: its shade on the page, itself, its twist, the light a tint can't give it. Made once for each that showed.
local function slot(f)
	local function part(art, sub)
		local t = ns.Free(f:CreateTexture(nil, "ARTWORK", nil, sub))
		if art then
			ns.Media(t, art)
		end
		return t
	end
	local s = { shade = part("ScrollShade", 0), body = part("ScrollThread", 1), twist = part(nil, 2), light = part("ScrollThread", 3) }
	s.twist:SetTexture(ns.MEDIA .. "ScrollStrand", "REPEAT", "REPEAT")
	s.light:SetBlendMode("ADD")
	s.parts = { s.shade, s.body, s.twist, s.light }
	return s
end

local function show(s, on)
	if s.on ~= on then
		s.on = on
		for _, t in ipairs(s.parts) do
			t:SetShown(on)
		end
	end
end

local function strong(t, a)
	if t.a ~= a then
		t.a = a
		t:SetAlpha(a)
	end
end

-- How thick it is, `h` of a loop's height off the page, in the pictures' pixels from its middle.
local function thick(h)
	return T.half + T.near * 30 * (1 - exp(-T.high * max(h, 0) / 30))
end

-- Stitch i where it lies: its pictures, of the cells' size, from its hole down.
local function put(bar, p, s, i)
	s.i = i
	local y, k = bar.top + i * p.st, (p.st - T.gap) / T.full
	for _, d in ipairs({ { s.shade, T.shade }, { s.body, T.body }, { s.light, T.body } }) do
		d[1]:SetPoint("TOP", bar.area, "TOPRIGHT", bar.x, -U(y - d[2].over * k))
		d[1]:SetHeight(U(d[2].h * k))
	end
	s.cell, s.y0 = nil, nil
end

-- The cell of a stitch shown from u0 to u1 of its length, h high.
local function cell(u0, u1, h)
	local level, n, state = floor(ns.Clamp(h, 0, 1) * (T.levels - 1) + 0.5), T.states, nil
	if u0 > 0 then
		state = n + ns.Clamp(floor(u0 * n + 0.5), 1, n - 1)
	elseif u1 < 1 then
		state = ns.Clamp(floor(u1 * n + 0.5), 1, n) - 1
	else
		state = n
	end
	return level * 2 * n + state, level / (T.levels - 1)
end

-- Stitch i, its part between lo and hi (the thread's ends, in stitches), h high, `new` how fresh it is.
local function stitch(bar, p, i, h, new)
	local s = p.slots[i % #p.slots + 1]
	local full = 1 - T.gap / p.st
	local u0, u1 = max(0, (p.lo - i) / full), min(1, (p.hi - i) / full)
	if u1 - u0 < 0.02 then
		show(s, false)
		return
	end
	show(s, true)
	if s.i ~= i then
		put(bar, p, s, i)
	end
	local at, flat = cell(u0, u1, h)
	local wide = floor(thick(h) / thick(flat) * 50 + 0.5) / 50
	if s.cell ~= at then
		s.cell = at
		local x, y = at % T.cols, floor(at / T.cols)
		for _, t in ipairs(s.parts) do
			if t ~= s.twist then
				t:SetTexCoord(x / T.cols, (x + 1) / T.cols, y / T.rows, (y + 1) / T.rows)
			end
		end
	end
	if s.wide ~= wide then
		s.wide = wide
		s.shade:SetWidth(U(T.shade.w * wide))
		s.body:SetWidth(U(T.body.w * wide))
		s.light:SetWidth(U(T.body.w * wide))
	end
	-- its twist, which goes with the thread: it shows on a loop, and on all of it while it runs, but for a thread too fast to see it
	local y0, y1 = (i + u0 * full) * p.st + T.twist.inset, (i + u1 * full) * p.st - T.twist.inset
	local a = (bar.paper and T.twist.paper or T.twist.a) * max(ns.Clamp((thick(h) - 2.5) / 1.6, 0, 1), 0.85 * max(p.run, p.pull)) * ns.Clamp(1 - (p.speed - T.twist.slow) / (T.twist.fast - T.twist.slow), 0.25, 1)
	if y1 - y0 < 0.5 or a < 0.005 then
		strong(s.twist, 0)
	else
		strong(s.twist, floor(a * 200 + 0.5) / 200)
		local front = (p.way > 0 and p.hi or p.lo) * p.st
		local v, w = ((y0 - front) / T.twist.long) % 1, ns.Px(2 * thick(h) * 0.85)
		if s.y0 ~= y0 then
			s.twist:SetPoint("TOP", bar.area, "TOPRIGHT", bar.x, -U(bar.top + y0))
		end
		if s.y0 ~= y0 or s.y1 ~= y1 or s.w ~= w then
			s.twist:SetSize(U(w), U(y1 - y0))
		end
		if s.v ~= v or s.y0 ~= y0 or s.y1 ~= y1 then
			s.twist:SetTexCoord(0, 1, v, v + (y1 - y0) / T.twist.long)
		end
		s.y0, s.y1, s.w, s.v = y0, y1, w, v
	end
	new = floor(new * 32 + 0.5) / 32
	if s.new ~= new then
		s.new = new
		local g, w = p.gold, p.warm
		local k = T.warm * new
		local red, green, blue = (g[1] + (w[1] - g[1]) * k) * T.tint, (g[2] + (w[2] - g[2]) * k) * T.tint, (g[3] + (w[3] - g[3]) * k) * T.tint
		s.body:SetVertexColor(min(1, red), min(1, green), min(1, blue))
		s.light:SetVertexColor(max(0, red - 1), max(0, green - 1), max(0, blue - 1)) -- what a tint can't make brighter is added
	end
end

-- The holes: wider where the thread goes through, and for a moment as an end of it does.
local function holes(bar, p)
	for j = 0, 2 * p.n - 1 do
		local y = floor(j / 2) + (j % 2) * (1 - T.gap / p.st)
		local r = (y >= p.lo - 0.02 and y <= p.hi + 0.02 and T.hole.on or T.hole.off) + T.hole.more * (p.tug[j] or 0)
		r = floor(r * 20 + 0.5) / 20
		local t = p.holes[j + 1]
		if t.r ~= r then
			t.r = r
			t:SetSize(U(4 * r), U(4 * r)) -- (the picture is four times as wide as its hole's half)
			t.lip:SetSize(U(4 * r), U(4 * r))
		end
	end
end

-- Pictures for n stitches, none of them lying anywhere yet.
local function room(bar, p, n)
	for _ = #p.slots + 1, n do
		local s = slot(p.frame)
		strong(s.shade, bar.paper and T.shade.paper or T.shade.a)
		p.slots[#p.slots + 1] = s
	end
	for _, s in ipairs(p.slots) do
		s.i = nil
	end
end

-- The thread as it lies: `lo` to `hi` its ends, in stitches; `h`: how high each stands; `run`, `pull`: how much it goes, and is pulled.
function S.draw(bar, p)
	local first, last = max(0, floor(p.lo)), min(p.n - 1, ceil(p.hi) - 1)
	if last - first >= #p.slots then -- drawn out further than ever
		room(bar, p, last - first + 1)
	end
	local front = p.way > 0 and p.hi or p.lo
	for i = first, last do
		local far = abs(front - i - 0.5) / T.fresh
		stitch(bar, p, i, p.h[i] or 0, p.run * exp(-far * far))
	end
	for _, s in ipairs(p.slots) do
		if not s.i or s.i < first or s.i > last then
			show(s, false)
		end
	end
	holes(bar, p)
	ns.WidenGroove(bar, p.lo * p.st, p.hi * p.st)
end

-- The pictures of a track of p.n stitches, its holes in their places: whether some are new, to be painted.
function S.lay(bar, p)
	room(bar, p, p.long + 1)
	local new = not p.gold or #p.holes < 2 * p.n
	for j = #p.holes + 1, 2 * p.n do
		local t, lip = ns.Free(p.frame:CreateTexture(nil, "BORDER", nil, 0)), ns.Free(p.frame:CreateTexture(nil, "BORDER", nil, 1))
		ns.Media(t, "ScrollHole")
		ns.Media(lip, "ScrollHoleLit")
		lip:SetBlendMode("ADD")
		lip:SetPoint("CENTER", t, "CENTER", 0, 0)
		t.lip, p.holes[j] = lip, t
	end
	for j, t in ipairs(p.holes) do
		t:SetShown(j <= 2 * p.n)
		t.lip:SetShown(j <= 2 * p.n)
		t:SetPoint("CENTER", bar.area, "TOPRIGHT", bar.x, -U(bar.top + floor((j - 1) / 2) * p.st + ((j - 1) % 2) * (p.st - T.gap)))
	end
	return new
end

-- In the theme's colours, on the page or a panel.
function S.paint(bar)
	local p = bar.looks.thread
	p.gold, p.warm = ns.ScrollGold(bar)
	for _, s in ipairs(p.slots) do
		s.new = nil
		strong(s.shade, bar.paper and T.shade.paper or T.shade.a)
	end
	local dark, light = bar.paper and C.scrollInk or C.scrollShade, (bar.paper and L.scroll.groove.paper or L.scroll.groove.dark).light
	for _, t in ipairs(p.holes) do
		t:SetVertexColor(dark[1], dark[2], dark[3], bar.paper and T.hole.paper or 1)
		t.lip:SetVertexColor(light[1], light[2], light[3])
	end
	if p.n then
		S.draw(bar, p)
	end
end
