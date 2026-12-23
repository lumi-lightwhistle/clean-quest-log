-- Clean Quest Log: the settings window's boxes in layout units (Clean Quest Tracker's own numbers, its UI/Options.lua,
-- with a tighter side column so nine pages and the Colours page's four section links fit the log's height), and the two
-- settings that move the log's own boxes: the quest spacing (L.row.h) and the XP bar shown or not (the footer cut away).
-- Part of ns.Layout (Core/Layout.lua).
-- The approved mock: CQL-session-prompts/37-settings-window/site (set.css, data.js).
local _, ns = ...

local L = ns.Layout
local TY = ns.Type
local px = ns.Px

----------------------------------------
-- The settings window: docked `dock` right of the log (left of it when the screen has no room), as tall as the log
----------------------------------------
-- `w` wide; the side column `side` wide, the top bar `top` high, the foot `foot` high; the page `pad` in from the column
-- and `bar` more on the right for its scroll bar, `gap` under the top bar and over the foot. nav: the side column's
-- group labels (`group` high, their text `groupB` over its foot), page buttons (`h` high, `step` apart), the open
-- page's section links (`link` high, `linkX` in, the lit one's tick `tickX` in and `tick` wide, the guide `guideX`
-- in), from `y` under the top bar, `gapG` between the groups; `x` the buttons' text inset; the Show sections switch
-- `pin` high at the foot. row: Clean Quest Tracker's 44 (52 with a note), text `padX` in, `labelT` / `noteT` from the
-- top, the note `noteGap` under the label, words at most `label` wide (`toggle` on a switch row). Fonts by role.
L.opt = {
	w = 790, side = 180, top = 56, foot = 52, pad = 20, bar = 10, gap = 18, footGap = 8, dock = 6,
	brand = { y = 14, gap = 3 },
	nav = { y = 8, group = 22, groupB = 4, groupX = 18, gapG = 5, h = 25, step = 26, x = 18, accent = 2, accentIn = 5,
		link = 18, linkX = 34, linkEnd = 8, tickX = 23, tick = 3, tickIn = 4, guideX = 24, guideIn = 2, after = 4,
		pin = 40, pinX = 18, pinR = 12 },
	row = { h = 44, note = 52, padX = 14, labelT = 15, noteT = 9, noteGap = 3, label = 266, toggle = 470, edge = 2 },
	groupLabel = { h = 20, gap = 18, x = 4 },
	pill = { w = 38, h = 20, inset = 3 }, pinPill = { w = 30, h = 16, inset = 2 },
	slider = { track = 140, h = 16, line = 4, knob = 12, ring = 16, gap = 8, step = { w = 20, h = 22, arrow = 10 },
		box = { w = 46, h = 24 } },
	seg = { min = 76, h = 26, pad = 14 },
	inset = { padT = 14, padX = 18, padB = 6, label = 20, line = 8, edge = 2 },
	btn = { h = 30, min = 100, pad = 18, x = 16 },
	close = { size = 28, r = 12, stroke = 13, line = 1.5 },
	rim = { from = 80 }, glow = { w = 180, h = 70, a = 0.12 },
	thumb = { w = 3, min = 24, x = 8 },
	tip = { w = 330 }, titleNote = { gap = 12, drop = 2 },
	wheel = 44, glide = 0.2,
	-- the light over the log: its edge, the name chip (`chip` high, `chipX` padded, `chipGap` over the box)
	lit = { edge = 2, chip = 18, chipX = 7, chipGap = 2 },
	-- the Colours page (round 44, 22 Dec 2026): `cols` look tiles a row, `gapX` / `gapY` apart, each a picture (172 x 104 of
	-- its own parts, OptionsLooks.lua) `pad` in from the edge over a name line `name` high; the worn one's edge `on` wide;
	-- the empty mix's "+" `plus`. chip: a part's choices, `size` boxes `gap` apart, the colour `pad` in with an edge
	-- outside it, your own `own` further on; the dot `dot` wide under the look's; the last one `r` from the row's end
	look = { cols = 6, gapX = 7, gapY = 8, pad = 3, name = 21, on = 1.5, plus = 22, dash = 5 },
	-- the Textures page (23 Dec 2026): `panel` sizes, whole, of the panels its pictures are pieces of. plan: the picture of the
	-- log (OptionsLogPlan.lua), `h` high, the open quest's window `gap` right of the log's, the panels `k` of their size;
	-- `bar` high the title bar and the path row, `edge` the frame's, `words` the line under them; the parts' names from
	-- `gapList` after it, `row` high each; `on` the picked one's edge; its choices `under` it. tile: its pictures
	-- (OptionsTexture.lua): how many a row and how high; their pieces (`cut` the panels', from their top left; `foots` the
	-- shapes', `bits` their finishes' and shades': { from x, how wide, how far over the foot }), the shapes' `lift` times as
	-- light, a texture at least `least` percent strong; the headings' as on a list `head` wide, first the one of your zones whose
	-- map loses most as "Old paper" (`vivid`: how much, by map ID; under 16 not listed). choose: the sample box's
	panel = { list = { 331.7, 412 }, chain = { 236.1, 412 }, plate = { 331.7, 206 } },
	plan = { h = 181, k = 0.33, gap = 8, bar = 10, edge = 2, words = 16, map = 40, gapList = 14, row = 18, on = 1.5, under = 4,
		nameX = 10, nowR = 4, dim = { frame = 0.8, quest = 0.8, done = 0.35, step = 0.65, word = 0.75, head = 0.95, bed = 0.4 } },
	tile = { panel = { cols = 3, h = 64 }, foot = { cols = 4, h = 70 }, bit = { cols = 4, h = 46 }, bar = { cols = 3, h = 40 },
		heads = { cols = 3, h = 78 }, open = { cols = 3, h = 64 }, gap = 8, cut = 222, head = 255,
		vivid = { [1436] = 30, [1418] = 29, [1441] = 29, [1413] = 24, [1419] = 24, [1454] = 22, [1442] = 22, [1417] = 20,
			[1450] = 20, [1429] = 19, [1411] = 19, [1412] = 17, [1424] = 17, [1440] = 17, [1425] = 17, [1444] = 17, [1455] = 16 },
		foots = { scroll = { 48, 235.6 }, roll = { 0, 136 }, web = { 0, 136 }, leaf = { 0, 152 }, curl = { 0, 136 },
			fine = { 0, 136 }, carve = { 0, 136 }, none = { 0, 136 } },
		bits = { scroll = { 44, 130, 38 }, roll = { 0, 96 }, web = { 0, 110 }, leaf = { 0, 130 }, curl = { 0, 104 }, fine = { 0, 96 },
			carve = { 0, 96 }, none = { 0, 96 } }, lift = 1.75, least = 60 },
	choose = { h = 104, w = 300, box = 72, pad = 12, top = 10, label = 14, slot = 30, gap = 10, icon = 26, text = 6 },
	chip = { size = 24, gap = 5, pad = 3, own = 6, on = 1.5, dot = 4, dotY = 1, r = 12 },
	font = { brand = 15, version = 11, group = 10.5, nav = 14, link = 12, pin = 12, title = 19, note = 11, label = 14,
		small = 11, seg = 13, val = 12, btn = 13, inset = 12, tip = 12, chip = 11,
		look = 12 },
}

----------------------------------------
-- Quest spacing (db.listGap): a quest's row is Clean Quest Log's 18 high plus the gap (0 = today's)
----------------------------------------
L.row.base = L.row.h

function L.SetRowGap(gap)
	L.row.h = L.row.base + (tonumber(gap) or 0)
end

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
	shade = { out = px(11), drop = px(2), under = 0.82 } }, padT = px(3), padB = px(9), below = px(10 + 3),
	share = 0.5, count = px(20), lip = px(1.2), pinArt = 30 / 23,
	up = px(0.5), tag = { h = px(27), round = px(8), padL = px(7), pin = px(20.7), gap = px(6), padR = px(11), edgeA = 0.5,
		font = TY.small },
	btn = { round = px(9), pin = px(27), edgeA = 0.62, light = 0.3, glow = px(50), glowA = 0.28,
		off = { grey = 0.45, dim = 0.9 }, over = 0.06, press = 0.28 } }
