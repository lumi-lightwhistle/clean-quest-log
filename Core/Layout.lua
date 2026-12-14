-- Clean Quest Log: every box of the window in layout units (1 unit = 1 mock px). x and y run from the window's
-- top-left, y down. UI code reads this table and places through ns.Place / ns.U, which apply the art scale k.
-- tests/test_layout.lua checks the values against tools/mock-boxes.json to 0.5 units.
local _, ns = ...

local TY = ns.Type -- the type scale (Core/Type.lua): every font size below is one of its roles
local L = {
	type = TY,
----------------------------------------
-- Frame: the scale, the window and its stone, the template's art, the title knots
----------------------------------------
	-- k scales positions, sizes and fonts (the window is scaled by 1 / k); k = 1 fits the template's art best (measured).
	k = 1,
	-- The template's top bar sits this many units lower than the mock's: the NineSlice's top corners move down
	-- (UI/Frame/FrameArt.lua).
	topDrop = 3.9,

	win = { w = 836, h = 558 },
	fbg = { x = 1, y = 16, w = 834, h = 539 }, -- the stone area
	edges = { x = 1, y = 16, r = 1, b = 3 }, -- StoneEdges over the stone (1, 16) to (-1, -3)
	-- Reference boxes of the template's art for k; not drawn.
	top = { x = -8.9, y = -8.3, w = 850.6, h = 65.6 },
	bot = { x = -2.2, y = 552.2, w = 841.1, h = 9.4 },
	knots = { y = 11.2, w = 44, h = 8, x1 = 338, x2 = 454 },

----------------------------------------
-- Header: the close box, the cog beside it, the book and its ring, the title; the pane headers
----------------------------------------
	close = { x = 812, y = 4.5, w = 21, h = 21 },
	-- The cog: the close box's red face, 20, 6 px left of its rim; `glyph`: the gold cog's size.
	cog = { x = 789.33, y = 4.67, w = 20, h = 20, glyph = 12.2 },
	lock = { x = 766.66, y = 4.67, w = 20, h = 20, glyph = 12.2 }, -- left of the cog, as far again
	-- The mode button (Lumi's mode | Map mode), left of the lock, as far again; Map mode puts Blizzard's maximise left of it.
	modeBtn = { x = 744, y = 4.67, w = 20, h = 20, glyph = 12.2 },
	-- Resize handles (UI/Frame/Resize.lua): hit, snap, the hover glow (`glowPad` wider), the edge's offset and line
	resize = { hit = 10, snap = 8, glow = 0.55, glowPad = 1.5, edge = 3, line = 3.4, double = 0.3,
		-- Unlocked (C.editBlue): each border at `rest` alpha, its grab pill, the widths readout (`gold`: the lines' alpha).
		rest = 0.85, pill = { w = 8, h = 30, rest = 0.85 }, corner = { size = 24, hit = 28, out = -3, inset = 16 },
		dim = { inset = 8, tick = 7, font = TY.small, padX = 6, h = 16, line = 0.7, gold = 0.9, back = 0.95, rim = 0.8 } },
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
	-- `endGap` from the edge.
	listHead = { x = 6.1, w = 394.035, tabX = 62.11, foldGap = 3.3, endGap = 6.67,
		ready = { w = 7.2, h = 11.8 } },
	-- The page's header: zone `zoneL` in, level `levelGap` after; the Map tab flush right. The Map button: `pad` each
	-- side, a fill fades in on hover (white `hover` shut, gold `onHover` open).
	pageHead = { x = 403.535, w = 424.665, zoneL = 6.67, levelGap = 7.8, endGap = 0, icon = 13,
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
	sec = { xl = 6.1, xr = 828.2, top = 30.7, bot = 535.2, foot = 538.6, b0 = 552.2, c1 = 401.835, seam = 3.4,
		c2 = 829.9 },
	-- The frame plate behind the footer: cropped at the texture's own scale (1024 x 512 px = 1000 x 500 units) under a
	-- black shade, `shadeTop` to `shadeBottom`.
	plate = { w = 1000, h = 500, shadeTop = 0.30, shadeBottom = 0.42 },

----------------------------------------
-- List: the pane, its rows and the scroll thumb
----------------------------------------
	-- The list's body: sec.xl to C1 - seam / 2, under its header to sec.bot.
	list = { x = 6.1, y = 55.14, w = 394.035, h = 480.06 },
	ls = { x = 6.1, y = 59.14, w = 392.035, h = 472.06 }, -- inset 4 / 2 / 4 / 0
	row = { h = 18, wScroll = 383.365, font = TY.body }, -- wScroll: ls.w - thumb.w
	thumb = { w = 8.67, minH = 18 },
	-- The game's "Dungeon" / "Raid" swirl is drawn this many times its box, centred (its art fills 75 % of the atlas).
	swirl = 1.4,
	zone = { padL = 8, icon = { w = 14.4, h = 13.9 }, gap = 4, padR = 12, countFont = TY.small },
	-- ready: the left slot; it holds only the chain icon, `chain` square, centred in it.
	quest = { padL = 24, ready = { w = 14.4, gap = 3.6 }, chain = 13, padR = 12,
		check = { w = 10, h = 10, gap = 5 }, icons = { size = 13, gap = 3, padL = 8, after = 6 },
		right = { padL = 10, font = TY.body, icon = 12, iconGap = 2.5 } },

----------------------------------------
-- Page: the panes, a reward plate, the chain link, Read aloud, the turn-in line, ink rules, drop cap
----------------------------------------
	-- The parchment: C1 + seam / 2 to sec.xr, under its header to the strip's seam; contentW = ps.w - padL - padR -
	-- thumb.w.
	page = { x = 403.535, y = 55.14, w = 424.665, h = 450.06 },
	ps = { x = 403.535, y = 55.14, w = 422.665, h = 442.06, padT = 13, padR = 14, padB = 16, padL = 19.465,
		contentW = 380.53, wheel = 49.5 }, -- wheel: a notch scrolls three reading lines (L.type.adv.reading, 16.5)
	-- The page's blocks: CSS margins (mt, mb; they collapse between siblings) as the mock's (index.html 81-94);
	-- `spacerH`: the height of the spacer block that stands in for no chips.
	block = { title = { mt = 0, mb = 0 }, chips = { mt = 5, mb = 8 }, spacer = { mt = 0, mb = 0 },
		objective = { mt = 0, mb = 8 }, goals = { mt = -2, mb = 8 }, meta = { mt = 0, mb = 4 }, chain = { mt = 0, mb = 0 },
		heading = { mt = 12, mb = 5 }, para = { mt = 0, mb = 8 }, label = { mt = 0, mb = 5 }, grid = { mt = 0, mb = 8 },
		plate = { mt = 0, mb = 0 }, spacerH = 7 },
	-- The chips' icons (w x h): Ready to turn in, Elite, the quest's type.
	chip = { ready = { w = 12, h = 13.9 }, elite = { w = 16, h = 14.5 }, tag = { w = 13, h = 13 } },
	-- The page's button strip: Abandon / Track / Share 124 wide, 6 apart, centred, `btnB` above the strip's foot; `shade`:
	-- its top shade alpha, fading over `shadeH`.
	strip = { x = 403.535, y = 508.6, w = 424.665, h = 26.6, shade = 0.18, shadeH = 0.4, btnB = 3.6 },
	corner = { size = 20, out = 1 },
	-- A reward plate: the name frame starts `frameL` back under the icon, the name `nameL` right of it, the count
	-- `countIn` in from its corner. slice: UI-QuestItemNameFrame (128 x 64 texels) columns l..r, rows t..b, ends l..cl and
	-- cr..r; the XP and money plates stretch the middle.
	reward = { frameL = 10, nameL = 8, countIn = 3, slice = { l = 10, cl = 15, cr = 106, r = 117, t = 10, b = 53 } },
	-- The chain link line: its icon (`iconY` down), `gap` to the text, an `under` line under the pointer; an inline-block
	-- with margin `mt` 0 `mb`.
	link = { icon = 13, gap = 4, iconY = 1, under = 1, mt = 1, mb = 2 },
	-- Read aloud button beside the title; the turn-in line
	play = { size = 14.4, top = 3, gap = 8 },
	meta = { gap = 5, icon = 10, iconGap = 4, iconY = 1 }, -- icon: the turn-in line's map icon, iconGap before it
	-- Ink rules: `pad` under the title; a `band` at the bottom with the `knot` centred and a `line` each side, `half`
	-- short of the centre. After a heading: `head.gap`, then a `head.h` band with a line `lineY` down ending `lineEnd`
	-- short of the right edge and an end `diamond`.
	rules = { pad = 9, band = 7, bandTop = 2, line = 1, lineY = 3, knot = { w = 22, h = 7 }, half = 9.5,
		head = { gap = 8, h = 6, lineY = 2.5, lineEnd = 8, diamond = 6 } },
	-- Drop cap: the first letter in Morpheus #7c1d04, its cap height from line 1's cap top to line 2's baseline, `gap` to
	-- the `lines` beside it. friz / morpheus: the ink's top and the cap height as fractions of the font size (measured).
	dropcap = { lines = 2, gap = 4, friz = { top = 0.125, cap = 0.68 }, morpheus = { top = 0.065, cap = 0.747 } },

----------------------------------------
-- Footer: the section on the frame plate, the XP bar, the buttons
----------------------------------------
	-- The footer: sec.foot down to the lip (sec.b0), sec.xl to sec.xr, the bar's channel resting on the lip.
	foot = { x = 6.1, y = 538.6, w = 822.1, h = 13.6 },
	-- The XP bar fills the footer section. well: the channel; fill: flush to the border from sec.xl, `bw` to the crest's
	-- left point, `notch` on under it; crest: centred on C2 (sec.c2), a pixel under the section's middle, `size` its
	-- outline; segs: tenths of a level; post: the marks, a tooth from the seam (xp_tooth_seam, `top` px over the well) and
	-- one from the rail (xp_tooth_rail, `bot` px under it), `px` screen pixels square (`unit`: a pixel when the screen is
	-- unknown), `reach` deep (px); spaced so the last segment is as long as the others.
	-- dash / period: the selected quest's dash stroke and dash + gap; arc: most radians per corner piece; diamond: the
	-- dashed diamond's box; halo / core: the lit crest's glows; stone: the level 60 tile; spark: its width; font: the
	-- centre text (hover only); glint / sweep: band widths; pulse: crest warm-up; breath: diamond fill opacity, low and
	-- high; tip: tooltip mini bar and rule (px), swatch, indent.
	xpf = { well = { y = 538.6, h = 13.6 }, fill = { x = 6.1, y = 538.6, f = 13.6, bw = 809.8, notch = 6 },
		crest = { x = 829.9, y = 545.96, size = 28 }, segs = 10, post = { px = 16, top = 1, bot = 2, reach = 8.57, unit = 1 / 1.8 },
		dash = 1.9, period = 6.8, diamond = 18.8, halo = 46,
		core = 10, stone = 640, spark = 3, font = TY.small, minSeg = 3, glint = 34, sweep = 46, pulse = 24,
		arc = 0.2, breath = { 0.6, 1.4 }, tip = { bar = 180, barH = 6, swatch = 9, indent = 4 } },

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
