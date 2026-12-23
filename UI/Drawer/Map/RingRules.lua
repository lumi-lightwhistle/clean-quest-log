-- Clean Quest Log: the rings round a goal's places on the map, pure, no frames (the pings' review, 23 Dec 2026,
-- docs/decisions/map-light.md): which places a ring goes round, or one line round the whole crowd, and the grid the line
-- is drawn on while it closes in (UI/Frame/MapRings.lua draws it).
local _, ns = ...
local Logic = ns.Logic

local max, min, floor, ceil, sqrt, huge = math.max, math.min, math.floor, math.ceil, math.sqrt, math.huge

----------------------------------------
-- What is ringed
----------------------------------------
-- Points nearer each other than R.near, by way of others too, are one place: takes one's out of `left`, with the middle and
-- the half size of its box.
local function place(left, R)
	local g = { table.remove(left) }
	local x0, x1, y0, y1 = g[1].x, g[1].x, g[1].y, g[1].y
	local i = 1
	while g[i] do
		local a = g[i]
		for j = #left, 1, -1 do
			local b = left[j]
			if (b.x - a.x) ^ 2 + (b.y - a.y) ^ 2 < R.near ^ 2 then
				g[#g + 1] = b
				left[j] = left[#left]
				left[#left] = nil
				x0, x1, y0, y1 = min(x0, b.x), max(x1, b.x), min(y0, b.y), max(y1, b.y)
			end
		end
		i = i + 1
	end
	return g, (x0 + x1) / 2, (y0 + y1) / 2, max(x1 - x0, y1 - y0) / 2
end

-- The rings round pts ({ x, y }, 0..100) on a w x h map: { x, y, r } each, R.pad clear of a place's points, R.least at
-- least. More places than R.many, or one wider than R.big: a circle R.line wide on every point, whose outline is one line
-- round the crowd (then true comes after).
function Logic.LitRings(pts, w, h, R)
	local all, left, seen = {}, {}, {}
	for _, p in ipairs(pts) do
		local x, y = p[1] / 100 * w, p[2] / 100 * h
		local k = floor(x) * 10000 + floor(y)
		if not seen[k] then -- points on one spot are one
			seen[k] = true
			all[#all + 1] = { x = x, y = y, r = R.line }
			left[#left + 1] = all[#all]
		end
	end
	local out = {}
	while #left > 0 do
		local g, x, y, half = place(left, R)
		if #out == R.many or half + R.pad > R.big then
			return all, true
		end
		local far = 0
		for _, p in ipairs(g) do
			far = max(far, sqrt((p.x - x) ^ 2 + (p.y - y) ^ 2))
		end
		local r = max(R.least, far + R.pad)
		if r > R.big then
			return all, true
		end
		out[#out + 1] = { x = x, y = y, r = r }
	end
	return out, false
end

----------------------------------------
-- The line's grid
----------------------------------------
-- Every corner of the grid as the line round the crowd's points sees it: with its neighbours, no kink where two circles meet.
local function smooth(f, n, step, lines, stride)
	for l = 0, lines - 1 do
		local at = 1 + l * stride
		local was = f[at]
		for i = 1, n do
			local v = f[at]
			f[at] = (was + 2 * v + (i < n and f[at + step] or v)) / 4
			was, at = v, at + step
		end
	end
end

-- The grid for the outline of `rings` on the box B ({ x0, y0, x1, y1 }), into G (kept by the caller): G.f, how far outside the
-- nearest ring each corner is, row by row (`row` in one, from cell i0, j0); the cells the line crosses on its way in from
-- S.travel out to the rings themselves, its light S.soft wide either side: G.lo, a cell's least; G.head and G.after, the cells
-- by the first distance that lights them (their number from 1, S.soft under the rings), so each frame looks at a few.
-- crowd: smoothed S.smooth times, more the larger its circles are drawn than on the whole map (S.line), so its outline is
-- one shape at any zoom and on the small map; the cells larger too, so it costs no more.
function Logic.RingGrid(G, rings, crowd, B, S)
	local z = crowd and rings[1].r / S.line
	local cell, reach = z and S.crowd * sqrt(z) or S.cell, S.travel + S.soft
	local far = reach + 2 * cell
	local x0, x1, y0, y1 = huge, -huge, huge, -huge
	for _, r in ipairs(rings) do
		x0, x1 = min(x0, r.x - r.r - far), max(x1, r.x + r.r + far)
		y0, y1 = min(y0, r.y - r.r - far), max(y1, r.y + r.r + far)
	end
	local i0, i1 = floor(max(B.x0, x0) / cell), ceil(min(B.x1, x1) / cell)
	local j0, j1 = floor(max(B.y0, y0) / cell), ceil(min(B.y1, y1) / cell)
	local f, lo, head, after = G.f or {}, G.lo or {}, G.head or {}, G.after or {}
	G.f, G.lo, G.head, G.after = f, lo, head, after
	for i = 1, G.top or 0 do
		head[i] = nil
	end
	local row = i1 - i0 + 1
	G.i0, G.j0, G.row, G.cell, G.B, G.top = i0, j0, row, cell, B, 0
	if i1 <= i0 or j1 <= j0 then
		return G
	end
	for i = 1, row * (j1 - j0 + 1) do
		f[i] = far
	end
	local X = G.X or {} -- each column's place, worked once: the loop below runs for every point of a crowd
	G.X = X
	for i = i0, i1 do
		X[i] = max(B.x0, min(B.x1, i * cell))
	end
	for _, r in ipairs(rings) do
		local px, py, pr = r.x, r.y, r.r
		local all = pr + far
		local a, b = max(i0, ceil((px - all) / cell)), min(i1, floor((px + all) / cell))
		for j = max(j0, ceil((py - all) / cell)), min(j1, floor((py + all) / cell)) do
			local dy, at = max(B.y0, min(B.y1, j * cell)) - py, (j - j0) * row + a - i0 + 1
			dy = dy * dy
			for i = a, b do
				local dx, was = X[i] - px, f[at] + pr
				local d = dx * dx + dy
				if was > 0 and d < was * was then
					f[at] = sqrt(d) - pr
				end
				at = at + 1
			end
		end
	end
	for _ = 1, z and floor(S.smooth * z + 0.5) or 0 do
		smooth(f, row, 1, j1 - j0 + 1, row)
		smooth(f, j1 - j0 + 1, row, row, 1)
	end
	local top = 0
	for j = 0, j1 - j0 - 1 do
		for i = 1, row - 1 do
			local at = j * row + i
			local a, b, c, d = f[at], f[at + 1], f[at + row], f[at + row + 1]
			local least, most = min(a, b, c, d), max(a, b, c, d)
			if least < reach and most > -S.soft then
				local n = floor(most + S.soft) + 1
				lo[at], after[at], head[n] = least, head[n], at
				top = max(top, n)
			end
		end
	end
	G.top = top
	return G
end

-- Cell `at` of the grid's box on the map: x0, y0, x1, y1.
function Logic.RingCell(G, at)
	local i, j = (at - 1) % G.row, floor((at - 1) / G.row)
	local c, B = G.cell, G.B
	local x, y = (G.i0 + i) * c, (G.j0 + j) * c
	return max(B.x0, x), max(B.y0, y), min(B.x1, x + c), min(B.y1, y + c)
end
