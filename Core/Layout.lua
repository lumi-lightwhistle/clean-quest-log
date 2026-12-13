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
		contentW = 380.53 },
	-- The page's button strip: Abandon / Track / Share 124 wide, 6 apart, centred, `btnB` above the strip's foot; `shade`:
	-- its top shade alpha, fading over `shadeH`.
	strip = { x = 403.535, y = 508.6, w = 424.665, h = 26.6, shade = 0.18, shadeH = 0.4, btnB = 3.6 },
	corner = { size = 20, out = 1 },
	-- A reward plate: the name frame starts `frameL` back under the icon, the name `nameL` right of it, the count
	-- `countIn` in from its corner. slice: UI-QuestItemNameFrame (128 x 64 texels) columns l..r, rows t..b, ends l..cl and
	-- cr..r; the XP and money plates stretch the middle.
	reward = { frameL = 10, nameL = 8, countIn = 3, slice = { l = 10, cl = 15, cr = 106, r = 117, t = 10, b = 53 } },
	link = { icon = 13 }, -- the chain link line's icon
	-- Read aloud button beside the title; the turn-in line
	play = { size = 14.4, top = 3, gap = 8 },
	meta = { gap = 5, icon = 10, iconGap = 4 }, -- icon: the turn-in line's map icon, iconGap before it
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
-- Drawer: the chain pane inside the wider window, its rows, the selection panel
----------------------------------------
	-- While the pane is open the window is `dx` wider; the page keeps its place, C2's seam follows it, the pane runs to
	-- sec.xr + dx. Boxes sit 2.5 left of the brief's (docs/decisions.md).
	wide = { w = 1094, dx = 258 },
	-- The pane: sec.top to sec.bot under its header: the map slot (h 0 until the map sets it) with a `rule` at its foot,
	-- the sub-header `sub` (labels `padL` / `padR` in), then the scroll area.
	wing = { x = 831.6, y = 30.7, w = 254.6, h = 504.5, zoneL = 6.67, worldR = 6.67,
		font = TY.body, world = TY.small, map = { h = 0, rule = 2.22 },
		sub = { h = 18, padL = 9, padR = 10, font = TY.body, sec = TY.small, shade = 0.28 }, wheel = 62 },
	-- A chain row: `h` high, `inset` in from each side, `y0` below the sub-header, `foot` after the last. Bead at `bead`;
	-- the title at `title.x` / `y`, leaving `room` for the XP (icon + white number `xp.r` from the right, `clear` before
	-- the title), `rest` on a done row; "NPC · Zone" at `sub`; `pick`: the picked row's gold edge. `party`: Clean Quest
	-- Tracker's party icon and count at the "NPC · Zone" line's right end, `r` from the row's right (the line is cut
	-- `clear` short). Only your step's row and the picked one have the second line (ns.ChainLine); the others are `h1`
	-- high with the party count left of the XP (`party.clear`).
	chainRow = { h = 31, h1 = 19, y0 = 3, foot = 10, inset = 4, bead = { cx = 10, cy = 9 },
		title = { x = 21, y = 3.2, font = TY.body, room = 52, rest = 6 }, xp = { r = 6, y = 3.8, font = TY.body, icon = 12, iconGap = 2.5, clear = 4 },
		sub = { x = 21, y = 17.6, font = TY.small }, pick = 1.2, party = { r = 6, icon = 11, gap = 1.5, font = TY.small, clear = 5 } },
	-- The chain's beads (the cog's "Step beads"): "flat" (default) a tick when done, "num" numbered (`small` font past 9);
	-- `halo` on yours, the rail stops past it; rail `gap` short, dashes `on` / `off` from yours on; `box`: art's square.
	chainBeads = { num = { size = 12, halo = 2.5, rail = 1.5, gap = 0, on = 3, off = 2, ahead = "dim", font = 7.5,
		small = 6.8, route = 1, art = { done = "BeadNumDone", cur = "BeadNumCurrent", ahead = "BeadNumLater" },
		box = { done = 14.4, cur = 19.2, ahead = 14.4 } }, flat = { size = 8, halo = 2.4, rail = 1.5, gap = 1.5, on = 3,
		off = 2, ahead = "ahead", route = 0.75, art = { done = "BeadDoneTick", cur = "BeadCurrentHalo",
		ahead = "BeadLater" }, box = { done = 9.6, cur = 14.4, ahead = 9.6 } } },
	-- The selection panel: on a chain `h` high (`min` at least), its foot on sec.b0, a `seam` above it; with no chain it
	-- runs up to the map and the objectives lead it (`goals`). Rows `padL` / `padR` in; `base`: per-unit drop of a smaller
	-- font to share a baseline. Each line: top `y`, advance `adv`, sizes from the type scale: `badge` (status at the
	-- right), `title` (Morpheus; `long` is cut), `sub` "who · where", `bar` (`rim`, `edge`), `chip`s (`between` apart),
	-- `rule` (`fade` of its width, a black line `under`), `gives` (XP icon `iconGap`), `item`s (`gap` apart; money and
	-- reputation right of them from `after`, first line `textY`, `lineGap`), `after` "Then turn in to ...". `foot`: to the
	-- panel's foot. `obj`: a picked step's objective (`line` apart, at most `lines`, `foot` before the rule). `motion`
	-- (UI/Drawer/TrayMotion.lua): a change glides the box over `dur` s; old words fade out over `fadeOut`, the new in over
	-- `fadeIn`.
	tray = { x = 831.6, y = 419.2, w = 254.6, h = 133, min = 120, padL = 10, padR = 10, foot = 6, seam = 3.4,
		base = 0.8, motion = { dur = 0.2, fadeOut = 0.07, fadeIn = 0.25 },
		badge = { y = 8, adv = 13, font = TY.tag, status = TY.small },
		-- A pick's close X: `size` square at the badge line's right, `gap` before the level.
		close = { size = 15, gap = 6 },
		title = { adv = 18.5, font = TY.heading, small = TY.heading, long = 28, count = TY.body }, -- small: a long one is cut,
		sub = { adv = 13.5, font = TY.small },
		-- A picked step (From | To): "Level N" at the badge line's right; two columns `gap` apart, each a `key` caps label,
		-- `keyAdv` on the name, `line` on its zone; your goal. `party`: icon and count `gap` apart, `before` left of the
		-- level, hover box `pad` wider.
		cols = { y = 1, adv = 39.5, gap = 8, key = TY.tag, keyAdv = 11, font = TY.small, line = 13 },
		goal = { y = 1, adv = 13, font = TY.small },
		party = { icon = 11, gap = 1.5, before = 6, pad = 2 },
		bar = { rim = 1, edge = 0.6 }, -- the no-chain objectives' bars (K.SetBar)
		chip = { y = 1, adv = 18, h = 14, padX = 4.5, icon = 10.5, gap = 3, font = TY.small, line = 0.7, between = 3 },
		rule = { y = 3, adv = 10, h = 1.111, under = 0.556, fade = 0.12 },
		gives = { adv = 14, font = TY.small, xp = TY.body, icon = 11.5, iconGap = 2 },
		item = { size = 30, gap = 4, split = 12, div = { w = 0.556, h = 20, a = 0.55 }, adv = 34, after = 10, textY = 9.5,
			lineGap = 4, font = TY.small, ring = 0.7, count = TY.tag, countIn = 1.5 },
		plain = { adv = 13.5, font = TY.small },
		obj = { y = 1, font = TY.small, line = 13, lines = 3, foot = 2.5 },
		after = { y = 3, adv = 13.5, font = TY.small },
		-- The chain's tabs (UI/Drawer/TrayTabs.lua, TrayLists.lua), shown with a chain and nothing picked. Strip: tabs at `y`
		-- from `x`, `gap` apart; the rule at `ruleY`, the picked part gold, `out` past each label; body from `body`, `bodyH`
		-- high, scrolled `wheel` a notch; `top` the first line, `adv` a line, `caps` labels.
		tabs = { y = 6, x = 14, out = 4, font = TY.small, gap = 11, ruleY = 21, body = 27, bodyH = 100,
			wheel = 25, top = 2, adv = 13.5, caps = TY.tag,
			-- Overview: the reward `icon` (`iconY`, `nameY`, `nameGap`, `subY` down; several: the first, its name, "+N more"
			-- `moreGap` after). `before`: caps label `labelY`, an icon per item (`gap` apart, `max`, then "+N"), "None" at
			-- `noneY`, from the `label` column. `strip`: labels at `sy`, numbers `keyAdv` under, a full-width rule `ruleUp`
			-- above, a `gutter` between boxes with a `vrule` line (`vruleY`, `vruleH`); inline icon `inl`, `inlGap` before its
			-- digits.
			over = { icon = 26, iconY = 1, nameY = 2, nameGap = 5, subY = 15.5, moreGap = 4,
				before = { y = 35, labelY = 5.5, label = 52, icon = 20, iconY = 0, gap = 4, max = 4, noneY = 4.75 },
				strip = { sy = 73, keyAdv = 11, ruleUp = 4.5, gutter = 12, vrule = 0.9, vruleY = 0.5, vruleH = 22,
					inl = 10.5, inlGap = 3, moreGap = 3 } },
			-- Route: a leg per `adv`; bead at `railX`, `railY` down (chainBeads at `route` size); a dungeon's swirl `swirl`
			-- square (the rail stops `swirlStop` short); place at `x`, "You're here" / "Done" at the right (`rightY`,
			-- `rightRoom`), "Steps a-b" `subY` down; content ends `tail` under the last leg's top.
			route = { adv = 28.5, railX = 14.5, railY = 6, swirlStop = 5.4, swirl = 10.8, swirlY = 0.6,
				x = 25, rightY = 0, rightRoom = 70, subY = 12.5, tail = 25 },
			-- Rewards: a row per step that gives items, `adv` apart: "STEP N" caps at `stepY`, "Yours" / "The end" at `subY` in
			-- a `labelW` column; icons from `x` (`gap` apart; choice + more: `split` apart with a `divH` line); a lone item's
			-- name or the group's words at `nameY`, `nameGap` right.
			rewards = { adv = 32, icon = 26, x = 58, gap = 4, split = 12, divH = 17, iconY = 0, stepY = 3, subY = 13,
				labelW = 46, nameY = 7.75, nameGap = 5 },
			-- XP & rep: the level line beside the XP number (`icon`, `iconGap`; cut `xpRoom` short); your XP bar `barY` down
			-- (`barH`, `ticks`, `tick` divider, `edge`), `xpAfter` on; the top `top` factions: name and standing (cut
			-- `nameRoom`), gain at the right (`gainRoom`), a `standH` bar at `standY`, `standAfter` on; then the rest on one
			-- line.
			gain = { xp = TY.body, icon = 11.5, iconGap = 2, xpRoom = 70, barY = 14.5, barH = 4, ticks = 15, tick = 0.6,
				edge = 0.6, xpAfter = 4, top = 3, nameRoom = 90, gainRoom = 120, standY = 13, standH = 3, standAfter = 4.5 } },
		-- No chain: "Objectives" head and "N of M done" at `y`, `adv` on; each goal with its bar (`barY`, `barH`), `row`
		-- apart (or the text, `textAdv`); a `ruleH` rule `ruleY` under the last, `card` under that.
		goals = { y = 9, head = TY.body, sec = TY.small, adv = 17.5, font = TY.small, row = 23,
			barY = 13.5, barH = 4, hitX = 4, hitY = 3,
			text = TY.small, textAdv = 16, ruleY = 3, ruleH = 0.9, card = 7 } },
	-- The zone map, in the map slot at the art's own aspect. Folded: a `strip` band zoomed `stripZoom` on where to go,
	-- centred `stripShift` / zoom left of the focus. `pin` square (`hot` when a picked objective's); pins within `group`
	-- stack under a "+N" bead `groupX` right; spawn points within `cluster` map px are one area (padded `areaPad`, at
	-- least `area` units, at most `maxPts` points a zone). An off-view pin is held `edge.e` in from the edge (`edge.m`
	-- under the chips' foot) with a `edge.size` pointer `edge.off` beyond. Fold button at `fold.r` / `fold.t` (`tStrip` on
	-- the strip). `me`: the player's arrow, redrawn every `tick` s.
	map = { aspect = 683 / 1024, strip = 44, stripZoom = 2.6, stripShift = 24, pin = 12, hot = 1.25, group = 7,
		groupX = 11, cluster = 78, areaPad = 16, area = { w = 12, h = 10 }, maxPts = 400, me = 12, tick = 0.2,
		bead = { h = 12, font = TY.tag, pad = 2.5, rim = 1 },
		edge = { m = 6, e = 16, top = 8, size = 8, off = 7.5 },
		fold = { w = 20, h = 20, glyph = 12.2, r = 4, t = 4, tStrip = 12 },
		-- zone chips along the top, 4 in, 3 apart: 9 text, 4.5 / 2.8 / 2.6 padding, a 0.556 rim
		chip = { x = 4, y = 4, gap = 3, font = TY.tag, padX = 4.5, padT = 2.8, padB = 2.6, line = 0.556, keyGap = 4 },
		-- a dungeon's label at the foot: "X is inside" 10.5, the dungeon 13, "Dungeon · entrance in Y" 10
		dgn = { padT = 16, padX = 9, padB = 8, gap = 3.5, d1 = TY.small, d2 = TY.body, d3 = TY.small },
		-- "No places known for X", 7 above the foot; "Questie has no places for this quest"
		note = { b = 7, font = TY.small, padX = 7, padT = 4, padB = 3.5, line = 0.556 },
		none = { n1 = TY.body, n2 = TY.small, gap = 5, shade = 0.62 },
		-- the folded strip's label: the left 72 %, "Zone" 12 over its line 10.5
		slab = { w = 0.72, padX = 9, padT = 8, gap = 5.5, s1 = TY.body, s2 = TY.small } },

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
