-- Clean Quest Log: the quest list sorted the player's way, pure: which order the groups of headings (zones, dungeons, raids,
-- battlegrounds) come in, and a heading's quests, hardest first and the ready ones at its top or foot (round 54, 23 Dec 2026,
-- docs/decisions/list-sort.md). Whatever is not sorted, and what sorts alike, keeps the game's order. Used by Logic.Rows
-- (ListRules.lua); the picks: Settings/Sorting.lua.
local _, ns = ...
local Logic = ns.Logic

----------------------------------------
-- The groups
----------------------------------------
-- In the order they start in. A heading's group by its kind (ns.HeadPlace's k); one with none, a class's or a profession's
-- too, is a zone's.
Logic.SORT_GROUPS = { "zone", "dungeon", "raid", "battleground" }
local OF_KIND = { "dungeon", "raid", "battleground" }

-- A saved order as a list of every group once, or the one they start in.
function Logic.SortOrder(saved)
	local left, out = {}, {}
	for _, g in ipairs(Logic.SORT_GROUPS) do
		left[g] = true
	end
	for _, g in ipairs(type(saved) == "table" and saved or {}) do
		if left[g] then
			left[g] = nil
			out[#out + 1] = g
		end
	end
	return next(left) == nil and out or { unpack(Logic.SORT_GROUPS) }
end

-- Whether `order` is the one the groups start in.
function Logic.SortStart(order)
	return table.concat(order, " ") == table.concat(Logic.SORT_GROUPS, " ")
end

-- The order with the group at `from` moved to `to`, the ones between closing up.
function Logic.MoveGroup(order, from, to)
	local out = { unpack(order) }
	table.insert(out, to, table.remove(out, from))
	return out
end

-- Sorts `list` by rank(item), the lowest first; equals stay as they were (table.sort alone would mix them).
local function sortBy(list, rank)
	local at, by = {}, {}
	for i, v in ipairs(list) do
		at[v], by[v] = i, rank(v)
	end
	table.sort(list, function(a, b)
		if by[a] ~= by[b] then
			return by[a] < by[b]
		end
		return at[a] < at[b]
	end)
	return list
end

-- The headings by group; kind(zone): its kind, or nil. `zones` itself is left alone (the model's own).
function Logic.SortZones(zones, groups, kind)
	local place = {}
	for i, g in ipairs(groups) do
		place[g] = i
	end
	return sortBy({ unpack(zones) }, function(z)
		return place[OF_KIND[kind(z)] or "zone"]
	end)
end

----------------------------------------
-- A heading's quests
----------------------------------------
-- In place. sort: { hard = the highest level first, ready = "top" or "bottom" (nil: mixed in) }; both: the ready ones and the
-- others each hardest first.
function Logic.SortHeading(quests, sort)
	if sort.hard then
		sortBy(quests, function(q)
			return -(q.level or 0)
		end)
	end
	if sort.ready then
		local first = sort.ready == "top"
		sortBy(quests, function(q)
			return (q.ready and true or false) == first and 0 or 1
		end)
	end
	return quests
end
