-- Clean Quest Log: every box of the window in layout units (1 unit = 1 mock px). x and y run from the window's
-- top-left, y down. UI code reads this table and places through ns.Place / ns.U, which apply the art scale k.
-- tests/test_layout.lua checks the values against the mock's measured boxes to 0.5 units.
local _, ns = ...

local TY = ns.Type -- the type scale (Core/Type.lua): every font size below is one of its roles

-- A size of the approved "Quest log polish" picture (its screen pixels, 1.8 a unit), in units.
local function px(n)
	return n / 1.8
end
ns.Px = px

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
	-- Reference boxes of the template's art for k; not drawn.
	top = { x = -8.9, y = -8.3, w = 850.6, h = 65.6 },
	bot = { x = -2.2, y = 548.6, w = 841.1, h = 9.4 },

----------------------------------------
-- Header: the close box, the cog beside it, the book and its ring, the title; the pane headers
----------------------------------------
	-- The title bar's buttons: red squares in the middle of the bar between its two gold lines (rounds 68 and 76, 24 Dec 2026,
	-- docs/decisions/edit-mode.md; how they look: L.redSquare); `glyph`: the gold icon. Map mode puts the cog and the lock left of
	-- the maximise button.
	close = { x = 832.33 - px(30), y = px(12), w = px(30), h = px(30), glyph = px(16) },
	cog = { x = 832.33 - px(66), y = px(12), w = px(30), h = px(30), glyph = px(20) },
	lock = { x = 832.33 - px(102), y = px(12), w = px(30), h = px(30), glyph = px(18) },
	-- The book, centred in the portrait ring, under the ring: Blizzard's newer painting (round 71, 24 Dec 2026,
	-- docs/decisions/path.md), 94 px wide, on black (`bookBack`; the painting has no ground of its own).
	book = { x = 25.97 - px(47), y = 26.02 - px(49.2), w = px(94), h = px(98.4) },
	bookBack = { x = -2.2, y = -3.1, w = 57.8, h = 57.8 },
	-- The ring's hole: the book is masked to this box and drawn over the list's header.
	ring = { x = -0.2, y = 0.3, w = 51, h = 51 },
	-- The title text's top, centred on the window; its ink starts 1.2 under the font string's top.
	title = { y = 8.8, font = TY.body },
	titleDrag = { h = 24 }, -- the strip that moves the window

	-- The pane headers, one per pane from sec.top: the fill (`cap`), the foot line (`line`: black 1, gold 2, black 1 px),
	-- then the body. Items centre on `mid` below the header's top (text drops `ink` x its size); end items sit `pad` in. All
	-- and Ready (`tab`): `pad`, the label, `gap`, the count, `pad`; the chosen one's `light`. `topLine`: a twin foot line on top.
	head = { y = 30.7, cap = 22.22, line = 2.22, font = TY.body, sec = TY.small, pad = 6.67, gap = 3.9, ctl = 20,
		tab = { pad = px(12), light = 0.12 }, topLine = 28.48, mid = 11.11, ink = 0.03 },
	-- The list's header: the search glass starts at `tabX`; the fold button ends `endGap` from the edge, and from it leftwards all
	-- is `foldGap` apart; under the close box (the header reaching the window's right: Map mode, map left) it shares
	-- that box's right edge (the user, 14 Dec 2026).
	listHead = { x = 6.1, w = 394.035, tabX = 62.11, foldGap = 3.3, endGap = 6.67 },
	pageHead = { x = 403.535, w = 424.665 },
	-- The search (UI/Header/Search.lua): its field from the glass's square to `foldGap` before the pin. Words `textL` in, `textR`
	-- kept free at the right, the count ends `count.r` from it, the X its last square (`clear`: alpha at rest); what is in it is
	-- cut off `inR` short of its end. `open`, `shut`: `dur` seconds, and from when to when each part fades.
	search = { h = 20, font = TY.body, textL = px(39), textR = 42, inR = px(3), hint = { 0.49, 0.467, 0.424 },
		count = { font = TY.small, r = px(33) }, clear = 0.85,
		open = { dur = 0.24, tabs = { 0, 0.08 }, gold = { 0, 0.06 }, hint = { 0.09, 0.18 } },
		shut = { dur = 0.18, tail = { 0, 0.05 }, hint = { 0, 0.05 }, tabs = { 0.09, 0.18 }, gold = { 0.09, 0.18 },
			glass = { 0.09, 0.18 } } },

----------------------------------------
-- Sections: the panes, the page's button bar (flush under the page) and the XP footer, cut flush, seamed
----------------------------------------
	-- Sections start at 30.7 under the frame's header line; xl / xr are the outer edges. Seams are centred on their lines:
	-- C1 `top` to `bot`, the footer seam `bot` to `foot` across, none over the bar (round 39); C2 (`c2`,
	-- open only) sec.xr + seam / 2 down to b0. The panes end at `bot`; `foot` is the bar channel's top edge and the
	-- channel rests on the lip (`b0`).
	sec = { xl = 6.1, xr = 828.2, top = 30.7, bot = 535.2, foot = 538.6, b0 = 548.6, c1 = 401.835, seam = 3.4,
		c2 = 829.9 },
	-- The dark panels (UI/Frame/Surface.lua): the middle colour at `mid`; the top's light, `light` strong over `glowH`;
	-- its side shade, `edge`, gone `edgeW` in
	btnPress = 0.556, -- a pressed glyph's drop
	surf = { mid = 0.42, light = 0.138, glowH = 323.2 / 1.8, edge = 0.21, edgeW = 46 / 1.8 },

----------------------------------------
-- List: the pane, its rows and the scroll thumb
----------------------------------------
	-- The list's body: sec.xl to C1 - seam / 2, under its header to sec.bot.
	list = { x = 6.1, y = 55.14, w = 394.035, h = 480.06 },
	ls = { x = 6.1, y = 59.14, w = 394.035, h = 474.06 }, -- inset 4 / 0 / 2 / 0
	row = { h = 18, wScroll = 387.535, font = TY.body }, -- wScroll: ls.w - thumb.w (scrolling or not)
	thumb = { w = 6.5, minH = 18, r = 0.9 }, -- w: the list bar's lane, a row's light goes under it; r: the bar in from the pane's edge, midway from your zone's card to the frame
	-- The list's, chain's and tray's slim bars (14 Dec 2026; gutters 17 Dec): `w` wide, `r` in from the pane's
	-- edge, rows stopping `gap` before it; its grip `gap` wider toward them,
	-- `hit` on the other side.
	lbar = { w = 3, hit = 3, r = 2, gap = 1.5 },
	-- Every scroll bar's fade (ns.HoverThumb): in softly over `inT` s; gone at once when the pointer leaves (the user,
	-- 14 Dec 2026: appear softly, disappear immediately).
	barFade = { inT = 0.4 },
	-- The game's "Dungeon" / "Raid" swirl is drawn this many times its box, centred (its art fills 75 % of the atlas).
	swirl = 1.4,
	-- The rows themselves (L.zone, L.quest): Core/Layout/List.lua.

