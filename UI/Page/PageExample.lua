-- Clean Quest Log: the settings' example quest and chain (round 66, 24 Dec 2026 and round 82, the user's asks, docs/decisions/settings.md)
-- while they are lent (UI/Frame/Lend.lua), so what the settings change can be seen whatever the player's own quests are: Data/ExampleChain.lua's,
-- drawn as any quest is (PageRender.lua) and any chain (ChainRender.lua). They are in no log, their buttons are off, and the player's own
-- quest stays the selected one under them.
local _, ns = ...

----------------------------------------
-- What is lent
----------------------------------------
-- The quest and its page's words while it is shown, else nil.
function ns.ExampleQuest()
	if ns.Lent("example") then
		return select(2, ns.Questie.MadeChain())
	end
end

-- Its chain, else nil: none without Questie, as for any quest.
function ns.ExampleChain()
	return ns.Lent("example") and ns.Questie.Loaded() and (ns.Questie.MadeChain()) or nil
end
