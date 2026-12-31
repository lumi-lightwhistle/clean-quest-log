-- Clean Quest Log: the settings' sizes (25 Dec 2026, docs/decisions/settings.md), and two settings that move
-- the log's own boxes: the XP bar shown or not (the footer cut away) and your zone first. Part of ns.Layout
-- (Core/Layout.lua).
local _, ns = ...

local L = ns.Layout
local TY = ns.Type
local px = ns.Px

----------------------------------------
-- The settings: over the map, beside the quest chain's column (round 82, 25 Dec 2026)
----------------------------------------
-- Every number is a pixel of the approved pictures (UI/Options/ places with K.Put, which takes them), from the settings' top left; fonts are
-- in units, by what they are for: 1.8 of the pictures' pixels each. `w` x `h`: all of it, beside the chain's column (`edge`: the line
-- on that side, `shadow` past it); ink: how far under a line's middle its capitals' is, a share of their size;
-- cut: where down it its ground is the middle one of its three colours. nav: the menu, `w` wide, from `y`: a group's name `head` high and `gap` under it, `apart` from the last
-- page over it, a page `row` high, words `x` in, the one on show with a `bar` (from, wide). page: where a page starts and how wide it is. title: a
-- page's name `h` high, `gap` to what it is, `line` a line of that (as much as `more` wider than the page), `under` it all. foot: `h` high, its words from `x`, `gap` apart, Done
-- `done`, `r` in from the right; asking: each button `ask` high, its words `pad` in, `between` them.
L.opt = {
	w = 830, h = 838, cut = 0.3, ink = 0.05, edge = 2, shadow = 36,
	nav = { w = 216, y = 22, head = 22, gap = 5, apart = 22, row = 41, x = 24, bar = { 2, 3 } },
	page = { x = 248, y = 30, w = 547 },
	title = { h = 38, gap = 7, line = 27, under = 28, more = 30 },
	foot = { h = 68, x = 32, r = 35, gap = 32, done = { 150, 40 }, ask = { h = 40, pad = 16, between = 12, after = 18, r = 5 } },
	-- A setting: its name `name` high, its note's lines `say`, `gap` between; a row is `least` high at the least and `under` over the next; the
	-- note as wide as `note`; one with its control under it `below` that and `after` over the next. Lit it reaches `out` { left, right,
	-- up and down } past itself.
	set = { name = 28, say = 24, gap = 3, least = 54, under = 26, note = 238, below = 13, after = 30, out = { 32, 33, 12 } },
	seg = { h = 44, r = 5, pad = 12, line = 1 },
	toggle = { w = 58, h = 32, r = 7, edge = 2, knob = 20, inset = 6, on = 32, kr = 4 },
	slider = { w = 200, h = 40, line = 6, knob = 26, ring = 3, tick = { 2, 18 }, value = 70, shade = 2 },
	-- A picture to pick: its line, the picked one's; its name `says` under it, a line of it `line` high.
	tile = { edge = 1, on = 3, says = 9, line = 24, dim = 0.38 },
	theme = { w = 265, h = 52, gap = { 17, 22 }, name = { 15, 28 }, btn = { 181, 10, 70, 35 }, from = 1276 },
	-- A line of colours: `h` high (a theme's `tall`), what it is from `x` (a theme's `wide`); its chip; open: `foot` under it, a row of colours
	-- `row` high and `over` from the last, its name `label` wide, the chips `gap` apart, the picked one's ring `ring` wide, `out` past it. head: from the name over the lines to the first.
	colour = { h = 47, tall = 54, x = 205, wide = 248, chip = 30, r = 5, foot = 14, over = 13, label = 88, gap = 11, ring = 2, out = 3, head = 12 },
	-- Quest names: five little lists, `w` wide, `h` high, `gap` apart, their lines `line` high from `y`, `x` in.
	names = { w = 101.4, h = 117, gap = 10, x = 9, y = 9, line = 25, says = 24, under = 20 },
	-- Background: pictures `w` x `h` in lines of three; of the whole list, as wide, what lies `up` over it is cut (`sign`: an emblem's);
	-- where one goes: its three words, `dot` before each. bars: the four, their names from `x`. marks: a dungeon's: a choice's name `label` wide, `over` it. sizes: the three, the list's first `from` left out.
	list = { w = 171, h = 100, gap = 17, dy = 145, says = 7, under = 24, up = 58, sign = 33, dark = 25, lift = 2.25, smooth = 1.3,
		where = { x = 6, name = 24, line = 34, dot = 15, gap = 12, words = 27 },
		bars = { h = 42, gap = 10, under = 26, x = 58 }, marks = { label = 150, over = 10 }, sizes = { h = 160, from = 12, under = 26, head = 12 } },
	-- Names to pick from over a group of rows (List size): `h` high, `under` them; a thinner row there.
	tabs = { h = 44, under = 22 }, thin = { least = 44, under = 10, font = 12.2 },
	-- A thin line with a small name under it: `over` it, `down` to the name, `under` that.
	group = { over = 0, down = 20, name = 28, under = 14 },
	-- What a page needs and hasn't got: its bar, words `x` in, a line of them, `up` nearer the title, `under` it; how faint the rest is.
	needs = { bar = 3, x = 17, line = 26, pad = 2, up = 6, under = 26, dim = 0.55 },
	medal = { 10, 4 }, -- the light round the reputation while its switch is pointed at: past it to the sides, over and under it (units)
	-- Example quests or My quests, over the foot of the chain's column: `y` down the map, its middle the column's.
	show = { y = 758, h = 58, r = 6, x = 18, gap = 16, seg = 42, pad = 14, end_ = 7 },
	font = { title = 18.3, sub = 11.1, group = 10, nav = 12.2, name = 13.3, say = 10.6, seg = 11.7, value = 12.2, tile = 11.1, small = 9.4, line = 12.2,
		more = 11.1, foot = 11.7, done = 12.2, sample = 10, head = 13.3, theme = 12.2 },
}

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
-- right and down, `dim` as bright, `dark` over a look's own button. In use (`lit`, 31 Dec 2026): its ring and its icon
-- shine, the red stays red. The ring's art `w` wide; the icon's halo `over` the icon's size. How strong each is: the ring's `glow`, the
-- `ring` (so `pale`: a share of the way from the gold to `white`), the `halo`, the icon's own light (`icon`: its colour, `iconA`);
-- `deep`: the glow's and the halo's share of the gold's green.
L.redSquare = { art = px(34), hotA = 0.55, press = px(2), dim = 0.72, dark = px(28), lit = { w = px(46), over = 2, glow = 0.74,
	ring = 0.78, pale = 0.27, white = { 1, 1, 0.8 }, halo = 0.58, icon = { 1, 1, 0.75 }, iconA = 0.43, deep = { 0.86, 0.82 } } }
