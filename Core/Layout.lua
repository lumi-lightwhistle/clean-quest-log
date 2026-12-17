-- Clean Quest Log: every box of the window in layout units (1 unit = 1 mock px). x and y run from the window's
-- top-left, y down. UI code reads this table and places through ns.Place / ns.U, which apply the art scale k.
-- tests/test_layout.lua checks the values against the mock's measured boxes to 0.5 units.
local _, ns = ...

local TY = ns.Type -- the type scale (Core/Type.lua): every font size below is one of its roles
local L = {
	type = TY,
----------------------------------------
-- Frame: the scale, the window and its stone, the template's art
----------------------------------------
	-- k scales positions, sizes and fonts (the window is scaled by 1 / k); k = 1 fits the template's art best (measured).
	k = 1,
	-- The template's top bar sits this many units lower than the mock's: the NineSlice's top corners move down
	-- (UI/Frame/FrameArt.lua).
	topDrop = 3.9,

	win = { w = 836, h = 554.4 }, -- 558 until the footer took the XP bar's height (14 Dec 2026)
	fbg = { x = 1, y = 16, w = 834, h = 535.4 }, -- the stone area
	edges = { x = 1, y = 16, r = 1, b = 3 }, -- StoneEdges over the stone (1, 16) to (-1, -3)
	-- Reference boxes of the template's art for k; not drawn.
	top = { x = -8.9, y = -8.3, w = 850.6, h = 65.6 },
	bot = { x = -2.2, y = 548.6, w = 841.1, h = 9.4 },

----------------------------------------
-- Header: the close box, the cog beside it, the book and its ring, the title; the pane headers
----------------------------------------
	-- `rim`: how far in from its box the close box's red face starts, each side (its rim at screen column 1563).
	close = { x = 812, y = 4.5, w = 21, h = 21, rim = 0.67 },
	-- The cog: the close box's red face, 20, 6 px left of its rim; `glyph`: the gold cog's size.
	cog = { x = 789.33, y = 4.67, w = 20, h = 20, glyph = 12.2 },
	lock = { x = 766.66, y = 4.67, w = 20, h = 20, glyph = 12.2 }, -- left of the cog, as far again
	-- The book, centred in the portrait ring, under the ring.
	book = { x = -2.2, y = -3.1, w = 57.8, h = 57.8 },
	-- The ring's hole: the book is masked to this box and drawn over the list's header.
	ring = { x = -0.2, y = 0.3, w = 51, h = 51 },
	-- The title text's top, centred on the window; its ink starts 1.2 under the font string's top.
	title = { y = 8.8, font = TY.body },
	titleDrag = { h = 24 }, -- the strip that moves the window

	-- The pane headers, one per pane from sec.top: the fill (`cap`), the foot line (`line`: black 1, gold 2, black 1 px),
	-- then the body. Items centre on `mid` below the header's top (text drops `ink` x its size); end items sit `pad` in. A
	-- tab is `pad` + its parts `gap` apart + `pad`; the chosen tab is lit `tabOn` (alpha) with a gold underline (`under`);
	-- `topLine`: a twin foot line drawn on top.
	head = { y = 30.7, cap = 22.22, line = 2.22, font = TY.body, sec = TY.small, pad = 6.67, gap = 3.9, ctl = 20, glyph = 12.2,
		divider = { w = 0.556, h = 13.3 }, under = { y = 22.78, h = 1.111 }, tabOn = { 0.02, 0.15 }, topLine = 28.48,
		mid = 11.11, ink = 0.03 },
	-- The list's header: the search glass starts at `tabX`; the All | Ready tabs end `foldGap` before the fold button,
	-- `endGap` from the edge; under the close box (the header reaching the window's right: Map mode, map left) the fold
	-- button is the close box's face again, sharing its right edge (the user, 14 Dec 2026).
	listHead = { x = 6.1, w = 394.035, tabX = 62.11, foldGap = 3.3, endGap = 6.67 },
	-- The page's header: the Map tab flush right. The Map button: `pad` each side, a fill fades in on hover (white
	-- `hover` shut, gold `onHover` open).
	pageHead = { x = 403.535, w = 424.665, endGap = 0, icon = 13,
		map = { pad = 7.2, hover = { 0, 0.06 }, onHover = { 0.05, 0.22 } } },
	-- The search (UI/Header/Search.lua): a head.ctl square with Clean Quest Tracker's glass (`glass` wide) growing over
	-- `dur` s into a well to the tabs' end; the tabs fade out by `tabsGone` and slip `slip`; `band`: C.searchBand's alpha;
	-- `well`: black alphas (`rest` while a filter rests); `edge`: gold sides; `stops`: the lit line's alpha by share of
	-- width. Text `textL` in, `textR` kept free at the right; count at `count.r`, X at `clear.r` from the right
	-- (`clear.rest`: alpha at rest).
	search = { h = 20, font = TY.body, glass = 18, textL = 22, textR = 50, hint = { 0.49, 0.467, 0.424 }, dur = 0.25,
		tabsGone = 0.875, slip = 14, band = 0.93,
		well = { top = 0.58, bottom = 0.3, rest = 0.42 }, edge = 0.16,
		stops = { { 0, 0 }, { 0.14, 0.38 }, { 0.32, 0.9 }, { 0.68, 0.9 }, { 0.86, 0.38 }, { 1, 0 } },
		count = { font = TY.small, r = 22 }, clear = { w = 14, r = 4, rest = 0.6 } },

----------------------------------------
-- Sections: the panes, the page's button strip and the XP footer cut flush, one gold seam between each pair
----------------------------------------
	-- Sections start at 30.7 under the frame's header line; xl / xr are the outer edges. Seams are centred on their lines:
	-- C1 `top` to `bot`, the footer seam `bot` to `foot` across, the strip seam `strip.y` - 3.4 to `strip.y`; C2 (`c2`,
	-- open only) sec.xr + seam / 2 down to b0. The panes end at `bot`; `foot` is the bar channel's top edge and the
	-- channel rests on the lip (`b0`).
	sec = { xl = 6.1, xr = 828.2, top = 30.7, bot = 535.2, foot = 538.6, b0 = 548.6, c1 = 401.835, seam = 3.4,
		c2 = 829.9 },
	-- The frame plate behind the chain pane, the selection panel and the pinned rewards: cropped at the texture's own
	-- scale (1024 x 512 px = 1000 x 500 units) under a black shade, `shadeTop` to `shadeBottom`.
	plate = { w = 1000, h = 500, shadeTop = 0.30, shadeBottom = 0.42 },

----------------------------------------
-- List: the pane, its rows and the scroll thumb
----------------------------------------
	-- The list's body: sec.xl to C1 - seam / 2, under its header to sec.bot.
	list = { x = 6.1, y = 55.14, w = 394.035, h = 480.06 },
	ls = { x = 6.1, y = 59.14, w = 392.035, h = 472.06 }, -- inset 4 / 2 / 4 / 0
	row = { h = 18, wScroll = 387.535, font = TY.body }, -- wScroll: ls.w - thumb.w (scrolling or not)
	thumb = { w = 4.5, minH = 18 }, -- w: the list bar's lane (lbar.w + lbar.gap)
	-- The list's, chain's and tray's slim bars (14 Dec 2026; gutters 17 Dec): `w` wide, `r` in from the pane's edge (the
	-- list's on its area's edge, 2 short of the frame), rows stopping `gap` before it; its grip `gap` wider toward them,
	-- `hit` on the other side.
	lbar = { w = 3, hit = 3, r = 2, gap = 1.5 },
	-- Every scroll bar's fade (ns.HoverThumb): in softly over `inT` s; gone at once when the pointer leaves (the user,
	-- 14 Dec 2026: appear softly, disappear immediately).
	barFade = { inT = 0.4 },
	-- The game's "Dungeon" / "Raid" swirl is drawn this many times its box, centred (its art fills 75 % of the atlas).
	swirl = 1.4,
	-- The zone's name, its count `countGap` after it (15 Dec 2026: no rule between them).
	zone = { padL = 8, icon = { w = 14.4, h = 13.9 }, gap = 4, padR = 12, countFont = TY.small, countGap = 6 },
	-- Quest rows `padL` in: their icon's centre half way from the fold button's to a ring left-aligned with the zone's
	-- name (15 Dec 2026). ready: the slot: the quest icon (UI/List/RowFocus.lua); `box`: the tick box ending the row,
	-- `padR` before its end (12 from the frame, 17 Dec 2026), the right text, type icons and chain before it, `box.gap`
	-- apart.
	quest = { padL = 17.1, ready = { w = 14.4, gap = 4 }, chain = 13, padR = 5.5, icons = { size = 13, gap = 3 },
		right = { font = TY.body, icon = 12, iconGap = 2.5 },
		poi = { ring = 14, art = 1.6, glow = 3.2, glowA = 0.5 }, box = { w = 14, tick = 17, gap = 4, hit = 4 } },

