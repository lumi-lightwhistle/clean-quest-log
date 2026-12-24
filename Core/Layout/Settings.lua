-- Clean Quest Log: the settings window's sizes (24 Dec 2026, docs/decisions/settings.md), and two settings that move
-- the log's own boxes: the XP bar shown or not (the footer cut away) and your zone first. Part of ns.Layout
-- (Core/Layout.lua).
local _, ns = ...

local L = ns.Layout
local TY = ns.Type
local px = ns.Px

----------------------------------------
-- The settings window: over the map, exactly (L.mmBox.map and its edge)
----------------------------------------
-- Every number is a pixel of the approved pictures (24 Dec 2026; UI/Options/ places with K.Put, which takes them), from the window's
-- top left; fonts are in units, by role. `w` x `h` the window at its tallest: the pages about the map and the chain (`chain`, `map`,
-- `steps`: how high) leave those in sight over it. A page starts `x` in, right under the bar, and is `wide`. bar: the pages' names,
-- `pad` either side, the one on show with a mark `line` thick under it, `mark` in from its sides; Undo and Done, each { x, w }. foot:
-- what the page says of itself and Reset all settings, their middle `mid` down it. A setting (`set`): a row `h` high, its name `name`
-- over its middle and its note `say` under it, a `line` at its foot, lit `out` past it to the window's edges; two side by side: each
-- `cell` wide, the second at `column`, lit `cellOut` past. Its control ends where it does: a choice `seg` high, a slider `track` long
-- (`cellTrack`), `gap` (`cellGap`) before its `value`. head: a group's name, its note `gap` after it and `down` lower. parts: a page's
-- parts by name, their middle and the line under the one on show, `gap` apart, the note at the far right; rows: where a page's own rows
-- start. tile: a picture's edge, and the picked one's; the dot after a changed theme's name.
L.opt = {
	w = 1257, h = 839, edge = 2, shadow = 26, x = 36, wide = 1185, chain = 352, map = 276, steps = 352,
	bar = { h = 56, pad = 24, mark = 14, line = 3, y = 9, btnH = 38, done = { 1089, 144 }, undo = { 987, 92 } },
	foot = { h = 56, mid = 27, btnH = 36, reset = { 1031, 200 } },
	set = { h = 76, name = 13, say = 14, line = 1, out = 34, cell = 572, column = 613, cellOut = 16, seg = 40, track = 340, gap = 24,
		cellTrack = 196, cellGap = 22, value = 74 },
	head = { gap = 16, down = 1 },
	parts = { y = 36, h = 44, line = 56, thick = 2, gap = 40, note = 38 },
	rows = 8, first = { head = 38, rows = 62, apart = 48, after = 24 }, -- General and Quest page: their groups, one under the other
	seg = { h = 44, line = 2, pad = 16 },
	toggle = { w = 54, h = 30, inset = 4 },
	slider = { h = 40, line = 7, knob = 28, ring = 3, boxH = 38, gapS = 18 },
	tile = { edge = 2, on = 3, dot = 7, gap = 9 },
	font = { brand = 14.5, label = 13, note = 10.5, seg = 12, value = 11.5, done = 13, back = 11.5, strip = 13, name = 13.5, say = 11.5,
		head = 15, part = 16, tile = 12.5, small = 11 },
	-- Quest list. dark: how light the little pictures of it are, whatever the list wears; for Edit mode's boxes a picture is `w` x `h`,
	-- `gap` apart, a background's back.w x back.high; lift: how much brighter one so small is, and the bare one (`smooth`); head: how
	-- far a heading's end is from its picture's middle; step: from one heading to the next. bare: the "Simple" one there: its line, `a`
	-- strong, `line` down, its name's middle `mid` down, both `x` in. The page's: backs, five backgrounds; heads: the four headings,
	-- each two of them; marks: the four; dy: from one line of them to the next; cut: how much of the list's left and top a picture
	-- leaves out, a heading with a band and a "Simple" one; sizes: three lists; says: a picture's name under it
	list = { dark = 25, w = 160, h = 56, gap = 8, head = 165, step = 40, back = { w = 89, high = 117, lift = 2.25, smooth = 1.3 },
		bare = { font = TY.body, x = 14, line = 13, thick = 1, a = 0.3, mid = 35 },
		backs = { y = 88, w = 221, h = 236, gap = 20, says = 22, rows = 374, line = 464, head = 500, open = 524 },
		heads = { y = 90, w = 582, h = 80, gap = 21, dy = 136, says = 21, row = 364, line = 454, head = 494, top = true },
		marks = { y = 522, w = 582, h = 42, gap = 21, dy = 94, says = 19 }, cut = { band = { 12, 0 }, simple = { 5, 4 } },
		sizes = { y = 88, w = 381, h = 209, gap = 21, says = 22, line = 345, head = 377, rows = 395 } },
	-- Theme: ten corners of the window, `cols` to a line (each from `top` over it), then the buttons; how far in one stands (`inset`,
	-- its height `btnH`)
	theme = { y = 92, w = 221, h = 128, gap = 20, dy = 190, cols = 5, says = 21, top = 1, line = 486, head = 528,
		btns = { y = 560, h = 48, gap = 10, inset = 10, btnH = 36 }, save = { 813, 19, 164, 38 }, reset = { 989, 19, 196, 38 }, shade = 0.35 },
	-- A quest's and a step's colours (UI/Options/Swatches.lua): the theme's own, a thin line `line` in, `first` more before the ten, "More..."
	-- `more` after them; edge: how strong a swatch's is; the ring `on` wide, `out` past it; dot: the theme's own's, its rim and it
	swatch = { size = 40, gap = 10, first = 12, more = 4, line = 6, edge = 0.18, on = 2, out = 5, dot = { 11, 8 }, font = 11.5 },
	-- Quest names: looks, the four samples: a `line` each, `pad` over and under them, `x` in; `name` and `note` under one; then the row
	-- of its button. kinds: the kinds `w` wide, the line after them `rule` on; `x` and `right`: where the picked one's colours start and
	-- how wide they are: the example `big`, how `many`, then two `blocks`, `apart`, each a `head` and its swatches
	looks = { head = 104, y = 132, gap = 20, line = 36, pad = 12, x = 18, name = 24, note = 47, rule = 456, row = 464, btn = { 200, 40 } },
	kinds = { back = { 84, 170, 38 }, after = 24, title = 103, y = 142, w = 440, rule = 14, bar = 3, wash = 0.6, font = 14, up = 13, down = 14,
		clear = 8, x = 496, right = 689, big = 20, bigY = 26, many = 58, blocks = 104, apart = 146, head = 34, swatch = 64 },
	-- Chain steps: three tiles, each a piece of the bar, its name and what it is; the swatches' row, "More..." as wide as leaves its words room
	stairs = { y = 80, h = 68, gap = 20, bar = { 21, 14, 6, 40 }, rim = 0.7, x = 44, name = 23, note = 47, row = 170, more = 201 },
	-- keep: another theme picked while there are colours that aren't saved (UI/Options/ThemeKeep.lua): the question's box at x, y,
	-- the window under it `shade` darker; its title's middle, its head, its two lines' middles, then its buttons
	keep = { x = 308, y = 292, w = 640, h = 226, shade = 0.62, pad = 22, mid = 27, head = 54, line = 91, note = 122, btnH = 40, gap = 10,
		save = 194, drop = 256, stay = 110 },
	-- While one of them is pointed at that the list wouldn't show: how much of the list's foot has to be clear
	peek = 240,
}

