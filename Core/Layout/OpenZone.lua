-- Clean Quest Log: what lies behind an opened zone's quests in the list, in layout units (round 56, the user's pick "14", 23 Dec
-- 2026, docs/decisions/open-zone.md; drawn by UI/List/OpenZone.lua). Part of ns.Layout, after Textures.lua.
local _, ns = ...
local L = ns.Layout
local px = ns.Px

----------------------------------------
-- The ground and the drawing on it
----------------------------------------
-- The ground, from under the heading's map to `under` below the last quest, the list's whole width, as dark as picked; a
-- shade from under the heading, and one in from each side, { size, strength }; a light `lip` thick, `lipA` strong, at its foot.
-- `fall`: the shadow under a short list's last zone, { how far down, how strong }, where more than `room` of the panel is bare.
-- The drawing: the zone's map on from where its heading's slice ends, in brown: `a` strong, coming in across by `shares`
-- (clear up to the map's torn edge, then over `clear` more of the width), `down` at most and never the map's own torn foot
-- (L.headMap.torn). The client lays what you explored over the bare map, each `a` strong: the approved picture has both.
-- lit: how bright; every map is drawn as light as one of `even` (`at`, below), at most `most` as bright as it is.
-- big: a dungeon's big painting (L.headPlace.big's cut and size): its landmark's middle `x` in from the right, coming in over `come`.
L.openZone = { under = px(16), top = { px(22), 0.62 }, side = { px(16), 0.45 }, lip = px(2), lipA = 0.16,
	a = 0.22, lit = 0.95 * 0.62, shares = { { 0, 0.041 }, { 0.45, 0.329 }, { 0.85, 1 } }, clear = 0.17, down = px(300),
	least = px(24), even = 0.46, most = 1.35, plain = 0.55,
	fall = { { 0, 0.7 }, { px(34 * 0.35), 0.294 }, { px(34), 0 }, room = px(70) },
	big = { x = px(150), come = px(50) } }

-- How light each map is there: the brightest tenth of its grey, 0 to 1, over the slice's width and `down` under it. A zone not
-- here: `plain`. A new one, or another place picked for its heading (L.headSpots): measure it on the explored map.
L.openZone.at = {
	-- Eastern Kingdoms
	[1416] = 0.57, [1417] = 0.56, [1418] = 0.48, [1419] = 0.54, [1420] = 0.59, [1421] = 0.59, [1422] = 0.53, [1423] = 0.46,
	[1424] = 0.56, [1425] = 0.47, [1426] = 0.64, [1427] = 0.56, [1428] = 0.46, [1429] = 0.56, [1430] = 0.49, [1431] = 0.61,
	[1432] = 0.57, [1433] = 0.54, [1434] = 0.50, [1435] = 0.51, [1436] = 0.64, [1437] = 0.43, [1453] = 0.57, [1455] = 0.57,
	[1458] = 0.57,
	-- Kalimdor
	[1411] = 0.56, [1412] = 0.59, [1413] = 0.59, [1438] = 0.54, [1439] = 0.56, [1440] = 0.52, [1441] = 0.58, [1442] = 0.52,
	[1443] = 0.57, [1444] = 0.52, [1445] = 0.54, [1446] = 0.76, [1447] = 0.53, [1448] = 0.53, [1449] = 0.52, [1450] = 0.53,
	[1451] = 0.68, [1452] = 0.68, [1454] = 0.62, [1456] = 0.55, [1457] = 0.59,
	-- WoW Forever's own
	[2482] = 0.57, [2521] = 0.58, [2548] = 0.52, [2652] = 0.51,
}

-- A dungeon's or raid's painting, by its file's own name: its landmark's middle across, the pixel down it the drawing starts at
-- (of L.headPlace.big's cut), how light it is there, likewise. One not here: `plain`.
L.openZone.big.plain = { 165, 60, 0.46 }
L.openZone.big.at = {
	RagefireChasm = { 165, 50, 0.32 }, WailingCaverns = { 200, 30, 0.37 }, Deadmines = { 135, 50, 0.63 },
	ShadowfangKeep = { 200, 75, 0.40 }, BlackfathomDeeps = { 175, 80, 0.42 }, TheStockade = { 165, 60, 0.25 },
	Gnomeregan = { 170, 35, 0.53 }, RazorfenKraul = { 200, 60, 0.43 }, ScarletMonastery = { 225, 40, 0.42 },
	RazorfenDowns = { 185, 60, 0.35 }, Uldaman = { 140, 45, 0.37 }, ZulFarrak = { 178, 25, 0.50 }, Maraudon = { 150, 50, 0.79 },
	SunkenTemple = { 168, 35, 0.42 }, BlackrockDepths = { 100, 52, 0.46 }, BlackrockSpire = { 215, 45, 0.37 },
	Stratholme = { 90, 40, 0.40 }, Scholomance = { 85, 30, 0.40 }, DireMaul = { 265, 45, 0.73 }, Karazhan = { 120, 40, 0.51 },
	MoltenCore = { 105, 60, 0.55 }, BlackwingLair = { 170, 40, 0.38 }, ZulGurub = { 170, 75, 0.52 }, Naxxramas = { 110, 40, 0.42 },
}
