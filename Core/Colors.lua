-- Clean Quest Log: every colour (ns.C) as 0..1 triples, in one section per screen area. UI code reads them here and
-- writes no colour of its own except black, white and documented alphas. These are the "Copper" look's; the look you
-- pick (Settings > Theme) changes the values inside these tables, never the tables (Core/Paint.lua): a use that
-- keeps a colour on a region at build time goes through ns.Paint or ns.Text, so it follows.
local _, ns = ...
local hex = ns.Logic.HexRGB

ns.C = {
----------------------------------------
-- Shared: the game's gold, ice blue, and the chat colour codes (|cAARRGGBB) the text uses
----------------------------------------
	gold = { 1, 209 / 255, 0 },
	ice = hex("62d3ef"),
	btnWord = { 1, 209 / 255, 0 }, questName = { 1, 209 / 255, 0 }, -- the same gold on a button, and on a quest named in one colour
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
	headSec = hex("a9a191"),
	searchInk = { 0.95, 0.93, 0.88 },
	searchRest = hex("d4ad6a"), -- its text while a filter rests
	searchNone = { 0.88, 0.42, 0.34 }, -- its count when nothing matches

----------------------------------------
-- List
----------------------------------------
	-- the rows, their boxes and arrows: Core/ColorsList.lua
	right = hex("9b9586"),
	-- the scroll bars (Core/ScrollBar.lua): what lies in the groove, its light where it runs; on the page's paper; the groove's shade
	scrollGold = hex("b8954f"), scrollWarm = hex("f3cd80"), scrollInk = hex("4a2909"), scrollInkWarm = hex("c0721c"), scrollSepia = hex("8a5a2c"), scrollShade = { 0, 0, 0 },
	-- A complete quest's title: Clean Quest Tracker's "Finished quests" colour (the game's green)
	done = hex("1aff1a"),
	-- Your zone (rounds 41, 47 and 53, UI/List/HereArt.lua; the user's picks, 21-23 Dec 2026): its name gold, "You are here"
	-- soft, the line round its button gold; the thin light round its card; the lit button's dark ground (alphas: L.here).
	-- hereBright: how much brighter a dim quest's name is on the card, never past full.
	hereName = hex("ffd100"),
	hereNote = hex("d8c9a2"),
	hereEdge = hex("e4b868"),
	hereCard = { 1, 0.88, 0.68 },
	hereLit = hex("15120c"),
	hereBright = 1.15,
	-- The six dots a group in the sort panel is dragged by (UI/List/SortPanel.lua)
	grip = hex("dbc799"),
	lightBright = 1.25,

----------------------------------------
-- Page
----------------------------------------
	parchment = { 0.79, 0.71, 0.54 }, -- the page's fill when its paper is missing
	-- how much of the paper is added to itself at its left and right edge: the Spellbook's page in the quest page's colours
	-- (round 57; tools/make_art.py, PAGE_LIFT, has the same)
	paperLift = { left = { 0.2, 0.111, 0 }, right = { 0.417, 0.575, 0.49 } },
	ink = hex("1e1206"),
	title = hex("140b03"),
	head = hex("1e1206"), -- the page's headings: the ink, unless the look colours them
	-- the line under the title and its dots (round 44 part 3, 22 Dec 2026); "Complete", "Done": stepDone, "Failed": goalFailed
	level = hex("57391a"), levelDot = hex("a5793f"),
	goalDone = hex("5b4a30"), -- 4.2:1 on the parchment (the page review, 14 Dec 2026; was 6e5d43, 3.05:1)
	goalFailed = hex("9b1c0a"),
	-- a goal's dot, a done one's tick, the light under the pointer, the arrow of the finished ones' row
	goalDot = { 122 / 255, 74 / 255, 28 / 255, 0.75 }, goalTick = hex("5d8a2c"), goalHot = { 1, 240 / 255, 190 / 255, 0.495 },
	goalArrow = hex("8a5a20"),
	-- what a person's mark on the map says (Logic.TurninNote, StepNote); also in its link's tooltip
	note = { ready = hex("1aff1a"), failed = hex("ff6a55"), ["not"] = hex("b9b6ae"), past = hex("8fce6c") },
	-- the turn-in line, blue (the user, 14 Dec 2026); turninHot under the pointer
	turnin = hex("1d4378"),
	turninHot = hex("2c5fa8"),
	-- the light behind a clicked link or goal while its place is lit on the map (UI/Page/PageLamp.lua): top, foot
	lineLamp = { top = { 1, 240 / 255, 190 / 255, 0.92 }, foot = { 1, 214 / 255, 128 / 255, 0.72 } },
	rule = hex("6b4a22"),
	-- The page review's pick (14 Dec 2026): the ink drop cap (the headings are C.ink since round 2).
	capInk = hex("2a1606"),
	headGroove = { 0, 0, 0, 0.75 }, headLip = { 0.62, 0.6, 0.56, 0.4 }, -- the headers' join over C1 (grey)
	stepNotYet = hex("7a4a1a"), stepDone = hex("0d6b0d"), -- another step on the page: "Not yet", "Done" (the list's finished green, in ink)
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
	-- fading to nothing); the hairline dividers (dark, then light, a screen pixel each).
	xpfChannel = hex("0b0806"),
	xpfEarned = hex("1f4fbf"),
	xpfIce = hex("3fc0e8"),
	xpfGreen = hex("a8f07a"),
	xpfGlass = { 1, 1, 1, 0.2 },
	xpfLineDark = { 8 / 255, 5 / 255, 3 / 255, 0.55 },
	xpfLineLight = { 1, 236 / 255, 190 / 255, 0.07 },
	-- Tooltip swatches and mini bar parts, RGB bytes (the bar's colours).
	xpfTip = { cur = { 31, 79, 191 }, ready = { 63, 192, 232 }, green = { 168, 240, 122 }, track = { 20, 17, 14 } },
	xpfTipHi = { 1, 1, 1, 0.07 },
	xpfTipBack = { 0.063, 0.059, 0.098, 0.85 }, -- the darker backing under that tooltip: its own tint

----------------------------------------
-- The quest chain: its header on the page (UI/Page/PageChain.lua) and its panel over the map (UI/Drawer/); round 49,
-- docs/decisions/chain-panel.md. Alphas: Layout chainBand, chainPlace, chainRow, tray.
----------------------------------------
	-- the header and the panel's strip: the shade under the words, the foot line; the words, "Next" before a name, the name;
	-- the strip's other half
	chainShade = hex("201d18"), chainLine = hex("8d7953"), chainInk = hex("eee9de"), chainNext = hex("e0c070"),
	chainName = hex("cec7b8"), chainTabOn = hex("f7f0e2"), chainTab = hex("9e9789"),
	-- the groove (UI/Frame/Groove.lua): its edge; what is to come, the steps behind you, yours and the soft light round it
	chainRim = hex("b08e56"), chainEmpty = hex("c4a87c"), chainDone = hex("45a84a"), chainAgain = hex("3c96dc"), chainYou = hex("ffd128"),
	chainGlow = hex("ffbe4e"),
	-- a place's name over its steps: yours, behind you, to come (an off-white: the eye goes to yours, round 59)
	placeName = { cur = hex("ffd128"), done = hex("969082"), ahead = hex("cdc7b7") },
	-- the light on a row under the pointer (the list's quests too) and on the step shown on the page, and that one's two lines;
	-- the fold's arrow
	rowLight = hex("ffe2aa"), pickLine = hex("d6b068"), foldChain = hex("f5c828"),
	-- a step's level by its state, and what to do under it
	rowLevel = { done = hex("3a7a3e"), current = hex("bd9c21"), ahead = hex("847d6f"), again = hex("5aabe6") }, rowSub = hex("c4bcaa"),
	-- the final reward's and the Rewards view's second words, and how many of its items you can have
	prizeSub = hex("aca69a"), chainPick = hex("bea06a"),
	-- A row's "[lvl] Title" per step state; again: a quest to do again and again, near the
	-- blue of the game's own marks for them, the same in every look
	rowTitle = { done = hex("4aa04e"), current = hex("ffd128"), ahead = hex("b0a795"), again = hex("5aabe6") },
	-- The party count (chain rows, a picked step, the list's pill): Clean Quest Tracker's badge colour, whatever the count.
	party = hex("d9b86e"),
	partyText = hex("f0e6cf"), -- the party pill's number (Clean Quest Tracker's light text)
	-- the pill, as the tracker's Teal rim: its outline goes from `party` at the top to this at the foot; its fill, top and foot
	partyRim = { 0.198, 0.53, 0.63 }, partyFill = { { 0.11, 0.086, 0.07 }, { 0.02, 0.016, 0.012 } },
	trayText = hex("efe9dc"),
	traySub = hex("a9a191"),
	trayLabel = hex("8d8779"),
	xpWhite = { 1, 1, 1 }, -- an XP number
	-- The Rewards view: reputation lost, and still to come; item names by quality; your XP in its bar; the standings
	-- (FACTION_BAR_COLORS, Hated to Exalted).
	repLoss = hex("ff4d33"),
	repGain = hex("60d260"),
	itemName = { [0] = hex("9d9d9d"), [1] = { 1, 1, 1 }, [2] = hex("1eff00"), [3] = hex("3c9cf0"), [4] = hex("b45cf5"),
		[5] = hex("ff8000") },
	gainXP = hex("b040ce"),
	standing = { hex("cc4d38"), hex("cc4d38"), hex("bf4500"), hex("e6b300"), hex("00991a"), hex("00991a"), hex("00991a"),
		hex("00991a") },

----------------------------------------
-- Drawer: the map's ground
----------------------------------------
	mapBg = hex("0b0907"), -- under the map art, and all of a map with no art

----------------------------------------
-- Map mode's marks on Blizzard's docked map (MM4, UI/Map/MapMarks.lua)
----------------------------------------
	-- the area's fill and border alphas (0-255, as QuestPOIFrame takes them): Blizzard's own
	markBlob = { 128, 192 },
	markGlow = { 1, 0.886, 0.47 }, -- the soft glow on each spawn point (the mock's .glow, rgba(255, 226, 120))
	markGlowAlpha = 0.7, -- the glows' (the user's pick, 16 Dec 2026: "stays, faint")
	-- Other quests' Questie icons on the docked map while a quest is open (UI/Map/MapDim.lua; the user's pick, 17 Dec
	-- 2026: "Dim others, other quests at 35%")
	mapDim = 0.35,
	-- The map highlight (UI/Map/MapLight.lua; round 44 part 5, 22 Dec 2026, docs/decisions/map-light.md): the rest of the
	-- map darker (50%: the user's pick, 22 Dec 2026); a person's ring and the glow behind their mark, grey while it can't
	-- be handed in (a goal's rings are the gold ones'); the label's words; what a click does (`no`: nothing, in combat), at the
	-- small map's foot; its ground, its rim
	mapShade = { 13 / 255, 6 / 255, 3 / 255, 0.50 },
	mapRing = { 1, 224 / 255, 140 / 255, 0.95 }, mapRingNot = { 226 / 255, 226 / 255, 232 / 255, 0.85 },
	mapMarkGlow = { 1, 214 / 255, 70 / 255, 0.85 },
	mapLabel = { title = hex("ffd100"), titleNot = hex("ece7da"), line = { 1, 1, 1 }, act = hex("ffd970"),
		no = hex("ff9a86") },
	mapSmallGround = hex("0b0a10"),
	mapSmallRim = { 228 / 255, 184 / 255, 104 / 255, 0.6 },
	-- the button back to a zone, over the map: the ground (top, foot), its line and top light; the button's words, ground, line
	mapBack = { top = hex("4a3018"), foot = hex("2a1a0f"), line = hex("c79445"), lip = { 1, 240 / 255, 200 / 255, 0.2 },
		ink = hex("e4dcc6"), btn = { 0, 0, 0, 0.30 },
		btnLine = { 1, 214 / 255, 150 / 255, 0.22 }, btnHot = { 1, 214 / 255, 120 / 255, 0.9 } },
	-- The map-icons question (UI/Map/MapAsk.lua; its prototype, 17 Dec 2026): the dim over the map, the help line,
	-- a card's rim (rest, hover; picked: the game's gold), its lines and the warning that a pick reaches every
	-- character, the Recommended tag's words (on gold) and "Not now"
	askDim = { 0, 0, 0, 0.74 }, askHelp = hex("e6e6e6"), askRim = hex("6b5a3c"), askRimHot = hex("c9a54a"),
	askDesc = hex("cfcfcf"), askWarn = hex("ff9a5a"), askTag = hex("1a1000"), askLater = hex("cfcfcf"),

----------------------------------------
-- Popups
----------------------------------------
	popupText = { 1, 1, 1 },

----------------------------------------
-- The settings (UI/Options/; round 82, 25 Dec 2026, docs/decisions/settings.md): dark, words and what is on in gold, in every look
----------------------------------------
	-- ground: from its top to its foot; words: a setting's `name`, a page's `title`, a page in the menu `page`, `soft` what something is, a
	-- group's name `dim`, a word that can't be used `off`, what a page needs `need`. gold: what is on, lit or can be clicked. The rest by control.
	opt = { ground = { hex("1b1a18"), hex("141311"), hex("100f0e") }, edge = hex("8a6d35"), name = hex("ece9e3"), title = { 1, 1, 1 }, page = hex("cfc8bb"),
		soft = hex("aaa294"), dim = hex("8f877a"), off = hex("6d665b"), need = hex("f3ead4"), gold = hex("ffd100"), line = hex("2b2620"),
		seg = { ground = hex("0a0908"), edge = hex("4d4232"), word = hex("a79f91"), div = hex("2e281f"), on = { hex("3b3016"), hex("2a220f") } },
		toggle = { ground = hex("0a0908"), edge = hex("5e5340"), knob = hex("6e6552"), on = hex("c39c37") },
		slider = { track = hex("5f5747"), fill = hex("b98f2c"), knob = hex("f3ead4"), tick = hex("8d8168") },
		tile = hex("453c2e"), chip = hex("8c8168"), sample = hex("0b0a09"), ask = { ground = hex("1d1a14"), edge = hex("6a5a3a") },
		show = { ground = hex("0e0d0c"), edge = hex("5b4b2c") }, tab = { line = hex("6d5630"), off = hex("12110f"), on = hex("24211c") }, dark = hex("060504"),
		-- a look's buttons (Logic.LOOK_PARTS), as light as they are seen
		btn = { now = hex("8e160f"), wine = hex("651722"), rust = hex("7a3a12"), bronze = hex("6a5418"), forest = hex("2c5a2c"),
			steel = hex("26457a"), dusk = hex("4c2f72"), plain = hex("3a3a3a") } },
	-- How strong: the menu's shade, the light on the page on show at its two ends, on a setting pointed at and on a choice; the shadow; the
	-- dark over what a setting doesn't change; a control that can't be used; a sample's level.
	optA = { side = 0.28, navOn = { 0.15, 0.02 }, navHot = 0.05, row = 0.07, hot = 0.09, shadow = 0.55, dark = 0.62, dim = 0.45, show = 0.94, level = 0.85, knob = 0.5 },
}
