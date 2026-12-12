-- Clean Quest Log: every box of the approved mock in window units (PLAN.md 4.2). 1 mock px inside `.ui` = 1 game UI
-- unit; x and y are measured from the window's top-left, y downwards, as in the mock. Nothing else in the add-on
-- hard-codes a position: UI code reads this table and places through ns.Place / ns.U, which apply the art scale k.
-- Values come from the mock's CSS (the authority) and are checked against tools/mock-boxes.json (the box extraction,
-- PLAN.md 4.2) by tests/test_layout.lua to 0.5 units.
local _, ns = ...

local L = {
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
	-- The book as the mock shows it (measured on the M1 screenshot against top.png): Kerzo's 64 x 64 at its 0.903
	-- scale, centred in the portrait ring, under the ring.
	book = { x = -2.2, y = -3.1, w = 57.8, h = 57.8 },
	-- The ring's hole, per frame: the book is cut to it (a round mask over this box) and drawn over the list's header,
	-- so it stays whole now that the header runs under the ring. classic: the hole measured in game (round 2's
	-- hdr2.py: centre 25.3, 25.8, radius 24.2) + 1.3; full / trimmed: the hole in corner_tl's alpha + 1.2.
	ring = { classic = { x = -0.2, y = 0.3, w = 51, h = 51 }, full = { x = -0.37, y = -1.32, w = 50.91, h = 54.55 },
		trimmed = { x = 1.31, y = 3.2, w = 43.63, h = 46.73 } },
	-- The title text's top, centred on the window. The template centres it in a strip that starts after the portrait,
	-- 16.6 units right of the mock's and 2.8 too high (M1 screenshot); its ink starts 1.2 under the font string's top.
	title = { y = 8.8, font = 12 },
	titleDrag = { h = 24 }, -- the strip that moves the window

	-- The pane headers (header-ux round 2 as the panes mock P draws them, ..\CQL-session-prompts\17-build-handoff\
	-- mock-source\site app.js cap() and win.css .cap / .capline / .seg): one component on each pane, from the
	-- section's top (sec.top) down: the fill (`cap`), then the foot line (`line`: black 1 px, gold 2 px, black 1 px),
	-- then the pane's body. Items sit in a row on one centre line, `mid` down from the header's top: the middle of the
	-- dark strip the eye sees between the frame's gold line and the foot line's (measured in game, 12 Dec 2026, at
	-- 1.8 px a unit: Classic's strip is the fill under its top line; a painted frame's dark band starts above the fill,
	-- 1.94 units higher in Full, 1.67 in Trimmed). Boxes centre on it; text drops `ink` x its size, so its capitals'
	-- ink centres on it (a font string's middle sits below its capitals). Every header's first and last items sit
	-- 6.67 in from its ends (the zone's inset; the fold button, the Map button and World map end there too).
	-- A tab is `pad` + its parts `gap` apart + `pad`,
	-- labels 12 (#c9bfa6, gold when chosen), counts 11 (#a9a191); the chosen tab is lit 2 % to 15 % gold with a gold
	-- underline over the foot line's gold (`under`, from the fill's top). Buttons and the search box are 20 high.
	-- Classic draws a foot-line twin on top (`topLine`, the round 2 strip's top line); a painted frame has its own.
	head = { y = 30.7, cap = 22.22, line = 2.22, font = 12, sec = 11, pad = 6.67, gap = 3.9, ctl = 20, glyph = 12.2,
		divider = { w = 0.556, h = 13.3 }, under = { y = 22.78, h = 1.111 }, tabOn = { 0.02, 0.15 }, topLine = 28.48,
		mid = { classic = 11.11, full = 9.17, trimmed = 9.44 }, ink = 0.03 },
	-- The list's header: the tabs start past the book's ring (round 2's LIST_X0, 215 px: 62.11), then 6.67 to the
	-- search box (it takes the rest), 3.3 to the fold button, 6.67 to the pane's right edge (0.6 before the
	-- alignment pass, 12 Dec 2026). ready: the "?" icon.
	listHead = { x = 6.1, w = 394.035, tabX = 62.11, searchGap = 6.67, foldGap = 3.3, endGap = 6.67,
		ready = { w = 7.2, h = 11.8 } },
	-- The page's header: the zone 6.67 in, the level 7.8 after it; the Map button 6.67 from the right end (4.6 before).
	pageHead = { x = 403.535, w = 424.665, zoneL = 6.67, levelGap = 7.8, endGap = 6.67, icon = 13 },
	-- The search box: SearchBoxTemplate, 20 high in the list's header; its border art overhangs its frame (3.2 units
	-- left, 2.1 short on the right, measured on the M1 screenshot), so the frame is moved by those to put the art on
	-- the box. Inside: the 10 x 10 glass 7 in, text 22 in, placeholder Friz 12 #7d776c.
	search = { h = 20, font = 12, artL = 3.2, artR = -2.1, icon = { x = 7, w = 10 }, textL = 22, textR = 20,
		hint = { 0.49, 0.467, 0.424 } },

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
	sec = { xl = 6.1, xr = 828.2, top = 30.7, bot = 502.8, foot = 506.2, b0 = 552.2, c1 = 401.835, seam = 3.4,
		c2 = 829.9 },
	-- The frame plate behind the footer: a crop at the texture's own scale (1024 x 512 px over 1000 x 500 units, from
	-- its top-left), under a black shade 30 % at the top to 42 % at the foot.
	plate = { w = 1000, h = 500, shadeTop = 0.30, shadeBottom = 0.42 },

------------------------------------------------------------------------------------------------------------------------
-- List (.list, .ls, .row)
------------------------------------------------------------------------------------------------------------------------
	-- The list's body: sec.xl to C1 - seam / 2, under its header (sec.top + head.cap + head.line = 55.14) to sec.bot.
	list = { x = 6.1, y = 55.14, w = 394.035, h = 447.66 },
	ls = { x = 6.1, y = 59.14, w = 392.035, h = 439.66 }, -- inset 4 / 2 / 4 / 0
	row = { h = 18, wScroll = 383.365, font = 12.5, shadow = 1 }, -- wScroll: ls.w - thumb.w
	thumb = { w = 8.67, minH = 18 },
	zone = { padL = 8, icon = { w = 14.4, h = 13.9 }, gap = 4, padR = 12, countFont = 11 },
	quest = { padL = 24, ready = { w = 14.4, h = 16.7, gap = 3.6 }, padR = 12, check = { w = 10, h = 10, gap = 5 },
		icons = { size = 13, gap = 3, padL = 8, after = 6 }, right = { padL = 10, font = 11.5 } },

------------------------------------------------------------------------------------------------------------------------
-- Page (.page, .ps): the panes, a reward plate, the chain link, Read aloud, the turn-in line, ink rules, drop cap
------------------------------------------------------------------------------------------------------------------------
	-- The parchment: C1 + seam / 2 to sec.xr, under its header (55.14) down to the strip's seam; the scroll area keeps
	-- today's insets
	-- (0 / 2 / 8 / 0). The text stays where it was (x 423, contentW = ps.w - padL - padR - thumb.w = 380.53): the
	-- parchment grew 2.465 to the left to meet the seam, so padL is 17 + 2.465.
	page = { x = 403.535, y = 55.14, w = 424.665, h = 417.66 },
	ps = { x = 403.535, y = 55.14, w = 422.665, h = 409.66, padT = 13, padR = 14, padB = 16, padL = 19.465,
		contentW = 380.53 },
	-- The quest's buttons at the foot of the page (L8): a dark strip under a seam, Abandon / Track / Share 124 wide, 6
	-- apart, centred on the page, 3.6 above the strip's foot; its top shade is black 18 % fading out over 40 %.
	strip = { x = 403.535, y = 476.2, w = 424.665, h = 26.6, shade = 0.18, shadeH = 0.4, btnB = 3.6 },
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
	-- The bar only (BUILD-BRIEF section 3): 46 tall, sec.xl to sec.xr; today's bar (x unchanged) centred top to bottom
	-- (centre v 529.2). The level and ready labels are gone (the ready segment's tooltip has them); the selected
	-- quest's "+N" keeps a line over its outline, 1.5 above the bar, until the XP bar FINAL puts it in the centre text.
	foot = { x = 6.1, y = 506.2, w = 822.1, h = 46 },
	xpl = { x = 14, y = 510.7, w = 808, h = 12, font = 11 },
	xpb = { x = 14, y = 524.2, w = 808, h = 10, tick = 80.8, ring = 2 }, -- ring: XPBarFrame's overhang on each side
	spark = { w = 12, h = 24, y = -7 },
	cap = { w = 19, h = 18, x = -7, y = -4 },
	-- The selected quest's dashed box sits inside the bar (the user's decision 3, Themes): inset 1.1 (2 px at 1.8 px per
	-- unit) on every side, hidden when its inner width is under `min` (the "+N" line still shows).
	outline = { pad = 2.5, radius = 3, glowH = 32, inset = 1.1, min = 2 }, -- glowH: the caps' glow box height
	streak = { w = 48 },
	readyTip = { rule = 220 }, -- the ready tooltip's rule under its quests, in tooltip pixels
	-- The painted themes' bar: the XP bar FINAL (..\CQL-session-prompts\10-xp-bar\final\FINAL.md, the mock's rail8,
	-- "thick", "crest"), moved down 17.6 from FINAL's place so it is centred in the footer (centre v 529.2). rim: the
	-- one-piece rim art's box; fill: the channel (x, y, height f, bw to the notch's point, notch: its depth); crest:
	-- its centre and outline size; div: the 19 dividers' width; dash: the dashes' line width; diamond: the dashed
	-- diamond's box (60 % of the crest's half-diagonal + 1 each side); halo / core: the lit crest's glows; stone: the
	-- level 60 channel's tile; spark: its width; font: the centre text.
	xpf = { rim = { x = 17, y = 514.2, w = 805, h = 30 }, fill = { x = 22, y = 523.2, f = 12, bw = 771, notch = 6 },
		crest = { x = 807, y = 529.2, size = 28 }, div = 1.5, dash = 1, diamond = 18.8, halo = 46, core = 10,
		stone = 640, spark = 3, font = 11, minSeg = 3 },

	-- Buttons, on the page's strip (strip.y + strip.h - strip.btnB - h); Close is dropped, the header's x closes.
	buttons = { y = 479.8, h = 19.4, font = 12,
		abandon = { x = 423.8675, w = 124 }, track = { x = 553.8675, w = 124 }, share = { x = 683.8675, w = 124 } },
	redCap = 6.35, -- cap width at height 19.4 (height x the atlas aspect)

