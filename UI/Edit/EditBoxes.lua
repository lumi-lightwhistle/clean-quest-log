-- Clean Quest Log: what is in each of Edit mode's boxes (round 68, 24 Dec 2026, docs/decisions/edit-mode.md): by the key its parts have
-- (EditParts.lua). name: on the box and on the tag over the part; note: where it is seen; colours: kinds of Logic.OWN_COLORS; tiles: a
-- look picked by its picture; rows: a setting or two, each its name in Settings/Rows.lua (its words are the settings pages' own), or
-- { its name, wide = how wide its choices are here, label = what this box calls it, group = a small heading over it, under = true: under
-- its name }; page, part, kind: the settings page "More settings" opens, its part, the kind of quest or step there; peek: what the list
-- shows while the pointer is on the box (UI/List/ListPeek.lua); at: "card" under the card, "foot" over the XP bar, none: beside the part.
local _, ns = ...
local L = ns.Layout
local Logic = ns.Logic
local E, K = ns.Edit, ns.Opt

----------------------------------------
-- The boxes
----------------------------------------
-- The name and the note of a box that is one kind of colour are that kind's own.
local function kind(key, more)
	local p = Logic.OwnColor(key)
	more.name, more.note, more.colours = p.name, p.note, more.colours or { key }
	return more
end

E.BOXES = {
	zones = kind("zones", { page = "Quest list", part = 3, rows = { "zoneHigh", { "headText", label = "List text size" } } }),
	heads = { name = "Zone headings", note = "In the quest list", page = "Quest list", part = 2,
		tiles = { "texHeads", label = "Look", paint = K.Paint.head },
		rows = { { "headMark", wide = { 72, 74 } }, { "headMarkAt", wide = 122 }, { "texHeadsStrong", label = "Picture strength" } } },
	open = { name = "Open zones", note = "Behind their quests", page = "Quest list", part = 1,
		rows = { "openMaps", "openPics", "texOpenDark", "texOpenStrong" } },
	back = { name = "Background", note = "Behind the list", page = "Quest list", part = 1, peek = "empty",
		tiles = { "texList", label = "Look", paint = K.Paint.back, sides = Logic.TEX_SIDES, w = L.opt.list.back.w, h = L.opt.list.back.high },
		rows = { "texListDark" } },
	page = kind("page", { page = "Theme" }),
	choose = { name = "Reward choice box", note = "The box around \"Choose 1 of 2\"", page = "Quest page",
		rows = { { "chooseStrong", label = "Strength" } } },
	medals = { name = "XP and coins", note = "Reputation you'll earn, beside the XP and coins", page = "Quest page", rows = { "repMedal" } },
	buttons = kind("btn", { colours = { "btn", "btnw" }, page = "Theme", part = 1 }),
	path = kind("path", { page = "Theme", at = "card" }),
	line = kind("line", { page = "Theme", at = "card" }),
	book = { name = "General", note = "The window, its motion and its sounds", page = "General", at = "card",
		rows = { { "mapSide", wide = 90 }, "scale", { "swapMotion", wide = { 78, 70, 72 } }, { "soundWindow", group = "Sounds" }, "soundFocus" } },
	map = { name = "Map", note = "What the map shows", page = "Map", at = "card",
		rows = { { "mapIcons", wide = 166, under = true }, "dimOthers" } },
	xp = { name = "XP bar", note = "Along the bottom of the window", page = "General", at = "foot", rows = { "xpShow" } },
}

-- A quest: its kind's number and name; a chain's step: its one colour, and what is said under it.
for _, k in ipairs(Logic.QUEST_KINDS) do
	E.BOXES[k.key] = { name = k.name, note = k.note, colours = { k.no, k.title }, page = "Theme", part = 2, kind = k.key }
end
for _, s in ipairs(Logic.CHAIN_STEPS) do
	E.BOXES[s.key] = { name = s.name, note = s.note, colours = { s.key }, page = "Theme", part = 3, kind = s.key,
		rows = { { "chainLine", wide = { 124, 84 } } } }
end
