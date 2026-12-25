-- Clean Quest Log: sizes of the window's textures (docs/decisions/panel-texture.md), 1.8 px a unit. Part of ns.Layout.
-- Rules: Core/TextureRules.lua; drawing: UI/Frame/SurfaceArt.lua, BarArt.lua, UI/List/HeadMap.lua.
local _, ns = ...

local L = ns.Layout
local px = ns.Px

----------------------------------------
-- The panels' textures and the bars'
----------------------------------------
-- A panel wider than `narrow` is drawn as the list is.
-- tile: a stone that repeats every `size`, its picture's `mean` light, its own colour `rgb` in the game, where a panel's or a
--   bar's top left lies in it (`at`), how bright it is there (`lit`, else as it is).
-- shade: the Collections window's soft shadow round a panel's inside, `h` in from its top and foot (the plate's `plateH`).
L.tex = { narrow = 300,
	tile = { size = px(461),
		coll = { file = "TileCollections", mean = 0.7438, rgb = { 46.4 / 255, 39.5 / 255, 29 / 255 } },
		sand = { file = "TileSandstone", mean = 0.576, rgb = { 32.2 / 255, 32.6 / 255, 30.4 / 255 } },
		at = { list = { 0, 0 }, chain = { px(120), px(60) }, plate = { px(60), px(200) }, title = { 0, px(96) },
			path = { px(200), px(210) } },
		lit = { chain = 0.78 } },
	shade = { h = px(200), plateH = px(50) },
	-- the title bar, `cap` to `x` over the corner's own art, cut round the book by a mask on `ring`; the path's row: its shade
	title = { x = px(152), y = px(12.5), right = px(11), h = px(30), top = { h = px(6), a = 0.45 }, foot = { h = px(5), a = 0.3 },
		cap = px(84), ring = { px(80), px(3.5), px(96), px(48) } },
	path = { top = { h = px(6), a = 0.42 } } }

----------------------------------------
-- A heading's slice of its zone's map
----------------------------------------
-- The map `w` wide, its slice `over` past the heading's top and foot, as bright as its row of `at` says (one with none:
-- `dim`; your zone's `mineDim`), `hot` times that under the pointer. paper: with "Old map" picked, `grey` of its colour
-- gone and the rest in `tone`. It comes in by `shares` { share of the heading's width, strength } (the client lays a map
-- twice, so it looks 1 - (1 - strength) ^ 2): from the left end, faint under the name (round 55, the user's "13"); your
-- zone's by `mine`. `dark`: the shade at its right end, under the count: { from the end, how strong }, then to nothing
-- (your zone's, `mineDark`, under "You are here" too). line: thin lines over and under it, `a` strong, from `from` to
-- `to` (`low` of that at `from`; your zone's, `mineLine`: under it alone, across the card).
-- short, shortLine: the sort panel's groups, too narrow for that: from clear, after the name.
-- corner: a square round a corner of your card (its 9 px, Media/CardCorner*), cut out of the map there.
-- Your zone's (round 53, the user's pick "5b", 23 Dec 2026): a map lighter than `calm` (of 255, where your card shows it) is
-- dimmed to that; `light`: one not listed below. Down the card, behind its quests, it is `drawn` in the card's own brown, `a`
-- strong, `lit` bright, fading: to `down` under a heading at most, never the map's `torn` foot, as if to `hold` where the card
-- ends sooner; none in less than `least`; `lift` the sublevels it lies over a heading's.
-- bright: every heading's in the list over its own `dim` (the user, 23 Dec 2026: "30% brighter").
-- at: L.headMap.at, below; `mineUp` higher in your card, so what it was picked for lies just under "You are here".
L.headMap = { w = px(1004), over = px(3), dim = 0.52, bright = 1.3, hot = 1.35, mineDim = 0.72, calm = 69, light = 115,
	shares = { { 0, 0.041 }, { 0.45, 0.329 }, { 0.85, 1 } }, clear = 0.17, late = { from = 0.59, clear = 0.07 }, past = { over = 0.1, low = 0.3 }, short = { { 0.3, 0 }, { 0.46, 0.257 }, { 0.66, 1 } },
	paper = { grey = 0.8, tone = { 1.12, 1, 0.76 } },
	mine = { { 0.22, 0 }, { 0.365, 0.257 }, { 0.66, 1 } }, dark = { { 0, 0.72 }, { px(96), 0 } },
	mineDark = { { 0, 0.32 }, { px(170), 0.32 }, { px(210), 0.176 }, { px(290), 0 } },
	drawn = { a = 0.42, lit = 0.62 }, down = px(300), hold = px(260), torn = 24, least = px(24), lift = 11,
	line = { h = px(1.8), a = 0.28, from = 0, low = 0.15, to = 0.7 }, shortLine = { a = 0.28, from = 0.24, low = 0, to = 0.62 },
	mineLine = { a = 0.5, from = 0.001, low = 0, to = 0.35 },
	corner = px(10), px = 1004, mineUp = 45 }
-- "Carved stone" (round 70): a heading's ground, solid (Logic.CarvedGround), in lightness of 100 over the list's own (`least`
-- 11), folded and open, at its left up to `from` and at its right from `to` on. `plain`: a zone's (your card's `mine` less), `most` at
-- most: this `stone` in every theme, `keep` of the theme's own colour in it. `own`: a dungeon's, a raid's or a battleground's, in its
-- kind's colour (L.headPlace.tint, `soft` of it greyed), `top` at most; `near`: where that is nearer the list's colour than `from`, up to
-- `up` lighter, all of it at `to`. On it the stone's `marks` (Media/HeadStone: `rows` of them, each zone's from its own place up to `over`
-- along) and a soft `shade` round the inside; `line`: over and under, C.zoneRule or L.headPlace.line; at its foot a groove, `dark` px strong
-- and one of light. count: how bright, of the name. At Strength 90.
L.headCarve = { groove = px(2), dark = 0.7, lip = px(1), light = 0.2, least = 11, plain = { { 17, 25 }, { 21, 31 } }, most = 44, mine = 4,
	stone = { 0.353, 0.314, 0.251 }, keep = 0.35, own = { { -2, 9 }, { 0, 13 } }, top = { { 32, 34 }, { 30, 32 } }, from = 0.12, to = 0.9,
	soft = 0.3, near = { from = 22, to = 12, on = 1.5, at = 7, up = 6 }, line = { a = { 0.42, 0.6 }, low = 0.45, to = 0.7 },
	marks = { w = px(1024), h = px(256), over = px(400), rows = 6, row = px(42), a = 0.95 }, shade = 0.35, count = { 0.94, 1 } }
-- Where each map's slice starts on your zone's card and in the quest chain (the list's own: L.headSpots, List.lua), by the
-- client's map ID, in the page's pixels of a map 1004 wide: every zone's picked by eye for what a player knows it by, 60 to 85%
-- across (round 51, 23 Dec 2026). One not here: its middle. The third: how light the map is where your card shows it
-- (its mean, of 255; measured on the explored maps, round 53). The fourth: how bright it is drawn in the sort
-- panel, the settings (the list, the chain: L.headSpots; round 55, docs/decisions/zone-headings.md, "One light": working out a new one).
L.headMap.at = {
	-- Eastern Kingdoms
	[1416] = { 0, 326, 123, 0.46 }, -- Alterac Mountains: Ruins of Alterac, in snow
	[1417] = { 340, 215, 116, 0.55 }, -- Arathi Highlands: Hammerfall in its crater
	[1418] = { 315, 257, 110, 0.58 }, -- Badlands: the two great mesas
	[1419] = { 185, 354, 107, 0.58 }, -- Blasted Lands: the Dark Portal
	[1428] = { 0, 213, 86, 0.66 }, -- Burning Steppes: lava by Blackrock Mountain
	[1430] = { 60, 454, 101, 0.56 }, -- Deadwind Pass: Karazhan
	[1426] = { 158, 174, 133, 0.54 }, -- Dun Morogh: Ironforge's banner
	[1431] = { 80, 263, 128, 0.50 }, -- Duskwood: the Twilight Grove
	[1423] = { 120, 342, 95, 0.58 }, -- Eastern Plaguelands: Corin's Crossing, the scar
	[1429] = { 25, 431, 122, 0.50 }, -- Elwynn Forest: Goldshire and Crystal Lake
	[1424] = { 95, 375, 123, 0.53 }, -- Hillsbrad Foothills: Southshore
	[1425] = { 230, 468, 110, 0.55 }, -- The Hinterlands: Jintha'Alor's terraces
	[1455] = { 90, 280, 122, 0.50 }, -- Ironforge: the Great Forge
	[1432] = { 110, 290, 128, 0.48 }, -- Loch Modan: the Loch
	[1433] = { 0, 363, 124, 0.50 }, -- Redridge Mountains: Lake Everstill
	[1427] = { 60, 546, 108, 0.53 }, -- Searing Gorge: Blackrock Mountain
	[1421] = { 255, 140, 129, 0.49 }, -- Silverpine Forest: Fenris Isle
	[1453] = { 170, 331, 121, 0.51 }, -- Stormwind City: Cathedral Square, the canals
	[1434] = { 48, 498, 111, 0.54 }, -- Stranglethorn Vale: the isle off Booty Bay
	[1435] = { 305, 324, 108, 0.51 }, -- Swamp of Sorrows: the sunken temple
	[1420] = { 220, 480, 118, 0.53 }, -- Tirisfal Glades: Undercity's banner
	[1458] = { 260, 260, 126, 0.52 }, -- Undercity: the ring at its heart
	[1422] = { 290, 468, 116, 0.50 }, -- Western Plaguelands: Caer Darrow in its lake
	[1436] = { 142, 310, 143, 0.46 }, -- Westfall: Sentinel Hill
	[1437] = { 0, 195, 109, 0.61 }, -- Wetlands: the marsh's many rivers
	-- Kalimdor
	[1440] = { 0, 315, 119, 0.53 }, -- Ashenvale: Astranaar in its lake
	[1447] = { 185, 372, 115, 0.51 }, -- Azshara: the Bay of Storms
	[1413] = { 173, 158, 127, 0.50 }, -- The Barrens: the Crossroads
	[1439] = { 0, 282, 125, 0.52 }, -- Darkshore: Auberdine on the coast
	[1457] = { 0, 505, 121, 0.47 }, -- Darnassus: the Temple of the Moon
	[1443] = { 110, 370, 119, 0.51 }, -- Desolace: the Kodo Graveyard
	[1411] = { 65, 18, 106, 0.59 }, -- Durotar: Orgrimmar's banner
	[1445] = { 275, 307, 108, 0.53 }, -- Dustwallow Marsh: Theramore Isle
	[1448] = { 100, 138, 113, 0.57 }, -- Felwood: the Irontree Woods
	[1444] = { 200, 256, 110, 0.56 }, -- Feralas: Dire Maul
	[1450] = { 150, 322, 115, 0.49 }, -- Moonglade: Lake Elune'ara
	[1412] = { 0, 224, 129, 0.55 }, -- Mulgore: Thunder Bluff's banner
	[1454] = { 75, 315, 129, 0.48 }, -- Orgrimmar: the Cleft of Shadow
	[1451] = { 50, 148, 151, 0.46 }, -- Silithus: a silithid hive
	[1442] = { 310, 288, 107, 0.55 }, -- Stonetalon Mountains: Windshear Crag
	[1446] = { 105, 170, 143, 0.43 }, -- Tanaris: Gadgetzan
	[1438] = { 150, 70, 108, 0.60 }, -- Teldrassil: the great tree's boughs
	[1441] = { 55, 330, 125, 0.56 }, -- Thousand Needles: Freewind Post
	[1456] = { 370, 172, 113, 0.48 }, -- Thunder Bluff: the Elder Rise
	[1449] = { 110, 315, 109, 0.65 }, -- Un'Goro Crater: the volcano
	[1452] = { 215, 226, 133, 0.42 }, -- Winterspring: Everlook
	-- WoW Forever's own
	[2482] = { 340, 224, 118, 0.50 }, -- Mount Hyjal: the World Tree
	[2548] = { 65, 352, 111, 0.55 }, -- Riverglades: Sunnyglade in the river's bend
	[2652] = { 75, 500, 105, 0.55 }, -- Shen'dralas: the round city
	[2521] = { 260, 309, 114, 0.59 }, -- Zephras Isle: the city and its great ring
}

----------------------------------------
-- A dungeon's, a raid's or a battleground's heading
----------------------------------------
-- Its own painting, `w` wide, coming in from the panel as a map does (clear over `come` at its left), `grey` of its
-- colour gone; over its right side, from the painting's `turn` to its end, its kind's colour (tint: 1 a dungeon, 2 a
-- raid, 3 a battleground) on the bars' stone, on to the heading's end, `right` after the painting's (`mine`: your zone's,
-- whose tag takes the end); `left`: how strong it is at the heading's left end and where the painting starts, gone once
-- that is in; its kind's icon (`size` its box) in the quests' column of chain icons, "You are here" `gap` before it.
-- mark: by the name instead (round 74), so far after it, the icon or its word; at the right a word ends `over` past where the icon would, and is `ink`
-- of the name's light.
-- dark: its shade under the count, lighter than a map's (`mineDark`: your zone's); line: its two thin lines in its kind's
-- colour, `a` strong (the user's pick "3", 23 Dec; softer, with `tint`, since round 55; on your zone's card as they were: `mineTint`,
-- line.mine). dim, mineDim: how bright the colour is, and the painting times its own light.
-- big: on your zone's card the Adventure Guide's big painting instead, where there is one (round 53, 23 Dec 2026): `art` its
-- part of its file, `k` units a pixel, at the card's right end, clear over `come` at its left, `grey` of its colour gone; one
-- picture from the heading's top on down behind the quests, there `low` strong in the card's own brown, fading as if to `hold`.
-- The kind's colour stays in the heading (the user, 23 Dec 2026).
-- at: by area ID (the quest log's own heading): the kind (nil: as its quests are tagged), the picture's file (or `media`:
-- a row of Media/PlaceArt), how far down it the slice's middle lies, how bright it is on your card (at most 1.4: `mineDim`
-- times it stays under full) and in the list (`list`: all alike, as a map's fourth; past full it is lit that much more); then
-- its big painting's: the pixel down it your heading starts at, how bright it is there and behind the quests (over 1: as
-- `list`); `none`: listed with the dungeons (Questie), but no such place: its entrance's map.
local function paint(k, name, y, lit, list, bigY, bigLit, bigLow)
	return { k = k, file = "Interface\\EncounterJournal\\UI-EJ-DUNGEONBUTTON-" .. name, y = y, lit = lit, list = list, art = "paint",
		big = bigY and { file = "Interface\\EncounterJournal\\UI-EJ-LOREBG-" .. name, y = bigY, lit = bigLit, low = bigLow } }
