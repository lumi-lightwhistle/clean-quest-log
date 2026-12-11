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
-- Header: the close box, the book, the title, the ready badge; the toolbar (All tab, pill, search box, cog)
------------------------------------------------------------------------------------------------------------------------
	close = { x = 812, y = 4.5, w = 21, h = 21 },
	-- The book as the mock shows it (measured on the M1 screenshot against top.png): Kerzo's 64 x 64 at its 0.903
	-- scale, centred in the portrait ring, under the ring.
	book = { x = -2.2, y = -3.1, w = 57.8, h = 57.8 },
	-- The title text's top, centred on the window. The template centres it in a strip that starts after the portrait,
	-- 16.6 units right of the mock's and 2.8 too high (M1 screenshot); its ink starts 1.2 under the font string's top.
	title = { y = 8.8, font = 12 },
	titleDrag = { h = 24 }, -- the strip that moves the window
	badge = { x = 38, y = 37.2, w = 17, h = 17, font = 10.5, ring = 1.3, rim = 1 },

	all = { x = 57.2, y = 38.3, w = 57.8, h = 28.9, padL = 9, padB = 2, icon = { w = 14.4, h = 13.9 }, gap = 4,
		font = 12.5, capW = 8 },
	pill = { right = 39.8, y = 35.05, h = 22.2, pad = 7, cap = 4.4, font = 11.5,
		ready = { w = 9.6, h = 11.1, gap = 2, ml = 8 } },
	pillOld = { x = 152.8, y = 35.6, w = 158.9, h = 22.2 }, -- tidy off: Kerzo's place
	-- The mock's box is (124, 36.65) 170 x 19. SearchBoxTemplate's border art overhangs its frame (3.2 units left, 2.1
	-- short on the right, measured on the M1 screenshot), so the frame sits at `frame`, `x` / `w` + those, to put the
	-- art on the mock's box. Inside: the mock's 10 x 10 glass 7 in, text 22 in, placeholder Friz 12 #7d776c.
	search = { x = 124, xOld = 321.7, y = 36.65, w = 170, h = 19, font = 12, artL = 3.2, artR = -2.1,
		icon = { x = 7, w = 10 }, textL = 22, textR = 20, hint = { 0.49, 0.467, 0.424 } },
	cog = { x = 802.2, y = 32.8, w = 26.7, h = 26.7, gear = 3 }, -- gear: the icon's inset in its slot

------------------------------------------------------------------------------------------------------------------------
-- Sections: the panes, the page's button strip and the XP footer cut flush, one gold seam between each pair
------------------------------------------------------------------------------------------------------------------------
	-- The picked panes design "P · C0 on frame plate" (11 Dec 2026, ..\CQL-session-prompts\17-build-handoff\
	-- BUILD-BRIEF.md section 1), on today's frame: the panes keep today's top (v 66, under the toolbar until header-ux
	-- round 2 is built) and today's outer edges (6.1, 828.2: the classic frame's); the column line C1, the seam (3.4)
	-- and the rows below the panes are the brief's. Seams are centred on their lines: C1 from `top` to `bot`, the
	-- footer seam `bot` to `foot` across, the strip seam `strip.y` - 3.4 to `strip.y` over the page's width.
	sec = { xl = 6.1, xr = 828.2, top = 66, bot = 502.8, foot = 506.2, b0 = 552.2, c1 = 401.835, seam = 3.4 },
	-- The frame plate behind the footer: a crop at the texture's own scale (1024 x 512 px over 1000 x 500 units, from
	-- its top-left), under a black shade 30 % at the top to 42 % at the foot.
	plate = { w = 1000, h = 500, shadeTop = 0.30, shadeBottom = 0.42 },

------------------------------------------------------------------------------------------------------------------------
-- List (.list, .ls, .row)
------------------------------------------------------------------------------------------------------------------------
	list = { x = 6.1, y = 66, w = 394.035, h = 436.8 }, -- sec.xl to C1 - seam / 2, sec.top to sec.bot
	ls = { x = 6.1, y = 70, w = 392.035, h = 428.8 }, -- inset 4 / 2 / 4 / 0
	row = { h = 18, wScroll = 383.365, font = 12.5, shadow = 1 }, -- wScroll: ls.w - thumb.w
	thumb = { w = 8.67, minH = 18 },
	zone = { padL = 8, icon = { w = 14.4, h = 13.9 }, gap = 4, padR = 12, countFont = 11 },
	quest = { padL = 24, ready = { w = 14.4, h = 16.7, gap = 3.6 }, padR = 12, check = { w = 10, h = 10, gap = 5 },
		icons = { size = 13, gap = 3, padL = 8, after = 6 }, right = { padL = 10, font = 11.5 } },

