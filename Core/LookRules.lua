-- Clean Quest Log: the window's themes, pure (the "Quest log polish" round, 22 Dec 2026, docs/decisions/colours.md; round 66,
-- docs/decisions/settings.md): the seven parts and their colours, the ten looks made of them, and the two parts a player can change in
-- the look they wear, beside its single colours (Core/OwnColors.lua). What the picks make of every colour is Core/LookColors.lua's.
-- Saving and wearing them: Settings/Looks.lua, Core/Paint.lua. The settings page: UI/Options/PageTheme.lua. Picks: { part = choice, ...
-- }.
local _, ns = ...
local Logic = ns.Logic

----------------------------------------
-- The parts and their choices, in the settings page's order: { key, name, colours }
----------------------------------------
-- panel: also `glow`, how much of the light at a panel's top is left, and `warm`, how warm the light text stays; green:
-- ready to turn in, then done; ink: the name you can click, then the page's headings (none: the page's own ink).
-- "now" is the window as it was before the looks: its several golds and browns, each kept.
Logic.LOOK_PARTS = {
	{ key = "panel", name = "Dark panels", choices = {
		{ "now", "Warm brown", "22160f", glow = 1, warm = 1 }, { "walnut", "Walnut", "211a15", glow = 0.42, warm = 0.85 },
		{ "char", "Charcoal", "1c1b19", glow = 0.1, warm = 0.6 }, { "slate", "Slate", "1a1f26", glow = 0.3, warm = 0.5 },
		{ "night", "Midnight", "151d30", glow = 0.42, warm = 0.5 }, { "pine", "Pine", "15231d", glow = 0.34, warm = 0.7 },
		{ "wine", "Wine", "28151a", glow = 0.5, warm = 0.8 }, { "dusk", "Dusk", "221a2c", glow = 0.42, warm = 0.6 } } },
	{ key = "gold", name = "Gold", choices = { { "now", "Several golds", "ffd970" }, { "game", "Game yellow", "ffd100" },
		{ "soft", "Soft gold", "efce80" }, { "old", "Old gold", "d8b066" }, { "pale", "Champagne", "ebdcb6" },
		{ "amber", "Amber", "f4b04e" }, { "silver", "Silver", "dde1e6" } } },
	{ key = "line", name = "Frame and lines", choices = { { "now", "Copper", "c98f4c" }, { "gold", "Gold", "dcb465" },
		{ "bronze", "Old bronze", "a08456" }, { "rose", "Rose copper", "c08c74" }, { "pewter", "Pewter", "a9acb2" },
		{ "iron", "Iron", "66625c" } } },
	{ key = "btn", name = "Buttons", choices = { { "now", "Game red", "6b120b" }, { "wine", "Deep wine", "4e1219" },
		{ "rust", "Rust", "6b2c12" }, { "bronze", "Bronze", "5f431c" }, { "steel", "Steel blue", "243a58" },
		{ "forest", "Forest", "1f4229" }, { "dusk", "Plum", "40294f" }, { "plain", "Plain", "33302c" } } },
	{ key = "green", name = "Completed", choices = { { "now", "Two greens", "1aff1a", "4cc44c" },
		{ "ready", "Green and grey", "1aff1a", "8f9f7e" }, { "soft", "Soft green", "6ee35c", "5da552" },
		{ "lime", "Lime", "a8f07a", "6d9c43" }, { "jade", "Jade", "58e3a6", "4f9f80" },
		{ "gold", "Green and gold", "1aff1a", "b89c62" } } },
	{ key = "ink", name = "On the page", choices = { { "now", "Blue name", "1d4378" },
		{ "heads", "Red headings", "1d4378", "6e1c0c" }, { "brown", "Brown headings", "1d4378", "603a12" },
		{ "rust", "Rust name", "86240a" }, { "plain", "Ink only", "2a1a0a" } } },
}

-- The parts a player can change in a look, kept with it (round 66), beside the colours of their own (`own` in the picks, { key =
-- "rrggbb" }: Core/OwnColors.lua).
Logic.LOOK_TWEAKS = { "btn" }