----------------------------------------
-- Page: the panes, a reward plate, the chain link, Read aloud, the turn-in line, ink rules, drop cap
----------------------------------------
	-- The parchment: C1 + seam / 2 to sec.xr, under its header to the strip's seam; contentW = ps.w - padL - padR (the
	-- page review's "Even 16", 14 Dec 2026: the same margin each side, the scroll bar inside the right one).
	-- `bar`: that scroll bar, `w` wide, centred in the right margin, shown only while the pointer is on the page; `fade`:
	-- the last units of the scroll area fade into the parchment while there is more below.
	page = { x = 403.535, y = 55.14, w = 424.665, h = 450.06 },
	ps = { x = 403.535, y = 55.14, w = 422.665, h = 442.06, padT = 13, padR = 16, padB = 12, padL = 16,
		contentW = 390.665, wheel = 49.5, bar = { w = 3, hit = 3 }, fade = 22 }, -- wheel: three reading lines (16.5)
	-- The page's blocks: CSS margins (mt, mb; they collapse between siblings); the page review's "Compact" (14 Dec 2026),
	-- headings "Even 14" and the top 13 (round 2, "Clear").
	-- `spacerH`: the height of the spacer block that stands in for no chips.
	block = { title = { mt = 0, mb = 0 }, chips = { mt = 3, mb = 6 }, spacer = { mt = 0, mb = 0 },
		objective = { mt = 0, mb = 6 }, goals = { mt = 0, mb = 6 }, meta = { mt = 0, mb = 5 }, chain = { mt = 0, mb = 0 },
		heading = { mt = 14, mb = 6 }, para = { mt = 0, mb = 6 }, label = { mt = 0, mb = 4 }, grid = { mt = 0, mb = 6 },
		plate = { mt = 0, mb = 0 }, spacerH = 6 },
	-- The chips' icons (w x h): Ready to turn in, Elite, the quest's type.
	chip = { ready = { w = 12, h = 13.9 }, elite = { w = 16, h = 14.5 }, tag = { w = 13, h = 13 } },
	-- The page's button strip: Abandon / Track / Share 124 wide, 6 apart, centred, `btnB` above the strip's foot; `shade`:
	-- its top shade alpha, fading over `shadeH`.
	strip = { x = 403.535, y = 508.6, w = 424.665, h = 26.6, shade = 0.18, shadeH = 0.4, btnB = 3.6 },
	corner = { size = 20, out = 1 },
	-- A reward plate: the name `nameL` right of the icon, the count `countIn` in from its corner. slice:
	-- UI-QuestItemNameFrame (128 x 64 texels) columns l..r, rows t..b, ends l..cl and cr..r; the XP and money plates
	-- stretch the middle.
	reward = { nameL = 8, countIn = 3, slice = { l = 10, cl = 15, cr = 106, r = 117, t = 10, b = 53 } },
	-- Rewards (35-rewards-pin): badge `bx`/`by` off the ring's corner, digit n nudged `nx[n]`/`ny` (measured) to its centre
	rw = { medal = { d = 24, inset = 4.08, gap = 4.8, gx = 12, gy = 4, mb = 6, fig = TY.body, badge = 16, bx = 1, by = 2,
		ny = -0.3, nx = { -0.58, 0.73, 0, 0.88, 0, 0.77, 0.56, 0.71, 0.7 } },
		hollow = { corner = 32 / 1.8, spill = 4 / 1.8, side = 9.56, top = 10.56, bottom = 10.56 },
		cap = 11, capMb = 4, icon = 28, nameL = 6, gx = 6, gy = 4, two = 10.5, one = 12, also = 8, countR = 2.5, countB = 1,
		pin = { share = 0.5, keep = 66, top = 9.2, foot = 20, icon = 24, gap = 4, capGap = 3,
			plate = { edge = 1.2, up = 0.5, cast = 3.6, inner = 7 }, well = { edge = 0.6, shade = 5.6, side = 3 } } },
	-- The chain link line: icon (`iconY` down), `gap` to the text, `under` (turn-in); margins `mt`, `mb` (it
	-- collapses: a heading's 14 after it, not 20); `pocket`: PageLinks.
	link = { icon = 13, gap = 4, iconY = 1, under = 1, mt = 0, mb = 6,
		pocket = { l = 3.05, r = 2.93, t = 0.82, b = 2, corner = 8, a = 0.9, down = 1.1, shut = 0.6 } },
	-- Read aloud button beside the title; the turn-in line
	play = { size = 14.4, top = 3, gap = 8 },
	meta = { gap = 5, lit = 0.6 }, -- the turn-in line: `gap` after "Turn in to"; `lit`, the lit icon's added copy
	-- Ink rules, the page review's "Ledger caps" (14 Dec 2026): a hairline `line` high at `alpha`, the full width, `gap`
	-- under the title; a heading as written (round 2's "Caps 13, ink" less the capitals, the user's 14 Dec:
	-- L.type.reading in C.ink on a `head.lh` line) with the hairline `head.gap` under it.
	rules = { line = 0.7, alpha = 0.55, gap = 4, head = { lh = 16, gap = 3 } },
	-- Drop cap: the first letter in Morpheus (C.capInk), its cap height from line 1's cap top to line 2's baseline, `gap` to
	-- the `lines` beside it. friz / morpheus: the ink's top and the cap height as fractions of the font size (measured).
	dropcap = { lines = 2, gap = 4, friz = { top = 0.125, cap = 0.68 }, morpheus = { top = 0.065, cap = 0.747 } },

----------------------------------------
-- Footer: the XP bar's section, the buttons
----------------------------------------
	-- The footer: sec.foot down to the lip (sec.b0), sec.xl to sec.xr, the bar's channel resting on the lip.
	foot = { x = 6.1, y = 538.6, w = 822.1, h = 10 },
	-- The XP bar in the footer section, in the game's own XP bar's look (14 Dec 2026, the user's pick H1 + N1): well:
	-- the footer section, the bar's own height (the user, 14 Dec: the seam on the bar, the bar on the lip, part of the
	-- frame); fill: the bar, `f` high (the game's 18 px fill), the whole well, from sec.xl `bw` long; crest: no
	-- longer drawn (the glyph went, 14 Dec): x the bar's right end on C2 (sec.c2), y the bar's centre line; segs: the
	-- game's twenty per level; post: the bar's lines in screen pixels (`unit`: a pixel when the screen is unknown):
	-- the dividers (D4, 14 Dec): `div` wide, from `up` over the bar (the seam's bronze) to `down` under it (the lip's).
	-- feather: the join between earned and ready, screen pixels (the user's pick, 14 Dec); glass: the top light, `y`
	-- screen pixels under the fill's top, `h` high; stone: the level 60 tile; font: the centre text (hover only); tip:
	-- tooltip mini bar and rule (px), swatch, indent.
	xpf = { well = { y = 538.6, h = 10 }, fill = { x = 6.1, y = 538.6, f = 10, bw = 823.8 },
		crest = { x = 829.9, y = 543.6 }, segs = 20, tuck = 3, post = { div = 5, up = 2, down = 3, unit = 1 / 1.8 },
		feather = 24, glass = { y = 1, h = 4 }, stone = 640, font = TY.small,
		tip = { bar = 180, barH = 6, swatch = 9, indent = 4 } },

	-- Buttons, on the page's strip (strip.y + strip.h - strip.btnB - h); Close is dropped, the header's x closes.
	buttons = { y = 512.2, h = 19.4, font = TY.body,
		abandon = { x = 423.8675, w = 124 }, track = { x = 553.8675, w = 124 }, share = { x = 683.8675, w = 124 } },
	redCap = 6.35, -- cap width at height 19.4 (height x the atlas aspect)

----------------------------------------
-- Popups: the abandon popup and the toast
----------------------------------------
	-- Abandon popup; placed at the top centre of the screen (top: units below UIParent's top, as StaticPopup1)
	pop = { x = 258, y = 118, w = 320, padT = 16, padX = 16, padB = 14, font = TY.body, btnW = 110, gap = 10, btnTop = 14,
		top = 135, h = 83.6 }, -- h: the frame's size until its text is laid out

	-- Toast: centred over the window, 27 above its top
	toast = { y = -27, w = 836, h = 20, font = TY.reading },
}
ns.Layout = L

----------------------------------------
-- Placing: ns.U, ns.Place, ns.PlaceBox
----------------------------------------
-- One unit of layout in the window's own coordinates (the window is scaled by 1 / k).
function ns.U(v)
	return v * L.k
end

-- Place a region by a mock box: TOPLEFT of `parent` at (x, -y), size w x h (nil keeps that dimension). The same
-- arguments again skip the four calls (region.placeMemo): a region placed here is moved only through here.
-- The memos' checks: empty in game; the offline test stub fills Place, Anchor and Text to catch a stale skip.
ns.Checks = {}

function ns.Place(region, parent, x, y, w, h)
	local k = L.k
	local m = region.placeMemo
	if m and m.p == parent and m.x == x and m.y == y and m.w == w and m.h == h and m.k == k then
		if ns.Checks.Place then
			ns.Checks.Place(region, parent, x * k, -y * k, w and w * k, h and h * k)
		end
		return
	end
	if not m then
		m = {}
		region.placeMemo = m
	end
	m.p, m.x, m.y, m.w, m.h, m.k = parent, x, y, w, h, k
	region.anchorMemo = nil
	region:ClearAllPoints()
	region:SetPoint("TOPLEFT", parent, "TOPLEFT", x * k, -y * k)
	if w then
		region:SetWidth(w * k)
	end
	if h then
		region:SetHeight(h * k)
	end
end

-- One anchor (pixels): ClearAllPoints + SetPoint, skipped when this already put region there (region.anchorMemo).
function ns.Anchor(region, point, rel, relPoint, x, y)
	local m = region.anchorMemo
	if m and m.point == point and m.rel == rel and m.relPoint == relPoint and m.x == x and m.y == y then
		if ns.Checks.Anchor then
			ns.Checks.Anchor(region, point, rel, relPoint, x, y)
		end
		return
	end
	if not m then
		m = {}
		region.anchorMemo = m
	end
	m.point, m.rel, m.relPoint, m.x, m.y = point, rel, relPoint, x, y
	region.placeMemo = nil
	region:ClearAllPoints()
	region:SetPoint(point, rel, relPoint, x, y)
end

function ns.PlaceBox(region, parent, box)
	ns.Place(region, parent, box.x, box.y, box.w, box.h)
end
