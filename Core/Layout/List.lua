-- Clean Quest Log: the quest list's rows in layout units: a zone's heading, a quest's row, the soft box and arrow on
-- them, the light under them. Part of ns.Layout, after Core/Layout.lua. The approved picture ("Quest log polish", round
-- 44 part 4, 22 Dec 2026): docs/decisions/list.md.
local _, ns = ...

local L = ns.Layout
local TY = ns.Type
local px = ns.Px

----------------------------------------
-- The room round the rows
----------------------------------------
-- Over the first row: its heading's map (L.headMap.over) starts at the pane's very top, flush with the header (the user, 23 Dec
-- 2026). Under the last one of a list that scrolls: 22 of the picture's pixels to the pane's foot, less the scroll area's 2 (L.ls).
L.listPad = { top = px(3), foot = px(22) - 2 }

----------------------------------------
-- A zone's heading
----------------------------------------
-- As it comes (Standard): the settings' sizes move these (ListSize.lua).
-- `h` high (its map 3 px more over it and under it: L.headMap.over). Flush with what is over it, the 2 px line shared (the user's
-- pick "1, flush", 23 Dec 2026; 8 px bare before): `above` over it after a folded one, `after` after a quest, 16 of the opened
-- zone's own ground under that quest first (L.openZone.under); `below` before its first quest, 16 again (their pick "C, +8", 23
-- Dec; 8 of each before); after your zone's block its line's room (L.here). The arrow `arrow` square
-- from `padL`, its middle over the quest icons' (round 50), the name `gap` after it, the count over the tick boxes, "You are here" at least `clear`
-- of the name. The arrow turns over `turn` s.
L.zone = { h = px(36), padL = px(33 - 19 / 2), arrow = px(19), gap = px(16.5), padR = 8.8, font = TY.body, countFont = TY.small,
	clear = px(14), turn = 0.14 }
L.zone.x = L.zone.padL + L.zone.arrow + L.zone.gap -- where a name starts

-- "Simple" (round 74, 24 Dec 2026, docs/decisions/simple-headings.md): a bare name in a row `h` high, folded or open; its first quest's row
-- `first` under the name's middle, `foot` from its last quest to the next row (these three in game pixels: ListSize.lua). The name from
-- `x`, over the quest icons' left side, `drop` under the row's middle as its capitals need; `count` after it how many quests a
-- folded one has, `after` more before a word there; the pointer's arrow, `arrow` square, `turn` after all of those. A line between
-- two zones, `lineA` strong. mark: how far after the name a dungeon's icon or its word is, `size` the icon's. pic: a dungeon's painting,
-- `w` wide at the list's right end, `come` of that to come in over, `a` strong, `lit` of its own light in the list, `hot`
-- more of that under the pointer;
-- `inner`: this much of the art across, clear of its own round corner; one that ends before the quests do goes from `fade` of its height.
L.simple = { h = 44, first = 16, foot = 6, x = px(20), drop = px(1), count = px(11), after = px(3), arrow = px(15), turn = px(8),
	line = px(1), lineA = 0.16, mark = { icon = px(9), word = px(11), size = px(30) },
	pic = { w = px(380), come = 0.75, a = 0.36, lit = 0.6, hot = 0.2, inner = 0.95, fade = 0.4, stone = 0.4 } }

