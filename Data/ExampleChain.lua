-- Clean Quest Log: the settings' example chain (the user's ask, 24 Dec 2026, docs/decisions/settings.md): a made-up chain with you on
-- its second step, shown while Settings > Quest chain or Theme's Chain steps is open (UI/Page/PageExample.lua) and drawn as any chain
-- is, so each choice of that page changes something whatever the player's own quests are. Its places are real ones, so their maps show;
-- its quests are in no log and no database: their ids are under 1, which nothing asks the game or Questie about.
local _, ns = ...
local Q = ns.Questie

local ICON = "Interface\\Icons\\"
local function item(name, icon, quality)
	return { name = name, texture = ICON .. icon, count = 1, quality = quality, usable = true }
end

----------------------------------------
-- What it is made of
----------------------------------------
-- Its places: the zone's id, its English name (for a client that gives none), its kind (Q.ZoneKind: 1 a dungeon).
local PLACES = { { 28, "Western Plaguelands", 0 }, { 139, "Eastern Plaguelands", 0 }, { 2017, "Stratholme", 1 } }
local YOU = 2 -- the step you are on
-- Each step: its place, level, experience, money (in copper), name, what to do; `give`: its items, the first `choose` of
-- them to choose from; `rep`: what the Argent Dawn thinks of it.
-- With every step's details it is as high as the map over the settings' strip has room for: no more steps, no longer words.
local STEPS = {
	{ 1, 55, 5800, 4500, "The Quiet Road", "Ask the watchman about the road" },
	{ 2, 58, 6200, 8500, "The Driver's Letters", "Find the three lost letters", rep = 100,
		give = { item("Greater Healing Potion", "INV_Potion_54", 1) } },
	{ 2, 58, 6200, 4000, "An Address in the City", "Show the letters to the captain" },
	{ 3, 60, 6600, 12500, "The Last Letter", "Deliver the last letter", rep = 250, choose = 2,
		give = { item("A Fine Sword", "INV_Sword_39", 3), item("A Sturdy Shield", "INV_Shield_06", 3) } },
}
local WORDS = { obj = "This quest chain is only here to show your choices. You are on its second step.",
	desc = "Your own quests are untouched. Your own view comes back when you leave this page." }

----------------------------------------
-- As the log reads a chain, a quest and its page
----------------------------------------
local chain, quest

local function build()
	local rows = {}
	for i, s in ipairs(STEPS) do
		local z, name, kind = unpack(PLACES[s[1]])
		name = Q.ZoneName(z) or name
		rows[i] = { id = -i, step = i, range = tostring(i), level = s[2], xp = s[3], gold = s[4], title = s[5], obj = s[6] .. ".",
			zone = name, state = i < YOU and "done" or i == YOU and "current" or i == YOU + 1 and "next" or "future",
			places = { at = { name = name, k = kind, z = z } }, -- (Q.StepPlaces)
			gives = { items = s.give or {}, choose = s.choose ~= nil, nChoice = s.choose or 0 },
			rep = s.rep and { { id = 529, name = "Argent Dawn", amount = s.rep } } or {} }
	end
	local r, todo = rows[YOU], STEPS[YOU][6]
	chain = { total = #rows, current = YOU, rows = rows }
	quest = { id = r.id, title = r.title, level = r.level, xp = r.xp, zone = r.zone, rep = r.rep,
		goals = { { name = todo, text = todo, have = 1, need = 3 } } }
	WORDS.money, WORDS.choices, WORDS.rewards = r.gold, ns.Logic.GiveSplit(r.gives)
end

-- The chain (Logic.Chain's shape), your step of it as a quest (Data/Snapshot.lua's records) and its page's words and rewards
-- (Data/Details.lua's).
function Q.MadeChain()
	if not chain then
		build()
	end
	return chain, quest, WORDS
end

-- The step whose id this is, or nil: any real quest's.
function Q.MadeStep(id)
	return chain and chain.rows[-(id or 0)] or nil
end
