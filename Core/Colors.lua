-- Clean Quest Log: every colour, as 0..1 triples from the mock's CSS (ns.C), in one section per screen area; UI code
-- reads them here and writes no colour of its own except black, white and documented alphas (docs/history/RESTRUCTURE-PLAN.md 3).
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
	-- Edit Mode's blue: the unlocked borders, their grab pills and the widths readout (13 Dec 2026, the user: "like
	-- Blizzard blue of sorts ... almost like they're in edit mode"; UI/Frame/Resize.lua)
	editBlue = hex("3fb0ff"),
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
-- Header: the title and the pane headers (header-ux round 2: the mock's .cap, .hl, .hs, .seg, .dv)
------------------------------------------------------------------------------------------------------------------------
	titleText = { 1, 0.82, 0 }, -- the template's title, recoloured gold
	-- A header's fill: #14110d under white 6 % at the top to 1.5 % at the foot (worked out: a vertical gradient).
	headTop = { 34.1 / 255, 31.28 / 255, 27.52 / 255 },
	headBottom = { 23.53 / 255, 20.57 / 255, 16.63 / 255 },
	headLabel = hex("c9bfa6"), -- labels; gold (`gold`) only for the chosen tab or the open pane's button
	headHover = hex("f0e6c8"), -- an unchosen tab's label under the mouse
	headOnHover = hex("ffe46b"), -- the chosen Map tab's label under the mouse (build C, dr.css .hl.on.hov)
	headSec = hex("a9a191"), -- counts and the level, 1 smaller
	headOff = hex("6f695e"), -- a button that can't be used now (no chain, no Questie)
	headDivider = { 154 / 255, 122 / 255, 68 / 255, 0.6 }, -- the 1-px rule between neighbouring tabs
	searchWell = { 0, 0, 0 }, -- the search's well, darker toward the top (alphas: Layout search.well)
	searchHover = { 1, 1, 1 }, -- the glass's hover fill (alpha: the Map tab's, Layout pageHead.map.hover)
	searchInk = { 0.95, 0.93, 0.88 }, -- the search's text while typing (UI/Header/Search.lua)
	searchBand = { 0.071, 0.059, 0.047 }, -- the header behind an open search (Clean Quest Tracker's panel; alpha: Layout search.band)
	searchRest = hex("d4ad6a"), -- its text and lit line while a filter rests (Clean Quest Tracker's bronze, in gold)

------------------------------------------------------------------------------------------------------------------------
-- List
------------------------------------------------------------------------------------------------------------------------
	zone = hex("e4dfd2"),
	count = hex("8c8677"),
	right = hex("9b9586"),
	thumb = hex("6d5a38"),
	-- A complete quest's title: Clean Quest Tracker's "Finished quests" colour (its default colorDone, the game's
	-- green), so a quest looks the same in both (12 Dec 2026).
	done = hex("1aff1a"),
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
	-- The painted themes' bar (the XP bar FINAL, the mock's rail8 with colours "game"; since the design round's build D
	-- the look X3 Ice, dr.js LOOKS.X3 and DRV): the channel, the dashes and their fills (ice; green when the selected
	-- quest would level you), the spark, the centre text and its bracket, the level 60 text, the diamond's fill, the
	-- glint and the level sweep (dr.css .glint b / .lsweep b).
	xpfChannel = hex("0b0806"),
	-- The bar's posts (13 Dec 2026, the game's own XP bar's dividers in the frame's gold): a dark post, its light core
	-- lit from the left, the seam's gold (GoldSeam's profile: #966e3e to #bc9852).
	xpfPost = hex("150f06"),
	xpfPostL = hex("96763e"),
	xpfPostR = hex("bc9852"),
	xpfDash = hex("dff8ff"),
	xpfDashGreen = hex("b6ff9e"),
	xpfGhost = { 98 / 255, 211 / 255, 239 / 255, 0.24 },
	xpfGhostGreen = { 125 / 255, 245 / 255, 105 / 255, 0.42 },
	xpfDiamond = { 120 / 255, 240 / 255, 100 / 255, 0.30 },
	xpfSpark = { 246 / 255, 220 / 255, 1, 0.75 },
	xpfTag = hex("c2cfff"),
	xpfMax = hex("e4ded2"),
	xpfGlint = { 220 / 255, 235 / 255, 1, 0.42 },
	xpfSweep = { 230 / 255, 255 / 255, 210 / 255, 0.55 },
	-- Its tooltip (T1, dr.js tipLines): the swatches and the mini bar's parts as RGB bytes (SW.p, the ice look's blue,
	-- SW.g; the selected quest's SW.d / SW.dg fills over the tooltip's near-black; the empty track), "sel" and
	-- "selGreen" swatches are the dashed icon.
	xpfTip = { cur = { 163, 53, 238 }, ready = { 63, 182, 220 }, green = { 79, 210, 79 }, sel = { 36, 47, 95 },
		selGreen = { 56, 107, 56 }, track = { 20, 17, 14 } },
	xpfTipHi = { 1, 1, 1, 0.07 }, -- the lit row (.hi)

