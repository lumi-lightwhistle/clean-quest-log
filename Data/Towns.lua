-- Clean Quest Log: the places in a zone that quests are filed under (Booty Bay), by area: the map of the zone each is in, checked in game,
-- 26 Dec 2026. Our own, so a heading has its map whatever Questie says, or without it (docs/decisions/simple-headings.md, Towns; read by
-- UI/List/HeadPlace.lua, their names from the game). A place not here is asked of Questie.
local _, ns = ...

----------------------------------------
-- Each place's area and its zone's map
----------------------------------------
ns.TOWNS = {
	-- Eastern Kingdoms
	[348] = 1425, [3197] = 1422, [77] = 1426, [131] = 1426, [132] = 1426, [159] = 1420, [154] = 1420, [35] = 1434, [117] = 1434,
	[279] = 1416, [42] = 1431, [87] = 1429, [9] = 1429, [24] = 1429, [340] = 1418, [69] = 1433, [2268] = 1423, [150] = 1437,
	[1438] = 1419, [108] = 1436, [228] = 1421, [271] = 1424, [272] = 1424, [144] = 1432, [146] = 1432, [1857] = 1417,
	-- Kalimdor
	[2079] = 1445, [415] = 1440, [442] = 1439, [222] = 1412, [220] = 1412, [221] = 1412, [3425] = 1451, [380] = 1413, [186] = 1438,
	[16848] = 2482, [2255] = 1452, [1116] = 1444, [976] = 1446, [987] = 1446, [2317] = 1446, [541] = 1449, [2361] = 1450, [392] = 1413,
	[362] = 1411, [702] = 1438, [188] = 1438, [2408] = 1443, [3217] = 1444, [513] = 1445, [1769] = 1448, [363] = 1411,
}
