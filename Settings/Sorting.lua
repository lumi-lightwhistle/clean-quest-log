-- Clean Quest Log: how the player sorts the quest list (round 54, 23 Dec 2026, docs/decisions/list-sort.md), account-wide: the game's
-- order or your own order of the groups, hardest quests first or not, and where the ready ones go. Out of the box the zones come first,
-- then dungeons, raids and battlegrounds, the ready ones at the bottom of theirs (the user's own, 24 Dec 2026). Picked in the list
-- header's panel (UI/List/SortPanel.lua); the rules: UI/List/SortRules.lua.
local _, ns = ...
local Logic = ns.Logic

----------------------------------------
-- The settings the order is made of
----------------------------------------
local SORTS = { "sortGroups", "sortQuests", "sortReady" } -- and sortMine, the player's order of the groups (Logic.SORT_GROUPS)

-- Another order of the groups: it is the one in use from then on.
function ns.SetSortMine(order)
	ns.KeepSettings({ sortGroups = "mine", sortMine = order })
end

-- What Logic.Rows sorts by, or nil while the list is in the game's order.
function ns.Sorting()
	local mine, hard, ready = ns.Setting("sortGroups") == "mine", ns.Setting("sortQuests") == "hard", ns.Setting("sortReady")
	if not mine and not hard and ready == "mixed" then
		return nil
	end
	return { groups = mine and ns.Setting("sortMine") or nil, kind = ns.HeadKind, hard = hard, ready = ready ~= "mixed" and ready or nil }
end

-- Whether the player changed any of the three, or the order of the groups: the sort button's light.
function ns.SortChanged()
	for _, field in ipairs(SORTS) do
		if ns.Setting(field) ~= ns.SETTINGS[field].default then
			return true
		end
	end
	return not Logic.SortStart(ns.Setting("sortMine"))
end

-- Back to how it comes in one go, the order of the groups too (it is part of how it comes, 24 Dec 2026).
function ns.ClearSorting()
	local first = { sortMine = {} }
	for _, field in ipairs(SORTS) do
		first[field] = ns.SETTINGS[field].default
	end
	ns.KeepSettings(first)
end
