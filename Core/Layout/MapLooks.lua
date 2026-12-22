-- Clean Quest Log: the parts over Map mode's map in layout units: the world path's arrows, the marks, the ping and Swap's
-- motion (MM4). Part of ns.Layout, after Core/Layout/MapMode.lua (L.mm); split off to keep
-- each layout file under the size lint (CO4).
local _, ns = ...

local L = ns.Layout
local TY = ns.Type
local px = ns.Px

----------------------------------------
-- The world path's arrows over the map (UI/Frame/MapPath.lua; round 44 part 4, docs/decisions/header.md)
----------------------------------------
-- A step as high as the band's fill: a `notch` in its left side and as long a point (each `cut` of the art's width), which
-- runs `past` its end; `line` on the point; `menu` its menu's arrow (`size` the art's square, `drop` under the middle,
-- its `shade`); `lit` times as bright under the pointer. `bar`: Blizzard's nav bar in its own units (times L.mm.crumb.scale
-- here): where a button's name starts, its menu's arrow from its end (its button: `hit`); the widths past the names:
-- World's (at most `homeMax`, the next one `homeX` over it), a step's. `book`: the ring's middle in the band, how far the red is hidden
-- (`r`), how far its shade reaches.
L.mm.path = { notch = px(13), cut = 13 / 48, past = px(8), line = { x = -px(7), w = px(16) }, font = TY.small, lit = 1.22,
	menu = { size = px(15), drop = px(1.5), a = 0.85, shade = px(1), shadeA = 0.6 },
	bar = { text = 20, menu = 15.5, hit = { w = 27, h = 31 }, home = 50, homeMax = 128, homeX = -15, step = 53 },
	book = { x = 19.2, y = -2.3, r = 29.55, shade = 35 } }

----------------------------------------
-- Map mode's marks (MM4): the game's quest area and our glow on Blizzard's docked map
----------------------------------------
-- `level`: our frame's level on the map canvas when the game's own quest blob pin can't be found (its level in this
-- client, probed 14 Dec: over the art and fog, under every pin). In the canvas's own units (1002 x 668, so they zoom
-- with the art): `glow`, the soft glow's square on each spawn point of the picked and hovered quests, at most `max` a
-- draw.
L.mm.marks = { level = 2007, glow = 60, max = 400 }

-- The map highlight (UI/Frame/MapLight.lua, MapLightParts.lua, MapSmall.lua; round 44 part 5, 22 Dec 2026,
-- docs/decisions/map-light.md). The darkness (Logic.ShadeGrid) is worked on a map `wide` canvas units wide: its grid's
-- `cell`, clear `inner` round a person or each of a goal's points, dark from `outer` on; `fade` in and out, `show` a
-- mark, its label or the small map in (s). Window units, whatever the zoom: `mark` the icon (its `shadow` under it, its
-- `glow`), `ring` the art's square at rest, from `from` times that, `a` its strength at rest, `secs` long. `label`: over
-- or under a mark (`off` from its middle) or a goal's points (`area` past them), `gap` clear, `side` from the map's edges;
-- `padX`, `padTop`, `padFoot`, its title's and lines' fonts and line heights, the note `note` further down.
-- A clicked place (UI/Frame/MapGo.lua; the user's picks, 22 Dec 2026), in s: lit whole for `dark`, gone over `back`; let go
-- early, over `cut`; its ping waits `seek` for Questie's icons; the map moved more than `stir` units lets go, but for the
-- game's own settling in the first `settle`. `low`: the turn-in's mark while another place is lit. `away`: the map on
-- another zone for so long is the user's own turning.
L.mm.light = { wide = 1002, fade = 0.14, show = 0.13, dark = 1, back = 2, cut = 0.22, seek = 0.5, stir = 1, settle = 0.25,
	low = 0.55, away = 0.25,
	person = { cell = 16, inner = 32, outer = 86 }, goal = { cell = 16, inner = 17, outer = 71 },
	mark = px(46), shadow = px(3), shadowA = 0.75, glow = px(84),
	ring = { size = px(109), from = 2.42, a = 0.8, secs = 0.5 },
	label = { off = px(26), area = px(22), gap = px(8), side = px(8), padX = px(16), padTop = px(11), padFoot = px(12),
		title = px(24), titleH = px(27), line = px(20), lineH = px(23), note = px(3) } }

-- The button back to the zone a click turned the map from, at the map's top (UI/Frame/MapBack.lua): `top` down, its end
-- `right` in from the map's (the game's own button stands in that corner) or `chain` clear of an open chain panel there; its
-- box `h` high, `foot` round the button, its outline `edge`, `shade` its shadow's reach; the button's height, corners, font,
-- its arrow.
L.mm.back = { top = px(10), right = px(62), chain = px(14), h = px(46), round = px(12), foot = px(5), edge = px(1.8),
	shade = px(16), shadeA = 0.6, btn = { h = px(36), round = px(9), font = px(21), pad = px(9), gap = px(6), arrow = px(20) } }

-- The small map of a place the docked map can't show: `w` wide, `padX`, `padTop`, `padFoot`; its picture `pw` x `ph`, `gap`
-- under the words, its rim `rim`; the box's own `ground`, in from its edge; `in` from the map's edge by the list, `clear`
-- of its top and foot; the fonts and line heights; its mark, ring; the darkness as above (`person`; `goal`, `light`: the glow on its points at `k` of that).
L.mm.small = { w = px(432), padX = px(12), padTop = px(10), padFoot = px(11), pw = px(408), ph = px(272), gap = px(7),
	rim = px(1.4), inset = px(12), clear = px(8), title = px(24), titleH = px(27), line = px(21), lineH = px(26),
	foot = px(6), ground = px(6), mark = px(38), glow = px(64), ring = px(77), person = { cell = 24, inner = 30, outer = 94 },
	goal = { cell = 24, inner = 14, outer = 84 }, light = { cell = 24, inner = 4, outer = 66 } }

