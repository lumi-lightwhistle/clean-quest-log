-- rings (one look for every ping: the user's picks, 23 Dec 2026, docs/decisions/map-light.md): the rings round a goal's
-- places on the map, or one line round its crowd (UI/Map/RingRules.lua, UI/Map/MapRings.lua): which places are one,
-- when they are a crowd; the line's grid: where it lies all the way in, no gap and no overlap, nothing past the map's edge;
-- few pieces touched, none in the frame it is asked for. When the pointer lights a place (Logic.CalmLight), how one light turns to the next (Logic.Glide).

local W, H = 1000, 600
local R = { near = 60, pad = 20, least = 30, many = 4, big = 110, line = 46 }

local function rules()
	T.MockLog()
	return T.Load().Logic
end

-- { x, y } in points of the W x H map, as shares of it.
local function pts(list)
	local out = {}
	for i, p in ipairs(list) do
		out[i] = { p[1] / W * 100, p[2] / H * 100 }
	end
	return out
end

----------------------------------------
-- What is ringed
----------------------------------------
T.test("places near each other, by way of others too, are one ring, clear of them all; one alone the least", function()
	local rings = rules().LitRings
	local out, crowd = rings(pts({ { 500, 300 } }), W, H, R)
	T.eq(#out .. " " .. tostring(crowd), "1 false")
	T.near(out[1].x, 500, 1e-6)
	T.near(out[1].y, 300, 1e-6)
	T.eq(out[1].r, 30, "one place: the least")
	out = rings(pts({ { 100, 100 }, { 150, 100 }, { 200, 100 }, { 500, 300 } }), W, H, R)
	T.eq(#out, 2, "three in a row are one, the far one its own")
	local a = out[1].r > out[2].r and out[1] or out[2]
	T.near(a.x, 150, 1e-6, "round their middle")
	T.near(a.r, 50 + 20, 1e-6, "clear of the outer ones")
	out = rings(pts({ { 100, 100 }, { 161, 100 } }), W, H, R)
	T.eq(#out, 2, "61 apart: two")
	out = rings(pts({ { 100, 100 }, { 100.2, 100.2 }, { 100, 100 } }), W, H, R)
	T.eq(out[1].r, 30, "several on one spot: one")
	T.eq(#rings({}, W, H, R), 0)
end)
-- a ring on every point, over each other
T.catches("< R.near ^ 2 then", "< 0 then")

T.test("more places than four, or one too wide for a ring: one line round the crowd", function()
	local rings = rules().LitRings
	local four = { { 100, 100 }, { 300, 100 }, { 500, 100 }, { 700, 100 } }
	T.eq(select(2, rings(pts(four), W, H, R)), false, "four")
	four[5] = { 900, 100 }
	local out, crowd = rings(pts(four), W, H, R)
	T.eq(crowd, true, "five")
	T.eq(#out, 5, "a circle on each point, to be drawn as one line")
	T.eq(out[1].r, 46)
	T.eq(select(2, rings(pts({ { 100, 100 }, { 150, 100 }, { 200, 100 }, { 250, 100 }, { 300, 100 } }), W, H, R)), true, "240 wide")
end)
-- a ring round each place of a crowd, however many
T.catches("if #out == R.many or ", "if ")

----------------------------------------
-- The line's grid
----------------------------------------
local S = { cell = 8, crowd = 10, line = 46, soft = 14, travel = 57, smooth = 4 }
local B = { x0 = 0, y0 = 0, x1 = W, y1 = H }

-- The cells lit while the line stands v out, in the order they come.
local function cells(G, v)
	local out = {}
	for n = G.top, 1, -1 do
		local at = n > v and G.head[n] or nil
		while at do
			if G.lo[at] - v < S.soft then
				out[#out + 1] = at
			end
			at = G.after[at]
		end
	end
	return out
end

T.test("the grid: a ring's line where it should lie, all the way in; each cell once, none missing, none past the edge", function()
	local Lo = rules()
	local ring = { { x = 300, y = 200, r = 50 }, { x = 990, y = 300, r = 40 } }
	local G = Lo.RingGrid({}, ring, false, B, S)
	for _, v in ipairs({ 57, 20.5, 0 }) do
		local seen, n = {}, 0
		for _, at in ipairs(cells(G, v)) do
			T.eq(seen[at], nil, "once")
			seen[at], n = true, n + 1
			local x0, y0, x1, y1 = Lo.RingCell(G, at)
			T.ok(x0 >= 0 and y0 >= 0 and x1 <= W and y1 <= H and x1 > x0 and y1 > y0, "on the map")
		end
		T.ok(n > 20 and n < 1000, "few of them: " .. n)
		-- every corner on the line's band has its cells, and knows how far it is
		for a = 0, 2 * math.pi, 0.1 do
			local x, y = 300 + (50 + v) * math.cos(a), 200 + (50 + v) * math.sin(a)
			local i, j = math.floor(x / G.cell) - G.i0, math.floor(y / G.cell) - G.j0
			local at = j * G.row + i + 1
			T.ok(seen[at], "the line's cell lit at " .. v)
			local d = math.sqrt(((i + G.i0) * G.cell - 300) ^ 2 + ((j + G.j0) * G.cell - 200) ^ 2) - 50
			T.near(G.f[at], d, 1e-6, "its corner's distance")
		end
	end
	-- the same tables again, for less: nothing of the last left
	Lo.RingGrid(G, { { x = 500, y = 300, r = 30 } }, false, B, S)
	for _, at in ipairs(cells(G, 0)) do
		local x0, y0, x1, y1 = Lo.RingCell(G, at)
		T.ok(x0 > 430 and x1 < 570 and y0 > 230 and y1 < 370, "only the new ring's")
	end
	Lo.RingGrid(G, { { x = -400, y = 300, r = 30 } }, false, B, S)
	T.eq(#cells(G, 0), 0, "wholly off the map: nothing")
end)
-- the line gone before it is all the way in
T.catches("most > -S.soft then", "most > S.soft then")

T.test("a crowd's line: one line round them all, none between them, smooth where two meet", function()
	local Lo = rules()
	local list = {}
	for i = 0, 5 do
		list[#list + 1] = { x = 300 + i * 50, y = 300, r = 46 }
	end
	local G = Lo.RingGrid({}, list, true, B, S)
	local function f(x, y) -- the grid's own answer at a corner
		return G.f[(y / G.cell - G.j0) * G.row + x / G.cell - G.i0 + 1]
	end
	for x = 300, 550, 10 do
		T.ok(f(x, 300) < 0, "no line between them")
		local least, most = math.huge, -math.huge
		for y = 210, 290, 10 do
			least, most = math.min(least, f(x, y)), math.max(most, f(x, y))
		end
		T.ok(least < 0 and most > 0, "over them all at " .. x)
	end
	-- over the gap between two the plain distance has a kink: how much its slope turns there
	local plain = Lo.RingGrid({}, list, true, B, setmetatable({ smooth = 0 }, { __index = S }))
	local function turn(g)
		local at = (250 / g.cell - g.j0) * g.row + 320 / g.cell - g.i0 + 1
		return math.abs(g.f[at] - 2 * g.f[at + 1] + g.f[at + 2])
	end
	T.ok(turn(G) < turn(plain) * 0.7, "softer than it was")
	-- drawn four times as large: the same outline, not one with a kink again, on cells half as many
	local at = f(320, 250)
	for _, r in ipairs(list) do
		r.x, r.y, r.r = r.x * 4, r.y * 4, r.r * 4
	end
	G = Lo.RingGrid(G, list, true, { x0 = 0, y0 = 0, x1 = 4 * W, y1 = 4 * H }, S)
	T.eq(G.cell, 20)
	T.near(f(1280, 1000), 4 * at, 1.2, "one shape at any zoom")
end)
-- a crowd's line with a kink where two circles meet
T.catches("S.crowd * sqrt(z) or", "S.crowd * sqrt(z) * 0.1 or")
-- a zoomed crowd's line with corners and stray loops
T.catches("floor(S.smooth * z + 0.5)", "S.smooth")

T.test("the drawing: nothing in the frame it is asked for, then its grid alone; in once over half a second, then still; its "
	.. "pieces let go as the line passes; the pieces used again", function()
	T.MockLog()
	local ns = T.Load()
	local A = ns.Layout.mm.light.around
	local on = CreateFrame("Frame", nil, UIParent)
	local s = ns.Rings(on)
	local box = { x0 = 0, y0 = 0, x1 = 697, y1 = 465 }
	local ring = { { x = 300, y = 200, r = 20 } }
	s:Lay(ring, false, box)
	s:Play(WOW.now)
	s:Tick(WOW.now)
	T.eq(s.n .. " " .. tostring(s.G.f), "0 nil", "a page opens and the map turns in this frame: nothing of ours")
	s:Tick(WOW.now + 0.01)
	T.eq(s.n, 0, "its grid has a frame of its own")
	T.ok(s.G.top > 0)
	s:Tick(WOW.now + 0.02)
	T.near(s.f:GetAlpha(), ns.C.mapRing[4] * 0.05, 1e-6, "from nothing")
	T.near(s.v, A.travel * 0.98 ^ 2, 1e-6, "from wide")
	local wide = s.n
	local set, max = 0, 0
	for i = 2, 27 do
		s:Tick(WOW.now + i * 0.02)
		set = 0
		for k = 1, #s do
			set = set + (s[k]:IsShown() and 1 or 0)
		end
		T.eq(set, s.n, "what shows is what is lit")
		max = math.max(max, #s)
	end
	T.eq(s.at, nil, "at rest")
	T.eq(s.v, 0)
	T.near(s.f:GetAlpha(), ns.C.mapRing[4] * ns.Layout.mm.light.ring.a, 1e-6, "its rest's strength")
	T.ok(s.n < wide, "a smaller ring, fewer pieces")
	T.eq(s[1]:GetTexture(), ns.MEDIA .. "MapRing", "the person's own ring art")
	-- across the line: a corner on it reads the art's line, whatever the piece
	local row, tc = s.G.row, s[1]._calls.SetTexCoord
	T.near(tc[1], math.max(1 / 256, math.min(0.5, A.mid - s.G.f[s.cell[1]] / ns.Layout.mm.light.ring.size)), 1e-6)
	T.near(tc[7], math.max(1 / 256, math.min(0.5, A.mid - s.G.f[s.cell[1] + row + 1] / ns.Layout.mm.light.ring.size)), 1e-6)
	s:Play(WOW.now)
	T.eq(#s, max, "again: the same pieces")
	s:Clear()
	T.eq(s.n, 0)
	T.eq(s[1]:IsShown(), false)
	-- at rest, the map's view turned under it: at once, where it stands, and only the pieces the line is on
	s = ns.Rings(on)
	s:Lay(ring, false, box)
	s:Tick(WOW.now)
	T.ok(s.n > 0)
	T.eq(#s, s.n, "none that it is past")
end)
-- pieces the line has passed stay lit
T.catches("if lo[at] - v >= R.soft then", "if false then")
-- every piece from wide to rest laid at once, most only to be hidden again
T.catches("if lo[at] - v < R.soft then", "if true then")
-- the grid worked out in the frame the page opens
T.catches("if at == now or not", "if not")
-- the grid and the first of the line in one frame
T.catches("if at and not self.v then", "if false then")

----------------------------------------
-- When the pointer lights a place
----------------------------------------
T.test("the pointer's light: it waits, holds, takes the next once it rests; a passing pointer changes nothing", function()
	local calm = rules().CalmLight
	local A = { first = 0.15, rest = 0.1, hold = 0.22 }
	local a, b, c, H1 = { key = "a" }, { key = "b" }, { key = "c" }, {}
	local function at(p, now, lit, busy)
		local x = calm(H1, p, now, lit, busy, A)
		return x and x.key
	end
	T.eq(at(a, 0), nil)
	T.eq(at(nil, 0.1), nil)
	T.eq(at(a, 0.14), nil, "left meanwhile: from the start")
	T.eq(at(a, 0.28), nil)
	T.eq(at(a, 0.3), "a")
	T.eq(at(nil, 1), "a", "slipped off")
	T.eq(at(nil, 1.2), "a")
	T.eq(at(a, 1.21), "a", "back")
	T.eq(at(nil, 2), "a")
	T.eq(at(b, 2.1), "a", "on the next")
	T.eq(at(c, 2.15), "a", "and the next")
	T.eq(at(c, 2.24), "a")
	T.eq(at(c, 2.26), "c", "the one it rests on")
	T.eq(at(b, 3, false, true), "c")
	T.eq(at(b, 3.2, false, true), "c", "one light still turning to another: the next waits, the last holds")
	T.eq(at(b, 3.22), "b")
	T.eq(at(nil, 4), "b")
	T.eq(at(nil, 4.23), nil, "gone")
	T.eq(at(a, 5, true), nil)
	T.eq(at(a, 5.11, true), "a", "a click's light on already: the shorter wait")
	local a2 = { key = "a" }
	T.eq(calm(H1, a2, 5.2, false, false, A), a2, "the same line drawn again: its new place")
end)
-- the light goes the moment the pointer slips off
T.catches(".off or now + T.hold", ".off or now")
-- every line a pointer passes over lights up
T.catches("((H.p or lit) and T.rest or T.first)", "0")
-- a third light starts while two are still turning
T.catches("= H.at and not busy ", "= H.at ")

T.test("one light to the next: as dark all the way where neither is clear; the last one's marks gone before the new one's are whole", function()
	local glide = rules().Glide
	for _, d in ipairs({ 0.5, 0.8 }) do
		for t = 0, 1, 0.05 do
			local u, gone, come, over = glide(t, d)
			T.near((1 - d * u) * (1 - d * over), 1 - d, 1e-9, "at " .. t)
			T.ok(gone == 0 or come < 0.3, "never both")
		end
	end
	T.same({ glide(0, 0.5) }, { 0, 1, 0, 1 })
	T.same({ glide(1, 0.5) }, { 1, 0, 1, 0 })
end)
-- two places' marks at once from one to the next
T.catches("max(0, (u - 0.3) / 0.7)", "u")
