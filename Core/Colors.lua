-- Clean Quest Log: every colour (ns.C) as 0..1 triples, in one section per screen area. UI code reads them here and
-- writes no colour of its own except black, white and documented alphas.
local _, ns = ...

local function hex(h)
	return { tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255 }
end

ns.C = {
----------------------------------------
-- Shared: the game's gold, ice blue, and the chat colour codes (|cAARRGGBB) the text uses
----------------------------------------
	gold = { 1, 209 / 255, 0 },
	ice = hex("62d3ef"),
	-- Edit Mode's blue: the unlocked borders, their grab pills and the widths readout (UI/Frame/Resize.lua)
	white = { 1, 1, 1 },
	grey = hex("808080"),
	code = { gold = "|cffffd100", ice = "|cff62d3ef", pass = "|cff40ff40",
		fail = "|cffff4040" },

----------------------------------------
-- Frame
----------------------------------------
	warm = hex("ffd4a0"),
	gild = hex("ffc56e"),
	trim = hex("9a7a44"),
	stripTop = hex("1c150e"),
	stripBottom = hex("0f0b08"),

----------------------------------------
-- Header: the title and the pane headers
----------------------------------------
	titleText = { 1, 0.82, 0 },
	-- A header's fill: #14110d under white 6 % at the top to 1.5 % at the foot (a vertical gradient).
	headTop = { 34.1 / 255, 31.28 / 255, 27.52 / 255 },
	headBottom = { 23.53 / 255, 20.57 / 255, 16.63 / 255 },
	headLabel = hex("c9bfa6"),
	headHover = hex("f0e6c8"),
	headOnHover = hex("ffe46b"),
	headSec = hex("a9a191"),
	headOff = hex("6f695e"),
	headDivider = { 154 / 255, 122 / 255, 68 / 255, 0.6 },
	searchWell = { 0, 0, 0 }, -- alphas: Layout search.well
	searchHover = { 1, 1, 1 }, -- alpha: Layout pageHead.map.hover
	searchInk = { 0.95, 0.93, 0.88 },
	searchBand = { 0.071, 0.059, 0.047 }, -- the open search's header (Clean Quest Tracker's panel; alpha: search.band)
	searchRest = hex("d4ad6a"), -- its text and lit line while a filter rests

