-- Clean Quest Log: every colour (ns.C) as 0..1 triples, in one section per screen area. UI code reads them here and
-- writes no colour of its own except black, white and documented alphas. These are the "Copper" look's; the look you
-- pick (Settings > Colours) changes the values inside these tables, never the tables (Core/Paint.lua): a use that
-- keeps a colour on a region at build time goes through ns.Paint or ns.Text, so it follows.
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
	gild = hex("ffc56e"),
	-- The smooth surface of the list, the chain pane and the rewards' plate (round 44, 22 Dec 2026): top, `L.surf.mid`
	-- down and foot; the light at its top (its strength: L.surf.light)
	surfTop = hex("2c1d13"), surfMid = hex("22160f"), surfFoot = hex("170f0a"), surfGlow = hex("e88030"),
	-- a panel's metal edge: the chain pane's down its map side, the rewards' plate's across its top (the middle the
	-- lightest)
	edgeTop = hex("e3bd70"), edgeMid = hex("a57d3e"), edgeFoot = hex("7c5b2b"),
	titleMetal = hex("311a0d"), -- the frame's own title strip (Settings > Textures' picture of it)
	seam = hex("c9a35a"), capLine = hex("9a7a44"), -- the seams and the headers' foot lines (GoldSeam, CapLine: grey art)
	stripTop = hex("1c150e"),
	stripBottom = hex("0f0b08"),
	-- the page's button bar: the line at each join of its thirds, dark then light (UI/Footer/Buttons.lua)
	barJoinDark = { 0.05, 0, 0, 1 },
	barJoinLight = { 1, 0.75, 0.55, 0.28 },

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
	-- the rows, their boxes and arrows: Core/ColorsList.lua
	right = hex("9b9586"),
	thumb = hex("6d5a38"),
	-- A complete quest's title: Clean Quest Tracker's "Finished quests" colour (the game's green)
	done = hex("1aff1a"),
	-- Your zone (rounds 41 and 47, UI/List/HereArt.lua; the user's picks, 21-22 Dec 2026): its name gold, "You are here"
	-- soft, the line round its card, tag and button gold; the card's own light; the lit button's dark ground. Alphas: L.here.
	hereName = hex("ffd100"),
	hereNote = hex("d8c9a2"),
	hereEdge = hex("e4b868"),
	hereCard = { 1, 0.98, 0.94 },
	hereLit = hex("15120c"),
	lightBright = 1.25,

----------------------------------------
-- Page
----------------------------------------
	parchment = { 0.79, 0.71, 0.54 }, -- the page's fill when QuestDetailsBackgrounds is missing
	pageThumb = { 64 / 255, 36 / 255, 8 / 255 },
	ink = hex("1e1206"),
	title = hex("140b03"),
	head = hex("1e1206"), -- the page's headings: the ink, unless the look colours them
	-- the line under the title and its dots (round 44 part 3, 22 Dec 2026); "Ready", "Done": stepDone, "Failed": goalFailed
	level = hex("57391a"), levelDot = hex("a5793f"),
	goalDone = hex("5b4a30"), -- 4.2:1 on the parchment (the page review, 14 Dec 2026; was 6e5d43, 3.05:1)
	goalFailed = hex("9b1c0a"),
	-- a goal's dot, a done one's tick, the light under the pointer, the arrow of the finished ones' row
	goalDot = { 122 / 255, 74 / 255, 28 / 255, 0.75 }, goalTick = hex("5d8a2c"), goalHot = { 1, 240 / 255, 190 / 255, 0.495 },
	goalArrow = hex("8a5a20"),
	-- what a person's mark on the map says (Logic.TurninNote, StepNote); also in its link's tooltip
	note = { ready = hex("1aff1a"), failed = hex("ff6a55"), ["not"] = hex("b9b6ae"), past = hex("8fce6c") },
	meta = hex("2e1d0a"),
	metaKey = hex("6e5434"),
	link = hex("7c1d04"), -- the Quest | Chain tabs' rule
	-- the turn-in line, blue (the user, 14 Dec 2026); turninHot under the pointer
	turnin = hex("1d4378"),
	turninHot = hex("2c5fa8"),
	-- the light behind a clicked link or goal while its place is lit on the map (UI/Page/PageLamp.lua): top, foot
	lineLamp = { top = { 1, 240 / 255, 190 / 255, 0.92 }, foot = { 1, 214 / 255, 128 / 255, 0.72 } },
	rule = hex("6b4a22"),
	-- The page review's pick (14 Dec 2026): the ink drop cap (the headings are C.ink since round 2).
	capInk = hex("2a1606"),
	headGroove = { 0, 0, 0, 0.75 }, headLip = { 0.62, 0.6, 0.56, 0.4 }, -- the headers' join over C1 (grey)
	stepNotYet = hex("7a4a1a"), stepDone = hex("2d6410"), -- another step on the page: "Not yet", "Done"
	pagePress = { 0, 0, 0, 0.20 }, -- the wash over Swap's page while the right button holds it (SwapPress.lua)

----------------------------------------
-- Footer: the XP bar
----------------------------------------
	-- The XP tooltip's note line, dim rows, level-up line and rule
	tipNote = hex("a9a191"),
	tipDim = hex("bdb5a5"),
	tipGreen = hex("4cbc4c"),
	tipRule = hex("46423c"),
	-- The XP bar (14 Dec 2026, the user's picks "Rested & ice" with a lime level-up): channel; earned (the rested blue)
	-- and ready (ice) on xp_bar, the ready part lime when turning it in would level you; the glass top light (white, ADD;
	-- fading to nothing); the hairline dividers (dark, then light, a screen pixel each); the cap's text.
	xpfChannel = hex("0b0806"),
	xpfEarned = hex("1f4fbf"),
	xpfIce = hex("3fc0e8"),
	xpfGreen = hex("a8f07a"),
	xpfGlass = { 1, 1, 1, 0.2 },
	xpfLineDark = { 8 / 255, 5 / 255, 3 / 255, 0.55 },
	xpfLineLight = { 1, 236 / 255, 190 / 255, 0.07 },
	xpfMax = hex("e4ded2"),
	-- Tooltip swatches and mini bar parts, RGB bytes (the bar's colours).
	xpfTip = { cur = { 31, 79, 191 }, ready = { 63, 192, 232 }, green = { 168, 240, 122 }, track = { 20, 17, 14 } },
	xpfTipHi = { 1, 1, 1, 0.07 },
	xpfTipBack = { 0.063, 0.059, 0.098, 0.85 }, -- the darker backing under that tooltip: its own tint

----------------------------------------
-- The quest chain: its header on the page (UI/Page/PageChain.lua) and its panel over the map (UI/Drawer/); round 44
-- part 2, docs/decisions/chain-panel.md. Alphas: Layout chainBar, chainRow, chainPlace, tray.
----------------------------------------
	-- the header and the panel's title: the ground shut (top, foot), open, the foot line; words, figures; the light
	-- under the pointer (Core/LookColors.lua works it out of the gold)
	chainTop = hex("1a120c"), chainFoot = hex("1c130d"), chainOpenTop = hex("33241a"), chainOpenFoot = hex("22170f"),
	chainLine = hex("8f7c57"), chainWord = hex("b3a78e"), chainInk = hex("eee5d0"), chainLit = hex("ffd598"),
	-- the header's progress: what is to come, the steps behind you, yours; the notch at a step's end; the step picked
	chainEmpty = hex("ffe8be"), chainDone = hex("388f3c"), chainYou = hex("ffcf56"), chainNotch = hex("1e0e02"),
	chainPick = hex("fff1c4"),
	-- the panel's title, its tabs (at rest, picked), its thin gold lines
	chainTitle = hex("f1e7cf"), chainTab = hex("bdb299"), chainTabOn = hex("ffd970"), chainRule = hex("e4b868"),
	-- a place's name over its steps, and under the pointer
	placeName = { done = hex("9d8a63"), ahead = hex("cdb07a"), hot = hex("ffe7b0") }, placeHot = hex("ffd282"),
	-- your step's band (top, foot), its edge, the light inside its top; the picked step's; a row's under the pointer
	bandTop = hex("ffa43a"), bandFoot = hex("f08628"), bandEdge = hex("ffcc70"), bandHot = hex("ffd682"),
	pickBand = hex("ffc46e"), pickEdge = hex("ffd68c"), rowBand = hex("ffaa48"),
	rowHot = { done = hex("74e06e"), ahead = hex("fff3d2") }, pickTitle = hex("fff0c8"),
	-- a row's second line: a later step's, yours, the picked one's
	rowSub = hex("968c78"), rowSubMine = hex("e2d6ba"), rowSubPick = hex("d9ccae"),
	-- the final reward's ground; its "Final reward", the Rewards view's quest names; its later steps' numbers
	prizeTop = hex("130d09"), prizeFoot = hex("18100b"), prizeSub = hex("a99d84"), rwStep = hex("efe4c8"),
	rwYours = hex("8d9a74"),
	-- Map mode's chain (UI/Frame/MapChain.lua): the page tabs' rule; "Chain · none"
	mmTabLine = { 107 / 255, 74 / 255, 34 / 255, 0.35 },
	mmTabNone = { 110 / 255, 84 / 255, 52 / 255, 0.7 },
	-- A row's "[lvl] Title" per step state
	rowTitle = { done = hex("3f9a44"), current = { 1, 1, 1 }, ahead = hex("a99f8c") },
	rowSubDone = hex("6f695e"),
	-- The party count (chain rows, a picked step, the list's pill): Clean Quest Tracker's badge colour, whatever the count.
	party = hex("d9b86e"),
	partyText = hex("f0e6cf"), -- the list's party pill: its number (Clean Quest Tracker's light text); the pill is `party`
	-- The chain's rail: green behind you, a dim brown ahead; a numbered bead's digit per state.
	rail = { done = hex("2f8a35"), ahead = hex("4d4537") },
	beadDigit = { done = hex("0b2a0b"), cur = hex("2a1a00"), ahead = hex("a39b8c") },
	trayText = hex("efe9dc"),
	traySub = hex("a9a191"),
	trayLabel = hex("8d8779"),
	xpWhite = { 1, 1, 1 }, -- an XP number
	-- The Rewards view: reputation lost, and still to come; item names by quality; your XP bar and the chain's part of
	-- it; a standing bar's back and ghost; the standings (FACTION_BAR_COLORS, Hated to Exalted).
	repLoss = hex("ff4d33"),
	repGain = hex("7fd67f"),
	itemName = { [0] = hex("9d9d9d"), [1] = { 1, 1, 1 }, [2] = hex("1eff00"), [3] = hex("3c9cf0"), [4] = hex("b45cf5"),
		[5] = hex("ff8000") },
	gainXP = hex("94008c"),
	gainXPGhost = { 176 / 255, 60 / 255, 170 / 255, 0.55 },
	gainBack = hex("0d0a07"),
	gainRepGhost = { 140 / 255, 220 / 255, 150 / 255, 0.55 },
	standing = { hex("cc4d38"), hex("cc4d38"), hex("bf4500"), hex("e6b300"), hex("00991a"), hex("00991a"), hex("00991a"),
		hex("00991a") },

----------------------------------------
-- Drawer: the map's ground
----------------------------------------
	mapBg = hex("0b0907"), -- under the map art, and all of a map with no art

----------------------------------------
-- Map mode's marks on Blizzard's docked map (MM4, UI/Frame/MapMarks.lua)
----------------------------------------
	-- the blob's fill and border alphas (0-255, as QuestPOIFrame takes them); the pick's are Blizzard's own
	markBlob = { pick = { 128, 192 }, hover = { 80, 140 } },
	markGlow = { 1, 0.886, 0.47 }, -- the soft glow on each spawn point (the mock's .glow, rgba(255, 226, 120))
	-- the glows' alphas: the pick's at rest, full (`pulse`) while a tracker click's pulse plays (the user's picks, 16 Dec
	-- 2026: "stays, faint", 70%); a hovered row's
	markGlowAlpha = { pick = 0.7, pulse = 1, hover = 0.7 },
	-- Other quests' Questie icons on the docked map while a quest is open (UI/Frame/MapDim.lua; the user's pick, 17 Dec
	-- 2026: "Dim others, other quests at 35%")
	mapDim = 0.35,
	-- The map highlight (UI/Frame/MapLight.lua; round 44 part 5, 22 Dec 2026, docs/decisions/map-light.md): the rest of the
	-- map darker (50%: the user's pick, 22 Dec 2026); a person's ring and the glow behind their mark, grey while it can't
	-- be handed in; the label's words; what a click does (`no`: nothing, in combat), at the small map's foot; its ground, its rim
	-- and the light on a goal's places
	mapShade = { 13 / 255, 6 / 255, 3 / 255, 0.50 },
	mapRing = { 1, 224 / 255, 140 / 255, 0.95 }, mapRingNot = { 226 / 255, 226 / 255, 232 / 255, 0.85 },
	mapMarkGlow = { 1, 214 / 255, 70 / 255, 0.85 },
	mapLabel = { title = hex("ffd100"), titleNot = hex("ece7da"), line = { 1, 1, 1 }, act = hex("ffd970"),
		no = hex("ff9a86") },
	mapSmallGround = hex("0b0a10"),
	mapSmallRim = { 228 / 255, 184 / 255, 104 / 255, 0.6 }, mapGoalLight = { 1, 207 / 255, 96 / 255, 0.34 },
	-- the button back to a zone, over the map: the ground (top, foot), its line and top light; the button's words, ground, line
	mapBack = { top = hex("4a3018"), foot = hex("2a1a0f"), line = hex("c79445"), lip = { 1, 240 / 255, 200 / 255, 0.2 },
		ink = hex("e4dcc6"), btn = { 0, 0, 0, 0.30 },
		btnLine = { 1, 214 / 255, 150 / 255, 0.22 }, btnHot = { 1, 214 / 255, 120 / 255, 0.9 } },
	-- The map-icons question (UI/Frame/MapAsk.lua; its prototype, 17 Dec 2026): the dim over the map, the help line,
	-- a card's rim (rest, hover; picked: the game's gold), its lines and the warning that a pick reaches every
	-- character, the Recommended tag's words (on gold) and "Not now"
	askDim = { 0, 0, 0, 0.74 }, askHelp = hex("e6e6e6"), askRim = hex("6b5a3c"), askRimHot = hex("c9a54a"),
	askDesc = hex("cfcfcf"), askWarn = hex("ff9a5a"), askTag = hex("1a1000"), askLater = hex("cfcfcf"),

----------------------------------------
-- Popups
----------------------------------------
	popupText = { 1, 1, 1 },

----------------------------------------
-- The settings window (UI/Options/): Clean Quest Tracker's own (its UI/Options.lua), warm charcoal and bronze
----------------------------------------
	-- the panel, the side column, the bronze accent, the teal rim light; the switch's solid tracks (bronze at 75 %, grey
	-- at 65 %, already over the panel) and its dimmed knob; the value box, the buttons' fill; white alphas for the
	-- words (`text`, `note`, `label`), the light over the log (`litEdge`, `litFill`) and the tooltip's
	opt = { window = { 0.069, 0.058, 0.047 }, side = { 0.055, 0.043, 0.035 }, accent = { 0.863, 0.655, 0.498 },
		teal = { 0.247, 0.663, 0.788 }, trackOn = { 0.665, 0.506, 0.385 }, trackOff = { 0.198, 0.194, 0.190 },
		knobOff = { 0.6, 0.59, 0.585 }, valBox = { 0.03, 0.023, 0.018 }, btn = { 0.089, 0.08, 0.072 },
		text = 0.9, note = 0.53, label = 0.41, navText = 0.7, litEdge = 0.95, litFill = 0.09,
		tip = { 0.62, 0.62, 0.62 } },
	-- every alpha the window draws with, by part (Clean Quest Tracker's): the panel and its edges, the close box, the
	-- side column, the foot and its buttons, the rows (shades, hover tint and edge), choices, sliders, insets, the
	-- notice, a greyed row (`off`), the light's chip
	optA = { win = 0.98, outline = 0.32, glow = 0.12, sideEdge = 0.18, rule = 0.28, rim = 0.75, closeFill = 0.25,
		closeEdge = 0.18, stroke = 0.7, hot = 0.6, thumb = 0.7, navFill = 0.16, navHover = 0.05, linkHover = 0.04,
		guide = 0.18, pinRule = 0.14, footFill = 0.9, footRule = 0.22, btnFill = 0.6, btnFillHot = 0.65, btnEdge = 0.3,
		btnEdgeHot = 0.45, doneHot = 0.8, btnText = 0.55, row1 = 0.1, row2 = 0.2, tint = 0.05, rowEdge = 0.55,
		list = 0.05, seg = 0.18, segFill = 0.18, segDiv = 0.12, segHover = 0.05, stepFill = 0.2, stepEdge = 0.08,
		stepHot = 0.4, track = 0.16, filled = 0.75, ring = 0.9, valFill = 0.5, valEdge = 0.12, insetFill = 0.18,
		insetText = 0.7, noticeEdge = 0.55, noticeLine = 0.06, noticeText = 0.8, off = 0.4, chip = 0.97, chipEdge = 0.6,
		-- the Colours page: a look's tile and its edges, its name, the empty mix's; a chip's edge; "Began as"
		look = 0.2, lookEdge = 0.09, lookOn = 0.16, lookHot = 0.45, lookName = 0.6, lookNone = 0.13, lookPlus = 0.25,
		swatch = 0.2, swatchHot = 0.65, swatchOn = 0.5, sideNote = 0.85,
		-- the Textures page: a part of the log's picture, lit and under the pointer
		planFill = 0.14, planHot = 0.55 },
	-- the log's picture on the Textures page: the map, a heading's slice of one, the page and its words
	planMap = { hex("5b4a33"), hex("3a2c1d") }, planLand = hex("6f7560"), planPage = hex("c69a5c"), planInk = hex("4a3014"),
}
