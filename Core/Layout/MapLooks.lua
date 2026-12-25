-- Clean Quest Log: the parts over Map mode's map in layout units: the world path, the marks, the light and Swap's
-- motion (MM4). Part of ns.Layout, after Core/Layout/MapMode.lua (L.mm); split off to keep
-- each layout file under the size lint (CO4).
local _, ns = ...

local L = ns.Layout
local TY = ns.Type
local px = ns.Px

----------------------------------------
-- The world path over the map, cut in the band's stone (UI/Map/MapPath.lua; rounds 44 and 71, docs/decisions/path.md)
----------------------------------------
-- A step as high as the band's fill: a `notch` in its left side and as long a point (each `cut` of the art's width), which
-- runs `past` its end; `groove` cut along the point, its `lip` clear of the light after it; `light` how strong the light in it is: the place shown (`here`), the pointer
-- on it (`hot`), on another (`on`); `menu` its menu's arrow (`size` the art's square, `a` at rest, its `shade`). `bar`: Blizzard's nav bar in its own units (times L.mm.crumb.scale
-- here): where a button's name starts, its menu's arrow from its end (its button: `hit`); the widths past the names:
-- World's (at most `homeMax`, the next one `homeX` over it), a step's. `book`: the ring's middle in the band, how far the path is hidden
-- (`r`), how far its shade reaches.
L.mm.path = { notch = px(13), cut = 13 / 48, past = px(8), lip = px(1), groove = { x = -px(8), w = px(20) }, font = TY.small,
	light = { here = 0.46, hot = 0.62, on = 0.16 }, menu = { size = px(15), a = 0.8, shade = px(1), shadeA = 0.6 },
	bar = { text = 20, menu = 15.5, hit = { w = 27, h = 31 }, home = 50, homeMax = 128, homeX = -15, step = 53 },
	book = { x = 19.2, y = -2.3, r = 29.55, shade = 35 } }

----------------------------------------
-- Map mode's marks (MM4): the game's quest area and our glow on Blizzard's docked map
----------------------------------------
-- `level`: our frame's level on the map canvas when the game's own quest blob pin can't be found (its level in this
-- client, probed 14 Dec: over the art and fog, under every pin). In the canvas's own units (1002 x 668, so they zoom
-- with the art): `glow`, the soft glow's square on each of the open quest's spawn points, at most `max`.
L.mm.marks = { level = 2007, glow = 60, max = 400 }

-- The map highlight (UI/Map/MapLight.lua, MapLightParts.lua, MapSmall.lua; round 44 part 5, 22 Dec 2026,
-- docs/decisions/map-light.md). The darkness (Logic.ShadeGrid) is worked on a map `wide` canvas units wide: its grid's
-- `cell`, clear `inner` round a person or each of a goal's points, dark from `outer` on; `fade` in and out, `show` a
-- mark, its label or the small map in (s). Window units, whatever the zoom: `mark` the icon (its `shadow` under it, its
-- `glow`), `ring` the art's square at rest, from `from` times that, `a` its strength at rest, `secs` long. `label`: over
-- or under a mark (`off` from its middle) or a goal's points (`area` past them), `gap` clear, `side` from the map's edges;
-- `padX`, `padTop`, `padFoot`, its title's and lines' fonts and line heights, the note `note` further down; round a
-- crowd's line `crowd`, else `over` short of the rings.
-- The pointer (Logic.CalmLight; the user's picks, 23 Dec 2026), in s: it rests on a line `first` before the map lights,
-- `rest` when a place is lit already; the light stays `hold` after it left; one place's light turns to the next's in `glide`.
-- A clicked place (UI/Map/MapGo.lua; the user's picks, 22 Dec 2026), in s: lit whole for `dark`, gone over `back`; let go
-- early, over `cut`; `wait` for its map at most; the map moved more than `stir` units lets go, but for the game's own
-- settling in the first `settle`. `low`: the turn-in's mark while another place is lit. `away`: the map on another zone
-- for so long is the user's own turning.
-- `around`: the rings round a goal's places (Logic.LitRings, Logic.RingGrid, UI/Map/MapRings.lua; the user's picks, 23 Dec
-- 2026): places nearer than `near` are one, its ring `pad` clear of them, `least` at least; more than `many` rings, or one
-- wider than `big`: one line round the crowd, `line` out from every point; the game's own pin's ring `pin`. They close in
-- from `travel` further out. The art's line is `mid` of its width in, its light `soft` either side; the grid's `cell`, a
-- crowd's (`crowd`), smoothed `smooth` times over.
L.mm.light = { wide = 1002, fade = 0.14, show = 0.13, first = 0.15, rest = 0.1, hold = 0.22, glide = 0.26, dark = 1,
	back = 1, cut = 0.22, wait = 4, stir = 1, settle = 0.25, low = 0.55, away = 0.25,
	person = { cell = 16, inner = 32, outer = 86 }, goal = { cell = 16, inner = 17, outer = 71 },
	mark = px(46), shadow = px(3), shadowA = 0.75, glow = px(84),
	ring = { size = px(109), from = 2.42, a = 0.8, secs = 0.5 },
	around = { near = px(62), pad = px(24), least = px(30), many = 4, big = px(110), line = px(46), pin = px(34),
		travel = px(57), mid = 17 / 128, soft = px(14), cell = px(8), crowd = px(10), smooth = 4 },
	label = { off = px(26), area = px(22), crowd = px(24), over = px(6), gap = px(8), side = px(8), padX = px(16), padTop = px(11), padFoot = px(12),
		title = px(24), titleH = px(27), line = px(20), lineH = px(23), note = px(3) } }

-- The button back to the zone a click turned the map from, at the map's top (UI/Map/MapBack.lua): `top` down, its end
-- `right` in from the map's (the game's own button stands in that corner) or `chain` clear of an open chain panel there; its
-- box `h` high, `foot` round the button, its outline `edge`, `shade` its shadow's reach; the button's height, corners, font,
-- its arrow.
L.mm.back = { top = px(10), right = px(62), chain = px(14), h = px(46), round = px(12), foot = px(5), edge = px(1.8),
	shade = px(16), shadeA = 0.6, btn = { h = px(36), round = px(9), font = px(21), pad = px(9), gap = px(6), arrow = px(20) } }

