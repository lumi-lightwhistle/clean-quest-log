-- Clean Quest Log: one kind of quest lit in the list (24 Dec 2026, docs/decisions/settings.md): while Settings > Theme has that kind's
-- colours open (UI/Options/PageNames.lua) the other quests stand back, softly.
local _, ns = ...
local F = ns.F
local K = ns.ListKit
local BACK = 0.42 -- how much of the others is left

local lit -- a key of Logic.QUEST_KINDS, or nil: all of them
local far -- from what each row had to what it is to have

----------------------------------------
-- The rows, on their way
----------------------------------------
-- What of a quest's row there is to be (q: nil for a heading's).
local function goal(q)
	return lit and q and ns.QuestKind(q) ~= lit and BACK or 1
end

local function set(row, v)
	if (row.dim or 1) ~= v then
		row.dim = v
		row:SetAlpha((row.now or 1) * v) -- (now: what the list going over leaves of it, ListTwin.lua)
	end
end

local function each(fn)
	for _, rows in ipairs({ F.rows, F.listHeld and F.listHeld.rows or {} }) do
		for _, row in ipairs(rows) do
			local r = row.on and row.data
			if r then
				fn(row, r.kind == "quest" and r.q or nil)
			end
		end
	end
end

-- A row as it is filled with quest q (nil: a heading).
function K.DimRow(row, q)
	row.dimTo = goal(q)
	row.dimFrom = row.dimTo
	set(row, row.dimTo)
end

local function draw()
	each(function(row)
		set(row, ns.Mix(row.dimFrom or 1, row.dimTo or 1, far.x))
	end)
end

----------------------------------------
-- Which is lit
----------------------------------------
-- kind: a key of Logic.QUEST_KINDS; nil: none any more.
function ns.LightKind(kind)
	if kind == lit then
		return
	end
	lit = kind
	far = far or ns.Spring(1, draw, 0.01, 1, F.list)
	each(function(row, q)
		row.dimFrom, row.dimTo = row.dim or 1, goal(q)
	end)
	far:Go(0, true)
	far:Go(1)
	draw()
end