----------------------------------------
-- Page: the panes, a reward plate, Read aloud, the turn-in line, ink rules, drop cap
----------------------------------------
	-- The parchment: C1 + seam / 2 to sec.xr, under its header down to the button bar; contentW = ps.w - padL - padR (the
	-- page review's "Even 16", 14 Dec 2026: the same margin each side, the scroll bar inside the right one).
	-- `bar`: that scroll bar, `w` wide, `right` in from the edge (round 61), from `top` down (under the corner's metal) to
	-- `foot` over the page's end, shown only while the pointer is on the page; `fade`:
	-- the last units of the scroll area fade into the parchment while there is more below.
	-- The paper runs `tuck` on under the gold line each side. `paper` (round 57, docs/decisions/page.md): the game's Spellbook
	-- page (named without "-2x": the client picks the size), the part that shows (left, right, top, foot) and how grey it is
	-- made; `old`: the quest log's own paper, where a client lacks that page, without its black right edge.
	page = { x = 403.535, y = 55.14, w = 424.665, h = 461.06, tuck = px(2),
		paper = { atlas = "spellbook-page-right-c60", cut = { 698 / 1620, 1577 / 1620, 145.8 / 1364, 1326.2 / 1364 }, grey = 0.14 },
		old = { atlas = "QuestDetailsBackgrounds", cut = { 0, 1 - 2.5 / 287, 0, 1 }, grey = 0 } },
	ps = { x = 403.535, y = 55.14, w = 422.665, h = 453.06, padT = 13, padR = 16, padB = 12, padL = 16,
		contentW = 390.665, wheel = 49.5, bar = { w = 3, hit = 3, right = 2, top = 20, foot = 4 }, fade = 22 }, -- wheel: three reading lines (16.5)
	-- The page's blocks: CSS margins (mt, mb; they collapse between siblings); the page review's "Compact" (14 Dec 2026),
	-- the gaps round the title's line and the goals the approved picture's (round 44 part 3, docs/decisions/page.md):
	-- 22 over "Objectives" (`goalHead`), 20 over the next heading (the headings' own, round 61, docs/decisions/page-head.md).
	block = { title = { mt = 0, mb = 0 }, level = { mt = px(3), mb = px(10) }, objective = { mt = 0, mb = 6 },
		goalHead = { mt = px(22), mb = px(8) }, goals = { mt = 0, mb = px(20) },
		heading = { mt = px(18), mb = px(9) }, para = { mt = 0, mb = 6 }, grid = { mt = 0, mb = 6 } },
	-- The line under the title ("Level 54 · (icon) Dungeon · Complete"), `h` high: its icons (w x h; a badge
	-- drawn larger than its box, as a swirl), `iconGap` to their words. `run`: the rule on from its words, and from a
	-- heading's, `gap` after them, `drop` under their middle, none shorter than `least`.
	level = { h = px(26), icon = { EliteIcon = { w = 15, h = 15 }, kind = { w = 13, h = 13 },
		PvPBadge = { w = 11.5, h = 11.5 } }, iconGap = 4, run = { gap = px(12), drop = px(1), least = px(40) } },
	-- The goals: a one-line row `row` high, `gap` apart; the mark before it in a box `box` square from `boxX` (the map's
	-- icon that big, a done goal's tick `tick`, a failed one's `cross`, a goal with no known place's dot `dot`), its words from `text`; the light
	-- under the pointer `side` past the words, its corners `round`. `fold`: from `from` goals on, `least` or more done ones
	-- fold away under one row; its arrow `arrow` square, `gap` after its words.
	goals = { row = px(32), gap = px(4), box = px(28), boxX = -px(2), tick = px(20), cross = px(22), dot = px(8), text = px(35), side = px(12),
		round = px(9), fold = { from = 6, least = 2, arrow = px(20.8), gap = px(5.8) } },
	-- The page's button bar (round 39 "One bar", docs/decisions/page.md): flush under the page, on the footer's seam.
	strip = { x = 403.535, y = 516.2, w = 424.665, h = 19 },
	corner = { size = 20, out = 1 },
	-- Read aloud button beside the title; the turn-in in the words (PageLinks)
	play = { size = 14.4, top = 3, gap = 8 },
	meta = { icon = 11, gap = 2, lit = 0.6, line = 0.8, under = 1.5, a = 0.45 },
	-- Ink rules, the page review's "Ledger caps" (14 Dec 2026): a hairline `line` high at `alpha`; a heading as written (round
	-- 2's "Caps 13, ink" less the capitals, the user's 14 Dec: L.type.reading in C.ink on a `head.lh` line).
	rules = { line = 0.7, alpha = 0.55, head = { lh = 16 } },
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
	-- tooltip mini bar (`bar` px at least) and rule, swatch, indent, `back`'s inset.
	xpf = { well = { y = 538.6, h = 10 }, fill = { x = 6.1, y = 538.6, f = 10, bw = 823.8 },
		crest = { x = 829.9, y = 543.6 }, segs = 20, tuck = 3, unit = 1 / 1.8,
		feather = 24, glass = { y = 1, h = 4 }, stone = 640, font = TY.small,
		tip = { bar = 180, barH = 6, swatch = 9, indent = 4, back = 3 } },

	-- Buttons: the bar's thirds (L.PlaceButtons; clear, join: UI/Footer/Buttons.lua); the header's x closes.
	buttons = { y = 516.2, h = 19, font = TY.body, clear = { t = 0.045, b = 0.095, s = 0.32 }, join = 0.6,
		rim = { t = 0.15, b = 0.12 },
		abandon = { x = 403.535, w = 141.555 }, track = { x = 545.09, w = 141.555 }, share = { x = 686.645, w = 141.555 },
		stepBack = { x = 403.535, w = 424.665 } },
	redCap = 6.35, -- cap width at height 19.4 (height x the atlas aspect)

----------------------------------------
-- Popups: the abandon popup
----------------------------------------
	-- Abandon popup; placed at the top centre of the screen (top: units below UIParent's top, as StaticPopup1)
	pop = { x = 258, y = 118, w = 320, padT = 16, padX = 16, padB = 14, font = TY.body, btnW = 110, btnH = 19.4, gap = 10,
		btnTop = 14, top = 135, h = 83.6 }, -- h: the frame's size until its text is laid out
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

-- A region ns.Place put somewhere, moved to x (units) and nothing else: a motion's frames, one call a move where Place
-- makes four.
function ns.Move(region, x)
	local m = region.placeMemo
	if m.x ~= x then
		m.x = x
		region:SetPoint("TOPLEFT", m.p, "TOPLEFT", x * m.k, -m.y * m.k)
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
