-- Clean Quest Log: a heading's slice of its zone's map, pure (the textures round, 23 Dec 2026,
-- docs/decisions/panel-texture.md): where on the map it lies, what of the map's files it holds, and how a piece fades across
-- the heading; a dungeon's painting under its kind's colour. The files: ns.MapFiles (UI/Frame/MapArt.lua); drawing: HeadMap.lua; sizes: L.headMap.
local _, ns = ...
local Logic = ns.Logic

local max, min = math.max, math.min

----------------------------------------
-- The slice
----------------------------------------
-- Where a box w x h starts on a map mapW x mapH: at `at`, else about its middle; always whole on the map.
function Logic.SliceAt(mapW, mapH, w, h, at)
	local x, y = at and at[1] or (mapW - w) / 2, at and at[2] or (mapH - h) / 2
	return max(0, min(x, mapW - w)), max(0, min(y, mapH - h))
end

-- What of the map's files lies in the box w x h at x, y: { file, sub, x, y, w, h (from the box's top left), u0, u1, v0, v1 }
-- each. A file: { file, sub, x, y, w, h, u, v }, u and v the shares of it its art fills.
function Logic.CutMap(files, x, y, w, h)
	local out = {}
	for _, f in ipairs(files) do
		local l, r = max(f.x, x), min(f.x + f.w, x + w)
		local t, b = max(f.y, y), min(f.y + f.h, y + h)
		if r - l > 0.01 and b - t > 0.01 then
			local du, dv = f.u / f.w, f.v / f.h
			out[#out + 1] = { file = f.file, sub = f.sub, x = l - x, y = t - y, w = r - l, h = b - t, u0 = (l - f.x) * du,
				u1 = (r - f.x) * du, v0 = (t - f.y) * dv, v1 = (b - f.y) * dv }
		end
	end
	return out
end

-- How strong at x, between the stops { x, strength } (rising in x; as strong before the first and after the last as there).
local function strengthAt(stops, x)
	for i = 2, #stops do
		local a, b = stops[i - 1], stops[i]
		if x <= b[1] then
			return a[2] + (b[2] - a[2]) * max(0, min(1, (x - a[1]) / (b[1] - a[1])))
		end
	end
	return stops[#stops][2]
end

-- The parts of x0 to x1 between the stops { x, strength } (rising; as strong before the first and after the last as there),
-- { from, to, strength there, strength there } each; those clear all over left out.
function Logic.FadeParts(stops, x0, x1)
	local out, from = {}, x0
	local function part(to)
		if to - from > 0.01 then
			local a0, a1 = strengthAt(stops, from), strengthAt(stops, to)
			if a0 > 0 or a1 > 0 then
				out[#out + 1] = { from, to, a0, a1 }
			end
			from = to
		end
	end
	for _, s in ipairs(stops) do
		if s[1] > x0 and s[1] < x1 then
			part(s[1])
		end
	end
	part(x1)
	return out
end

----------------------------------------
-- A dungeon's, a raid's or a battleground's
----------------------------------------
-- What lies from x0 to x1 in a heading that comes in by `stops`, itself from clear at x0 to whole at `full`: its own stops.
function Logic.FadeUnder(stops, x0, full, x1)
	local out, xs = {}, { x0, (x0 + full) / 2, full, x1 }
	for _, s in ipairs(stops) do
		if s[1] > x0 and s[1] < x1 then
			xs[#xs + 1] = s[1]
		end
	end
	table.sort(xs)
	for _, x in ipairs(xs) do
		out[#out + 1] = { x, strengthAt(stops, x) * max(0, min(1, (x - x0) / (full - x0))) }
	end
	return out
end

-- 1 a dungeon, 2 a raid, 3 a battleground: k as listed, else by its quests' own tags (one tagged Raid says so).
function Logic.PlaceKind(k, quests)
	if k then
		return k
	end
	for _, q in ipairs(quests or {}) do
		if q.tag == "Raid" then
			return 2
		end
	end
	return 1
end