------------------------------------------------------------------------------------------------------------------------
-- Page (.page, .ps): the panes, a reward plate, the chain link, Read aloud, the turn-in line, ink rules, drop cap
------------------------------------------------------------------------------------------------------------------------
	-- The parchment: C1 + seam / 2 to sec.xr, sec.top down to the strip's seam; the scroll area keeps today's insets
	-- (0 / 2 / 8 / 0). The text stays where it was (x 423, contentW = ps.w - padL - padR - thumb.w = 380.53): the
	-- parchment grew 2.465 to the left to meet the seam, so padL is 17 + 2.465.
	page = { x = 403.535, y = 66, w = 424.665, h = 406.8 },
	ps = { x = 403.535, y = 66, w = 422.665, h = 398.8, padT = 13, padR = 14, padB = 16, padL = 19.465,
		contentW = 380.53 },
	-- The quest's buttons at the foot of the page (L8): a dark strip under a seam, Abandon / Track / Share 124 wide, 6
	-- apart, centred on the page, 3.6 above the strip's foot; its top shade is black 18 % fading out over 40 %.
	strip = { x = 403.535, y = 476.2, w = 424.665, h = 26.6, shade = 0.18, shadeH = 0.4, btnB = 3.6 },
	corner = { size = 20, out = 1 },
	-- A reward plate: the name frame starts 10 back under the icon, the name 8 right of the icon, the count 3 in from
	-- the icon's bottom-right corner.
	reward = { frameL = 10, nameL = 8, countIn = 3 },
	link = { icon = 13 }, -- the chain link line's icon
	-- Page: Read aloud button beside the title (.play), the turn-in line (.meta)
	play = { size = 14.4, top = 3, gap = 8 },
	meta = { gap = 5 },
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
-- Drawer (.drawer, .dbox, .din, .dtab) and its chain
------------------------------------------------------------------------------------------------------------------------
	drawer = { x = 574, y = 70, w = 262, h = 315.11, slide = 250, time = 0.25,
		pad = { t = 9, r = 12, b = 9, l = 17 }, inner = { t = 8, r = 9, b = 9, l = 10 }, innerMax = 404,
		strip = 9.4, stripOut = 4.5, edgeW = 7.8, edgeIn = 2, shade = 10 }, -- edgeIn: the right edge's inset at top
	-- and foot; shade: the inner panel's soft shade strips
	tab = { x = 260, y = 12, w = 26, h = 124, capT = 6.7, capR = 5.6, cx = 8.83, chevron = { w = 6, h = 9 }, font = 11.5,
		seal = { w = 26, h = 32, y = 123.3 } },
	chainRow = { h = 18, font = 12, icon = 11, gap = 5, bleed = 5 },
	-- The drawer's content (.dh, .ds, .dl, .cr, .cd, .mapb), in the inner panel's padding box. Text tops are line-box
	-- tops (the font string sits half a leading below); `step` is baseline-aligned with the heading, 1.33 lower.
	chain = {
		head = { font = 13, lh = 15.59 }, step = { font = 11.5, lh = 13.79, dy = 1.33 },
		sum = { font = 11, lh = 13.2, mt = 1, mb = 6 }, rule = { h = 1, mb = 4 },
		detail = { font = 11.5, lh = 15.18, padT = 1, padB = 8, padL = 16, keyGap = 5, locMB = 3, obMT = 3, obMB = 6,
			obLines = 2 },
		-- Show on map: a mini red button 16 high (padding 0 3, font 10.5) in a line box 16.26 high, at its bottom.
		map = { h = 16, font = 10.5, pad = 3, line = 16.26 },
		-- Path stubs (the path idea): 2 wide, 9.5 into a row (4.5 into a detail), 3 long; dots 1.5 on in 3.5.
		path = { x = 4.5, w = 2, stub = 3, dot = 3.5 },
		wheel = 54, -- three rows per wheel notch
	},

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