----------------------------------------
-- What each zone's folded or open heading shows of its map
----------------------------------------
-- One well-known place of each, its name on the map in the middle of the heading's height, all in one column about 72% across (the
-- user, 23 Dec 2026: docs/decisions/zone-headings.md, "A named place"); never a dungeon or a raid. By the client's map ID: where the
-- slice starts, in the pixels of a map 1004 wide (under 0: the map starts that far into the heading), 430 left of the name's
-- middle and 21 over it; how bright it is drawn, so all look alike. from: the heading's share before it starts, over a
-- neighbour's name; to: the share from which one under the count is faint. Your card's and the chain's: L.headMap.at.
L.headSpots = {
	-- Eastern Kingdoms
	[1416] = { -72, 317, 0.50 }, -- Alterac Mountains: Ruins of Alterac
	[1417] = { 319, 252, 0.54 }, -- Arathi Highlands: Hammerfall
	[1418] = { -334, 282, 0.55 }, -- Badlands: Kargath
	[1419] = { 156, 348, 0.57 }, -- Blasted Lands: The Dark Portal
	[1428] = { 230, 235, 0.65, to = 0.91 }, -- Burning Steppes: Ruins of Thaurissan
	[1430] = { 175, 422, 0.61, from = 0.56 }, -- Deadwind Pass: The Vice
	[1426] = { 27, 313, 0.43 }, -- Dun Morogh: Kharanos
	[1431] = { 325, 268, 0.48, from = 0.34 }, -- Duskwood: Darkshire
	[1423] = { 91, 335, 0.57 }, -- Eastern Plaguelands: Corin's Crossing
	[1429] = { -3, 433, 0.50 }, -- Elwynn Forest: Goldshire
	[1424] = { 65, 361, 0.52 }, -- Hillsbrad Foothills: Southshore
	[1425] = { -270, 322, 0.55, to = 0.94 }, -- The Hinterlands: Aerie Peak
	[1455] = { 60, 276, 0.50 }, -- Ironforge: The Great Forge
	[1432] = { -76, 321, 0.50, to = 0.925 }, -- Loch Modan: Thelsamar
	[1433] = { -200, 289, 0.50 }, -- Redridge Mountains: Lakeshire
	[1427] = { 123, 281, 0.61 }, -- Searing Gorge: The Cauldron
	[1421] = { -3, 238, 0.53 }, -- Silverpine Forest: The Sepulcher
	[1453] = { 95, 327, 0.50 }, -- Stormwind City: Cathedral Square
	[1434] = { -158, 492, 0.57 }, -- Stranglethorn Vale: Booty Bay
	[1435] = { 27, 334, 0.57 }, -- Swamp of Sorrows: Stonard
	[1420] = { 173, 341, 0.48 }, -- Tirisfal Glades: Brill
	[1458] = { 230, 272, 0.52 }, -- Undercity: its heart
	[1422] = { 12, 444, 0.52 }, -- Western Plaguelands: Ruins of Andorhal
	[1436] = { 113, 317, 0.46, from = 0.42 }, -- Westfall: Sentinel Hill
	[1437] = { -348, 376, 0.54 }, -- Wetlands: Menethil Harbor
	-- Kalimdor
	[1440] = { -64, 326, 0.52 }, -- Ashenvale: Astranaar
	[1447] = { 158, 371, 0.51 }, -- Azshara: Bay of Storms
	[1413] = { 79, 155, 0.48, to = 0.95 }, -- The Barrens: Crossroads
	[1439] = { -45, 293, 0.51 }, -- Darkshore: Auberdine
	[1457] = { -38, 501, 0.48 }, -- Darnassus: Temple of the Moon
	[1443] = { 82, 374, 0.50 }, -- Desolace: Kodo Graveyard
	[1411] = { 119, 284, 0.57 }, -- Durotar: Razor Hill
	[1445] = { 242, 302, 0.53 }, -- Dustwallow Marsh: Theramore Isle
	[1448] = { 3, 297, 0.54 }, -- Felwood: Bloodvenom Falls
	[1444] = { -114, 303, 0.52 }, -- Feralas: Feathermoon Stronghold
	[1450] = { 48, 256, 0.53 }, -- Moonglade: Nighthaven
	[1412] = { 80, 415, 0.50 }, -- Mulgore: Bloodhoof Village
	[1454] = { 45, 313, 0.48 }, -- Orgrimmar: The Cleft of Shadow
	[1451] = { 79, 224, 0.43 }, -- Silithus: Cenarion Hold
	[1442] = { 26, 345, 0.55 }, -- Stonetalon Mountains: Sun Rock Retreat
	[1446] = { 77, 179, 0.42, from = 0.31 }, -- Tanaris: Gadgetzan
	[1438] = { 130, 389, 0.52, to = 0.83 }, -- Teldrassil: Dolanaar
	[1441] = { 24, 339, 0.55 }, -- Thousand Needles: Freewind Post
	[1456] = { 340, 173, 0.48 }, -- Thunder Bluff: The Elder Rise
	[1449] = { 91, 80, 0.57 }, -- Un'Goro Crater: Marshal's Refuge
	[1452] = { 183, 218, 0.43 }, -- Winterspring: Everlook
	-- WoW Forever's own
	[2482] = { 95, 370, 0.50 }, -- Mount Hyjal: Shrine of Aviana
	[2548] = { 37, 368, 0.54 }, -- Riverglades: Sunnyglade
	[2652] = { 63, 534, 0.54 }, -- Shen'dralas: Shen'dralas
	[2521] = { 212, 527, 0.63 }, -- Zephras Isle: Valanaar
}

