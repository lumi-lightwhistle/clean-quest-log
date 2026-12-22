-- Clean Quest Log: the map highlight's rules, pure, no frames (round 44 part 5, 22 Dec 2026, docs/decisions/map-light.md):
-- the darkness round what is lit (UI/Frame/MapShade.lua draws it), where its label stands, what it says.
local _, ns = ...
local Logic = ns.Logic

local max, min, floor, ceil, sqrt, huge = math.max, math.min, math.floor, math.ceil, math.sqrt, math.huge

----------------------------------------
-- The darkness
----------------------------------------
local far = {} -- the grid's corners, row by row: how far each is from the nearest lit spot (squared), then its share

-- One piece more in out: its box, and the share at its corners (top left, top right, bottom left, bottom right).
local function piece(out, n, x0, y0, x1, y1, tl, tr, bl, br)
	local i = n * 8
	out[i + 1], out[i + 2], out[i + 3], out[i + 4] = x0, y0, x1, y1
	out[i + 5], out[i + 6], out[i + 7], out[i + 8] = tl, tr, bl, br
	return n + 1
end

-- The pieces that darken a w x h map but for the spots pts ({ x, y }, 0..100), as flat runs of 8 in out (kept by the
-- caller, so none is made anew): x0, y0, x1, y1 and the share of the way from clear (0) to dark (1) at each corner, from
-- -0.5 to 1.5: the art eases it (Media/ShadeRamp). S: `cell` its grid, clear within `inner` of a spot, dark from
-- `outer`; flip: the other way round, a light on the spots. What is wholly dark is joined to a few big pieces, what is
-- clear has none. Returns how many.
function Logic.ShadeGrid(out, pts, w, h, S, flip)
	local cell, inner, outer = S.cell, S.inner, S.outer
	local nx, ny = ceil(w / cell), ceil(h / cell)
	local row = nx + 1
	local reach = outer + (outer - inner) / 2
	for i = 1, row * (ny + 1) do
		far[i] = huge
	end
	for _, p in ipairs(pts) do
		local px, py = p[1] / 100 * w, p[2] / 100 * h
		for j = max(0, ceil((py - reach) / cell)), min(ny, floor((py + reach) / cell) + 1) do
			local dy = min(j * cell, h) - py
			for i = max(0, ceil((px - reach) / cell)), min(nx, floor((px + reach) / cell) + 1) do
				local dx, at = min(i * cell, w) - px, j * row + i + 1
				far[at] = min(far[at], dx * dx + dy * dy)
			end
		end
	end
	for i = 1, row * (ny + 1) do
		local t = max(-0.5, min(1.5, (sqrt(far[i]) - inner) / (outer - inner)))
		far[i] = flip and 1 - t or t
	end
	local n, open = 0, nil -- open: the last row's one whole dark run, joined on while the next row has the same
	for j = 0, ny - 1 do
		local y0, y1 = j * cell, min((j + 1) * cell, h)
		local from, runs, last = nil, 0, nil
		for i = 0, nx do
			local a, b, c, d
			if i < nx then
				local at = j * row + i + 1
				a, b, c, d = far[at], far[at + 1], far[at + row], far[at + row + 1]
			end
			local dark = a and min(a, b, c, d) >= 1
			if dark then
				from = from or i
			elseif from then
				local x0, x1 = from * cell, min(i * cell, w)
				from, runs = nil, runs + 1
				local o = open and open * 8
				if o and out[o + 1] == x0 and out[o + 3] == x1 and out[o + 4] == y0 then
					out[o + 4], last = y1, open
				else
					n = piece(out, n, x0, y0, x1, y1, 1.5, 1.5, 1.5, 1.5)
					last = n - 1
				end
			end
			if a and not dark and max(a, b, c, d) > 0 then
				n = piece(out, n, i * cell, y0, min((i + 1) * cell, w), y1, a, b, c, d)
			end
		end
		open = runs == 1 and last or nil
	end
	return n
end

----------------------------------------
-- A clicked place's light
----------------------------------------
-- How much of it is left t s after it came on (0..1): all of it for A.dark s, then away over A.back s, slowly at both ends.
function Logic.LightLeft(t, A)
	if t <= A.dark then
		return 1
	end
	return t < A.dark + A.back and 0.5 + 0.5 * math.cos(math.pi * (t - A.dark) / A.back) or 0
end

----------------------------------------
-- The label
----------------------------------------
-- Where a label w x h stands, its top left: under `foot`, else over `top` where it doesn't fit, gap clear of them, its
-- middle at x; whole inside the box B { x0, x1, h }, `side` clear of its edges.
function Logic.LabelAt(x, top, foot, w, h, B, gap, side)
	local y = foot + gap
	if y + h > B.h - side then
		y = top - gap - h
	end
	return max(B.x0 + side, min(B.x1 - side - w, x - w / 2)), max(side, min(B.h - side - h, y))
end

-- What the label says of who a chain step names: how step i of the chain's n stands, and the note's kind (C.note). One
-- outside the count (a loop's) has no number.
function Logic.StepNote(state, i, n)
	local done = state == "done"
	if not i or i > n then
		return done and "Done" or "A later step", done and "past" or "not"
	end
	return (done and "Step %d: done" or "Step %d of %d: later"):format(i, n), done and "past" or "not"
end
