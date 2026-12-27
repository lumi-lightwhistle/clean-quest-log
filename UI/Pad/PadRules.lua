-- Clean Quest Log: where the D-pad goes from here, by where things are: pure rules (round 83, docs/decisions/gamepad.md).
-- A place: { left, right, top, bottom, x, y }, down the screen; x: near its left, however wide it is (Logic.PadPlace).
local _, ns = ...
local Logic = ns.Logic
local abs, max, min = math.abs, math.max, math.min

----------------------------------------
-- Places, and what is that way
----------------------------------------
local NEAR = 24 -- the pointer stands this near the left of something wide
local LOOSE = 3 -- how far two may overlap and still be one beside the other

function Logic.PadPlace(left, right, top, bottom)
	return { left = left, right = right, top = top, bottom = bottom, x = left + min(NEAR, right - left) / 2, y = (top + bottom) / 2 }
end

-- Between two stretches: 0 where they overlap.
local function gap(from, to, low, high)
	return max(0, low - to, from - high)
end

-- `other` lies on `one`.
local function holds(one, other)
	return one.left <= other.left + LOOSE and one.right >= other.right - LOOSE and one.top <= other.top + LOOSE
		and one.bottom >= other.bottom - LOOSE and one.right - one.left > other.right - other.left
end

-- Up (way -1) or down (1): the nearest line of things that way, and in it what is nearest across; nil: nothing there.
function Logic.PadUpDown(places, at, way)
	local best, least
	for _, p in ipairs(places) do
		local edge = way > 0 and at.bottom or at.top
		if (p.y - edge) * way > 0 and not holds(p, at) and not holds(at, p) then
			local away = max(0, way > 0 and p.top - at.bottom or at.top - p.bottom)
			local score = away + 0.5 * gap(p.left, p.right, at.left, at.right) + 0.01 * abs(p.x - at.x)
			if not best or score < least then
				best, least = p, score
			end
		end
	end
	return best
end

-- Left (way -1) or right (1): what stands beside it, or for the right also on it, and for the left what it stands on.
function Logic.PadAcross(places, at, way)
	local best, least
	for _, p in ipairs(places) do
		local clear = way > 0 and p.left > at.right - LOOSE or way < 0 and p.right < at.left + LOOSE
		local tall = min(p.bottom - p.top, at.bottom - at.top)
		local beside = min(p.bottom, at.bottom) - max(p.top, at.top) > 0.3 * tall
		local on = way > 0 and holds(at, p) or way < 0 and holds(p, at)
		if (clear or on) and beside then
			local score = max(0, (p.x - at.x) * way) + 4 * abs(p.y - at.y)
			if not best or score < least then
				best, least = p, score
			end
		end
	end
	return best
end

-- The nearest of them, whichever way; the first of a tie.
function Logic.PadNear(places, at)
	local best, least
	for _, p in ipairs(places) do
		local score = abs(p.x - at.x) + 2 * abs(p.y - at.y)
		if not best or score < least then
			best, least = p, score
		end
	end
	return best
end

-- The first as one reads: the topmost, of a line the leftmost.
function Logic.PadFirst(places)
	local best
	for _, p in ipairs(places) do
		if not best or p.top < best.top - LOOSE or p.top < best.top + LOOSE and p.left < best.left then
			best = p
		end
	end
	return best
end

-- The list's row `way` on from row i of `rows` (heads: only the zones' headings, and back from a quest to its own); nil: no more that way.
function Logic.PadRow(rows, i, way, heads)
	i = i + way
	while rows[i] do
		if rows[i].kind == "zone" or rows[i].kind == "quest" and not heads then
			return i
		end
		i = i + way
	end
	return nil
end
