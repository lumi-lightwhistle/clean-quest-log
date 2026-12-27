-- Clean Quest Log: the list with a controller (round 83, docs/decisions/gamepad.md): from row to row of the whole list, drawn or not, the
-- list scrolled as little as shows it; and which frame a row is on, as the pool hands them round (ListPane.lua).
local _, ns = ...
local L = ns.Layout
local F = ns.F
local Logic = ns.Logic
local K = ns.ListKit

----------------------------------------
-- A row by its key (Logic.RowKey)
----------------------------------------
local function indexOf(key)
	for i, r in ipairs(ns.rows or {}) do
		if key and Logic.RowKey(r) == key then
			return i
		end
	end
end

-- The frame the row is drawn on now, if it is in sight.
function ns.ListRowFrame(key)
	for _, rows in ipairs({ F.listHeld and F.listHeld:IsShown() and F.listHeld.rows or {}, F.rows }) do
		for _, row in ipairs(rows) do
			if row.on and row.data and Logic.RowKey(row.data) == key then
				return row:IsVisible() and row or nil
			end
		end
	end
end

-- What frame f shows, when it is one of the list's rows: its key, its row of ns.rows.
function ns.ListRowOf(f)
	local r = f and f.none and f.on and f.data
	if r and r.kind ~= "none" then
		return Logic.RowKey(r), r
	end
end

-- Row i of ns.rows clear of the fades (one of your zone's held block always is).
local function show(i)
	local at = i - (K.held or 0)
	local r = at > 0 and K.scroll and K.scroll[at]
	if not r then
		return
	end
	local _, H, last = K.ListRange()
	local top = K.tops[at]
	local pos = K.ListPos()
	local to = Logic.Reveal(pos, top, top + K.RowH(r), H, K.FadeH(), last)
	if to ~= pos then
		ns.StopGlide("list")
		K.SetListPos(to)
	end
end

----------------------------------------
-- From one to the next
----------------------------------------
-- The row `way` on from `key` (heads: only the zones' headings), brought into sight: its key, or nil where the list ends. way 0: itself.
function ns.ListStep(key, way, heads)
	local rows, i = ns.rows or {}, indexOf(key)
	local to = i and (way == 0 and i or Logic.PadRow(rows, i, way, heads))
	if to then
		show(to)
		return Logic.RowKey(rows[to])
	end
end

-- Where the pointer starts: the picked quest, else the first row; brought into sight.
function ns.ListStart()
	local rows, sel = ns.rows or {}, ns.S.sel
	local first
	for i, r in ipairs(rows) do
		if r.kind == "quest" and r.q.id == sel then
			return ns.ListStep(Logic.RowKey(r), 0)
		elseif r.kind ~= "none" and not first then
			first = i
		end
	end
	return first and ns.ListStep(Logic.RowKey(rows[first]), 0)
end

-- The list d units on (the right stick).
function ns.ScrollList(d)
	local _, _, last = K.ListRange()
	ns.StopGlide("list")
	K.SetListPos(math.max(0, math.min(last, K.ListPos() + d)))
end

-- The scrolled row in sight nearest a height of what shows of them: 0 its top, 1 its foot.
local function nearest(share)
	local _, H = K.ListRange()
	local best, least
	for _, row in ipairs(F.rows) do
		if row.on and row.y and row.data and row.data.kind ~= "none" then
			local away = math.abs(-row.y / L.k + (row.h or 0) / 2 - K.heldH - share * H)
			if not least or away < least then
				best, least = Logic.RowKey(row.data), away
			end
		end
	end
	return best
end

-- Where the pointer goes once the row it was on is scrolled away.
function ns.ListMiddle()
	return nearest(0.5)
end

-- The row it comes to from over the list (way 1), or from under it (-1).
function ns.ListEdge(way)
	local first = (ns.rows or {})[1]
	return way > 0 and (K.held or 0) > 0 and first and Logic.RowKey(first) or nearest(way > 0 and 0 or 1)
end