----------------------------------------
-- List
----------------------------------------
	zone = hex("e4dfd2"),
	count = hex("8c8677"),
	right = hex("9b9586"),
	thumb = hex("6d5a38"),
	-- A complete quest's title: Clean Quest Tracker's "Finished quests" colour (the game's green)
	done = hex("1aff1a"),
	listFill = hex("0d0b09"),
	lightBright = 1.25,

----------------------------------------
-- Page
----------------------------------------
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

----------------------------------------
-- Footer: the XP bar
----------------------------------------
	-- The XP tooltip's note line, dim rows, level-up line and rule
	tipNote = hex("a9a191"),
	tipDim = hex("bdb5a5"),
	tipGreen = hex("4cbc4c"),
	tipRule = hex("46423c"),
	-- The XP bar: channel, dashes and their fills (ice; green when the selected quest would level you), spark, text, glint
	-- and sweep.
	xpfChannel = hex("0b0806"),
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
	-- Tooltip swatches and mini bar parts, RGB bytes; "sel" / "selGreen" are the dashed icon.
	xpfTip = { cur = { 163, 53, 238 }, ready = { 63, 182, 220 }, green = { 79, 210, 79 }, sel = { 36, 47, 95 },
		selGreen = { 56, 107, 56 }, track = { 20, 17, 14 } },
	xpfTipHi = { 1, 1, 1, 0.07 },

----------------------------------------
-- Drawer: the chain pane and the selection panel
----------------------------------------
	paneLabel = hex("c9bfa6"),
	paneSec = hex("a9a191"), -- "Step N of M", "World map", a row's "NPC · Zone"
	-- Map mode's chain (UI/Frame/MapChain.lua): the map's chain button's backing; the page tabs' rule; "Chain · none"
	mmBtnBg = { 0, 0, 0, 0.72 },
	mmTabLine = { 107 / 255, 74 / 255, 34 / 255, 0.35 },
	mmTabNone = { 110 / 255, 84 / 255, 52 / 255, 0.7 },
	-- A row's "[lvl] Title" per step state; the tray's picked step uses `trayTitle` for later steps
	rowTitle = { done = hex("4cbc4c"), current = { 1, 1, 1 }, next = hex("efe9dc"), future = hex("857f74") },
	rowSubDone = hex("6f695e"),
	-- A row's party count: Clean Quest Tracker's badge colour; the lighter shade once the whole party is on the step.
	party = hex("d9b86e"),
	partyFull = hex("e6d1a1"),
	-- The chain's rail: dim green behind you, grey ahead (plain beads) or dim grey (numbered); a numbered bead's digit per
	-- state.
	rail = { done = hex("2e6a2e"), ahead = hex("7d766a"), dim = hex("4d463c") },
	beadDigit = { done = hex("0b2a0b"), cur = hex("2a1a00"), ahead = hex("a39b8c") },
	trayText = hex("efe9dc"),
	traySub = hex("a9a191"),
	trayRep = hex("ebe5d6"),
	trayLabel = hex("8d8779"),
	trayTitle = { done = hex("4cbc4c"), current = { 1, 1, 1 }, next = hex("efe9dc"), future = hex("b9b2a4") },
	-- The selection panel: a chip's text, fill (black 42 %) and rim (mapLine 55 %); a bar's track, rim and fill; the XP
	-- number.
	chipWord = hex("d8cfbb"),
	barTrack = hex("0b0806"),
	barRim = hex("5d4724"),
	barFill = hex("c9940f"),
	xpWhite = { 1, 1, 1 },
	-- The chain's tabs: unpicked tab counts; reputation loss red; item names by quality; your XP bar and the chain's part
	-- of it; a standing bar's back and ghost; the standings (FACTION_BAR_COLORS, Hated to Exalted).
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

----------------------------------------
-- Drawer: the zone map
----------------------------------------
	mapBg = hex("0b0907"), -- under the map art, and all of a map with no art
	mapShade = hex("080604"),
	mapBox = hex("0d0b09"),
	mapLine = hex("9a7a44"), -- their rim, the "+N" bead's (35 %)
	chipText = hex("c9bfa6"),
	beadText = hex("d8cfb8"),
	beadFill = hex("15110c"),
	pageLinkHot = hex("7a1d08"),

----------------------------------------
-- Map mode's looks (MM3): Blizzard's list and rewards block, as the mock (mm.css .zb, .bq, .rwb, .slot)
----------------------------------------
	bzZone = hex("a29d95"), -- a zone bar's name (bzZoneHover under the pointer)
	bzZoneHover = hex("d6d1c7"),
	bzGoal = hex("d7d2c6"), -- an objective under its quest
	bzReady = hex("1aff1a"), -- "Ready for turn-in"
	bzSel = { 1, 209 / 255, 0, 0.09 }, -- the selected quest's band, and its edge
	bzSelEdge = { 1, 209 / 255, 0, 0.35 },
	bzGround = hex("2a1a10"), -- the rewards block under its tile
	bzBand = hex("e6cfa8"), -- its "Rewards" title
	bzLabel = hex("cfc3ad"), -- "You will receive:", "Choose one of these:"
	bzEndLine = { 201 / 255, 154 / 255, 46 / 255, 0.3 },
	bzFade = { 190 / 255, 140 / 255, 80 / 255, 0.85 }, -- the page's fade over a pinned block, at the seam (clear above)

----------------------------------------
-- Map mode's marks on Blizzard's docked map (MM4, UI/Frame/MapMarks.lua; the mock's .marea, .marea.dim, .glow)
----------------------------------------
	markAlpha = { pick = 1, hover = 0.55, other = 0.3 }, -- our rings and glows: the pick, a hovered quest, the others
	markGlow = { 1, 0.886, 0.47 }, -- the glow's tint (the mock's rgba(255, 226, 120))
	-- the blob's fill and border alphas (0-255, as QuestPOIFrame takes them); the pick's are Blizzard's own
	markBlob = { pick = { 128, 192 }, hover = { 80, 140 }, other = { 40, 90 } },

----------------------------------------
-- Popups
----------------------------------------
	popupText = { 1, 1, 1 },
}
