-- Clean Quest Log: the map highlight's rules, pure, no frames (round 44 part 5, 22 Dec 2026, docs/decisions/map-light.md):
-- the darkness round what is lit (UI/Map/MapShade.lua draws it), when the pointer lights a place, how long a click
-- does, where the label stands, what it says. The rings round a goal's places: RingRules.lua.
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
-- `outer`. What is wholly dark is joined to a few big pieces, what is clear has none. Returns how many.
function Logic.ShadeGrid(out, pts, w, h, S)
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
				local dx, at = (i < nx and i * cell or w) - px, j * row + i + 1
				local d = dx * dx + dy * dy
				if d < far[at] then
					far[at] = d
				end
			end
		end
	end
	for i = 1, row * (ny + 1) do
		far[i] = max(-0.5, min(1.5, (sqrt(far[i]) - inner) / (outer - inner)))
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
-- The pointer's light, calm (the user, 23 Dec 2026: "the whole page blinks ... going from one to the other")
----------------------------------------
-- The place the pointer lights at `now`, or nil; H keeps it: { p (lit), want, at (what it rests on since, lit at), off (it
-- goes at) }. at: the place it is on (nil: none). It must rest there T.first s, or T.rest once a place is lit (`lit`: a
-- click's); the light stays T.hold s after the pointer left, so slipping off or over the gap between two lines changes
-- nothing. busy: one place's light is still turning to another's; the next waits.
function Logic.CalmLight(H, at, now, lit, busy, T)
	if not at then
		H.want = nil
		H.off = H.p and (H.off or now + T.hold) or nil
	elseif H.p and H.p.key == at.key then
		H.p, H.want, H.off = at, nil, nil
	else
		if not (H.want and H.want.key == at.key) then
			H.at = now + ((H.p or lit) and T.rest or T.first)
		end
		H.want, H.off = at, nil -- the last light holds until this one takes over
		if now >= H.at and not busy then
			H.p, H.want, H.off = at, nil, nil
		end
	end
	if H.off and now >= H.off then
		H.p, H.off = nil, nil
	end
	return H.p
end

-- How far a place's light has turned to the next's, u (0..1, slowly at both ends) of the way: how strong the last one's own
-- marks are (gone half way), the new one's (from a third on), and the last one's darkness (d: how dark, 0..1) over the
-- new one's at u: the map round both keeps as dark as it was.
function Logic.Glide(t, d)
	local u = t * t * (3 - 2 * t)
	return u, max(0, 1 - 2 * u), max(0, (u - 0.3) / 0.7), (1 - (1 - d) / (1 - d * u)) / d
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

-- What the label says of who row r of a chain of n steps names: how it stands, and the note's kind (C.note).
local SIDE = { done = "Side quest: done", log = "Side quest: in your log" }
function Logic.StepNote(r, n)
	local done = r.state == "done"
	local kind = done and "past" or "not"
	if r.under then
		return SIDE[r.state] or Logic.AgainNow(r) and "Side quest: repeatable" or "Side quest: later", kind
	elseif r.fork then
		return "Opens next", kind
	end
	return (done and "Step %d: done" or "Step %d of %d: later"):format(r.step, n), kind
end
