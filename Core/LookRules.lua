-- Clean Quest Log: the window's themes, pure (the "Quest log polish" round, 22 Dec 2026, docs/decisions/colours.md; round 66,
-- docs/decisions/settings.md): the seven parts and their colours, the ten looks made of them, and the three parts a player
-- can change in the look they wear. What the picks make of every colour is Core/LookColors.lua's. Saving and wearing them:
-- Settings/Looks.lua, Core/Paint.lua. The settings page: UI/Options/PageTheme.lua.
-- Picks: { part = choice, ... }.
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
	{ key = "names", name = "Quest names", choices = { { "game", "By difficulty" }, { "soft", "By difficulty, softer" },
		{ "level", "Level number only" }, { "gold", "All one colour" } } },
	{ key = "green", name = "Completed", choices = { { "now", "Two greens", "1aff1a", "4cc44c" },
		{ "ready", "Green and grey", "1aff1a", "8f9f7e" }, { "soft", "Soft green", "6ee35c", "5da552" },
		{ "lime", "Lime", "a8f07a", "6d9c43" }, { "jade", "Jade", "58e3a6", "4f9f80" },
		{ "gold", "Green and gold", "1aff1a", "b89c62" } } },
	{ key = "ink", name = "On the page", choices = { { "now", "Blue name", "1d4378" },
		{ "heads", "Red headings", "1d4378", "6e1c0c" }, { "brown", "Brown headings", "1d4378", "603a12" },
		{ "rust", "Rust name", "86240a" }, { "plain", "Ink only", "2a1a0a" } } },
}

-- The parts a player can change in a look, kept with it (round 66), and the colour of their own that stands in for one (Edit
-- mode's, Core/OwnColors.lua: `own` in the picks, { kind = "rrggbb" }): picking the part's choice drops it.
Logic.LOOK_TWEAKS = { "names", "green", "btn" }
local OWN_FOR = { names = "quests", green = "done" }

-- The looks: panel, gold, line, btn, names, green, ink. The first is the default for everyone. A finished step is a real
-- green in each, never a gold or a grey one that passes for yours (round 69).
Logic.LOOKS = {
	{ "classic", "Game classic", "char", "game", "gold", "now", "game", "now", "now" },
	{ "quiet", "Quiet gold", "walnut", "soft", "bronze", "wine", "soft", "soft", "now" },
	{ "midnight", "Midnight", "night", "soft", "bronze", "steel", "soft", "jade", "now" },
	{ "slate", "Slate", "slate", "pale", "pewter", "wine", "level", "soft", "now" },
	{ "pine", "Pine", "pine", "soft", "gold", "forest", "soft", "soft", "brown" },
	{ "wine", "Wine", "wine", "old", "rose", "wine", "soft", "soft", "heads" },
	{ "dusk", "Dusk", "dusk", "pale", "rose", "dusk", "soft", "jade", "now" },
	{ "ember", "Ember", "char", "amber", "now", "rust", "soft", "lime", "rust" },
	{ "iron", "Iron", "char", "silver", "iron", "plain", "level", "soft", "plain" },
	{ "copper", "Copper", "now", "now", "now", "now", "game", "now", "now" },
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
-- in it.
function Logic.LookPicks(key, tweaks)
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
	o.tones = tweaks and tweaks.names and not (o.own and o.own.quests) or nil -- the chain's own step as the list says it
	return o
end

-- What the picks say of a part: its choice, or "own" while a colour of the player's own stands in for it.
function Logic.LookPart(o, part)
	return o.own and o.own[OWN_FOR[part]] and "own" or o[part]
end

-- A look's changes with one more: a part's choice (of the three), or a colour of the player's own (nil: the look's; "line" and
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
		if OWN_FOR[part] then
			out.own[OWN_FOR[part]] = nil
		end
	elseif part then
		out.own[part] = v
	end
	return out
end

-- What of `o` (saved: anything) changes look `key`, held to what there is; nil: nothing does.
function Logic.LookTweaks(key, o)
	local own, out = Logic.LookPicks(key), nil
	for _, part in ipairs(own and type(o) == "table" and Logic.LOOK_TWEAKS or {}) do
		if CHOICE[part][o[part]] and o[part] ~= own[part] then
			out = out or {}
			out[part] = o[part]
		end
	end
	local colors = own and type(o) == "table" and Logic.OwnColors(o.own) or nil
	if colors then
		out = out or {}
		out.own = colors
	end
	return out
end

-- Two sets of picks alike.
function Logic.SameLook(a, b)
	for key in pairs(PART) do
		if a[key] ~= b[key] then
			return false
		end
	end
	for _, p in ipairs(Logic.OWN_COLORS) do
		if (a.own and a.own[p.key]) ~= (b.own and b.own[p.key]) then
			return false
		end
	end
	return true
end