----------------------------------------
-- A quest's row
----------------------------------------
-- The quest icon in its slot `ready.w` wide from `padL`; the level from `level.x`, where its zone's name starts, 16 px clear
-- of the icon in game (round 50; the user, 23 Dec 2026), `level.a` strong; the title `level.gap`
-- after it, however long it is (the user, 23 Dec 2026): `x` after the widest, "[59D]". `box`: the tick box ending the row,
-- `padR` before its end, the right text, type icons and chain before it, `box.gap` apart; `box.hit`: how far past the box
-- its clicks reach.
L.quest = { padL = px(33) - 7.2, ready = { w = 14.4 }, level = { x = L.zone.x, gap = px(9), a = 0.8 }, x = px(131), chain = 13, link = 5, padR = 4.9,
	icons = { size = 13, gap = 3 }, right = { font = TY.body },
	poi = { ring = 14, art = 1.6, glow = 3.2, glowA = 0.5 }, box = { w = px(25), gap = 4, hit = 4 } }

----------------------------------------
-- The soft box (UI/List/RowArt.lua)
----------------------------------------
-- Its art's sides in boxes (tools/make_art.py: the box is 3 / 4 of SoftBox and SoftBoxEdge, the glow reaches past it);
-- alphas: the edge at rest, under the pointer, the glow then; the light under its foot `lip` high, clear of the round
-- corners; the tick `tick` square, its shade `shade` lower.
L.softBox = { art = 4 / 3, glow = 47 / 25, edgeA = 0.38, hotA = 0.95, glowA = 0.36, lip = px(1), round = px(7),
	tick = px(22), shade = px(1), shadeA = 0.8 }

----------------------------------------
-- The light under a row, the whole band edge to edge, from the list's side to its other (K.MakeLights): how strong
----------------------------------------
-- Under the pointer (`hot`), the picked quest's (`pick`), while Swap's press holds it (`press`); `zone`: a heading's
-- white, with no map. `card`: this much of each on your zone's lighter card. `lines`: how much brighter and stronger a map's
-- two thin lines are. Round 58, the user's picks "8" and "A" (docs/decisions/list-hover.md).
L.rowLight = { hot = 0.11, pick = 0.052, press = 0.165, zone = 0.08, card = 0.78,
	lines = { dim = 1.1, a = 1.9 } }
-- It is there at once; a heading's goes over `outT` seconds, a quest's at once (RowInput.lua). A pointer that jumps up to `leap` units between two frames
-- lights the headings it jumped over too. While the wheel moves the list none comes in until it has `near` units left to go.
L.rowFade = { outT = 0.1, leap = px(240), near = 4 }

