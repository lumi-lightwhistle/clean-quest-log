-- Clean Quest Log: the kinds a quest's words are coloured by, pure (the user's ask, 24 Dec 2026, docs/decisions/colours.md): how hard it
-- is for you, or ready to hand in, and in a chain the steps behind you, yours and those to come. Each has a colour of its own, of
-- the theme's until the player changes it (Core/OwnColors.lua): a kind of quest its number's and its name's, a step one. What a
-- quest wears: Core/QuestColors.lua. Picked in Settings > Theme (UI/Options/PageNames.lua, PageSteps.lua) and in Edit mode.
local _, ns = ...
local Logic = ns.Logic
local hex = Logic.HexRGB

----------------------------------------
-- The kinds
----------------------------------------
-- key; name, short, note: what it is called and what it means; up: how far over the player's level the example of it is; rgb: the game's
-- own colour of it (none for `ready`, which is the look's green); no, title: its two colours' keys in the player's own.
Logic.QUEST_KINDS = {
	{ key = "deadly", up = 6, rgb = { 1, 0.098, 0.098 }, name = "Very hard quest", short = "Very hard", note = "5 or more levels above you" },
	{ key = "hard", up = 3, rgb = { 1, 0.502, 0.251 }, name = "Hard quest", short = "Hard", note = "3 or 4 levels above you" },
	{ key = "normal", up = 0, rgb = { 1, 0.82, 0 }, name = "Quest at your level", short = "At your level",
		note = "Up to 2 levels above or below you" },
	{ key = "easy", up = -7, rgb = { 0.251, 0.753, 0.251 }, name = "Easy quest", short = "Easy", note = "3 or more levels below you" },
	{ key = "grey", up = -28, rgb = { 0.502, 0.502, 0.502 }, name = "Very easy quest", short = "Very easy", note = "Far below your level" },
	{ key = "ready", up = -3, name = "Ready to hand in", short = "Ready to hand in", note = "Finished, only the reward is left" },
}

-- A chain's steps: key: its colour's in the player's own; state: as ns.C.rowTitle has it.
Logic.CHAIN_STEPS = {
	{ key = "stepDone", state = "done", name = "Finished steps", note = "Steps you have done" },
	{ key = "stepNow", state = "current", name = "Your step", note = "The step you are on" },
	{ key = "stepNext", state = "ahead", name = "Later steps", note = "Steps still to come" },
}

-- What is offered for each of them beside the theme's own.
Logic.QUEST_SWATCHES = { { "ff4d3d", "Red" }, { "ff8040", "Orange" }, { "ffd100", "Yellow" }, { "f4e8cb", "Cream" }, { "ffffff", "White" },
	{ "a9a39a", "Grey" }, { "40c040", "Green" }, { "58e3a6", "Jade" }, { "6aa9ee", "Blue" }, { "b795ea", "Purple" } }

local KIND = {}
for _, k in ipairs(Logic.QUEST_KINDS) do
	KIND[k.key], k.no, k.title = k, k.key .. "No", k.key .. "Name"
end

function Logic.QuestKind(key)
	return KIND[key]
end

-- The level the example of kind k has, for a player of level `mine`.
function Logic.KindLevel(k, mine)
	return math.max(1, mine + k.up)
end

----------------------------------------
-- What of the player's own colours is a quest's
----------------------------------------
-- { [kind] = { its number's colour, its name's } }, only what they changed; `own`: their colours as they are saved ({ key = "rrggbb" }).
function Logic.KindColors(own)
	local out = {}
	for key, k in pairs(KIND) do
		local a, b = own and own[k.no], own and own[k.title]
		if a or b then
			out[key] = { a and hex(a), b and hex(b) }
		end
	end
	return out
end

-- `own` without them: another look for the names is picked (Logic.LookWith).
function Logic.DropKinds(own)
	for _, k in pairs(KIND) do
		own[k.no], own[k.title] = nil, nil
	end
end

-- The number of a step before its name: the name's colour, as much darker as a theme's is.
function Logic.StepNumber(c)
	return { c[1] * 0.74, c[2] * 0.74, c[3] * 0.74 }
end

----------------------------------------
-- A save from before them
----------------------------------------
-- o: what was changed in a look, as saved. Until 24 Dec 2026 "Quest names" had one colour for all the unfinished ones (own.quests: their
-- number by difficulty still) and for your step, "Completed" one (own.done), or a choice of two greens (green); as they now say it.
function Logic.OldQuestColors(o)
	local was = type(o.own) == "table" and o.own or {}
	local two = type(o.green) == "string" and Logic.OLD_GREENS[o.green] or {}
	local ready, done = was.done or two[1], was.done or two[2]
	if not (was.quests or ready) then
		return o
	end
	local own = {}
	for key, v in pairs(was) do
		own[key] = v
	end
	for key, k in pairs(KIND) do
		if key == "ready" then
			own[k.no], own[k.title] = own[k.no] or ready, own[k.title] or ready
		else
			own[k.title] = own[k.title] or was.quests
		end
	end
	own.stepDone, own.stepNow = own.stepDone or done, own.stepNow or was.quests
	return { names = was.quests and "gold" or o.names, btn = o.btn, own = own }
end

Logic.OLD_GREENS = { now = { "1aff1a", "4cc44c" }, ready = { "1aff1a", "8f9f7e" }, soft = { "6ee35c", "5da552" },
	lime = { "a8f07a", "6d9c43" }, jade = { "58e3a6", "4f9f80" }, gold = { "1aff1a", "b89c62" } }
