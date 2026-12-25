-- Clean Quest Log: the settings' example chain (24 Dec 2026; round 82, 25 Dec 2026, docs/decisions/settings.md): a made-up chain with you
-- on its third step, each step named for what it is ("The next step"), and the page of yours: it has everything a quest can give. Shown
-- while the settings are open (UI/Page/PageExample.lua) and drawn as any chain and any quest is, so each choice changes something
-- whatever the player's own quests are, with Questie or without. Its places are real ones, so their maps show; its quests are in no
-- log and no database: their ids are under 1, which nothing asks the game or Questie about. Their levels go by the player's.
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
local YOU = 3 -- the step you are on
-- Each step: its place, how far over the player's level it is, what a player at that level says of it (Logic.QUEST_KINDS), experience,
-- money (in copper), name, what to do; `give`: its items, the first `choose` of them to choose from; `rep`: what the Argent Dawn thinks of it.
local STEPS = {
	{ 1, -4, "easy", 5800, 4500, "The first step", "Talk to Anna" },
	{ 1, -2, "normal", 6200, 8500, "The second step", "Find the key" },
	{ 1, 0, "normal", 6200, 25071, "Your step now", "Find the lost letters", rep = 250, choose = 2,
		give = { item("A Fine Sword", "INV_Sword_39", 3), item("A Sturdy Shield", "INV_Shield_06", 3), item("Greater Healing Potion", "INV_Potion_54", 1) } },
	{ 2, 3, "hard", 6600, 12500, "The next step", "Open the old chest" },
	{ 2, 6, "deadly", 6600, 12500, "A later step", "Catch the thief" },
	{ 3, 0, "normal", 6600, 12500, "The last step", "Beat the boss" },
}
local WORDS = { obj = "This quest is only an example. It is here to show you what each setting changes.",
	desc = "Your own quests are safe. They come back when you press My quests or Done.\n\nTry a setting and look at this page." }

----------------------------------------
-- As the log reads a chain, a quest and its page
----------------------------------------
local chain, quest, at

local function build(level)
	local rows = {}
	for i, s in ipairs(STEPS) do
		local z, name, kind = unpack(PLACES[s[1]])
		name = Q.ZoneName(z) or name
		rows[i] = { id = -i, step = i, range = tostring(i), level = math.max(1, level + s[2]), kind = s[3], xp = s[4], gold = s[5], title = s[6],
			obj = s[7] .. ".", zone = name, state = i < YOU and "done" or i == YOU and "current" or i == YOU + 1 and "next" or "future",
			places = { at = { name = name, k = kind, z = z } }, -- (Q.StepPlaces)
			gives = { items = s.give or {}, choose = s.choose ~= nil, nChoice = s.choose or 0 },
			rep = s.rep and { { id = 529, name = "Argent Dawn", amount = s.rep } } or {} }
	end
	local r, todo = rows[YOU], STEPS[YOU][7]
	chain = { total = #rows, current = YOU, rows = rows }
	quest = { id = r.id, title = r.title, level = r.level, kind = r.kind, xp = r.xp, zone = r.zone, rep = r.rep,
		goals = { { name = todo, text = todo, have = 1, need = 3 } } }
	WORDS.money, WORDS.choices, WORDS.rewards = r.gold, ns.Logic.GiveSplit(r.gives)
	at = level
end

-- The chain (Logic.Chain's shape), your step of it as a quest (Data/Snapshot.lua's records) and its page's words and rewards
-- (Data/Details.lua's).
function Q.MadeChain()
	local level = ns.M and ns.M.player and ns.M.player.level or 1
	if at ~= level then
		build(level)
	end
	return chain, quest, WORDS
end

-- The step whose id this is, or nil: any real quest's.
function Q.MadeStep(id)
	return chain and chain.rows[-(id or 0)] or nil
end