end
local function strip(row, list, k) -- (its light evened as the picture is made)
	return { k = k, media = "PlaceArt", y = (row - 0.5) / 8, lit = 1, list = list, art = "strip" }
end
local none = { none = true }
L.headPlace = { tint = { { 0.3, 0.54, 0.89 }, { 0.3, 0.78, 0.41 }, { 0.87, 0.29, 0.24 } },
	mineTint = { { 0.27, 0.62, 1.14 }, { 0.3, 1, 0.46 }, { 1.14, 0.29, 0.22 } }, dim = 0.58,
	line = { { 0.36, 0.68, 1 }, { 0.4, 0.92, 0.5 }, { 1, 0.38, 0.3 }, a = 0.42, mine = 0.644 }, dark = { { 0, 0.55 }, { px(96), 0 } },
	mineDark = { { 0, 0.1 }, { px(170), 0.1 }, { px(210), 0.055 }, { px(290), 0 } }, mineDim = 0.66,
	win = { w = px(250), right = px(94), come = px(60), turn = px(115), grey = 0.25, left = { 0.08, 0.5 } },
	mine = { w = px(210), right = px(196), come = px(50), turn = px(85), grey = 0.25 },
	icon = { size = { px(30), px(30), px(30) }, gap = px(12) },
	mark = { icon = px(9), word = px(12), over = px(3), ink = 0.86 },
	big = { art = { 30, 41, 331, 253, 512, 512 }, k = px(1.05), come = px(90), hold = px(190), grey = 0.2, low = 0.5 },
	-- a picture's own part of its file: from x, y, w x h, the file's size
	art = { paint = { 2, 2, 170, 90, 256, 128 }, strip = { 0, 0, 256, 512, 256, 512 } },
	plain = paint(nil, "Default", 0.75, 1.4, 1.72) }
