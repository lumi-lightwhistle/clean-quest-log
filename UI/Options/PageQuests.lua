-- Clean Quest Log: Settings > Quest page and > Quest chain (round 82, 25 Dec 2026, docs/decisions/settings.md), each beside an example of what it
-- changes. Chains come from Questie: without it the page says so and shows, faint, what there would be.
local _, ns = ...
local K = ns.Opt

----------------------------------------
-- The two pages
----------------------------------------
function K.QuestPage(p)
	K.Title(p, "Quest page", "What you see when you click a quest.")
	K.Block(p, "swapMotion", "page")
	K.Setting(p, "repMedal", "medal", { note = 450 })
	K.Setting(p, "chooseStrong", "choose")
end

function K.ChainPage(p)
	K.Title(p, "Quest chain", "Some quests follow each other, like parts of one story.\nThat is a quest chain. Each quest in it is a step.")
	if not ns.Questie.Loaded() then
		K.Needs(p, "Quest chains need Questie, a separate add-on.\nThis is how they look with it.")
	end
	K.Block(p, "mapChain", "chain")
	K.Block(p, "chainRows", "chain", true)
end
