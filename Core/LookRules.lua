-- Clean Quest Log: the window's looks, pure (the "Quest log polish" round, 22 Dec 2026, docs/decisions/colours.md): the
-- seven parts and their colours, the ten looks made of them, the three sliders, and what a player's picks make of
-- every colour is Core/LookColors.lua's. Saving and wearing them: Settings/Looks.lua, Core/Paint.lua. The settings page:
-- UI/Options/OptionsColours.lua.
-- Picks: { part = choice or "own", ..., strong = 100, light = 100, rim = 100, own = { part = "rrggbb" } }.
local _, ns = ...
local Logic = ns.Logic

local function hex(h)
	return h and Logic.HexRGB(h) or nil
end

----------------------------------------
-- The parts and their choices, in the settings page's order: { key, name, colours }
----------------------------------------
-- panel: also `glow`, how much of the light at a panel's top is left, and `warm`, how warm the light text stays; green:
-- ready to turn in, then done; ink: the name you can click, then the page's headings (none: the page's own ink).
-- "now" is the window as it was before the looks: today's several golds and browns, each kept.
Logic.LOOK_PARTS = {
	{ key = "panel", name = "Dark panels", choices = {
		{ "now", "Warm brown", "22160f", glow = 1, warm = 1 }, { "walnut", "Walnut", "211a15", glow = 0.42, warm = 0.85 },
		{ "char", "Charcoal", "1c1b19", glow = 0.1, warm = 0.6 }, { "slate", "Slate", "1a1f26", glow = 0.3, warm = 0.5 },
		{ "night", "Midnight", "151d30", glow = 0.42, warm = 0.5 }, { "pine", "Pine", "15231d", glow = 0.34, warm = 0.7 },
		{ "wine", "Wine", "28151a", glow = 0.5, warm = 0.8 }, { "dusk", "Dusk", "221a2c", glow = 0.42, warm = 0.6 } } },
	{ key = "gold", name = "Gold", choices = { { "now", "Several golds", "ffd970" }, { "game", "Game yellow", "ffd100" },
		{ "soft", "Soft gold", "efce80" }, { "old", "Old gold", "d8b066" }, { "pale", "Champagne", "ebdcb6" },
		{ "amber", "Amber", "f4b04e" }, { "silver", "Silver", "dde1e6" }, { "ice", "Ice", "93d3ea" } } },
	{ key = "line", name = "Frame and lines", choices = { { "now", "Copper", "c98f4c" }, { "gold", "Gold", "dcb465" },
		{ "bronze", "Old bronze", "a08456" }, { "rose", "Rose copper", "c08c74" }, { "pewter", "Pewter", "a9acb2" },
		{ "iron", "Iron", "66625c" } } },
	{ key = "btn", name = "Buttons", choices = { { "now", "Game red", "6b120b" }, { "wine", "Deep wine", "4e1219" },
		{ "rust", "Rust", "6b2c12" }, { "bronze", "Bronze", "5f431c" }, { "steel", "Steel blue", "243a58" },
		{ "forest", "Forest", "1f4229" }, { "dusk", "Plum", "40294f" }, { "plain", "Plain", "33302c" } } },
	{ key = "names", name = "Quest names", noOwn = true, choices = {
		{ "game", "Game colours", note = "As the game colours them" },
		{ "soft", "Softer", note = "The same meaning, less neon" },
		{ "level", "Level only", note = "Only the level is coloured; names are cream until you can hand them in" },
		{ "gold", "One gold", note = "Names in your gold, the level still coloured" } } },
	{ key = "green", name = "Ready and done", choices = { { "now", "Two greens", "1aff1a", "4cc44c" },
		{ "ready", "Ready stands out", "1aff1a", "8f9f7e" }, { "soft", "Soft green", "6ee35c", "5da552" },
		{ "lime", "Lime", "a8f07a", "83a862" }, { "jade", "Jade", "58e3a6", "4f9f80" },
		{ "gold", "Done in gold", "1aff1a", "b89c62" } } },
	{ key = "ink", name = "On the page", choices = { { "now", "Blue name", "1d4378" },
		{ "heads", "Red headings", "1d4378", "6e1c0c" }, { "brown", "Brown headings", "1d4378", "603a12" },
		{ "rust", "Rust name", "86240a" }, { "teal", "Teal name", "0f5150" }, { "plain", "Ink only", "2a1a0a" } } },
}

