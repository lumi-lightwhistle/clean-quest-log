-- Clean Quest Log: the settings' example quest and chain (round 66 and 24 Dec 2026, the user's asks, docs/decisions/settings.md):
-- the quest is shown while Settings > Quest page is open, the chain (Data/ExampleChain.lua) while Quest chain is, so what they
-- change can be seen whatever the player's own quests are. Drawn as any quest is (PageRender.lua) and any chain (ChainRender.lua):
-- they are in no log, their buttons are off, and the player's own quest stays the selected one under them.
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

local shown -- "quest" or "chain"

-- Shows one from the next draw of the log ("quest", or "chain": the player's own is put by, UI/Drawer/Pane/DrawerSlide.lua), or
-- (nil) the selected quest again. Behind the quest lies the selected one's own map.
function ns.ShowExample(kind)
	if (kind == "chain") ~= (shown == "chain") then
		ns.KeepChain(kind == "chain")
	end
	shown = kind
	local own = ns.M and ns.S.sel and ns.M.byId[ns.S.sel]
	QUEST.zone = own and own.zone or nil
end

-- The player goes on from it themselves (a quest picked, Back): it goes, and the wish it had, which was not theirs. True when one
-- was there. Not drawn.
function ns.LeaveExample()
	if not shown then
		return false
	end
	ns.ShowExample(nil)
	ns.ShowWant(false)
	return true
end

function ns.ExampleKind()
	return shown
end

-- The quest and its page's words while one is shown (the chain: your step of it), else nil.
function ns.ExampleQuest()
	if shown == "chain" then
		return select(2, ns.Questie.MadeChain())
	elseif shown then
		return QUEST, PAGE
	end
end

-- The chain while it is shown and Questie, which every chain needs, is ready; else nil.
function ns.ExampleChain()
	return shown == "chain" and ns.Questie.QuestieReady() and (ns.Questie.MadeChain()) or nil
end