----------------------------------------
-- The XP bar off (db.xpShow false): the footer's section goes and the window closes up under the panes
----------------------------------------
-- After L.SetMapLayout: the lip (sec.b0) and the bar's channel (sec.foot) come up to the panes' foot (sec.bot); the
-- window, its stone and the template's bottom art come up as far. The panes, the map and the strip stay where they are.
-- Returns the units cut (0 with the bar shown). L.SetHeight puts it all back.
function L.CutFooter(cut)
	local S = L.sec
	local d = S.b0 - S.bot
	if not cut or d <= 0 then
		return 0
	end
	L.win.h, L.fbg.h, L.bot.y = L.win.h - d, L.fbg.h - d, L.bot.y - d
	S.foot, S.b0 = S.bot, S.bot
	return d
end

----------------------------------------
-- Your zone first: its card, the tag, the header's button (round 47, UI/List/HereArt.lua, ListHere.lua)
----------------------------------------
-- The approved pictures' pixels ("Your zone, pinned", 22 Dec 2026; round 53's "5b", 23 Dec). The card: `pad` clear of the
-- list's top and sides (and the next zone's map of it, and the scroll bar's ends: K.Track), `round` its corners; its stone `lit` as bright at its top and its foot (1: the Collections window's);
-- shade: the shadow it casts, `out` past it all round and `drop` down, `under` strong right under it (as the art's inner side
-- is); rim: the thin light round its edge, how strong at its top and its foot. In it `padT`
-- over the first heading and under a folded last one, as far as its map reaches past it (L.headMap.over): the map fills
-- the card to its edge there (the user, 23 Dec 2026); `padB` under the last quest; `below` it before the next zone: `pad` and
-- that map's reach (the user, 23 Dec: "equal spacing"; `shade` ends there, so that map's line stays crisp). Held only
-- while it takes at most `share` of the list's height. "You are here": the `tag`, `count` before its heading's count, its words the
-- count's size and level with it. `up`: a heading's middle in the card over its row's own, the card's light over it being 1 px
-- and the line under it 2 (the user, 23 Dec: "center vertically aligned"): the tag is an odd number of pixels high for it. The
-- `pin`'s art is `pinArt` its gold. The header's buttons (`btn`): head.ctl squares; `over`, `press`: the pointer's light, a press's dark.
L.here = { card = { pad = px(10), round = px(9), lit = { 0.62, 0.86 }, rim = { 0.17, 0.12 },
	shade = { out = px(11), drop = px(2), under = 0.82 } }, padT = px(3), padB = px(9 + 8), below = px(10 + 3),
	share = 0.5, count = px(20), lip = px(1.2), pinArt = 30 / 23,
	up = px(0.5), tag = { h = px(27), round = px(8), padL = px(7), pin = px(20.7), gap = px(6), padR = px(11), edgeA = 0.5,
		font = TY.small },
	btn = { round = px(9), pin = px(27), edgeA = 0.62, light = 0.3, glow = px(50), glowA = 0.28,
		off = { grey = 0.45, dim = 0.9 }, over = 0.06, press = 0.28 } }

----------------------------------------
-- The title bar's red squares (round 76, UI/Header/HeadBox.lua)
----------------------------------------
-- `art`: the red square and 2 px of its shadow, as wide as Blizzard's light under the pointer (`hotA`). Pressed: the icon `press`
-- right and down, `dim` as bright, `dark` over a look's own button. In use: the `glow` round it, the `warm` light on it (`warmOwn`:
-- on a look's own button), its gold `rim`, and what is added to that (`add`: a share of the gold's green and blue, how strong).
L.redSquare = { art = px(34), hotA = 0.55, press = px(2), dim = 0.72, dark = px(28), glow = px(50), glowA = 0.4,
	warm = px(29), warmA = 0.3, warmOwn = 0.16, rim = px(31), add = { g = 0.6, b = 0.85, a = 0.85, soft = 0.35 } }
