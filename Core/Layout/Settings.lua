-- Clean Quest Log: the settings window's sizes (round 66, 23 Dec 2026, docs/decisions/settings.md), and two settings that move
-- the log's own boxes: the XP bar shown or not (the footer cut away) and your zone first. Part of ns.Layout
-- (Core/Layout.lua).
local _, ns = ...

local L = ns.Layout
local TY = ns.Type
local px = ns.Px

----------------------------------------
-- The settings window: over the map, exactly (L.mmBox.map and its edge)
----------------------------------------
-- Every number is a pixel of the approved picture (UI/Options/ places with K.Put, which takes them), from the window's top
-- left; fonts are in units, by role. `w` x `h` the window; `low` the same at the foot of the map, for the pages about
-- the map: its page names (`x` in, `pad` either side), its settings' titles, controls and notes. side: the page names' column;
-- head: the page's name; foot: Reset all settings, the `hint` and Done. The page starts `x` in and is `wide`; a boxed list's row is
-- `pad` in; words: how far its name stands over its middle and its note
-- under it, tighter in a row less than `low` high. slider: its track `line` thick, `knob` round, `gap` before its value box;
-- tile: a picture's edge, and the picked one's.
L.opt = {
	w = 1257, h = 839, edge = 2, shadow = 26, x = 268, wide = 961, pad = 22,
	side = { w = 236, brand = 62, x = 28, caps = { 101, 241 }, navs = { 118, 165, 258, 305, 352, 399 }, navH = 47, mark = 3,
		markIn = 10 },
	head = { x = 242, h = 62, subGap = 24, mid = 32 },
	foot = { y = 773, h = 64, btnY = 784, btnH = 44, hint = 328, reset = { 26, 236 }, done = { 1059, 172 } },
	low = { h = 200, bar = 54, x = 2, pad = 24, mid = 28, done = { 1099, 9, 144, 38 }, title = 89, y = 115, note = 178, toggle = 122,
		mark = 14, segPad = 11 },
	words = { low = 70, tight = { 11, 14 }, loose = { 15, 19 } },
	seg = { h = 44, line = 2, pad = 16 },
	toggle = { w = 54, h = 30, inset = 4 },
	slider = { h = 40, line = 7, knob = 28, ring = 3, boxH = 38, gap = 22, gapS = 18 },
	tile = { edge = 2, on = 3, name = 25, dot = 7 },
	font = { brand = 14.5, cap = 10.5, nav = 14, title = 18, sub = 11, label = 13, note = 10.5, seg = 12, value = 11.5,
		reset = 12, done = 13, words = 12, part = 13.5, tile = 11, back = 11.5, strip = 13 },
	-- Quest list, a tab each (`tabs` wide, in the head). Appearance: sections from `top`, `apart` between them, each `h` high: its
	-- name's middle `name` down and its note's, `gap` after it; pictures from `y`, their names `says` under them; its slider, `track`
	-- wide, its middle `foot` over the section's. back: each picture the whole list, `w` x `high`, `gap` apart and `group` more
	-- between whose they are (`cap`), `lift` as bright, for so small a picture, and the bare one `smooth`; heads: under its pictures two
	-- `rows`: the mark, its two choices `marks` wide and `between` apart, and the slider; zone: two switches and under them two
	-- sliders, side by side, up to `right` and from `x`; bare: the "Simple" picture: its line, `a` strong, `line` down, its name's middle
	-- `mid` down and its mark after it (an icon's, a word's `gap`), all `x` in; narrower than `wide` a short
	-- name alone, `near` in. Size and order: sizes, two boxes, a row every `row`; order: your own zone. `w` x `h`, `gap`:
	-- a picture in Edit mode's boxes; head: how far a heading's end is from its picture's middle; step: from one heading to the next
	list = { dark = 25, w = 160, h = 56, gap = 8, head = 165, step = 40, tabs = { 150, 178 }, segH = 36, top = 80, apart = 14, name = 28,
		note = { gap = 14, y = 29.5 }, says = 16, foot = 30, track = 640, value = 78, valueGap = 24,
		back = { h = 281, y = 78, w = 89, high = 117, gap = 10, group = 18, cap = 62, lift = 2.25, smooth = 1.3 },
		heads = { h = 234, y = 56, gap = 14, rows = { 162, 204 }, marks = { 72, 74, 122, 122 }, between = 12 },
		zone = { h = 137, switch = 66, y = 107, track = 176, right = 456, x = 500 },
		bare = { font = TY.body, word = TY.small, x = 14, wide = 200, near = 14, line = 13, thick = 1, a = 0.3, mid = 35, icon = 30, up = 1, gap = { 9, 11 } },
		sizes = { y = 128, w = 474.5, h = 296, x = { 268, 754.5 }, name = 32, first = 60, row = 56, track = 96, value = 62 },
		order = { cap = 440, y = 484, h = 88 } },
	-- Theme: ten corners of the window, `cols` to a line (each from `top` over it), their names' middles `name` under them; cap: the
	-- name over the three rows and its two buttons; row: its height, how wide its choices are; pic: a choice's picture, on black
	-- `shade` strong; ready: the finished step's bar after the word; button: how far in it stands; apart: how far two of its
	-- colours have to be to be two choices
	theme = { w = 173, h = 97, dx = 197, dy = 160, cols = 5, y = 92, name = 20, top = 1,
		cap = { y = 420, h = 42, btnH = 34, save = 154, reset = 216, between = 8 }, row = { h = 88, w = 664 },
		pic = { h = 40, gap = 8, shade = 0.35 }, ready = { gap = 10, w = 5, h = 20 }, button = { 5, 6 }, apart = 60 / 255 },
	-- keep: another theme picked while there are colours that aren't saved (UI/Options/ThemeKeep.lua): the question's box at x, y,
	-- the window under it `shade` darker; its title's middle, its head, its two lines' middles, then its buttons
	keep = { x = 428, y = 292, w = 640, h = 226, shade = 0.62, pad = 22, mid = 27, head = 54, line = 91, note = 122, btnH = 40, gap = 10,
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
