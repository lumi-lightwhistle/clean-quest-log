-- Clean Quest Log: the kinds a quest's words are coloured by, pure (the user's ask, 24 Dec 2026, docs/decisions/colours.md): how hard it
-- is for you, or complete; and the sets of colours there are for them. One choice for every theme, in the list and in the chains (round 82,
-- 25 Dec 2026): a set, over it the player's own for a kind's number and its name. What a quest wears: Core/QuestColors.lua. Picked in
-- Settings > Quest names (UI/Options/PageNames.lua).
local _, ns = ...
local Logic = ns.Logic
local hex = Logic.HexRGB

----------------------------------------
-- The kinds
----------------------------------------
-- key; name, note: what it is called and what it means; up: how far over the player's level the example of it is; rgb: the game's own colour of it (`ready`: a complete one's); no, title: its two colours' keys in the
-- player's own.
Logic.QUEST_KINDS = {
	{ key = "deadly", up = 6, rgb = { 1, 0.098, 0.098 }, name = "Very hard", note = "5 or more levels above you" },
	{ key = "hard", up = 3, rgb = { 1, 0.502, 0.251 }, name = "Hard", note = "3 or 4 levels above you" },
	{ key = "normal", up = 0, rgb = { 1, 0.82, 0 }, name = "At your level", note = "Within 2 levels of you" },
	{ key = "easy", up = -4, rgb = { 0.251, 0.753, 0.251 }, name = "Easy", note = "A few levels below you" },
	{ key = "grey", up = -28, rgb = { 0.502, 0.502, 0.502 }, name = "Very easy", note = "Far below your level" },
	{ key = "ready", up = -3, rgb = { 0.102, 1, 0.102 }, name = "Complete", note = "Done. Go and get your reward" },
}

-- What is offered for each of them.
Logic.QUEST_SWATCHES = { "ff4d3d", "ff8040", "ffd100", "f4e8cb", "ffffff", "a9a39a", "40c040", "58e3a6", "6aa9ee" }

----------------------------------------
-- The sets: { key, name }, the first everyone's until they pick; what each makes of a kind's colour
----------------------------------------
Logic.QUEST_NAMES = { { "game", "Full colour" }, { "soft", "Soft colour" }, { "level", "White" }, { "gold", "Gold" }, { "blind", "Colour-blind" } }
local TONES = {
	soft = { normal = hex("eccf87"), easy = hex("86bf78"), hard = hex("e2a067"), deadly = hex("e0705c"), grey = hex("99938a") },
	blind = { normal = hex("ffd100"), easy = hex("5aa8ff"), hard = hex("ff9a50"), deadly = hex("ff3030"), grey = hex("909090"),
		ready = hex("ffffff") },
}
local NAMES = { level = hex("f4e8cb"), gold = hex("ffd100") } -- only the number says how hard it is

local SET = {}
for _, c in ipairs(Logic.QUEST_NAMES) do
	SET[c[1]] = true
end

function Logic.QuestSet(v)
	return SET[v] and v or Logic.QUEST_NAMES[1][1]
end

local KIND = {}
for _, k in ipairs(Logic.QUEST_KINDS) do
	KIND[k.key], k.no, k.title = k, k.key .. "No", k.key .. "Name"
end

function Logic.QuestKind(key)
	return KIND[key]
end

-- Kind `kind`'s number (part 1) or name (2) in set `set`; the kind's own rgb where the set leaves the game's colour alone.
function Logic.QuestTone(set, kind, part)
	return part == 2 and kind ~= "ready" and NAMES[set] or TONES[set] and TONES[set][kind] or KIND[kind].rgb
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

-- What of `own` (saved: anything) is a colour of one of a quest's; nil: none is.
function Logic.QuestOwn(own)
	return Logic.OwnColors(own, true)
end

-- The player's quest colours { names = a set's key, own = { key = "rrggbb" } } with one more: another set (`part` "names"), which lets
-- their own go, or a colour of their own (nil: the set's); new tables.
function Logic.QuestsWith(quests, part, v)
	if part == "names" then
		return { names = v }
	end
	local own = {}
	for key, c in pairs(quests.own or {}) do
		own[key] = c
	end
	own[part] = v
	return { names = quests.names, own = next(own) and own or nil }
end