-- The sliders: in % of the picked colours; 100 leaves them as they are.
Logic.LOOK_SLIDERS = {
	{ key = "strong", name = "Strength", note = "How strong every colour is", min = 40, max = 140, step = 5 },
	{ key = "light", name = "Panel light", note = "How bright the dark panels are", min = 60, max = 180, step = 5 },
	{ key = "rim", name = "Frame light", note = "How bright the frame and the lines are", min = 50, max = 130, step = 5 },
}

-- The looks: panel, gold, line, btn, names, green, ink. The first is the default for everyone.
Logic.LOOKS = {
	{ "classic", "Game classic", "char", "game", "gold", "now", "game", "now", "now" },
	{ "quiet", "Quiet gold", "walnut", "soft", "bronze", "wine", "soft", "ready", "now" },
	{ "midnight", "Midnight", "night", "soft", "bronze", "steel", "soft", "ready", "now" },
	{ "slate", "Slate", "slate", "pale", "pewter", "wine", "level", "soft", "now" },
	{ "pine", "Pine", "pine", "soft", "gold", "forest", "soft", "gold", "brown" },
	{ "wine", "Wine", "wine", "old", "rose", "wine", "soft", "ready", "heads" },
	{ "dusk", "Dusk", "dusk", "pale", "rose", "dusk", "soft", "jade", "now" },
	{ "ember", "Ember", "char", "amber", "now", "rust", "soft", "lime", "rust" },
	{ "iron", "Iron", "char", "silver", "iron", "plain", "level", "soft", "plain" },
	{ "copper", "Copper", "now", "now", "now", "now", "game", "now", "now" },
}
Logic.LOOK_DEFAULT = "classic"

local PART, CHOICE, SLIDER, LOOK = {}, {}, {}, {}
for _, p in ipairs(Logic.LOOK_PARTS) do
	PART[p.key], CHOICE[p.key] = p, {}
	for _, c in ipairs(p.choices) do
		CHOICE[p.key][c[1]] = c
	end
end
for _, s in ipairs(Logic.LOOK_SLIDERS) do
	SLIDER[s.key] = s
end
for _, l in ipairs(Logic.LOOKS) do
	LOOK[l[1]] = l
end

-- A part's choice ({ key, name, colours }; nil for "own" or an unknown one), and a look's name.
function Logic.LookChoice(part, choice)
	return CHOICE[part] and CHOICE[part][choice]
end

function Logic.LookName(key)
	return key == "mix" and "My mix" or LOOK[key] and LOOK[key][2]
end

-- A look's picks, a new table each time (nil: no such look).
function Logic.LookPicks(key)
	local l = LOOK[key]
	if not l then
		return nil
	end
	local o = { own = {} }
	for i, p in ipairs(Logic.LOOK_PARTS) do
		o[p.key] = l[i + 2]
	end
	for _, s in ipairs(Logic.LOOK_SLIDERS) do
		o[s.key] = 100
	end
	return o
end

-- Two sets of picks alike: every part and every slider.
function Logic.SameLook(a, b)
	for key in pairs(PART) do
		if a[key] ~= b[key] or (a[key] == "own" and a.own[key] ~= b.own[key]) then
			return false
		end
	end
	for key in pairs(SLIDER) do
		if a[key] ~= b[key] then
			return false
		end
	end
	return true
end

-- One pick held to what there is: a part's choice ("own" with its hex code in `own`), a slider's number on its step
-- and in range; nil when it isn't one.
function Logic.LookPick(key, v)
	local s = SLIDER[key]
	if s then
		v = tonumber(v)
		if not v or v ~= v then
			return nil
		end
		return math.max(s.min, math.min(s.max, math.floor((v - s.min) / s.step + 0.5) * s.step + s.min))
	end
	if PART[key] and (CHOICE[key][v] or (v == "own" and not PART[key].noOwn)) then
		return v
	end
	return nil
end

-- Saved picks made whole: anything missing or odd takes the look `from`'s.
function Logic.ValidPicks(o, from)
	local out = Logic.LookPicks(LOOK[from] and from or Logic.LOOK_DEFAULT)
	o = type(o) == "table" and o or {}
	local own = type(o.own) == "table" and o.own or {}
	for key in pairs(PART) do
		local v = Logic.LookPick(key, o[key])
		local code = v == "own" and hex(own[key]) and own[key]:lower() or nil
		if v and (v ~= "own" or code) then
			out[key], out.own[key] = v, code
		end
	end
	for key in pairs(SLIDER) do
		out[key] = Logic.LookPick(key, o[key]) or out[key]
	end
	return out
end