-- The small map of a place the docked map can't show, `w` wide (the user's pick "Edge to edge", 23 Dec 2026): its words `padX`
-- in, its picture `pw` x `ph` from one side of the box's frame (`edge`) to the other, its rim `rim` over and under it. Down to
-- the middle of the capitals: `mid` the name's (`title`), `under` more the next line's (`line`), `step` each one after; `pic`
-- from the last one's to the picture, as much from that to the foot's words', `foot` from theirs to the end: 14 px clear of
-- the frame, over and under the picture and at the end. `level`: a smaller word beside the name stands on its line.
-- The box's own `ground`, in from its edge; `inset` from the map's edge by the list, `clear` of its top and foot; its mark,
-- ring; the darkness as above (`person`, `goal`); a goal's rings `least` at least, its crowd's line `crowd` out.
L.mm.small = { w = px(432), padX = px(19), edge = px(5), pw = px(422), ph = px(281), rim = px(1.4), title = px(24), line = px(21),
	mid = px(28.5), under = px(27), step = px(26), pic = px(21.5), foot = px(27.5), level = px(1), gap = px(16),
	inset = px(12), clear = px(8), ground = px(6), mark = px(38), glow = px(64), ring = px(77),
	person = { cell = 24, inner = 30, outer = 94 }, goal = { cell = 24, inner = 14, outer = 84 }, least = px(17), crowd = px(23) }

-- The light behind a clicked link's name on the page (UI/Page/PageLamp.lua): `side` past its words, `h` high, its corners.
L.meta.lamp = { side = px(6), h = px(30), round = px(8) }

-- The map-icons question over the docked map (UI/Map/MapAsk.lua, MapAskArt.lua; the user's plan and its prototype,
-- 17 Dec 2026, docs/decisions/app.md): a dim over the map box; the title and help line (`title`, `help` fonts) `gap`
-- apart; cards `card` big, `cardGap` apart, each a 1:1 crop of one explored spot's map (baked shots:
-- UI/Map/MapAskArt.lua), rimmed `rim` (picked: `rimOn`), its name and two lines (`name`,
-- `desc`) `line` under it; the Recommended tag (`tag` font, `tagH` high, `tagPad` in, `tagUp` over the card's top);
-- the buttons (`btnW` x `btnH`, `btnFont`) `btnGap` apart. The shots: the part of Un'Goro's map box they show from `shot`,
-- units from its top left, a card big, 1.8 px a unit in Media/MapAsk*, whose last rows are over
-- (`used`: tools/make_art.py, `even`). The ring, the map's own (L.mm.light.around): round Questie's icons for the quest (4289, The Apes
-- of Un'Goro; both read in game) or the game's pin (`pin`), in % of the zone, the box (L.mmBox.map) showing all of
-- Un'Goro's canvas (`zone`, its art layer's units); it rests until `stay` s, gone over the last `gone` of them.
L.mm.ask = { title = 17, help = 12, gap = 10, card = { w = 300, h = 190 }, cardGap = 12,
	rim = 1, rimOn = 2, name = 13, desc = 11, line = 4, tag = 10, tagH = 14, tagPad = 5, tagUp = 8,
	btnW = 130, btnH = 22, btnFont = 12, btnGap = 12,
	shot = { x = 230, y = 0, used = 342 / 344 },
	zone = { w = 1002, h = 668 }, pin = { 67.06, 15.78 }, ring = { stay = 2.4, gone = 0.6 },
	icons = { { 60.4, 16.74 }, { 61.59, 18.14 }, { 62.63, 19.67 }, { 63.32, 16.82 }, { 64.87, 16.75 }, { 65.65, 14.68 },
		{ 66.22, 17.32 }, { 67.66, 16.62 }, { 67.74, 13.77 }, { 68.78, 15.15 }, { 69.05, 17.64 } } }

-- Swap's open and back (UI/Frame/SwapMotion.lua, SwapPress.lua; the user's picks, 15 and 24 Dec 2026): seconds, units; squeezes
-- `row`, `page` (a pressed row's light: L.rowLight, Core/Layout/List.lua). `fade`: back, a share of its open; `seam`, of its way.
-- One glide (`slide`; UI/Frame/SwapGlide.lua): `kick`, the speed it starts at (1: an even pace); a turn
-- takes `turn` of the time at least; `first`, the most the click's own work moves it; the rest shares of the way: the rows'
-- writing `gone`, the page's coming `from`, `over`, the chain's panel alike. `lift`: the list this many levels over the page
-- meanwhile (over its wash, under the window's border).
L.mm.swapMotion = { dist = 30, turn = 0.55, first = 0.012, lift = 10, chain = { from = 0.25, over = 0.6 },
	fade = { open = 0.2, back = 0.8, turnMin = 0.35, seam = 0.35 },
	slide = { open = 0.22, back = 0.19, kick = 2.4, gone = 0.5, from = 0.3, over = 0.45 },
	sink = 1, row = 0.97, page = 0.985, press = 0.09, holdFor = 600, give = 0.15, settle = 0.1 }