------------------------------------------------------------------------------------------------------------------------
-- Drawer: the chain pane (mock P, quest-chain option C round 4) and the selection panel (design round P3)
------------------------------------------------------------------------------------------------------------------------
	paneLabel = hex("c9bfa6"), -- the sub-header's "Quest chain" (the mock's .hl)
	paneSec = hex("a9a191"), -- its "Step N of M", the pane header's "World map", a row's "NPC · Zone"
	-- A row's "[lvl] Title" per step state; the tray's picked step uses `trayTitle` for later steps
	rowTitle = { done = hex("4cbc4c"), current = { 1, 1, 1 }, next = hex("efe9dc"), future = hex("857f74") },
	rowSubDone = hex("6f695e"), -- a done row's "NPC · Zone"
	-- A row's party count (icon and number, Data/Party.lua): Clean Quest Tracker's party badge colour (its default
	-- colorBadge), the lighter shade once the whole party is on the step (CQT's Shade by 0.35 towards white)
	party = hex("d9b86e"),
	partyFull = hex("e6d1a1"),
	-- The chain's rail (the beads round, 13 Dec 2026; UI/Drawer/ChainBeads.lua): dim green behind you, grey ahead
	-- (plain beads) or dim grey (numbered); a numbered bead's digit on each state. The beads are textures.
	rail = { done = hex("2e6a2e"), ahead = hex("7d766a"), dim = hex("4d463c") },
	beadDigit = { done = hex("0b2a0b"), cur = hex("2a1a00"), ahead = hex("a39b8c") },
	paneNote = hex("a9a191"),
	trayText = hex("efe9dc"), -- row 1
	traySub = hex("a9a191"), -- row 2
	trayRep = hex("ebe5d6"),
	trayLabel = hex("8d8779"), -- "Choose one" / "Item", a step's state word
	trayTitle = { done = hex("4cbc4c"), current = { 1, 1, 1 }, next = hex("efe9dc"), future = hex("b9b2a4") },
	-- The selection panel (design round P3, dr.css .chip, .drbar, .drrule): a chip's text, its fill (black 42 %) and
	-- rim (mapLine 55 %); a bar's track and rim, its fill (UI-StatusBar tinted: the mock's gold); the XP's number
	chipWord = hex("d8cfbb"),
	barTrack = hex("0b0806"),
	barRim = hex("5d4724"),
	barFill = hex("c9940f"),
	xpWhite = { 1, 1, 1 },
	-- The chain's tabs (the chain overview round, 13 Dec 2026; the mock's index.html and r2.js): a tab's count beside an
	-- unpicked tab; the strip's rules between boxes (mapLine 45 %) and Route's rail (55 %) take mapLine; a reputation
	-- loss (the game's red); an item's name by quality, readable on the dark plate (QTXT); your XP bar's fill and the
	-- chain's part on it, a bar's back and a standing bar's ghost; the standings' colours (FACTION_BAR_COLORS, Hated to
	-- Exalted).
	tabCountDim = hex("6f6a5e"),
	repLoss = hex("ff4d33"),
	itemName = { [0] = hex("9d9d9d"), [1] = { 1, 1, 1 }, [2] = hex("1eff00"), [3] = hex("3c9cf0"), [4] = hex("b45cf5"),
		[5] = hex("ff8000") },
	gainXP = hex("94008c"),
	gainXPGhost = { 176 / 255, 60 / 255, 170 / 255, 0.55 },
	gainBack = hex("0d0a07"),
	gainRepGhost = { 140 / 255, 220 / 255, 150 / 255, 0.55 },
	standing = { hex("cc4d38"), hex("cc4d38"), hex("bf4500"), hex("e6b300"), hex("00991a"), hex("00991a"), hex("00991a"),
		hex("00991a") },

------------------------------------------------------------------------------------------------------------------------
-- Drawer: the zone map and "Where to go" (build 3, the mock P's map.js and win.css .mb, .chip, .dgn, .pr)
------------------------------------------------------------------------------------------------------------------------
	mapBg = hex("0b0907"), -- under the map art (.mb), and all of a map with no art
	mapShade = hex("080604"), -- the folded strip's label band (.slab) and the dungeon label's (.dgn)
	mapBox = hex("0d0b09"), -- a chip's and the note's fill (90 %)
	mapLine = hex("9a7a44"), -- their rim, the "+N" bead's, the "Where to go" bar's top line (35 %)
	chipText = hex("c9bfa6"), -- a chip's zone; its key word in trayLabel; the shown zone's chip in gold
	beadText = hex("d8cfb8"), -- "+N"
	beadFill = hex("15110c"),
	placeDim = hex("857f74"), -- a done or placeless row in "Where to go"
	pageLinkHot = hex("7a1d08"), -- the page's turn-in line under the pointer (.plink:hover)

------------------------------------------------------------------------------------------------------------------------
-- Popups
------------------------------------------------------------------------------------------------------------------------
	popupText = { 1, 1, 1 },
}