----------------------------------------
-- The list header's sort button and its panel (round 54, 23 Dec 2026: UI/List/ListSort.lua, SortPanel.lua)
----------------------------------------
-- `icon`: the button's drawing, as big as the button. `raise`: the panel's frame level over the header's. The panel is the game's own menu (its "MenuStyle1"): `inset` round its
-- rows, `row` and `line` (a divider) high, its ground `ground` past it, a round `tick.w` wide `tick.x` in and the words
-- `tick.gap` after it; `w` wide, `down` under the button, its right end `out` past the fold button's.
-- strips: the groups to drag, in `room` high, the first `top` down it, each `h` high and `step` under the last: a heading's own
-- picture `hang` further left (its arrow's room), its icon `icon` in from its end; the dots `grip.x` in; `off`: how strong and
-- how grey while the game's order is picked; `lift`: the held one's shift and the shadow round it, `over` levels up;
-- `slip`: how far the pointer moves before a pressed one is picked up.
L.sort = { icon = px(36), raise = 30, w = px(352), out = px(2), down = px(9), inset = { x = 8, top = 8, foot = 15 }, row = 20, line = 13,
	ground = { x = 10, y = 3 }, tick = { w = 18, x = -3, gap = 1 }, font = TY.body,
	strips = { over = 12, slip = px(4), room = px(196), top = px(8), step = px(47), h = px(42), hang = px(28), icon = 14,
		grip = { x = px(13), w = px(14), h = px(24), a = 0.55, hot = 0.95 }, off = { a = 0.45, grey = 0.6 },
		lift = { x = px(14), y = px(7), shade = px(20), a = 0.75 } } }

----------------------------------------
-- The scroll bars' groove, bar and thread
----------------------------------------
-- How every scroll bar looks (Core/ScrollBar.lua, ScrollThread.lua; round 92, docs/decisions/scroll-bar.md), the approved films' numbers;
-- what goes with a picture (`w`, `cap`, `over`, cells) is as tools/scroll_art.py makes it. groove: `past` the track's ends, `give`: how
-- far before and after what lies in it it begins to widen. bar: `share` of what is seen it is long, `inset` from that; `shade`: its
-- groove's on the page's paper, where it is still; `tint`: its gold's strength; `light`: the width of the glow in it, narrower by `tip` of
-- it a side in the last `edge` of its round ends, its colour `more` than the warm gold's over the gold, all of it at `quick` units a
-- second; it comes, and its middle goes to `drift` off the bar's, in `warm` s, from `wide` to `tight`, and goes out there in `cool`. The
-- groove gives way `ahead` of it, and closes (`heal` s) behind, `trail` of up to `far`.
-- thread: a stitch each `pitch`, `gap` of that under the page; `long` of them, on a short track `share` of it. Its tail drags behind, by
-- `far` stitches at the most, on a pull as a taut string's: the harder the further (`pull`), held back (`give`, under 1: it comes home at
-- speed); it is drawn out by `taut` of that (over 1 its end would go back), the further the harder, up to `most`. In the hand its front
-- goes by `sew` stitches a second or `chase` times what is left. A notch counts as passed from `slack` on, the track's end from `edge` off
-- it. Loops: `tight`, how soon after the front one is flat, rising and falling (`up`, `down`, a second), `quiver` (1: none); `tail`: how
-- high the last goes, of the first. `fresh`: how far the front's light goes.
L.scroll = {
	groove = { w = px(20), cap = px(24), past = px(8), give = px(12), dark = { shade = 1, light = { 0.405, 0.3375, 0.2175 } },
		paper = { shade = 0.63, light = { 0.45, 0.405, 0.3 } } },
	bar = { w = px(16), cap = px(34), round = px(4), inset = px(3), share = 0.5, shade = 0.42, tint = 1.136, light = px(8), edge = px(1), tip = 0.3125,
		more = 2.5, drift = 0.42, wide = 0.17, tight = 1, quick = px(330), cool = 0.28, warm = 0.07, heal = 0.13, far = px(60), trail = 0.55, ahead = px(7) },
	thread = { pitch = px(40), gap = px(7), full = px(34), long = 3, share = 0.26,
		far = 5, taut = 1, most = 2, pull = 12, give = 0.55, sew = 18, chase = 30, edge = 0.25, slack = 0.1,
		up = 11, down = 5.5, quiver = 1, tight = 1.05, tail = 0.8, fresh = 1.2,
		half = 2.3, near = 0.112, high = 21, levels = 6, states = 34, cols = 42, rows = 10, tint = 1.386, warm = 0.45,
		body = { w = px(12), h = px(48), over = px(7) }, shade = { w = px(16), h = px(64), over = px(7), a = 0.95, paper = 0.48 },
		twist = { a = 0.17, paper = 0.1, long = px(6.2), inset = px(3), slow = px(156), fast = px(300) }, hole = { on = px(2.5), off = px(1.1), more = px(1.3), paper = 0.28 } },
}

----------------------------------------
-- With a controller (UI/Pad/, round 83): clear: this much stays between what the pointer goes to and the end of what scrolls; the strip of
-- prompts under the window, at the game's own sizes (Blizzard_GamepadSharedUtility); the menu under a row, as the sort panel's.
----------------------------------------
L.pad = { clear = 26, strip = { h = 44, pad = 10, icon = 24, gap = 4, apart = 15, slash = { w = 8, h = 14 }, font = TY.body, x = 1, y = 15.5 },
	menu = { raise = 60, w = 150, words = 13, x = 25, y = 2, hot = 0.17 } }
