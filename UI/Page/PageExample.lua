-- Clean Quest Log: the quest page's example quest (round 66, the user's ask, 23 Dec 2026, docs/decisions/settings.md): shown
-- while Settings > Quest page is open, so what it changes can be seen whatever the player's own quest gives. Drawn as any
-- quest is (PageRender.lua), from what is written here: it is in no log, its buttons are off, and the player's own quest stays
-- the selected one under it.
local _, ns = ...

local ICON = "Interface\\Icons\\"

----------------------------------------
-- The quest
----------------------------------------
-- The quest as Data/Snapshot.lua's records are, and its page's words and rewards as Data/Details.lua's.
local QUEST = { id = 0, title = "Example quest", level = 58, xp = 6200,
	goals = { { name = "Change a setting and see it here", text = "Change a setting and see it here", have = 0, need = 1 } },
	rep = { { id = 529, name = "Argent Dawn", amount = 250 } } }
local PAGE = { obj = "This quest is only here to show your choices: it has everything a quest can give.",
	desc = "Your own quests and rewards are untouched. Your quest comes back when you leave this page.",
	money = 25071, choices = {
		{ name = "A Fine Sword", texture = ICON .. "INV_Sword_39", count = 1, quality = 3, usable = true },
		{ name = "A Sturdy Shield", texture = ICON .. "INV_Shield_06", count = 1, quality = 3, usable = true },
	}, rewards = {
		{ name = "Greater Healing Potion", texture = ICON .. "INV_Potion_54", count = 1, quality = 1, usable = true },
	} }

local shown

-- Shows it from the next draw of the page, or (nil) the selected quest again. Behind it lies that quest's own map.
function ns.ShowExample(on)
	shown = on and true or nil
	local own = ns.M and ns.S.sel and ns.M.byId[ns.S.sel]
	QUEST.zone = own and own.zone or nil
end

-- The quest and its page's words while it is shown, else nil.
function ns.ExampleQuest()
	if shown then
		return QUEST, PAGE
	end
end