-- The looks: panel, gold, line, btn, green, ink; a quest's colours are no part of them (Core/QuestKinds.lua). The first is the default for
-- everyone. A finished step is a real green in each, never a gold or a grey one that passes for yours (round 69).
Logic.LOOKS = {
	{ "classic", "Game classic", "char", "game", "gold", "now", "now", "now" },
	{ "quiet", "Quiet gold", "walnut", "soft", "bronze", "wine", "soft", "now" },
	{ "midnight", "Midnight", "night", "soft", "bronze", "steel", "jade", "now" },
	{ "slate", "Slate", "slate", "pale", "pewter", "wine", "soft", "now" },
	{ "pine", "Pine", "pine", "soft", "gold", "forest", "soft", "brown" },
	{ "wine", "Wine", "wine", "old", "rose", "wine", "soft", "heads" },
	{ "dusk", "Dusk", "dusk", "pale", "rose", "dusk", "jade", "now" },
	{ "ember", "Ember", "char", "amber", "now", "rust", "lime", "rust" },
	{ "iron", "Iron", "char", "silver", "iron", "plain", "soft", "plain" },
	{ "copper", "Copper", "now", "now", "now", "now", "now", "now" },
}
Logic.LOOK_DEFAULT = "classic"

local PART, CHOICE, LOOK, TWEAK = {}, {}, {}, {}
for _, p in ipairs(Logic.LOOK_PARTS) do
	PART[p.key], CHOICE[p.key] = p, {}
	for _, c in ipairs(p.choices) do
		CHOICE[p.key][c[1]] = c
	end
end
for _, l in ipairs(Logic.LOOKS) do
	LOOK[l[1]] = l
end
for _, part in ipairs(Logic.LOOK_TWEAKS) do
	TWEAK[part] = true
end

-- A part's choice ({ key, name, colours }; nil: none such), its choices, and a look's name.
function Logic.LookChoice(part, choice)
	return CHOICE[part] and CHOICE[part][choice]
end

function Logic.LookChoices(part)
	return PART[part].choices
end

function Logic.LookName(key)
	return LOOK[key] and LOOK[key][2]
end

-- A look's picks, a new table each time (nil: no such look). tweaks: { part = choice, own = { ... } }, what the player changed
-- in it; quests: { names, own }, their quest colours, the same in every look.
function Logic.LookPicks(key, tweaks, quests)
	local l = LOOK[key]
	if not l then
		return nil
	end
	local o = {}
	for i, p in ipairs(Logic.LOOK_PARTS) do
		o[p.key] = l[i + 2]
	end
	for _, part in ipairs(Logic.LOOK_TWEAKS) do
		o[part] = tweaks and tweaks[part] or o[part]
	end
	o.own = tweaks and Logic.OwnColors(tweaks.own) or nil
	o.names, o.quests = Logic.QuestSet(quests and quests.names), quests and Logic.QuestOwn(quests.own) or nil
	return o
end

-- A look's changes with one more: a part's choice, or a colour of the player's own (nil: the look's; "line" and
-- "panel" are parts of a look too, but only a colour here); a new table.
function Logic.LookWith(tweaks, part, v)
	local out = { own = {} }
	for _, p in ipairs(Logic.LOOK_TWEAKS) do
		out[p] = tweaks and tweaks[p]
	end
	for kind, c in pairs(tweaks and tweaks.own or {}) do
		out.own[kind] = c
	end
	if TWEAK[part] then
		out[part] = v
	elseif part then
		out.own[part] = v
	end
	return out
end

-- What of `o` (saved: anything) changes look `key`, held to what there is; nil: nothing does.
function Logic.LookTweaks(key, o)
	local own, out = Logic.LookPicks(key), nil
	o = type(o) == "table" and o or nil
	for _, part in ipairs(own and o and Logic.LOOK_TWEAKS or {}) do
		if CHOICE[part][o[part]] and o[part] ~= own[part] then
			out = out or {}
			out[part] = o[part]
		end
	end
	local colors = own and o and Logic.OwnColors(o.own) or nil
	if colors then
		out = out or {}
		out.own = colors
	end
	return out
end

local function holds(a, b)
	for key, v in pairs(b or {}) do
		if not a or a[key] ~= v then
			return false
		end
	end
	return true
end

-- Two sets of picks alike.
function Logic.SameLook(a, b)
	for key in pairs(PART) do
		if a[key] ~= b[key] then
			return false
		end
	end
	return a.names == b.names and holds(a.own, b.own) and holds(b.own, a.own) and holds(a.quests, b.quests) and holds(b.quests, a.quests)
end
