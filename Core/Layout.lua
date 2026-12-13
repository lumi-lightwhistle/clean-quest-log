-- Clean Quest Log: every box of the approved mock in window units (PLAN.md 4.2). 1 mock px inside `.ui` = 1 game UI
-- unit; x and y are measured from the window's top-left, y downwards, as in the mock. Nothing else in the add-on
-- hard-codes a position: UI code reads this table and places through ns.Place / ns.U, which apply the art scale k.
-- Values come from the mock's CSS (the authority) and are checked against tools/mock-boxes.json (the box extraction,
-- PLAN.md 4.2) by tests/test_layout.lua to 0.5 units.
local _, ns = ...

local TY = ns.Type -- the type scale (Core/Type.lua): every font size below is one of its roles
local L = {
	type = TY,
------------------------------------------------------------------------------------------------------------------------
-- Frame: the scale, the window and its stone, the template's art, the title knots
------------------------------------------------------------------------------------------------------------------------
	-- k = Blizzard's native art size / the mock's (PLAN.md 4.2 "Scale calibration"). Positions, sizes and font sizes
	-- are multiplied by k and the window is scaled by 1 / k, so the window stays 836 x 558 UIParent units and only the
	-- template's own art changes size. Calibrated in M1 on the in-game screenshot (p = 1.8 px per unit): the mock's
	-- top.png, bottom.png and side edges fit the game's frame art best at scale 1.00 (tried 0.96 to 1.04), so k = 1.
	k = 1,
	-- Also from the M1 screenshot: the template's top bar and portrait ring sit 3.9 units higher than the mock's (the
	-- sides and the foot match to 0.8), so the NineSlice's two top corners move down this much (UI/Frame/FrameArt.lua).
	topDrop = 3.9,

	win = { w = 836, h = 558 },
	fbg = { x = 1, y = 16, w = 834, h = 539 }, -- the stone area (.fbg)
	edges = { x = 1, y = 16, r = 1, b = 3 }, -- StoneEdges over the stone (1, 16) to (-1, -3)
	-- The mock's frame art (cut from a screenshot of the template): reference for k, not drawn by us.
	top = { x = -8.9, y = -8.3, w = 850.6, h = 65.6 },
	bot = { x = -2.2, y = 552.2, w = 841.1, h = 9.4 },
	knots = { y = 11.2, w = 44, h = 8, x1 = 338, x2 = 454 },

------------------------------------------------------------------------------------------------------------------------
-- Header: the close box, the cog beside it, the book and its ring, the title; the pane headers (header-ux round 2)
------------------------------------------------------------------------------------------------------------------------
	close = { x = 812, y = 4.5, w = 21, h = 21 },
	-- The cog beside the close box (header-ux round 2, the user's pick 11 Dec 2026): the close box's own red button
	-- face, 20 (36 px), 6 px left of the close box's rim, on its rows; a gold cog glyph 12.2 (22 px) in the middle.
	cog = { x = 789.33, y = 4.67, w = 20, h = 20, glyph = 12.2 },
	lock = { x = 766.66, y = 4.67, w = 20, h = 20, glyph = 12.2 }, -- M3 (13 Dec 2026): left of the cog, as far again
	-- M3's handles (UI/Frame/Resize.lua): hit, snap, the hover glow (`glowPad` wider), the edge's offset and line (as a seam)
	resize = { hit = 10, snap = 8, glow = 0.55, glowPad = 1.5, edge = 3, line = 3.4, double = 0.3,
		-- Unlocked (13 Dec 2026; Edit Mode's blue, C.editBlue, since the same day): each border at `rest`, its grab pill,
		-- and the widths across the panes while a border is hovered or held (`gold`: the lines' alpha; numbers white).
		rest = 0.85, pill = { w = 8, h = 30, rest = 0.85 }, corner = { size = 24, hit = 28, out = -3, inset = 16 }, -- M4
		dim = { inset = 8, tick = 7, font = TY.small, padX = 6, h = 16, line = 0.7, gold = 0.9, back = 0.95, rim = 0.8 } },
	-- The book as the mock shows it (measured on the M1 screenshot against top.png): Kerzo's 64 x 64 at its 0.903
	-- scale, centred in the portrait ring, under the ring.
	book = { x = -2.2, y = -3.1, w = 57.8, h = 57.8 },
	-- The ring's hole, per frame: the book is cut to it (a round mask over this box) and drawn over the list's header,
	-- so it stays whole now that the header runs under the ring: the hole measured in game (round 2's hdr2.py: centre
	-- 25.3, 25.8, radius 24.2) + 1.3.
	ring = { x = -0.2, y = 0.3, w = 51, h = 51 },
	-- The title text's top, centred on the window. The template centres it in a strip that starts after the portrait,
	-- 16.6 units right of the mock's and 2.8 too high (M1 screenshot); its ink starts 1.2 under the font string's top.
	title = { y = 8.8, font = TY.body },
	titleDrag = { h = 24 }, -- the strip that moves the window

	-- The pane headers (header-ux round 2 as the panes mock P draws them, ..\CQL-session-prompts\17-build-handoff\
	-- mock-source\site app.js cap() and win.css .cap / .capline / .seg): one component on each pane, from the
	-- section's top (sec.top) down: the fill (`cap`), then the foot line (`line`: black 1 px, gold 2 px, black 1 px),
	-- then the pane's body. Items sit in a row on one centre line, `mid` down from the header's top: the middle of the
	-- dark strip the eye sees between the frame's gold line and the foot line's (measured in game, 12 Dec 2026, at
	-- 1.8 px a unit: the strip is the fill under the frame's top line). Boxes centre on it; text drops `ink` x its size, so its capitals'
	-- ink centres on it (a font string's middle sits below its capitals). Every header's first and last items sit
	-- 6.67 in from its ends (the zone's inset; the fold button, the Map button and World map end there too).
	-- A tab is `pad` + its parts `gap` apart + `pad`,
	-- labels TY.body (#c9bfa6, gold when chosen), counts TY.small (#a9a191); the chosen tab is lit 2 % to 15 % gold with a gold
	-- underline over the foot line's gold (`under`, from the fill's top). Buttons and the search box are 20 high.
	-- A foot-line twin is drawn on top (`topLine`, the round 2 strip's top line).
	head = { y = 30.7, cap = 22.22, line = 2.22, font = TY.body, sec = TY.small, pad = 6.67, gap = 3.9, ctl = 20, glyph = 12.2,
		divider = { w = 0.556, h = 13.3 }, under = { y = 22.78, h = 1.111 }, tabOn = { 0.02, 0.15 }, topLine = 28.48,
		mid = 11.11, ink = 0.03 },
	-- The list's header: the search glass starts past the book's ring (round 2's LIST_X0, 215 px: 62.11, the tabs'
	-- start until 13 Dec 2026); the All | Ready tabs end 3.3 before the fold button, 6.67 from the pane's right edge
	-- (0.6 before the alignment pass, 12 Dec 2026). ready: the "?" icon.
	listHead = { x = 6.1, w = 394.035, tabX = 62.11, foldGap = 3.3, endGap = 6.67,
		ready = { w = 7.2, h = 11.8 } },
	-- The page's header: the zone 6.67 in, the level 7.8 after it; the Map tab flush to the right end (C2), as the
-- mock's B1 (the user, 12 Dec; it was 6.67 in, the test pass's inset for a header's last item, 4.6 before that).
	-- The Map button is the design round's B1 tab (build C, dr.css .drB / .hovbg): no rule before it, `pad` 7.2 either
	-- side; under the mouse a fill fades in, white 0 % to 6 % (`hover`) while shut, gold 5 % to 22 % (`onHover`) while
	-- open, in place of the chosen tab's 2 % to 15 %.
	pageHead = { x = 403.535, w = 424.665, zoneL = 6.67, levelGap = 7.8, endGap = 0, icon = 13,
		map = { pad = 7.2, hover = { 0, 0.06 }, onHover = { 0.05, 0.22 } } },
	-- The search (13 Dec 2026, the user's "Icon, opens on click" after Clean Quest Tracker's; UI/Header/Search.lua): a
	-- head.ctl square at the header's left with Clean Quest Tracker's glass (`glass` wide, its size there), growing
	-- over `dur` s (the tracker's smooth) into a well to the tabs' end; the tabs fade out by `tabsGone` of the way and
	-- slip `slip` right; the header behind goes dark (`band`: alpha of C.searchBand, the tracker's band) (black
	-- `well.top` to `well.bottom`, `well.rest` of that while a filter rests; `edge` gold sides; a lit line over the foot
	-- line, its alpha at each `stops` share of the width). Inside: the text `textL` in (Friz `font`, `h` high, room
	-- `textR` kept at the right), the hint "Search quests" in `hint`, the count `count.r` and the X `clear.r` from the
	-- right (`clear.rest` its alpha at rest).
	search = { h = 20, font = TY.body, glass = 18, textL = 22, textR = 50, hint = { 0.49, 0.467, 0.424 }, dur = 0.25,
		tabsGone = 0.875, slip = 14, band = 0.93,
		well = { top = 0.58, bottom = 0.3, rest = 0.42 }, edge = 0.16,
		stops = { { 0, 0 }, { 0.14, 0.38 }, { 0.32, 0.9 }, { 0.68, 0.9 }, { 0.86, 0.38 }, { 1, 0 } },
		count = { font = TY.small, r = 22 }, clear = { w = 14, r = 4, rest = 0.6 } },

------------------------------------------------------------------------------------------------------------------------
-- Sections: the panes, the page's button strip and the XP footer cut flush, one gold seam between each pair
------------------------------------------------------------------------------------------------------------------------
	-- The picked panes design "P · C0 on frame plate" (11 Dec 2026, ..\CQL-session-prompts\17-build-handoff\
	-- BUILD-BRIEF.md section 1), on today's frame: the sections start at the brief's 30.7, right under the frame's
	-- header line (the pane headers built: build 1, 11 Dec 2026), and keep today's outer edges (6.1, 828.2: the classic
	-- frame's); the column line C1, the seam (3.4) and the rows below the panes are the brief's. Seams are centred on
	-- their lines: C1 from `top` to `bot`, the footer seam `bot` to `foot` across, the strip seam `strip.y` - 3.4 to
	-- `strip.y` over the page's width.
	-- C2 (build 2): the line between the page and the chain pane, open only: sec.xr + seam / 2, down to b0.
	-- Footer round F6 "Inlaid in the lip" (12 Dec 2026, ..\CQL-session-prompts\18-test-and-polish\footer-round\):
	-- the panes run down to 535.2; the footer seam is the bar channel's top edge (foot), the channel rests on the lip.
	sec = { xl = 6.1, xr = 828.2, top = 30.7, bot = 535.2, foot = 538.6, b0 = 552.2, c1 = 401.835, seam = 3.4,
		c2 = 829.9 },
	-- The frame plate behind the footer: a crop at the texture's own scale (1024 x 512 px over 1000 x 500 units, from
	-- its top-left), under a black shade 30 % at the top to 42 % at the foot.
	plate = { w = 1000, h = 500, shadeTop = 0.30, shadeBottom = 0.42 },

------------------------------------------------------------------------------------------------------------------------
-- List (.list, .ls, .row)
------------------------------------------------------------------------------------------------------------------------
	-- The list's body: sec.xl to C1 - seam / 2, under its header (sec.top + head.cap + head.line = 55.14) to sec.bot.
	list = { x = 6.1, y = 55.14, w = 394.035, h = 480.06 },
	ls = { x = 6.1, y = 59.14, w = 392.035, h = 472.06 }, -- inset 4 / 2 / 4 / 0
	row = { h = 18, wScroll = 383.365, font = TY.body, shadow = 1 }, -- wScroll: ls.w - thumb.w
	thumb = { w = 8.67, minH = 18 },
	-- The game's "Dungeon" / "Raid" atlas (the swirl, the user's yes, 13 Dec 2026) is drawn this much bigger than the
	-- box it marks, centred on it: its art fills 75 % of the atlas (the chain overview mock's background-size 140 %).
	swirl = 1.4,
	zone = { padL = 8, icon = { w = 14.4, h = 13.9 }, gap = 4, padR = 12, countFont = TY.small },
	-- ready: the left slot (the mock's ready icon's); since 12 Dec 2026 it holds only the chain icon, `chain` square,
	-- centred in it.
	quest = { padL = 24, ready = { w = 14.4, h = 16.7, gap = 3.6 }, chain = 13, padR = 12,
		check = { w = 10, h = 10, gap = 5 }, icons = { size = 13, gap = 3, padL = 8, after = 6 },
		right = { padL = 10, font = TY.body, icon = 12, iconGap = 2.5 } },

------------------------------------------------------------------------------------------------------------------------
-- Page (.page, .ps): the panes, a reward plate, the chain link, Read aloud, the turn-in line, ink rules, drop cap
------------------------------------------------------------------------------------------------------------------------
	-- The parchment: C1 + seam / 2 to sec.xr, under its header (55.14) down to the strip's seam; the scroll area keeps
	-- today's insets
	-- (0 / 2 / 8 / 0). The text stays where it was (x 423, contentW = ps.w - padL - padR - thumb.w = 380.53): the
	-- parchment grew 2.465 to the left to meet the seam, so padL is 17 + 2.465.
	page = { x = 403.535, y = 55.14, w = 424.665, h = 450.06 },
	ps = { x = 403.535, y = 55.14, w = 422.665, h = 442.06, padT = 13, padR = 14, padB = 16, padL = 19.465,
		contentW = 380.53 },
	-- The quest's buttons at the foot of the page (L8): a dark strip under a seam, Abandon / Track / Share 124 wide, 6
	-- apart, centred on the page, 3.6 above the strip's foot; its top shade is black 18 % fading out over 40 %.
	strip = { x = 403.535, y = 508.6, w = 424.665, h = 26.6, shade = 0.18, shadeH = 0.4, btnB = 3.6 },
	corner = { size = 20, out = 1 },
	-- A reward plate: the name frame starts 10 back under the icon, the name 8 right of the icon, the count 3 in from
	-- the icon's bottom-right corner. slice: the plate drawn in UI-QuestItemNameFrame (128 x 64 texels), columns l..r
	-- and rows t..b, its ends l..cl and cr..r (QuestInfoPlayerTitleFrame's three pieces); the XP and money plates
	-- stretch the middle.
	reward = { frameL = 10, nameL = 8, countIn = 3, slice = { l = 10, cl = 15, cr = 106, r = 117, t = 10, b = 53 } },
	link = { icon = 13 }, -- the chain link line's icon
	-- Page: Read aloud button beside the title (.play), the turn-in line (.meta)
	play = { size = 14.4, top = 3, gap = 8 },
	meta = { gap = 5, icon = 10, iconGap = 4 }, -- icon: the turn-in line's map icon (.plink .ic), iconGap before it
	-- Ink rules (rules idea, .fx-rules .ph / .ps h3 ::after): the title gets 9 below it; a 7-unit band at the bottom
	-- holds the 22 x 7 knot centred on the content width and a 1-unit line each side, 9.5 short of the centre, 3 down
	-- the band. After a heading: a gap of 8, then a 6-unit band centred on its 17.6 line box: the 1-unit line 2.5 down
	-- it, ending 8 short of the right edge, and the 6 x 6 end diamond at the right edge.
	rules = { pad = 9, band = 7, bandTop = 2, line = 1, lineY = 3, knot = { w = 22, h = 7 }, half = 9.5,
		head = { gap = 8, h = 6, lineY = 2.5, lineEnd = 8, diamond = 6 } },
	-- Drop cap (dropcap idea, ::first-letter with initial-letter 2): the first paragraph's first letter in Morpheus
	-- #7c1d04, its cap height from line 1's cap top to line 2's baseline (the mock: 17.5 + 0.7 x 14 = 27.3), then 4 to
	-- the two lines beside it; the rest wraps full width. Font metrics, as fractions of the font size: the ink's top
	-- below the font string's top, and the cap height. Measured in game (9 Dec 2026, p = 1.8): Friz 14 body lines, and
	-- a Morpheus "B" at 40.15 (flat top and foot: 54 px high, its top 4.7 px under the string's).
	dropcap = { lines = 2, gap = 4, friz = { top = 0.125, cap = 0.68 }, morpheus = { top = 0.065, cap = 0.747 } },

------------------------------------------------------------------------------------------------------------------------
-- Footer: the section on the frame plate, the bar (.xpb), its "+N" line, spark, caps, outline, streak; the buttons
------------------------------------------------------------------------------------------------------------------------
	-- The footer (F6, 12 Dec 2026): the band under the footer seam, sec.foot down to the lip (sec.b0), sec.xl to sec.xr,
	-- the bar's channel resting on the lip in it. xpl / xpb: classic's old bar (UI/Footer/XPBar.lua), no longer shown
	-- (every theme draws the XP bar FINAL since F6, the user's pick); its boxes stay for ns.RenderXPClassic.
	foot = { x = 6.1, y = 538.6, w = 822.1, h = 13.6 },
	xpl = { x = 14, y = 510.7, w = 808, h = 12, font = TY.small },
	xpb = { x = 14, y = 524.2, w = 808, h = 10, tick = 80.8, ring = 2 }, -- ring: XPBarFrame's overhang on each side
	spark = { w = 12, h = 24, y = -7 },
	cap = { w = 19, h = 18, x = -7, y = -4 },
	-- The selected quest's dashed box sits inside the bar (the user's decision 3, Themes): inset 1.1 (2 px at 1.8 px per
	-- unit) on every side, hidden when its inner width is under `min` (the "+N" line still shows).
	outline = { pad = 2.5, radius = 3, glowH = 32, inset = 1.1, min = 2 }, -- glowH: the caps' glow box height
	streak = { w = 48 },
	readyTip = { rule = 220 }, -- the ready tooltip's rule under its quests, in tooltip pixels
	-- The XP bar FINAL (..\CQL-session-prompts\10-xp-bar\final\FINAL.md), inlaid in the window's foot since the footer
	-- round's F6 (12 Dec 2026) and rebuilt 13 Dec 2026 (the user: "fully fleshed out, fully taking up the scope") to fill
	-- the footer's section on its own. well: the channel, the whole section (sec.foot down to the lip, sec.b0), from
	-- sec.xl to the crest's centre. fill: flush to the border (pad 0; it was 2 px in: the intervals round 3, the user's
	-- pick, 13 Dec 2026, ..\CQL-session-prompts\25-xp-intervals\), from sec.xl, no rounded end; bw to the crest's left
	-- point, notch: how far it goes on under the crest. crest: its centre on C2's (sec.c2), open or shut (the user, 12
	-- Dec), a pixel under the section's middle so its points' lit rim is on the bar's centre (the user); size its outline.
	-- segs: 10, tenths of a level ("too many", "too cramped"). post: the marks, "Smooth wedge": a tooth grown out of the
	-- seam (xp_tooth_seam, its image `top` px over the well) and one out of the rail (xp_tooth_rail, its image's bottom
	-- `bot` px under it), `px` screen pixels square, alike at any width (`unit`: a pixel when the screen is unknown);
	-- `reach`: a tooth's depth (px). Spaced to where the crest's outline crosses the middle of a top tooth's part in the
	-- fill, so the last segment is as long as the others.
	-- dash / period: the selected quest's dashes' stroke and dash + gap (4.2 + 2.6, the xp_dash tile), round its square
	-- right end; round: kept, unused since the ends went square (13 Dec; was their corners' radius, xp_ghost_cap);
	-- arc: the most radians a corner's piece takes;
	-- diamond: the dashed diamond's box; halo / core: the lit crest's glows; stone: the level 60 tile; spark: its width;
	-- font: the centre text (on hover only, no plate); glint / sweep: the bands' widths; pulse: the crest's warm-up;
	-- breath: the diamond fill's opacity, low and high; tip: T1's mini bar and rule (tooltip pixels), swatch, indent.
	xpf = { well = { y = 538.6, h = 13.6, pad = 0 }, fill = { x = 6.1, y = 538.6, f = 13.6, bw = 809.8, notch = 6 },
		crest = { x = 829.9, y = 545.96, size = 28 }, segs = 10, post = { px = 16, top = 1, bot = 2, reach = 8.57, unit = 1 / 1.8 },
		dash = 1.9, period = 6.8, diamond = 18.8, halo = 46,
		core = 10, stone = 640, spark = 3, font = TY.small, minSeg = 3, glint = 34, sweep = 46, pulse = 24, round = 3,
		arc = 0.2, breath = { 0.6, 1.4 }, tip = { bar = 180, barH = 6, swatch = 9, indent = 4 } },

	-- Buttons, on the page's strip (strip.y + strip.h - strip.btnB - h); Close is dropped, the header's x closes.
	buttons = { y = 512.2, h = 19.4, font = TY.body,
		abandon = { x = 423.8675, w = 124 }, track = { x = 553.8675, w = 124 }, share = { x = 683.8675, w = 124 } },
	redCap = 6.35, -- cap width at height 19.4 (height x the atlas aspect)

------------------------------------------------------------------------------------------------------------------------
-- Drawer: the chain pane inside the wider window, its rows (build 2), the selection panel (design round P3)
------------------------------------------------------------------------------------------------------------------------
	-- The pick (mock P, ..\CQL-session-prompts\17-build-handoff, lay.js combo(S, "gold", "B1", false, true), app.js
	-- drawer(), trayHTML(), chainHTML()). While the pane is open the window is `dx` wider, its right side moved out
	-- (the mock's DX); the page keeps its place, C2's seam follows it (sec.xr to + seam), then the pane to the moved
	-- right edge (sec.xr + dx). The boxes sit 2.5 left of the brief's, as P1's outer edges do (docs/decisions.md).
	wide = { w = 1094, dx = 258 },
	-- The pane: sec.top to sec.bot under its own header (Zone ... World map). Under the header: the map slot (build 3
	-- sets its height; 0 until then) with the mock's 2.22 gold rule at its foot, the "Quest chain / Step N of M"
	-- sub-header (.sh: 18 high, black 28 %, labels 9 in / 10 from the right), then the scroll area to sec.bot.
	wing = { x = 831.6, y = 30.7, w = 254.6, h = 504.5, zoneL = 6.67, worldR = 6.67,
		font = TY.body, world = TY.small, map = { h = 0, rule = 2.22 },
		sub = { h = 18, padL = 9, padR = 10, font = TY.body, sec = TY.small, shade = 0.28 }, wheel = 62 },
	-- A chain row (.cr, round 4): 31 high, 4 in from each side, the first 3 below the sub-header, 10 after the last.
	-- The bead (8) at (6, 5); "[lvl] Title" (12) at (21, 3.2), leaving `room` for the XP (the game's XP icon, `icon`
	-- square and `iconGap` before a white number 11, 6 from the right, 3.8 down; design round build B, dr.css .xpw;
	-- a number too long for `room` keeps `clear` between the icon and the title),
	-- `rest` on a done row; "NPC · Zone" (10.5) at (21, 17.6). The thread between beads: 2 wide at x 13,
	-- `gap` short of each bead; dotted 1.5 on in `dot` (Media/PathDot). The picked row's gold edge is `pick` wide.
	-- The party on the step (12 Dec 2026, Data/Party.lua): at the "NPC · Zone" line's right end, `party.r` from the
	-- row's right, Clean Quest Tracker's party icon (`icon` square, `gap` before the number 10.5); the line is cut
	-- `clear` short of the icon. 12 Dec 2026 (the user's pick): only your step's row and the picked one have the
	-- second line (the step line, ns.ChainLine: what to do or where; "NPC · Zone" is the panel's); the others are one
	-- line, `h1` high, the party count then left of the XP on the title's line (`party.clear` from the XP's icon).
	chainRow = { h = 31, h1 = 19, y0 = 3, foot = 10, inset = 4, bead = { cx = 10, cy = 9 },
		title = { x = 21, y = 3.2, font = TY.body, room = 52, rest = 6 }, xp = { r = 6, y = 3.8, font = TY.body, icon = 12, iconGap = 2.5, clear = 4 },
		sub = { x = 21, y = 17.6, font = TY.small }, pick = 1.2, party = { r = 6, icon = 11, gap = 1.5, font = TY.small, clear = 5 } },
	-- The chain's beads and rail on the row's `bead` point (the beads round, 13 Dec 2026, docs/decisions.md; the cog's
	-- "Step beads"): "flat" (A, default; rail 1.5) a tick when done, "num" (C) numbered (`font`, `small` past 9); yours haloed
	-- (`halo`: past the disc the rail stops); rail `gap` short, dashes `on`/`off` from yours on; `box`: art's square.
	chainBeads = { num = { size = 12, halo = 2.5, rail = 1.5, gap = 0, on = 3, off = 2, ahead = "dim", font = 7.5,
		small = 6.8, route = 1, art = { done = "BeadNumDone", cur = "BeadNumCurrent", ahead = "BeadNumLater" },
		box = { done = 14.4, cur = 19.2, ahead = 14.4 } }, flat = { size = 8, halo = 2.4, rail = 1.5, gap = 1.5, on = 3,
		off = 2, ahead = "ahead", route = 0.75, art = { done = "BeadDoneTick", cur = "BeadCurrentHalo",
		ahead = "BeadLater" }, box = { done = 9.6, cur = 14.4, ahead = 9.6 } } },
	-- The selection panel (the design round's P3 "Card", picked 12 Dec 2026: ..\CQL-session-prompts\18-test-and-polish\
	-- design-round\site\dr.js P3() and panel()). It replaced build 2's rewards tray and build 3's "Where to go". On a
	-- chain it is `h` high (more only when its lines need it, at least `min`), its foot on the footer's (sec.b0), over
	-- the pane's lower part, a `seam` above it; with no chain it runs up from the foot to the map and the quest's
	-- objectives lead it (`goals`). Rows `padL` in, `padR` from the right; a smaller font in a row drops `base` per unit
	-- to share the row's baseline. Each line's top and what it advances (`adv`), sizes from the type scale: the caps
	-- badge (the status at the right) at `badge.y`; the title in Morpheus (cut past the room, an objective's count
	-- beside it); "who · where"; an objective's bar (7 high, a 1 rim and a 0.6 black edge, `bar.y` down); the chips (14
	-- high, 4.5 padding, an icon `gap` before the text, a 0.7 rim, `between` apart); a rule (1.111, fading over `fade` of
	-- its width, a 0.556 black line under it) `rule.y` down; "... gives" with the XP (an icon `iconGap` before the
	-- number); the items (30 square, `gap` apart), money and reputation right of them, `after` on, the first line
	-- `textY` down, `lineGap` between; or money and reputation on one line; an objective's "Then turn in to ...",
	-- `after.y` down. Then `foot` to the panel's foot. 12 Dec 2026 (the user): "Leads to" went, its 17 given back to the
	-- chain's rows (h 150 -> 133); a picked step's objective (`obj`, `line` apart, at most `lines`, `y` under "who ·
	-- where", `foot` before the rule). The polish (the user's picks, 13 Dec 2026, from the panel review:
	-- claude.ai/artifact/Jc84eBXRjEGDKCDWn6Enr5): 10 in from both sides, a 6 foot, 6 between blocks, four sizes (now
	-- the type scale's tag, small, body, heading). `motion`: when what it shows changes on a chain, its top glides and
	-- its words fade (UI/Drawer/TrayMotion.lua): the box `dur` seconds, the old words out over `fadeOut` seconds, then
	-- the new in, in place (no rise: the user, 13 Dec 2026), over `fadeIn`.
	tray = { x = 831.6, y = 419.2, w = 254.6, h = 133, min = 120, padL = 10, padR = 10, foot = 6, seam = 3.4,
		base = 0.8, motion = { dur = 0.2, fadeOut = 0.07, fadeIn = 0.25 },
		badge = { y = 8, adv = 13, font = TY.tag, status = TY.small },
		-- A pick's close X (the user, 13 Dec 2026: "much like the entire window has that X"; the window's red exit
		-- art): `size` square at the badge line's right, centred on its 10.5 line, `gap` before the level.
		close = { size = 15, gap = 6 },
		title = { adv = 18.5, font = TY.heading, small = TY.heading, long = 28, count = TY.body }, -- small: a long one is cut,
		sub = { adv = 13.5, font = TY.small },
		-- A picked step (From | To, 12 Dec 2026): "Level N" at the badge line's right (badge.status); two columns `gap`
		-- apart, each a `key` caps label ("From", "Hand in to"), `keyAdv` on the name, `line` on its zone; your goal.
		-- The party on it (the user's pick A, 13 Dec): the rows' icon `icon` and count, `gap` apart, `before` left of
		-- the level; its hover box `pad` wider each side.
		cols = { y = 1, adv = 39.5, gap = 8, key = TY.tag, keyAdv = 11, font = TY.small, line = 13 },
		goal = { y = 1, adv = 13, font = TY.small },
		party = { icon = 11, gap = 1.5, before = 6, pad = 2 },
		bar = { rim = 1, edge = 0.6 }, -- the no-chain objectives' bars (K.SetBar); the panel's own went 13 Dec 2026
		chip = { y = 1, adv = 18, h = 14, padX = 4.5, icon = 10.5, gap = 3, font = TY.small, line = 0.7, between = 3 },
		rule = { y = 3, adv = 10, h = 1.111, under = 0.556, fade = 0.12 },
		gives = { adv = 14, font = TY.small, xp = TY.body, icon = 11.5, iconGap = 2 },
		item = { size = 30, gap = 4, split = 12, div = { w = 0.556, h = 20, a = 0.55 }, adv = 34, after = 10, textY = 9.5,
			lineGap = 4, font = TY.small, ring = 0.7, count = TY.tag, countIn = 1.5 },
		plain = { adv = 13.5, font = TY.small },
		obj = { y = 1, font = TY.small, line = 13, lines = 3, foot = 2.5 },
		after = { y = 3, adv = 13.5, font = TY.small },
		-- The chain's tabs (the chain overview round, all picked 13 Dec 2026: ..\CQL-session-prompts\24-chain-overview\
		-- BUILD-PLAN.md 1.1-1.5; the mock's r3.js strip(), tabbed(), O8, R2, r2.js stepRows(), xpBarRow(), standRow()):
		-- with a chain and nothing picked the panel is four tabs (UI/Drawer/TrayTabs.lua, TrayLists.lua). The strip:
		-- tabs 10.5 at `y`, from `x`, `gap` apart; the rule at `ruleY`, the picked tab's part of it gold (the user,
		-- 13 Dec 2026: one line, not a line and a rule), `out` past the label each side (the user, later that day: a
		-- wee bit of breathing room; `x` is the rule's start plus `out`, so the first tab's gold starts with the rule);
		-- the tab's body from `body`, `bodyH` high (133 - 27 - foot 6), scrolled `wheel` a notch.
		-- In the body, every y from its top, the first line at `top`; a 10.5 line advances `adv`; caps labels 9.
		tabs = { y = 6, x = 14, out = 4, font = TY.small, gap = 11, ruleY = 21, body = 27, bodyH = 100,
			wheel = 25, top = 2, adv = 13.5, caps = TY.tag,
			-- Overview O8: the reward (an `icon` square `iconY` down; several: the first, its name, "+N more" `moreGap`
			-- after it), its name `nameY` down `nameGap` right of it, the line under it `subY` down; Before it at
			-- `before.y` (its icons 20 since the type and size review, 13 Dec 2026: 16 read small): the caps label `labelY`
			-- down, an icon per item (`icon` square, `gap` apart, `iconY` down; `max` of them, then "+N") and
			-- "None" (`noneY`) from the `label` column; the strip on the foot: labels at `sy`, the numbers `keyAdv` under
			-- (Layout tray.cols.keyAdv), a full-width rule `ruleUp` above the labels, a `gutter` between boxes with a
			-- `vrule`-wide rule in its middle from `vruleY` under the label's top, `vruleH` high; an inline icon `inl`
			-- square, `inlGap` before its digits ("+N" `moreGap` after).
			over = { icon = 26, iconY = 1, nameY = 2, nameGap = 5, subY = 15.5, moreGap = 4,
				before = { y = 35, labelY = 5.5, label = 52, icon = 20, iconY = 0, gap = 4, max = 4, noneY = 4.75 },
				strip = { sy = 73, keyAdv = 11, ruleUp = 4.5, gutter = 12, vrule = 0.9, vruleY = 0.5, vruleH = 22,
					inl = 10.5, inlGap = 3, moreGap = 3 } },
			-- Route R2: a leg each `adv`, its bead at `railX`, `railY` down (chainBeads at `route` size), a dungeon's swirl
			-- `swirl` square `swirlY` down (the rail stops `swirlStop` from it); the place 10.5 at `x`, "You're here" /
			-- "Done" 10.5 at the right `rightY` down, "Steps a-b" 10.5 `subY` down (12.5: "pick up" clears the next leg;
			-- was 9, the type and size review); the content ends `tail` under the last leg's top.
			route = { adv = 28.5, railX = 14.5, railY = 6, swirlStop = 5.4, swirl = 10.8, swirlY = 0.6,
				x = 25, rightY = 0, rightRoom = 70, subY = 12.5, tail = 25 },
			-- Rewards W1: a row per step that gives items, `adv` apart: "STEP N" 9 caps `stepY` down and "Yours" / "The
			-- end" 10.5 `subY` down in a `labelW` column; the icons (`icon` square, `gap` apart; a choice and more
			-- besides: `split` apart with a `divH` line) from `x`, `iconY` down; a lone item's name or the group's words
			-- 10.5 `nameY` down, `nameGap` right of them. The type and size review (13 Dec 2026, the user: "looks very
			-- small ... the icons are small"): the Overview's 26 icons, the panel's 4 gap, 32 a row (were 18, 1.2, 22).
			rewards = { adv = 32, icon = 26, x = 58, gap = 4, split = 12, divH = 17, iconY = 0, stepY = 3, subY = 13,
				labelW = 46, nameY = 7.75, nameGap = 5 },
			-- XP & rep G1: "Level L, P% to Q%" 10.5 on the 11.5 XP number's line (the XP icon `icon`, `iconGap` before it,
			-- the words cut `xpRoom` short of the right), your XP bar `barY` down (`barH` high, `ticks` segments, a
			-- `tick`-wide divider, a `edge` black edge), `xpAfter` on; the top `top` factions: the name and standing
			-- (cut `nameRoom` short), "+N -> Honored" at the right (in `gainRoom`), a `standH` bar `standY` down,
			-- `standAfter` on; then the rest on one 10.5 line.
			gain = { xp = TY.body, icon = 11.5, iconGap = 2, xpRoom = 70, barY = 14.5, barH = 4, ticks = 15, tick = 0.6,
				edge = 0.6, xpAfter = 4, top = 3, nameRoom = 90, gainRoom = 120, standY = 13, standH = 3, standAfter = 4.5 } },
		-- No chain (panel()): "Objectives" 11.5 (gold) with "N of M done" 10.5 at `y`, `adv` on; each goal 10.5 with its
		-- count, its bar `barH` high `barY` under the line's top, `row` apart (or the objective's text 10.5, `textAdv`);
		-- a `ruleH` rule `ruleY` under the last, the card `card` under that.
		goals = { y = 9, head = TY.body, sec = TY.small, adv = 17.5, font = TY.small, row = 23,
			barY = 13.5, barH = 4, hitX = 4, hitY = 3,
			text = TY.small, textAdv = 16, ruleY = 3, ruleH = 0.9, card = 7 } },
	-- The zone map (build 3: the mock P's M1 with M4's fold, app.js mapBox, map.js view): in the map slot across the
	-- pane at the map art's own aspect, the slot's 2.22 rule under it; folded, a `strip` high band zoomed `stripZoom`
	-- on where to go, its centre `stripShift` / zoom left of the focus (the label covers the left). Pins `pin` square
	-- (a picked objective's x `hot`), close pins (within `group`) under a "+N" bead `groupX` right; spawn points within
	-- `cluster` map px are one area, padded `areaPad` map px, at least `area` units; at most `maxPts` points a zone.
	-- A pin outside the view is held `edge.e` in from the edge (inside `edge.m`), `edge.m` under the chips' foot,
	-- with a `edge.size` pointer `edge.off` beyond it. The fold button (`fold`) at `fold.r` from the right, `fold.t`
	-- down (`fold.tStrip` on the strip). The player's arrow `me`, redrawn every `tick` s.
	map = { aspect = 683 / 1024, strip = 44, stripZoom = 2.6, stripShift = 24, pin = 12, hot = 1.25, group = 7,
		groupX = 11, cluster = 78, areaPad = 16, area = { w = 12, h = 10 }, maxPts = 400, me = 12, tick = 0.2,
		bead = { h = 12, font = TY.tag, pad = 2.5, rim = 1 },
		edge = { m = 6, e = 16, top = 8, size = 8, off = 7.5 },
		fold = { w = 20, h = 20, glyph = 12.2, r = 4, t = 4, tStrip = 12 },
		-- zone chips (.chips / .chip) along the top, 4 in, 3 apart: 9 text, 4.5 / 2.8 / 2.6 padding, a 0.556 rim
		chip = { x = 4, y = 4, gap = 3, font = TY.tag, padX = 4.5, padT = 2.8, padB = 2.6, line = 0.556, keyGap = 4 },
		-- a dungeon's label at the foot (.dgn): "X is inside" 10.5, the dungeon 13, "Dungeon · entrance in Y" 10
		dgn = { padT = 16, padX = 9, padB = 8, gap = 3.5, d1 = TY.small, d2 = TY.body, d3 = TY.small },
		-- "No places known for X" (.mnote), 7 above the foot; "Questie has no places for this quest" (.mnone)
		note = { b = 7, font = TY.small, padX = 7, padT = 4, padB = 3.5, line = 0.556 },
		none = { n1 = TY.body, n2 = TY.small, gap = 5, shade = 0.62 },
		-- the folded strip's label (.slab): the left 72 %, "Zone" 12 over its line 10.5
		slab = { w = 0.72, padX = 9, padT = 8, gap = 5.5, s1 = TY.body, s2 = TY.small } },

------------------------------------------------------------------------------------------------------------------------
-- Popups: the abandon popup (.pop) and the toast (.toast)
------------------------------------------------------------------------------------------------------------------------
	-- Abandon popup (.pop); placed at the top centre of the screen (top: units below UIParent's top, as StaticPopup1)
	pop = { x = 258, y = 118, w = 320, padT = 16, padX = 16, padB = 14, font = TY.body, btnW = 110, gap = 10, btnTop = 14,
		top = 135, h = 83.6 }, -- h: the mock's box, the frame's size until its text is laid out

	-- Toast (.toast): centred over the window, 27 above its top
	toast = { y = -27, w = 836, h = 20, font = TY.reading },
}
ns.Layout = L

------------------------------------------------------------------------------------------------------------------------
-- Placing: ns.U, ns.Place, ns.PlaceBox
------------------------------------------------------------------------------------------------------------------------
-- One unit of layout in the window's own coordinates (the window is scaled by 1 / k).
function ns.U(v)
	return v * L.k
end

-- Place a region by a mock box: TOPLEFT of `parent` at (x, -y), size w x h (nil keeps that dimension).
function ns.Place(region, parent, x, y, w, h)
	local k = L.k
	region:ClearAllPoints()
	region:SetPoint("TOPLEFT", parent, "TOPLEFT", x * k, -y * k)
	if w then
		region:SetWidth(w * k)
	end
	if h then
		region:SetHeight(h * k)
	end
end

function ns.PlaceBox(region, parent, box)
	ns.Place(region, parent, box.x, box.y, box.w, box.h)
end