-- The light behind a clicked link's name on the page (UI/Page/PageLamp.lua): `side` past its words, `h` high, its corners.
L.meta.lamp = { side = px(6), h = px(30), round = px(8) }

-- The ping on the map (UI/Frame/MapPing.lua; the turn-in click round, 14 Dec 2026), in pin units (a frame scaled `pin` /
-- the canvas's scale x the game's pin scale, as Blizzard's MapPinPingTemplate: its size kept at any zoom): `ring`, its
-- Expand ring (50 there; larger here: the game's read faint on a bright map). `pulses` rings (the smooth-pulse round,
-- 17 Dec 2026; docs/decisions/map.md), each grown from near the spot (scale `from`) to `to`, eased out, over `each`
-- s, faded in over `fadeIn` s and out, evenly, from `fadeAt` of the way; the next starts `next` s after one ends
-- (less than 0: they overlap). `level`, its canvas level when the game's can't be read; `wait`, a ping's wait for its map
-- (s); `every`, how often Questie's pins are looked for (s); `max`, finishers at most; `merge`, spots closer than this
-- (canvas units) ring once. `clicked`, a place clicked on the page rings so often (`apart`: `merge` for a goal's points
-- where Questie draws no icons). `soft`, a tracker click's pulse on an in-progress quest's icons (the tracker ping round, 16
-- Dec 2026): `str` its peak (0.8: the noticeable-ping round's twice as bright), `max` icons; the pick's glow full while
-- the rings play, then eased to its rest over `settle` s. `crowd`, those icons' rings where another is within a bold ring's width (the crowded-quests
-- round, 17 Dec 2026): the 16 Dec look, `ring` wide shrunk to the gap to the nearest (`small` at least), at `str`,
-- fainter the more of them (x the root of `many` / their count, at most 1).
L.mm.ping = { pin = 0.65, ring = 90, from = 0.15, to = 1.5, pulses = 3, each = 1.1, next = -0.35, fadeIn = 0.1,
	fadeAt = 0.3, level = 2019, wait = 4, every = 0.25, max = 4, merge = 12, clicked = 2, apart = 40,
	soft = { str = 0.8, max = 40, settle = 0.8 }, crowd = { ring = 64, str = 0.65, small = 0.55, many = 6 } }

-- The map-icons question over the docked map (UI/Frame/MapAsk.lua, MapAskArt.lua; the user's plan and its prototype,
-- 17 Dec 2026, docs/decisions/app.md): a dim over the map box; the title and help line (`title`, `help` fonts) `gap`
-- apart; cards `card2` (the first question's two) or `card3` (Choose again's three), `cardGap` apart, each a 1:1 crop
-- of one explored spot's map (baked shots: UI/Frame/MapAskArt.lua), rimmed `rim` (picked: `rimOn`), its name and two lines (`name`,
-- `desc`) `line` under it; the Recommended tag (`tag` font, `tagH` high, `tagPad` in, `tagUp` over the card's top);
-- the buttons (`btnW` x `btnH`, `btnFont`) `btnGap` apart. The shots: each one's part of Un'Goro's map box (`shot`,
-- units from its top left, 1.8 px a unit in Media/MapAsk*.tga), the part each mode's cards show (`view`: their top
-- left; card2 or card3 big). The ping, the map's own (L.mm.ping; MapRules' Logic.PulseLooks): on Questie's icons for the
-- quest (4289, The Apes of Un'Goro; both read in game) or the game's pin (`pin`), in % of the zone, the box (L.mmBox.map)
-- showing all of Un'Goro's canvas (`zone`, its art layer's units).
L.mm.ask = { title = 17, help = 12, gap = 10, card2 = { w = 300, h = 190 }, card3 = { w = 205, h = 135 }, cardGap = 12,
	rim = 1, rimOn = 2, name = 13, desc = 11, line = 4, tag = 10, tagH = 14, tagPad = 5, tagUp = 8,
	btnW = 130, btnH = 22, btnFont = 12, btnGap = 12,
	shot = { questie = { x = 230, y = 0, w = 300, h = 190 }, bz = { x = 230, y = 0, w = 300, h = 190 },
		both = { x = 300, y = 5, w = 205, h = 135 } },
	view = { first = { x = 230, y = 0 }, again = { x = 300, y = 5 } },
	zone = { w = 1002, h = 668 }, pin = { 67.06, 15.78 },
	icons = { { 60.4, 16.74 }, { 61.59, 18.14 }, { 62.63, 19.67 }, { 63.32, 16.82 }, { 64.87, 16.75 }, { 65.65, 14.68 },
		{ 66.22, 17.32 }, { 67.66, 16.62 }, { 67.74, 13.77 }, { 68.78, 15.15 }, { 69.05, 17.64 } } }

-- Swap's open and back (UI/Frame/SwapMotion.lua, SwapPress.lua; the user's picks, 15 Dec 2026): seconds, units, shares
-- of the time (`seam`: of progress); squeezes `row`, `page` (a pressed row's light: L.rowLight, Core/Layout/List.lua).
L.mm.swapMotion = { open = 0.2, back = 0.8, dist = 30, turnMin = 0.35, seam = 0.35, sink = 1,
	row = 0.97, page = 0.985, press = 0.09, holdFor = 600, give = 0.15, settle = 0.1 }
