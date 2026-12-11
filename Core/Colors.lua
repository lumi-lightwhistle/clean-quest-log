-- Clean Quest Log: every colour, as 0..1 triples from the mock's CSS (ns.C), in one section per screen area; UI code
-- reads them here and writes no colour of its own except black, white and documented alphas (RESTRUCTURE-PLAN.md 3).
local _, ns = ...

local function hex(h)
	return { tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255 }
end
ns.Hex = hex

ns.C = {
------------------------------------------------------------------------------------------------------------------------
-- Shared: the game's gold, the mock's ice blue, and the chat colour codes (|cAARRGGBB) the text uses
------------------------------------------------------------------------------------------------------------------------
	gold = { 1, 209 / 255, 0 },
	ice = hex("62d3ef"),
	white = { 1, 1, 1 },
	grey = hex("808080"),
	code = { gold = "|cffffd100", ice = "|cff62d3ef", tabCount = "|cffe6e0d2", pass = "|cff40ff40",
		fail = "|cffff4040" },

------------------------------------------------------------------------------------------------------------------------
-- Frame
------------------------------------------------------------------------------------------------------------------------
	warm = hex("ffd4a0"),
	gild = hex("ffc56e"),
	trim = hex("9a7a44"), -- the trim rings round the list and the page
	stripTop = hex("1c150e"), -- the page's button strip, a vertical gradient (BUILD-BRIEF section 1)
	stripBottom = hex("0f0b08"),

------------------------------------------------------------------------------------------------------------------------
-- Header: the title, the ready badge, the pill and the cog
------------------------------------------------------------------------------------------------------------------------
	titleText = { 1, 0.82, 0 }, -- the template's title, recoloured gold
	badgeRing = hex("b08a42"),
	badgeRim = hex("160e05"),
	pill = hex("efe9dc"),
	cogSlot = { 0.35, 0.34, 0.32 }, -- the cog's dark slot: its 1-unit rim, the inside, the gear's tint
	cogInner = { 0.04, 0.035, 0.03 },
	cogGear = { 0.85, 0.83, 0.8 },

------------------------------------------------------------------------------------------------------------------------
-- List
------------------------------------------------------------------------------------------------------------------------
	zone = hex("e4dfd2"),
	count = hex("8c8677"),
	right = hex("9b9586"),
	thumb = hex("6d5a38"),
	listFill = hex("0d0b09"),
	lightBright = 1.25, -- the light idea's hovered title: its colour times this (filter: brightness(1.25))

------------------------------------------------------------------------------------------------------------------------
-- Page
------------------------------------------------------------------------------------------------------------------------
	parchment = { 0.79, 0.71, 0.54 }, -- the page's fill when QuestDetailsBackgrounds is missing
	pageThumb = { 64 / 255, 36 / 255, 8 / 255 },
	ink = hex("1e1206"),
	title = hex("140b03"),
	chip = hex("3b2810"),
	goalDone = hex("6e5d43"),
	meta = hex("2e1d0a"),
	metaKey = hex("6e5434"),
	link = hex("7c1d04"),
	rule = hex("6b4a22"),

------------------------------------------------------------------------------------------------------------------------
-- Footer: the XP bar (its trough is a vertical gradient, bottom to top)
------------------------------------------------------------------------------------------------------------------------
	xpLabel = hex("cfc6b0"),
	xpMid = hex("eaf8fc"),
	dash = hex("e8f6fb"),
	spark = hex("f6dcff"),
	xpBottom = { 0.086, 0.067, 0.047 },
	xpTop = { 0.024, 0.02, 0.016 },
	xpGhost = { 63 / 255, 199 / 255, 235 / 255 }, -- the outline's inside
	-- The ready segment's tooltip (BUILD-BRIEF section 3): the note line, the dim rows, the level-up line, the rule
	tipNote = hex("a9a191"),
	tipDim = hex("bdb5a5"),
	tipGreen = hex("4cbc4c"),
	tipRule = hex("46423c"), -- white at 14 % over the tooltip's near-black
	-- The painted themes' bar (the XP bar FINAL, the mock's rail8 with colours "game"): the channel, the dashes and
	-- their fills (blue-grey; green when the selected quest would level you), the spark, the centre text and its
	-- bracket, the level 60 text, the diamond's fill, the tooltip's five swatches as RGB bytes.
	xpfChannel = hex("0b0806"),
	xpfDashGreen = hex("b6ff9e"),
	xpfGhost = { 90 / 255, 125 / 255, 245 / 255, 0.32 },
	xpfGhostGreen = { 125 / 255, 245 / 255, 105 / 255, 0.5 },
	xpfDiamond = { 120 / 255, 240 / 255, 100 / 255, 0.30 },
	xpfSpark = { 246 / 255, 220 / 255, 1, 0.75 },
	xpfTag = hex("c2cfff"),
	xpfMax = hex("e4ded2"),
	xpfSwatch = { { 122, 21, 116 }, { 31, 63, 191 }, nil, { 95, 224, 95 }, nil }, -- 3 and 5 are dash icons

------------------------------------------------------------------------------------------------------------------------
-- Drawer (its inner panel is a vertical gradient, bottom to top)
------------------------------------------------------------------------------------------------------------------------
	drawerBottom = { 0.047, 0.039, 0.031 },
	drawerTop = { 0.082, 0.071, 0.059 },
	tabCount = hex("e6e0d2"),
	chainStep = hex("d6cfbf"),
	chainSum = hex("8d8779"),
	done = hex("4cbc4c"),
	next = hex("efe9dc"),
	future = hex("857f74"),
	pathDone = hex("3f9c3f"),
	pathAhead = hex("7d766a"),
	detail = hex("a9a191"),
	detailKey = hex("7f796c"),
	detailVal = hex("ebe5d6"),

------------------------------------------------------------------------------------------------------------------------
-- Popups
------------------------------------------------------------------------------------------------------------------------
	popupText = { 1, 1, 1 },
}
