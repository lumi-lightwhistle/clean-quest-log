-- Clean Quest Log: the D-pad's steps and the right stick (round 83, docs/decisions/gamepad.md): what lies that way from where the pointer is, and what
-- scrolls first to show more. Where it is, and how it gets on to something: PadPoint.lua.
local _, ns = ...
local L = ns.Layout
local Logic = ns.Logic
local P = ns.Pad
local on = P.point
local take, row, only, untell, lay, land = P.go.take, P.go.row, P.go.only, P.go.untell, P.go.lay, P.go.land

----------------------------------------
-- The D-pad
----------------------------------------
-- Off the top or the foot of the page (or the chain), the rest of what it says first: most of a view at a time. into: from outside it.
local function further(way, into)
	local area, scroll = P.AreaOf(on.part)
	if not area then
		return false
	end
	local a = P.Measure(area)
	if not scroll(way * 0.7 * (a.bottom - a.top) / (area:GetEffectiveScale() * L.k)) then
		return false
	end
	if into or not on.stop or P.Within(on.stop, area) then
		local now = not into and on.stop and P.Measure(on.stop)
		if not now or now.bottom < a.top + 1 or now.top > a.bottom - 1 then -- it went out of sight, or is on nothing already
			untell()
			on.stop, on.parked = nil, true
			on.at = Logic.PadPlace(a.left, a.right, way > 0 and a.top - 1 or a.bottom, way > 0 and a.top or a.bottom + 1)
			lay()
			P.Say()
		else
			on.at = now
		end
	end
	return true
end

local function listUpDown(way)
	local to = on.key and ns.ListStep(on.key, way)
	if to then
		return row(to)
	end
	local all, out = P.Stops("list"), {}
	for _, p in ipairs(all) do
		if not (on.key and ns.ListRowOf(p.stop)) then
			out[#out + 1] = p
		end
	end
	local p = Logic.PadUpDown(out, on.at, way)
	if p and ns.ListRowOf(p.stop) then
		return row(ns.ListStep(ns.ListEdge(way), 0))
	end
	return take(p)
end

-- On what scrolls, all of it before what is over or under it.
local function upDown(way)
	local all = P.Stops(on.part)
	local area = P.AreaOf(on.part)
	if area and (not on.stop or P.Within(on.stop, area)) then
		local p, a = Logic.PadUpDown(only(all, true), on.at, way), P.Measure(area)
		local tall = a.bottom - a.top
		if p and (way > 0 and p.top < a.bottom + 0.3 * tall or way < 0 and p.bottom > a.top - 0.3 * tall) then
			return take(p)
		elseif further(way) then
			return true
		end
		return take(p or Logic.PadUpDown(only(all, false), on.at, way))
	end
	if not area then
		return take(Logic.PadUpDown(all, on.at, way))
	end
	-- From over or under what scrolls: onto what shows of it, else into its words where there are more that way, before what is past it.
	local a, seen = P.Measure(area), only(all, false)
	for _, q in ipairs(only(all, true)) do
		if q.bottom > a.top and q.top < a.bottom then
			seen[#seen + 1] = q
		end
	end
	local p = Logic.PadUpDown(seen, on.at, way)
	local past = way > 0 and on.at.y < a.top and (not p or p.y > a.bottom) or way < 0 and on.at.y > a.bottom and (not p or p.y < a.top)
	return past and further(way, true) or take(p)
end

function P.UpDown(way)
	if not on.at then
		return P.Enter(on.part)
	end
	on.parked = false
	if on.part == "list" then
		return listUpDown(way)
	end
	return upDown(way)
end

-- Beside it, or on it; true when there was something.
function P.Across(way)
	if not (on.stop and on.at) then
		return false
	end
	local all = P.Stops(on.part)
	if on.key then -- off a row only onto what is on it: who else is on the quest
		all = way > 0 and on.stop.pill and on.stop.pill:IsVisible() and { P.Measure(on.stop.pill) } or {}
		if all[1] then
			all[1].stop = on.stop.pill
		end
	elseif on.part == "list" and on.stop.row then -- off that, its row
		return way < 0 and row(ns.ListRowOf(on.stop.row))
	end
	local p = Logic.PadAcross(all, on.at, way)
	if p and P.AreaOf(on.part) and P.Within(on.stop, P.AreaOf(on.part)) and not P.Within(p.stop, P.AreaOf(on.part)) then
		return false
	end
	return take(p)
end

-- Zone by zone.
function P.Heads(way)
	local to = on.key and ns.ListStep(on.key, way, true)
	return row(to or not on.key and ns.ListStart())
end

-- The right stick: d of the screen's pixels down.
function P.Scroll(d)
	if on.part == "list" then
		ns.ScrollList(d / (ns.frame:GetEffectiveScale() * L.k))
		return
	end
	local area, scroll = P.AreaOf(on.part)
	if area then
		scroll(d / (area:GetEffectiveScale() * L.k))
		if on.stop and P.Within(on.stop, area) then
			local a, now = P.Measure(area), P.Measure(on.stop)
			if now.bottom < a.top or now.top > a.bottom then
				land()
				if not on.stop then
					on.parked = true
				end
			end
		end
	end
end
