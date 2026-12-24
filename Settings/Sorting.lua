-- Clean Quest Log: how the player sorts the quest list (round 54, 23 Dec 2026, docs/decisions/list-sort.md), account-wide:
-- the game's order or your own order of the groups, hardest quests first or not, and where the ready ones go. Out of the box
-- the zones come first, then dungeons, raids and battlegrounds, the ready ones at the bottom of theirs (the user's own, 24 Dec 2026). Picked in the list header's
-- panel (UI/List/SortPanel.lua); the rules: UI/List/SortRules.lua.
local _, ns = ...
local Logic = ns.Logic

----------------------------------------
-- The picks
----------------------------------------
-- sortMine is the player's order of the groups (Logic.SORT_GROUPS), a list: its own getter and setter are below; it is among
-- the picks only so Reset to defaults clears it.
local PICKS = {
	sortGroups = { choices = { game = true, mine = true }, default = "mine", redraw = "RenderList" },
	sortQuests = { choices = { easy = true, hard = true }, default = "easy", redraw = "RenderList" },
	sortReady = { choices = { mixed = true, top = true, bottom = true }, default = "bottom", redraw = "RenderList" },
	sortMine = { list = true },
}

ns.AddSettings(PICKS)
ns.SortGroups = ns.Getter("sortGroups")
ns.SetSortGroups = ns.Setter("sortGroups")
ns.SortQuests = ns.Getter("sortQuests")
ns.SetSortQuests = ns.Setter("sortQuests")
ns.SortReady = ns.Getter("sortReady")
ns.SetSortReady = ns.Setter("sortReady")

function ns.SortMine()
	return Logic.SortOrder(ns.db and ns.db.sortMine)
end

-- Another order of the groups: it is the one in use from then on.
function ns.SetSortMine(order)
	if ns.db then
		ns.db.sortMine = Logic.SortOrder(order)
		ns.SetSortGroups("mine")
	end
end

----------------------------------------
-- All three together
----------------------------------------
-- What Logic.Rows sorts by, or nil while the list is in the game's order.
function ns.Sorting()
	local mine, hard, ready = ns.SortGroups() == "mine", ns.SortQuests() == "hard", ns.SortReady()
	if not mine and not hard and ready == "mixed" then
		return nil
	end
	return { groups = mine and ns.SortMine() or nil, kind = ns.HeadKind, hard = hard, ready = ready ~= "mixed" and ready or nil }
end

-- Whether the player changed any of the three, or the order of the groups: the sort button's light.
function ns.SortChanged()
	return ns.SortGroups() ~= PICKS.sortGroups.default or not Logic.SortStart(ns.SortMine())
		or ns.SortQuests() ~= PICKS.sortQuests.default or ns.SortReady() ~= PICKS.sortReady.default
end

-- Back to how it comes in one go, the order of the groups too (it is part of how it comes, 24 Dec 2026).
function ns.ClearSorting()
	if ns.db then
		ns.db.sortMine, ns.db.sortQuests, ns.db.sortReady = nil, nil, nil
		ns.SetSortGroups(PICKS.sortGroups.default)
	end
end