------------------------------------------------------------------------------------------------------------------------
-- Drawer: the chain pane inside the wider window, its rows, the rewards tray (build 2, 12 Dec 2026)
------------------------------------------------------------------------------------------------------------------------
	-- The pick (mock P, ..\CQL-session-prompts\17-build-handoff, lay.js combo(S, "gold", "B1", false, true), app.js
	-- drawer(), trayHTML(), chainHTML()). While the pane is open the window is `dx` wider, its right side moved out
	-- (the mock's DX); the page keeps its place, C2's seam follows it (sec.xr to + seam), then the pane to the moved
	-- right edge (sec.xr + dx). The boxes sit 2.5 left of the brief's, as P1's outer edges do (docs/decisions.md).
	wide = { w = 1094, dx = 258 },
	-- The pane: sec.top to sec.bot under its own header (Zone ... World map). Under the header: the map slot (build 3
	-- sets its height; 0 until then) with the mock's 2.22 gold rule at its foot, the "Quest chain / Step N of M"
	-- sub-header (.sh: 18 high, black 28 %, labels 9 in / 10 from the right), then the scroll area to sec.bot.
	wing = { x = 831.6, y = 30.7, w = 254.6, h = 472.1, zoneL = 6.67, icon = 13, iconGap = 5.6, worldR = 6.67,
		font = 12, world = 11, map = { h = 0, rule = 2.22 },
		sub = { h = 18, padL = 9, padR = 10, font = 11.5, sec = 10.5, shade = 0.28 }, wheel = 62 },
	-- A chain row (.cr, round 4): 31 high, 4 in from each side, the first 3 below the sub-header, 10 after the last.
	-- The bead (8) at (6, 5); "[lvl] Title" (12) at (21, 3.2), leaving `room` for "+XP" (11, 6 from the right,
	-- 3.8 down), `rest` on a done row; "NPC · Zone" (10.5) at (21, 17.6). The thread between beads: 2 wide at x 13,
	-- `gap` short of each bead; dotted 1.5 on in `dot` (Media/PathDot). The picked row's gold edge is `pick` wide.
	chainRow = { h = 31, y0 = 3, foot = 10, inset = 4, bead = { x = 6, y = 5, size = 8, rim = 0.8 },
		title = { x = 21, y = 3.2, font = 12, room = 52, rest = 6 }, xp = { r = 6, y = 3.8, font = 11 },
		sub = { x = 21, y = 17.6, font = 10.5 }, thread = { x = 13, w = 2, gap = 1.5, on = 1.5, dot = 3.5 },
		pick = 1.2 },
	-- The rewards tray (BUILD-BRIEF section 5, trayHTML with trayFit): under the pane, on the frame plate. Two rows on
	-- one left edge, 9 in, 9 from the right, `gap` between a row's left and right parts; row 1's top 4.75 (12), row 2's
	-- 25.25 (10.5); item icons 18 square, 2.5 apart, 23.25 down, `after` before the row's right part.
	tray = { x = 831.6, y = 506.2, w = 254.6, h = 46, pad = 9, gap = 8, row1 = { y = 4.75, font = 12 },
		row2 = { y = 25.25, font = 10.5 }, xp = 11, label = 10, base = 0.8, -- base: a smaller font's drop to share
		icon = { size = 18, gap = 2.5, y = 23.25, rim = 0.7, after = 5 } }, -- the row's baseline (per unit of size)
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
		bead = { h = 12, font = 7.5, pad = 2.5, rim = 1 },
		edge = { m = 6, e = 16, top = 8, size = 8, off = 7.5 },
		fold = { w = 20, h = 20, glyph = 12.2, r = 4, t = 4, tStrip = 12 },
		-- zone chips (.chips / .chip) along the top, 4 in, 3 apart: 9 text, 4.5 / 2.8 / 2.6 padding, a 0.556 rim
		chip = { x = 4, y = 4, gap = 3, font = 9, padX = 4.5, padT = 2.8, padB = 2.6, line = 0.556, keyGap = 4 },
		-- a dungeon's label at the foot (.dgn): "X is inside" 10.5, the dungeon 13, "Dungeon · entrance in Y" 10
		dgn = { padT = 16, padX = 9, padB = 8, gap = 3.5, d1 = 10.5, d2 = 13, d3 = 10 },
		-- "No places known for X" (.mnote), 7 above the foot; "Questie has no places for this quest" (.mnone)
		note = { b = 7, font = 10.5, padX = 7, padT = 4, padB = 3.5, line = 0.556 },
		none = { n1 = 12, n2 = 10.5, gap = 5, shade = 0.62 },
		-- the folded strip's label (.slab): the left 72 %, "Zone" 12 over its line 10.5
		slab = { w = 0.72, padX = 9, padT = 8, gap = 5.5, s1 = 12, s2 = 10.5 } },
	-- "Where to go" (placesHTML): after the chain (its foot, then `gap`) a bar like the sub-header with a 0.556 top
	-- line; without a chain the sub-header itself reads "Where to go". Rows 20 high, 4 in, the icon 13 at 5, the name
	-- 12 `gap` after it, the right part 10.5 at 8 from the right; with more than one zone, a zone line (18, 11) over
	-- its rows. Nothing to list: two lines `empty.y` down.
	places = { gap = 2, head = 18, line = 0.556, padL = 9, padR = 10, font = 11.5, sec = 10.5, padT = 3, padB = 6,
		zone = { h = 18, x = 9, font = 11 },
		row = { h = 20, inset = 4, padL = 5, padR = 8, icon = 13, gap = 6, font = 12, right = 10.5, pick = 1.2 },
		empty = { y = 24, font = 12, sub = 11.5, gap = 5 } },

------------------------------------------------------------------------------------------------------------------------
-- Popups: the abandon popup (.pop) and the toast (.toast)
------------------------------------------------------------------------------------------------------------------------
	-- Abandon popup (.pop); placed at the top centre of the screen (top: units below UIParent's top, as StaticPopup1)
	pop = { x = 258, y = 118, w = 320, padT = 16, padX = 16, padB = 14, font = 13.5, btnW = 110, gap = 10, btnTop = 14,
		top = 135, h = 83.6 }, -- h: the mock's box, the frame's size until its text is laid out

	-- Toast (.toast): centred over the window, 27 above its top
	toast = { y = -27, w = 836, h = 20, font = 15 },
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