L.headPlace.at = {
	[2437] = paint(1, "RagefireChasm", 0.84, 1.4, 1.66, 70, 1.45, 1.43),
	[718] = paint(1, "WailingCaverns", 0.5, 1.4, 1.46, 35, 0.99, 1.2),
	[1581] = paint(1, "Deadmines", 0.47, 0.93, 0.93, 20, 0.51, 0.67),
	[209] = paint(1, "ShadowfangKeep", 0.3, 1.4, 1.34, 30, 1.02, 1.49),
	[719] = paint(1, "BlackfathomDeeps", 0.45, 1.21, 1.27, 55, 0.68, 1.02),
	[717] = paint(1, "TheStockade", 0.45, 1.4, 1.86, 70, 1.45, 2),
	[721] = paint(1, "Gnomeregan", 0.4, 1.13, 1.12, 45, 0.73, 0.98),
	[491] = paint(1, "RazorfenKraul", 0.6, 1.4, 1.21, 40, 0.73, 1),
	[796] = paint(1, "ScarletMonastery", 0.32, 1.4, 1.26, 40, 0.84, 1.2),
	[722] = paint(1, "RazorfenDowns", 0.62, 1.4, 1.72, 60, 1.02, 1.38),
	[1337] = paint(1, "Uldaman", 0.36, 1.4, 1.37, 50, 0.84, 1.36),
	[1176] = paint(1, "ZulFarrak", 0.34, 1.4, 1.87, 20, 0.96, 1.22),
	[2100] = paint(1, "Maraudon", 0.17, 0.99, 0.94, 5, 0.48, 0.7),
	[1477] = paint(1, "SunkenTemple", 0.48, 1.35, 1.28, 90, 0.58, 1.04),
	[1417] = paint(1, "SunkenTemple", 0.48, 1.35, 1.28, 90, 0.58, 1.04),
	[1584] = paint(1, "BlackrockDepths", 0.36, 1.4, 1.26, 30, 0.75, 0.93),
	[1583] = paint(1, "BlackrockSpire", 0.34, 1.4, 1.82, 45, 1.09, 1.54),
	[2017] = paint(1, "Stratholme", 0.45, 1.4, 1.78, 36, 1.35, 1.68),
	[2057] = paint(1, "Scholomance", 0.36, 1.4, 1.81, 78, 1.45, 2),
	[2557] = paint(1, "DireMaul", 0.52, 1.2, 0.94, 60, 0.51, 1.08),
	[16074] = paint(1, "Karazhan", 0.2, 0.99, 0.83, 50, 1.23, 1.22),
	[2159] = paint(2, "Onyxia", 0.34, 0.89, 0.73),
	[2717] = paint(2, "MoltenCore", 0.66, 1.02, 0.78, 60, 0.84, 0.89),
	[2677] = paint(2, "BlackwingLair", 0.4, 1.4, 1.34, 25, 0.87, 1.34),
	[1977] = paint(2, "ZulGurub", 0.5, 1.39, 1.27, 60, 0.73, 0.95),
	[3429] = paint(2, "RuinsofAhnQiraj", 0.41, 1.4, 1.34, 70, 0.83, 1.31),
	[3428] = paint(2, "TempleofAhnQiraj", 0.45, 1.11, 1.15, 55, 0.95, 0.94),
	[16076] = paint(2, "TempleofAhnQiraj", 0.45, 1.11, 1.15, 55, 0.95, 0.94),
	[3456] = paint(2, "Naxxramas", 0.32, 1.28, 1.32, 40, 0.98, 1.07),
	-- WoW Forever's own, their loading screens, and the battlegrounds, small
	[16544] = strip(1, 0.84), [16611] = strip(2, 0.95), [16919] = strip(3, 0.94), [16732] = strip(4, 0.92),
	[3277] = strip(5, 0.86, 3), [3358] = strip(6, 0.94, 3), [2597] = strip(7, 0.78, 3), [16606] = strip(8, 0.86, 3),
	-- the battlegrounds' halls and the tram
	[2917] = none, [2918] = none, [2257] = none }
-- Its other new places, with no painting of their own yet: the game's plain one.
for _, area in ipairs({ 16554, 16550, 16597, 16620, 16667, 16842, 16871 }) do
	L.headPlace.at[area] = L.headPlace.plain
end
