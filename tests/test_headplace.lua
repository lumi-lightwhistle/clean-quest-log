-- headplace (round 46, 23 Dec 2026, docs/decisions/zone-headings.md): a dungeon's, a raid's or a battleground's heading:
-- which it is, its own painting and picture, its kind's colour over the right side only, its icon before the count
-- (UI/List/HeadPlace.lua, HeadMap.lua, HeadRules.lua; L.headPlace).
local TOL = 1e-6
local AREAS = { [1584] = "Blackrock Depths", [1477] = "Tempel von Atal'Hakkar, unten", [2717] = "Molten Core", [3277] = "Warsong Gulch", [16606] = "Darkspear Islands", [16611] = "Ruins of Lordaeron",
	[2918] = "Champions' Hall", [2017] = "Stratholme", [40001] = "New Hold", [618] = "Winterspring", [2255] = "Everlook", [35] = "Booty Bay",
	[40002] = "Snowden" }

-- A log of `names`' headings, a quest in each (tags[name]: its tag), as drawn.
local function open(names, opts)
	opts = opts or {}
	local spec, extra = {}, {}
	for i, name in ipairs(names) do
		local id = 90000 + i
		spec[i] = { name = name, { id = id, title = "Quest " .. i, level = 58, desc = "x", obj = "y", xp = 500, tag = opts.tag,
			tagID = opts.tag == "Raid" and 62 or nil, objectives = { { "Thing slain", 1, 8 } } } }
		extra[id] = opts.quests and opts.quests[name]
	end
	T.MockLog()
	WOW.SetLog(spec)
	T.FakeQuestie({ extra = extra, zones = { ui = opts.ui or { [618] = 1452, [40002] = 1452 }, dungeons = { [1584] = { "Blackrock Depths" }, [2717] = { "Molten Core" }, [2017] = { "Stratholme" },
		[2918] = { "Champions' Hall", { { 618, 50, 50 } } }, [40001] = { "New Hold" } } } })
	WOW.areaNames = AREAS
	WOW.mapInfo = { [1452] = { name = "Winterspring", mapType = 3 } }
	WOW.mapArt[1452] = { layer = { layerWidth = 1004, layerHeight = 669, tileWidth = 1004, tileHeight = 669 }, tiles = { 1452 } }
	if opts.explored then
		WOW.Explore(1452)
	end
	WOW.place, WOW.player.faction = opts.place, opts.side or "Alliance"
	local ns = T.Load({ db = opts.db or {}, cdb = {} })
	ns.KeepSettings({ sortGroups = "game" }) -- the headings in the order given
	ns.Show()
	WOW.Advance(1)
	return ns
end

local function heading(ns, zone)
	for _, rows in ipairs({ ns.F.rows, ns.F.listHeld and ns.F.listHeld.rows or {} }) do
		for _, row in ipairs(rows) do
			if row:IsShown() and row.data and row.data.kind == "zone" and row.data.zone == zone then
				return row
			end
		end
	end
	T.fail("no heading " .. zone)
end

-- What a heading shows: its painting's pieces, its colour's, its icon (the atlas) or nil.
local function parts(row)
	local art, tint = {}, {}
	for _, t in ipairs(row.map and row.map.pool or {}) do
		local f = t:IsShown() and tostring(t:GetTexture()) or ""
		if f:find("DUNGEONBUTTON", 1, true) or f:find("PlaceArt", 1, true) or f == "1452" then
			art[#art + 1] = t
		elseif f:find("TileSandstone", 1, true) then
			tint[#tint + 1] = t
		end
	end
	local icon = row.placeIcon
	return art, tint, icon and icon:IsShown() and icon or nil
end

local function fades(t)
	local g = t._calls.SetGradient
	return g[2], g[3]
end

----------------------------------------
T.test("which it is: a listed place as listed, any other by its quests' tags", function()
	local Logic = T.Load().Logic
	T.eq(Logic.PlaceKind(3, { { tag = "Raid" } }), 3, "as listed")
	T.eq(Logic.PlaceKind(nil, { { tag = "Dungeon" }, { tag = "Raid" } }), 2, "a quest tagged Raid")
	T.eq(Logic.PlaceKind(nil, { { tag = "Dungeon" } }), 1)
	T.eq(Logic.PlaceKind(nil, nil), 1, "no quests")
end)
-- a raid not in the list in the dungeons' blue
T.catches('if q.tag == "Raid" then\n\t\t\treturn 2', 'if q.tag == "Raid" then\n\t\t\treturn 1')

T.test("the list's raids are the add-on's raids; every picture is there, no brighter than the game can draw", function()
	local ns = T.Load()
	local L, Logic = ns.Layout, ns.Logic
	for area in pairs(Logic.RAIDS) do
		T.eq(L.headPlace.at[area].k, 2, "a raid: " .. area)
	end
	for area, pic in pairs(L.headPlace.at) do
		if not pic.none then
			T.ok(pic.y > 0 and pic.y < 1 and L.headPlace.art[pic.art], "its slice: " .. area)
			T.ok(pic.lit * math.max(L.headPlace.mineDim, L.headMap.dim) <= 1, "no brighter than whole: " .. area)
		end
		local big, B = pic.big, L.headPlace.big
		if big then -- your zone's: each of its two passes at most whole; room for the heading and more of it under that
			T.ok(big.lit > 0 and big.lit <= 2 and big.low > 0 and big.low <= 2, "nor its big one: " .. area)
			T.ok(big.y >= 0 and (B.art[4] - big.y) * B.k >= L.zone.h + 2 * L.headMap.over + L.headMap.least, "inside it: " .. area)
		end
	end
	for k, c in ipairs(L.headPlace.tint) do
		T.ok(math.max(c[1], c[2], c[3]) * L.headPlace.mineDim * ns.C.lightBright <= 1, "nor a colour, under the pointer: " .. k)
	end
end)

T.test("every zone's slice lies whole inside its map, as wide as a heading", function()
	local L, n = T.Load().Layout, 0
	local M = L.headMap
	for ui, at in pairs(M.at) do
		n = n + 1
		T.ok(at[1] >= 0 and at[1] <= M.px * (1 - L.ls.w / M.w), "across: " .. ui)
		T.ok(at[2] >= 0 and at[2] <= 668 - M.px * (L.zone.h + 2 * M.over) / M.w, "down: " .. ui)
	end
	T.eq(n, 50, "every zone of WoW Forever")
end)

-- The user, 23 Dec 2026: "one of the most iconic places for each of them ... those titles are vertically center aligned".
T.test("in the list every zone has a named place of its own, on its map and clear of the fades", function()
	local L, n = T.Load().Layout, 0
	local M = L.headMap
	for ui, s in pairs(L.headSpots) do
		n = n + 1
		T.ok(M.at[ui], "one your card knows: " .. ui)
		local name = s[1] + 430 -- its name's middle: 72% across
		T.ok(name > M.torn and name < M.px - M.torn, "across: " .. ui)
		T.ok(s[2] >= 0 and s[2] <= 668 - M.px * (L.zone.h + 2 * M.over) / M.w, "down: " .. ui)
		T.ok(s[3] >= 0.4 and s[3] <= 0.7 and s[3] * M.bright < 1, "how bright: " .. ui)
		local from = s.from or s[1] < 0 and (M.torn - s[1]) * M.w / M.px / L.ls.w or nil
		T.ok(not from or from > 0 and from + (from > M.late.from and M.late.clear or M.clear) < 0.74, "in by its name: " .. ui)
		T.ok(not s.to or s.to - M.past.over >= 0.72 and s.to < 1, "faint only after it: " .. ui)
	end
	T.eq(n, 50, "every zone of WoW Forever")
end)

T.test("a fade gone low: whole before it, `low` of it from there to the end", function()
	local Logic = T.Load().Logic
	local got = Logic.FadeLow({ { 0, 0 }, { 50, 0.5 }, { 100, 1 } }, 80, 100, 0.3, 200)
	local at = {}
	for _, s in ipairs(got) do
		at[s[1]] = s[2]
	end
	T.near(at[50], 0.5, TOL, "as it was")
	T.near(at[80], 0.8, TOL, "until there")
	T.near(at[90], 0.9 * 0.65, TOL, "half way down")
	T.near(at[100], 0.3, TOL)
	T.near(at[200], 0.3, TOL, "and on to its end")
	T.eq(got[#got][1], 200)
end)

T.test("a fade under a fade: neither stronger than the heading's own coming in nor before its picture's left", function()
	local Logic = T.Load().Logic
	local got = Logic.FadeUnder({ { 0, 0 }, { 100, 1 } }, 50, 70, 200)
	T.eq(got[1][1], 50)
	T.eq(got[1][2], 0, "clear at its left")
	T.near(got[2][2], 0.3, TOL, "half in, on a heading six tenths in")
	T.near(got[3][2], 0.7, TOL, "whole: as the heading")
	T.eq(got[#got][1], 200)
	T.eq(got[#got][2], 1)
end)

T.test("a dungeon, a raid and a battleground each wear their own painting, colour and icon; a zone its map and no icon", function()
	local ns = open({ "Blackrock Depths", "Molten Core", "Warsong Gulch", "Darkspear Islands", "Ruins of Lordaeron", "Winterspring", "Cooking" })
	local tints = ns.Layout.headPlace.tint
	for zone, want in pairs({ ["Blackrock Depths"] = { "BlackrockDepths", 1, "questlog-questtypeicon-dungeon" }, ["Molten Core"] = { "MoltenCore", 2, "questlog-questtypeicon-raid" },
		["Warsong Gulch"] = { "PlaceArt", 3, "UI-PVP-Alliance" }, ["Darkspear Islands"] = { "PlaceArt", 3, "UI-PVP-Alliance" },
		["Ruins of Lordaeron"] = { "PlaceArt", 1, "questlog-questtypeicon-dungeon" } }) do
		local row = heading(ns, zone)
		local art, tint, icon = parts(row)
		T.ok(#art > 0 and tostring(art[1]:GetTexture()):find(want[1], 1, true), zone .. ": its painting")
		T.ok(#tint > 0, zone .. ": its colour")
		local from = fades(tint[1])
		T.near(from.b / from.r, tints[want[2]][3] / tints[want[2]][1], 1e-3, zone .. ": its kind's colour")
		T.ok(icon, zone .. ": its icon")
		T.eq(icon:GetAtlas() or tostring(icon:GetTexture()):match("([^\\]+)$"), want[3], zone .. ": its kind's icon")
	end
	local art, tint, icon = parts(heading(ns, "Winterspring"))
	T.ok(#art > 0 and #tint == 0 and not icon, "a zone: its map alone")
	local bare = heading(ns, "Cooking")
	T.ok(bare.simple and #parts(bare) == 0, "neither: a Simple one")
end)

-- The user, 25 Dec 2026, of Booty Bay with a line after its name: "that is not a valid style ... it should fall back to ... the simple one".
T.test("a heading with nothing to show is a Simple one, whichever pictured heading is picked; reused for a map's it is that again", function()
	local ns = open({ "Winterspring", "Cooking" })
	local L, K = ns.Layout, ns.ListKit
	local function words(row)
		local n = T.box(ns, row.name, row)
		return n.x, row.count:IsShown(), row.arrow
	end
	for look, bare in pairs({ map = true, paper = true, carve = false }) do
		ns.KeepSettings({ texHeads = look })
		local x, count, arrow = words(heading(ns, "Cooking"))
		T.near(x, bare and L.simple.x or L.zone.x, 0.01, look .. ": its name")
		T.eq(count, not bare, look .. ": open, no count")
		T.eq(arrow, bare and 0 or 1, look .. ": its arrow comes with the pointer")
		T.near(words(heading(ns, "Winterspring")), L.zone.x, 0.01, look .. ": the map's as it was")
	end
	ns.KeepSettings({ texHeads = "map" })
	local row = heading(ns, "Cooking")
	T.ok(row.over:IsShown(), "a fine line over it")
	T.near(T.box(ns, row.over, row).y, -L.zone.over, 0.01, "where a map's own line is")
	T.near(select(3, row:GetHitRectInsets()), -ns.U(L.headMap.over), 0.01, "it takes the mouse as far as the others")
	K.FillRow(row, heading(ns, "Winterspring").data, row.w)
	local x, count, arrow = words(row)
	T.near(x, L.zone.x, 0.01, "the same row, a map's now: its name")
	T.ok(count and arrow == 1 and not row.over:IsShown(), "its count and its arrow, no line of its own")
end)
-- a heading with no map keeps the others' arrow and count
T.catches(' and not ns.HeadPlace(r.zone)) -- r.place', ' and false) -- r.place')

T.test("a town whose quests Questie doesn't know, or knows under no zone (In Demand, Booty Bay's): the map of the zone it is in", function()
	local ns = open({ "Snowden" })
	T.eq((ns.HeadPlace("Snowden") or {}).ui, 1452, "Winterspring's, a place not on the list")
	ns = open({ "Snowden" }, { quests = { Snowden = { name = "Quest 1", questLevel = 58, zoneOrSort = -81 } } })
	T.eq((ns.HeadPlace("Snowden") or {}).ui, 1452, "known, under no zone")
	ns = open({ "Cooking" }, { quests = { Cooking = { name = "Quest 1", questLevel = 58, zoneOrSort = -304 } } })
	T.eq(ns.HeadPlace("Cooking"), nil, "a profession's: no area of that name")
end)
-- a town's name not looked for
T.catches('filed(zone) or ns.Questie.AreaNamed(zone)', 'filed(zone)')

-- The user, 26 Dec 2026, as a newer Questie took Booty Bay's map: "a fix where it's not as fragile on Questy".
T.test("a town on the list wears its zone's map whatever Questie says of it: nothing, or no Questie", function()
	local ns = open({ "Everlook", "Booty Bay" }, { ui = {}, quests = { ["Booty Bay"] = { name = "In Demand", questLevel = 60, zoneOrSort = 0 } } })
	T.eq((ns.HeadPlace("Everlook") or {}).ui, 1452, "Winterspring's")
	T.eq((ns.HeadPlace("Booty Bay") or {}).ui, 1434, "Stranglethorn's")
	T.ok(#parts(heading(ns, "Everlook")) > 0 and not heading(ns, "Everlook").simple, "drawn")
	ns.Questie.Ready = function()
		return false
	end
	ns.Questie.AreaNamed, ns.Questie.IsDungeon = ns.Questie.Ready, ns.Questie.Ready
	T.eq((ns.HeadPlace("Booty Bay") or {}).ui, 1434, "kept with none")
	for area, ui in pairs(ns.TOWNS) do
		T.ok(not ns.Layout.headPlace.at[area] and ns.Layout.headMap.at[ui], area .. ": no dungeon, its map's slice picked")
	end
end)
-- a town's zone from Questie alone
T.catches('areaIn(ns.TOWNS, zone)', 'nil')

-- The user's pick "3", 23 Dec 2026: "with a slight bit more pop, just to help differentiate itself".
T.test("its two thin lines are in its kind's colour, a zone's in the list's gold; its colour less shaded under the count", function()
	local ns = open({ "Blackrock Depths", "Molten Core", "Warsong Gulch", "Winterspring" })
	local L, gold = ns.Layout, ns.C.zoneRule
	local function plain(zone, sub)
		local last, n
		n = 0
		for _, t in ipairs(heading(ns, zone).map.pool) do
			if t:IsShown() and tostring(t:GetTexture()):find("WHITE8X8", 1, true) and select(2, t:GetDrawLayer()) == sub then
				last, n = select(2, fades(t)), n + 1
			end
		end
		return last, n
	end
	local strong = ns.Setting("texHeadsStrong") / 100
	for zone, k in pairs({ ["Blackrock Depths"] = 1, ["Molten Core"] = 2, ["Warsong Gulch"] = 3 }) do
		local c, want = plain(zone, -4), L.headPlace.line[k]
		T.same({ c.r, c.g, c.b }, { want[1], want[2], want[3] }, zone .. ": its lines")
		T.near(c.a, L.headPlace.line.a * strong, TOL, zone .. ": as strong as picked")
		T.near(plain(zone, -5).a, L.headPlace.dark[1][2] * strong, TOL, zone .. ": its shade")
	end
	local c, n = plain("Winterspring", -4)
	T.ok(n >= 2, "two lines")
	T.same({ c.r, c.g, c.b }, { gold[1], gold[2], gold[3] }, "a zone's: gold")
	T.near(c.a, L.headMap.line.a * strong, TOL)
	T.near(plain("Winterspring", -5).a, L.headMap.dark[1][2] * strong, TOL, "its count's shade as it was")
	-- a row that was a dungeon's
	local row = heading(ns, "Molten Core")
	ns.ListKit.FillMap(row, { kind = "zone", zone = "Winterspring", open = true, count = 1 })
	for _, p in ipairs(row.map.lines) do
		T.near(fades(p[1]).r, gold[1], TOL, "gold again on a row used anew")
	end
end)
-- a dungeon's lines gold as any zone's
T.catches("m.kind and L.headPlace.line[m.kind] or ", "")
-- a dungeon's colour gone dark before the frame
T.catches("(m.kind and L.headPlace or L.headMap)", "L.headMap")

-- Round 55, the user's pick, 23 Dec 2026: "8 with the blue B" ("some sort of consistency and brightness between all of the maps").
local function lights(row)
	local out = {}
	for _, p in ipairs(row.map.maps) do
		if not tostring(p[1]:GetTexture()):find("TileSandstone", 1, true) then
			out[#out + 1] = { t = p[1], c = fades(p[1]), add = p[1].add, grey = p[1].grey or 0 }
		end
	end
	return out
end

T.test("one light: every map and painting in the list as bright as measured for it; a dark painting lit once more", function()
	local ns = open({ "Stratholme", "Molten Core", "Winterspring" })
	local L = ns.Layout
	for ui, at in pairs(L.headMap.at) do
		T.ok(at[4] and at[4] >= 0.4 and at[4] <= 0.7, "a map's in the chain: " .. ui)
	end
	for area, pic in pairs(L.headPlace.at) do
		T.ok(pic.none or pic.list and pic.list >= 0.7 and pic.list * L.headPlace.dim * L.headMap.bright * L.headMap.hot <= 2, "a painting's: " .. area)
	end
	local z = lights(heading(ns, "Winterspring"))
	T.near(L.headMap.bright, 1.3, 1e-6, "the user's pick, 23 Dec 2026: \"30% brighter\"")
	T.near(z[1].c.r, L.headSpots[1452][3] * L.headMap.bright, TOL, "Winterspring, light by itself, held down")
	-- a dark one: what is over whole in a second pass, adding
	local want, row = L.headPlace.at[2017].list * L.headPlace.dim * L.headMap.bright, heading(ns, "Stratholme")
	for _, hot in ipairs({ false, true }) do
		ns.ListKit.LightMap(row, hot)
		local whole, more = 0, 0
		for _, p in ipairs(lights(row)) do
			if p.add then
				more = math.max(more, p.c.r)
			else
				whole = math.max(whole, p.c.r)
			end
		end
		local light = want * (hot and L.headMap.hot or 1)
		T.near(whole, math.min(1, light), TOL, "whole at most")
		T.near(more, math.max(0, light - 1), TOL, "the rest on top" .. (hot and ", under the pointer" or ""))
	end
	for _, p in ipairs(lights(heading(ns, "Molten Core"))) do
		T.ok(not p.add or p.c.r == 0, "a light one: once")
	end
end)
-- a light zone's map brighter than the next in the list
T.catches("spot and spot[3] or at and at[4] or ", "")
-- the dungeons left behind when the list got brighter
T.catches("or P.dim * M.bright", "or P.dim")
-- the zones left behind when the list got brighter
T.catches("or cut.dim * M.bright", "or cut.dim")
-- a dark painting darker than the rest
T.catches("lit * m.dim * M.hot > 1 and 2", "1")

T.test("\"Old map\": a map with little colour, all of it back under the pointer; a dungeon's painting and your card's as they were", function()
	local ns = open({ "Blackrock Depths", "Winterspring" })
	local L, P = ns.Layout, ns.Layout.headMap.paper
	local plain, stone = lights(heading(ns, "Winterspring")), lights(heading(ns, "Blackrock Depths"))
	T.eq(plain[1].grey, 0, "Zone map: in colour")
	ns.KeepSettings({ texHeads = "paper" })
	WOW.Advance(1)
	local row = heading(ns, "Winterspring")
	T.ok(row.map.cut, "its map still")
	local dim = L.headSpots[1452][3] * L.headMap.bright
	for _, p in ipairs(lights(row)) do
		T.eq(p.grey, P.grey, "most of its colour gone")
		T.near(p.c.b / p.c.r, P.tone[3] / P.tone[1], TOL, "warm")
	end
	ns.ListKit.LightMap(row, true)
	for _, p in ipairs(lights(row)) do
		T.eq(p.grey, 0, "pointed at: in colour")
		T.near(p.c.r, dim * L.headMap.hot, TOL, "and brighter")
		T.near(p.c.b, p.c.r, TOL)
	end
	ns.ListKit.LightMap(row, false)
	T.eq(lights(row)[1].grey, P.grey, "and gone again")
	local after = lights(heading(ns, "Blackrock Depths"))
	T.eq(#after, #stone)
	for i, p in ipairs(after) do
		T.near(p.c.r, stone[i].c.r, TOL, "a dungeon's: the same")
		T.eq(p.grey, stone[i].grey, "in its own colours")
	end
	-- a row that was a map's, then a dungeon's
	ns.ListKit.FillMap(row, heading(ns, "Blackrock Depths").data)
	T.eq(lights(row)[1].grey, stone[1].grey, "a row used anew: its own")
	ns = open({ "Winterspring", "Blackrock Depths" }, { place = { sub = "", real = "Winterspring" }, db = { zoneFirst = true, texHeads = "paper" } })
	row = heading(ns, "Winterspring")
	T.ok(row.data.here, "fixture: your zone's card")
	T.eq(lights(row)[1].grey, 0, "your card's map keeps its colours")
end)
-- Old paper stays old under the pointer
T.catches("P.grey * (1 - v))", "P.grey)")
-- a dungeon's painting loses its colours in Old paper
T.catches("and not kind and not ", "and not ")

T.test("your card in a dungeon keeps the colour and lines it was picked with", function()
	local ns = open({ "Blackrock Depths", "Winterspring" }, { place = { sub = "", real = "Blackrock Depths" }, db = { zoneFirst = true } })
	local row, P = heading(ns, "Blackrock Depths"), ns.Layout.headPlace
	T.ok(row.data.here, "fixture: your zone's card")
	local _, tint = parts(row)
	local c = fades(tint[1])
	T.near(c.b / c.r, math.min(1, P.mineTint[1][3] * P.mineDim) / (P.mineTint[1][1] * P.mineDim), TOL, "its colour")
	T.near(select(2, fades(row.map.lines[1][1])).a, P.line.mine * ns.Setting("texHeadsStrong") / 100, TOL, "its line")
end)
-- your card's dungeon in the list's softer colour
T.catches("(mine and P.mineTint or P.tint)", "P.tint")

T.test("a battleground's icon is your own side's PvP badge, neither side's before you have one", function()
	for side, badge in pairs({ Alliance = "Alliance", Horde = "Horde", Neutral = "FFA" }) do
		local ns = open({ "Warsong Gulch" }, { side = side })
		local _, _, icon = parts(heading(ns, "Warsong Gulch"))
		T.eq(tostring(icon:GetTexture()):match("([^\\]+)$"), "UI-PVP-" .. badge, side)
	end
end)
-- every side sees the Alliance's badge
T.catches('(side == "Alliance" or side == "Horde") and side or "FFA', '"Alliance')

T.test("the colour lies from the heading's left end until the painting is in, and over its right side to the end", function()
	local ns = open({ "Blackrock Depths" })
	local row, U, W, w = heading(ns, "Blackrock Depths"), ns.U, ns.Layout.headPlace.win, ns.Layout.ls.w
	local art, tint, icon = parts(row)
	local function x(t)
		return T.box(ns, t, row).x
	end
	local x0, strong = w - W.right - W.w, ns.Setting("texHeadsStrong") / 100
	T.near(x(tint[1]), 0, 0.01, "from the left end")
	local a, b = fades(tint[1])
	T.near(a.a, W.left[1] * strong, TOL, "faint there")
	T.near(b.a, W.left[2] * strong, TOL, "half as strong at the painting")
	T.near(x(tint[2]), U(x0), 0.01)
	T.near(x(tint[2]) + tint[2]:GetWidth(), U(x0 + W.come), 0.01, "gone where the painting is in")
	T.eq(select(2, fades(tint[2])).a, 0, "all of it")
	T.near(x(tint[3]), U(w - W.right - W.turn), 0.01, "from the painting's turn")
	T.eq(fades(tint[3]).a, 0, "clear there")
	T.near(x(art[1]), U(x0), 0.01, "the painting in its place")
	T.eq(fades(art[1]).a, 0, "coming in from clear")
	T.near(select(2, fades(art[1])).a, strong, TOL, "to whole")
	local last = tint[#tint]
	T.near(x(last) + last:GetWidth(), U(w), 0.01, "to the end")
	T.ok(x(icon) > x(tint[1]) and x(icon) + icon:GetWidth() < T.box(ns, row.count, row).x, "the icon on it, before the count")
end)
-- a dungeon's colour over the whole of its painting
T.catches("{ { x1 - W.turn, 0 }", "{ { x0, 0 }")
-- nothing behind a dungeon's name
T.catches("\t\ttint0 = {", "\t\tlocal _ = {")

-- Round 55, the user's pick, 23 Dec 2026: "actual full width sections ... Let's try 13 first".
T.test("a zone's map comes in from the heading's left end, faint under the name, its lines with it; none from a neighbour's name", function()
	local ns = open({ "Winterspring" }, { explored = true })
	local L, U = ns.Layout, ns.U
	local M, w, strong = L.headMap, L.ls.w, ns.Setting("texHeadsStrong") / 100
	local row = heading(ns, "Winterspring")
	local at = L.headSpots[1452]
	local function ends(t) -- how strong at its left and right, where it lies
		local a, b = fades(t)
		local box = T.box(ns, t, row)
		return a.a / strong, b.a / strong, box.x / U(w), (box.x + box.w) / U(w)
	end
	local art = parts(row)
	local a0, a1, x0, x1 = ends(art[1])
	T.near(x0, 0, 1e-3, "from the left end")
	T.near(a0, M.shares[1][2], TOL, "faint there")
	T.near(x1, M.shares[2][1], 1e-3)
	T.near(a1, M.shares[2][2], TOL, "coming in evenly")
	T.eq(select(2, ends(art[#art])), 1, "whole at the count")
	local l0, l1, from = ends(row.map.lines[1][1])
	T.near(from, 0, 1e-3, "its lines from there too")
	T.near(l0, M.line.a * M.line.low, TOL)
	T.near(l1, M.line.a, TOL)
	local function again()
		WOW.Fire("MAP_EXPLORATION_UPDATED")
		WOW.Advance(1)
		return parts(row)
	end
	at.from = 0.3
	a0, a1, x0 = ends(again()[1])
	T.near(x0, 0.3, 1e-3, "started after a neighbour's name")
	T.eq(a0, 0, "from clear")
	T.ok(a1 > 0)
	at.from, at[2] = nil, at[2] + 9
	T.near(again()[1]._calls.SetTexCoord[3] * 669, at[2], 0.5, "the list's own start down the map")
	-- a place near its map's left edge: the map starts part-way in, past its torn edge
	at[1] = -100
	a0, a1, x0, x1 = ends(again()[1])
	local from = (100 + M.torn) * M.w / M.px / w
	T.near(x0, from, 1e-3, "past the map's torn edge")
	T.eq(a0, 0, "from clear")
	T.near(again()[1]._calls.SetTexCoord[1] * 1004, M.torn, 0.5, "nothing of that edge")
	-- so near it that the map would still be coming in under its name: quicker
	at[1] = -350
	art = again()
	from = (350 + M.torn) * M.w / M.px / w
	local whole
	for _, t in ipairs(art) do
		a0, a1, x0, x1 = ends(t)
		if math.abs(x1 - from - M.late.clear) < 1e-3 then
			whole = a1
		end
	end
	T.near(whole or 0, M.shares[2][2] + (1 - M.shares[2][2]) * (from + M.late.clear - 0.45) / 0.4, 1e-3, "whole by its name")
	-- a neighbour's name under the count
	at[1], at.to = 183, 0.9
	art = again()
	T.near(select(2, ends(art[#art])), M.past.low, TOL, "faint under the count")
end)
-- a neighbour's name behind the zone's
T.catches("return from and Logic", "return false and Logic")
-- a heading's lines short of its left end
T.catches(".from * w, N.low * a", ".from * w, 0")
-- the list on the card's places, dungeons among them
T.catches("not (r.here or r.place) and L.headSpots[p.ui]", "nil")
-- a name near its map's left edge out of its column
T.catches("max(out and -w or 0,", "max(0,")
-- a late map still coming in under its name
T.catches("from and from > M.late.from and M.late.clear or ", "")
-- a neighbour's name behind the count
T.catches("stops = to and Logic", "stops = false and Logic")

-- Seen in game 23 Dec 2026: Ironforge and Stormwind fainter than the zones round them.
T.test("a city's map, which lies there once, is as strong as a zone's, whose explored parts lie over its base", function()
	local ns = open({ "Winterspring" })
	local L, U = ns.Layout, ns.U
	local function strengths() -- of all that lies over one another, at each tenth of the heading
		WOW.Fire("MAP_EXPLORATION_UPDATED")
		WOW.Advance(1)
		local row, out, n = heading(ns, "Winterspring"), {}, 0
		for i = 1, 9 do
			local at, clear = i / 10 * U(L.ls.w), 1
			for _, t in ipairs(parts(row)) do
				local box, a, b = T.box(ns, t, row), fades(t)
				if at >= box.x and at < box.x + box.w then
					clear, n = clear * (1 - a.a - (b.a - a.a) * (at - box.x) / box.w), n + 1
				end
			end
			out[i] = 1 - clear
		end
		return out, n
	end
	local city, once = strengths()
	WOW.Explore(1452)
	local zone, twice = strengths()
	T.eq(once, 9, "one layer")
	T.eq(twice, 18, "two")
	for i = 1, 9 do
		T.near(city[i], zone[i], 0.03, "as strong at " .. i .. " tenths")
	end
	T.ok(zone[5] > 0.5, "well in half way across")
end)
-- a city fainter than the zones round it
T.catches("cut.once and Logic.FadeOnce(stops, k) or ", "")
-- a zone's two layers each as strong as a city's one
T.catches("and not Logic.Explored(cut.pieces)", "")

T.test("a group in the sort panel, too narrow for that, keeps its picture and lines clear of its name", function()
	local ns = open({ "Winterspring", "Blackrock Depths" })
	local L, w = ns.Layout, 200
	for zone, place in pairs({ Winterspring = { ui = 1452, at = L.headMap.at[1452] }, ["Blackrock Depths"] = { pic = L.headPlace.at[1584], k = 1 } }) do
		local row = heading(ns, zone)
		ns.ListKit.FillMap(row, { zone = zone, place = place, w = w })
		local art, tint = parts(row)
		T.eq(fades(art[1]).a, 0, zone .. ": from clear")
		T.near(T.box(ns, art[1], row).x, ns.U(L.headMap.short[1][1] * w), 0.01, zone .. ": after its name")
		T.near(T.box(ns, row.map.lines[1][1], row).x, ns.U(L.headMap.shortLine.from * w), 0.01, zone .. ": its lines too")
		T.ok(not tint[1] or T.box(ns, tint[1], row).x > ns.U(w / 4), zone .. ": no colour behind it")
		T.ok(not place.ui or math.abs(art[1]._calls.SetTexCoord[3] * 669 - place.at[2]) < 0.5, zone .. ": its own slice, not the list's")
	end
end)
-- a group's picture behind its name in the sort panel
T.catches("if mine or m.r.place ", "if mine ")
-- the sort panel's groups change with the list
T.catches("not (r.here or r.place)", "not r.here")

T.test("the icon stands in the quests' column of chain icons, whatever the count", function()
	local ns = open({ "Blackrock Depths", "Warsong Gulch" })
	local quest
	for _, row in ipairs(ns.F.rows) do
		quest = quest or row:IsShown() and row.data.kind ~= "zone" and row or nil
	end
	local Q = ns.Layout.quest
	local function middle(row, t)
		local b, r = T.box(ns, t, ns.F.list), T.box(ns, row, ns.F.list)
		return b.x + b.w / 2 - r.x
	end
	-- a chain icon on that row, as the list places it
	quest.chain:ClearAllPoints()
	quest.chain:SetPoint("LEFT", quest, "LEFT", ns.U(ns.Layout.row.wScroll - Q.padR - Q.box.w - Q.box.gap - Q.chain), 0)
	for _, zone in ipairs({ "Blackrock Depths", "Warsong Gulch" }) do
		local row = heading(ns, zone)
		for _, n in ipairs({ "2", "24" }) do
			row.count:SetText(n)
			T.near(middle(row, row.placeIcon), middle(quest, quest.chain), 0.02, zone .. ": under one another")
			local icon, count = T.box(ns, row.placeIcon, row), T.box(ns, row.count, row)
			T.ok(icon.x + icon.w < count.x, zone .. ": clear of a count of " .. n)
		end
	end
end)
-- a dungeon's icon out of line with the chain icons under it
T.catches("box.gap + Q.chain / 2", "box.gap + Q.chain")

T.test("a client without the quest log's portals: the map's", function()
	WOW.missingAtlas["questlog-questtypeicon-dungeon"] = true
	local ns = open({ "Blackrock Depths" })
	T.eq(tostring(select(3, parts(heading(ns, "Blackrock Depths"))):GetTexture()):match("([^\\]+)$"), "Dungeon")
end)
-- the larger portals asked for by their own name, which the game says it hasn't: /cql check fails for nothing
T.catches('"questlog-questtypeicon-" .. MARKS[name]:lower(),', '"questlog-questtypeicon-" .. MARKS[name]:lower() .. "-2x",', "a dungeon, a raid and a battleground")

T.test("your zone's: the icon in its own column on its colour, 'You are here' before it", function()
	local ns = open({ "Winterspring", "Molten Core" }, { db = { zoneFirst = true }, place = { sub = "", real = "Molten Core" } })
	local row = heading(ns, "Molten Core")
	T.ok(row.data.here, "yours")
	local _, tint, icon = parts(row)
	local at, tag = T.box(ns, icon, row), T.box(ns, row.hereTag, row)
	local L, side = ns.Layout, T.box(ns, row, row).w
	T.near(side - (at.x + at.w / 2), L.quest.padR + L.quest.box.w + L.quest.box.gap + L.quest.chain / 2, 0.02, "in its column")
	T.near(at.x - (tag.x + tag.w), L.headPlace.icon.gap, 0.02, "the tag just before it")
	T.near(at.y + at.h / 2, L.zone.h / 2 - L.here.up, 0.01, "in the middle of the heading's room in the card")
	T.near(tag.y + tag.h / 2, at.y + at.h / 2, 0.01, "the tag as high")
	T.ok(T.box(ns, tint[1], row).x < tag.x + tag.w, "on its colour")
	T.ok(row.hereTag.note:IsShown(), "its words")
end)
-- "You are here" over your dungeon's icon
T.catches(' row.markLeft and "mark" or', "")

T.test("a dungeon of yours whose long name ends at the tag: its pin alone, clear of the name", function()
	local LONG = "Tempel von Atal'Hakkar, unten" -- another language's
	local ns = open({ "Winterspring", LONG }, { db = { zoneFirst = true }, place = { sub = "", real = LONG } })
	local row, L = heading(ns, LONG), ns.Layout
	T.ok(row.data.here and row.placeIcon:IsShown(), "yours, with its icon")
	local f, name = row.hereTag, T.box(ns, row.name, row)
	local tag, pin = T.box(ns, f, row), T.box(ns, f.pin, row)
	T.ok(f:IsShown() and not f.note:IsShown(), "no words")
	T.near(pin.x + pin.w / 2, tag.x + tag.w / 2, 0.01, "the pin in its middle")
	T.ok(tag.x - (name.x + row.name:GetStringWidth() / L.k) >= L.zone.clear, "clear of the name")
end)
-- "You are here" over the end of a dungeon's long name
T.catches("L.zone.clear + w + ", "")

T.test("a dungeon not in the list: the game's plain painting, green if its quests say raid; one that is no such place: a map", function()
	local ns = open({ "New Hold" }, { quests = { ["New Hold"] = { name = "Quest 1", questLevel = 58, zoneOrSort = 40001 } } })
	T.eq(ns.HeadPlace("New Hold") and ns.HeadPlace("New Hold").pic, ns.Layout.headPlace.plain)
	T.eq(ns.HeadPlace("New Hold").k, 1)
	ns = open({ "New Hold" }, { tag = "Raid", quests = { ["New Hold"] = { name = "Quest 1", questLevel = 58, zoneOrSort = 40001 } } })
	T.eq(ns.HeadPlace("New Hold").k, 2, "its quests say raid")
	ns = open({ "Champions' Hall" })
	local p = ns.HeadPlace("Champions' Hall")
	T.ok(p and p.ui == 1452 and not p.pic, "its entrance's zone's map")
end)

T.test("a heading's row as a quest, or with Simple, keeps no picture; a zone's map after it is in colour", function()
	local ns = open({ "Blackrock Depths", "Winterspring" })
	local row = heading(ns, "Blackrock Depths")
	local art = parts(row)
	T.ok(art[1].grey > 0, "a little of its colour gone")
	ns.KeepSettings({ texHeads = "line" })
	local a, t, icon = parts(row)
	T.ok(#a == 0 and #t == 0 and icon and row.simple, "Simple: its icon alone")
	ns.KeepSettings({ texHeads = "map" })
	T.ok(select(3, parts(heading(ns, "Blackrock Depths"))), "back")
	local K, tiles = ns.ListKit, {}
	for i = 1, 12 do
		tiles[i] = 1452
	end
	WOW.mapArt[1452] = { layer = { layerWidth = 1002, layerHeight = 668, tileWidth = 256, tileHeight = 256 }, tiles = tiles } -- as the game's
	WOW.Fire("MAP_EXPLORATION_UPDATED")
	local r = { kind = "zone", zone = "Winterspring", open = true, count = 1 }
	K.FillMap(row, r)
	K.FillMark(row, r)
	a, t, icon = parts(row)
	T.ok(#a > 4 and #t == 0 and not icon, "a zone's: no icon")
	for _, piece in ipairs(row.map.pool) do
		T.ok(not piece:IsShown() or piece.grey == 0, "in full colour")
	end
	K.FillMap(row, nil)
	T.eq(#parts(row), 0, "a quest's: nothing")
end)
-- a zone's map after a dungeon keeps its faded colours
T.catches("greyed(t, grey or 0)", "greyed(t, grey or t.grey or 0)")
-- a zone's heading keeps a dungeon's icon
T.catches('SetShown(k ~= nil and as == "icon"', "Show(")

-- The user, 23 Dec 2026: "smoothing we can do animation wise whenever we're going over everything and to make it snappy again
-- ... and not like it's flickering like mad"; then, of the soft way in: "whenever I go down kind of quickly, it looks like it skips some".
T.test("a heading's light is there at once and goes softly, from where it is; at rest nothing runs", function()
	local ns = open({ "Winterspring", "Blackrock Depths" })
	local E, a, b = ns.Layout.rowFade, heading(ns, "Winterspring"), heading(ns, "Blackrock Depths")
	T.ok(a.map.cut and b.map.cut, "fixture: two headings with maps")
	local H = ns.Layout.rowLight.lines
	local function light(row)
		return row.map.hot or 0
	end
	local function at(row, v, what)
		local white, zone = ns.C.white, row.data.here and ns.C.hereName or ns.C.zone
		T.near(light(row), v, 1e-6, what .. ": its map")
		T.eq(row.hover:IsShown(), false, what .. ": nothing laid over it")
		for _, p in ipairs(row.map.lines) do
			T.near(p[1].lit[5], p[3] * (1 + (H.a - 1) * v), 1e-6, what .. ": its lines")
		end
		T.near(select(3, row.name:GetTextColor()), zone[3] + (white[3] - zone[3]) * v, 1e-6, what .. ": its name")
	end
	local function soft(v)
		return v * v * (3 - 2 * v)
	end
	local function onto(row, from)
		if from then
			WOW.mouseOver[from] = nil
			WOW.RunScript(from, "OnLeave")
		end
		if row then
			WOW.mouseOver[row] = true
			WOW.RunScript(row, "OnEnter")
		end
	end
	onto(a)
	at(a, 1, "all of it, no time gone by")
	onto(b, a)
	at(a, 1, "left: no jump")
	at(b, 1, "the next lit already")
	WOW.Advance(E.outT / 3)
	at(a, soft(2 / 3), "on its way out")
	WOW.Advance(E.outT / 3)
	at(a, soft(1 / 3), "nearly gone")
	onto(a, b)
	at(a, 1, "back on it: whole again")
	WOW.Advance(0.3)
	at(a, 1, "and it stays")
	at(b, 0, "the other at rest")
	local n, made, color = 0, 0, CreateColor
	local gradient = ns.Gradient
	CreateColor = function(...)
		made = made + 1
		return color(...)
	end
	ns.Gradient = function(...)
		n = n + 1
		return gradient(...)
	end
	WOW.Advance(1)
	T.eq(n, 0, "lit and still: nothing drawn")
	onto(b, a)
	WOW.Advance(0.3)
	T.ok(n > 0, "fixture: drawn as it moves on")
	T.eq(made, 0, "and not one new colour made for it")
	ns.Gradient, CreateColor = gradient, color
	-- the window hidden halfway: at rest when it shows again
	onto(nil, b)
	WOW.Advance(E.outT / 3)
	ns.Hide()
	WOW.Advance(0.05)
	at(b, 0, "hidden: out at once")
end)
-- a heading's light gone in one jump
T.catches("max(0, v - dt / L.rowFade.outT)", "0")
-- a white light over a heading's map
T.catches('row.kind == "zone" and row.map and row.map.cut and not row.map.cut.carved', "false")
-- a heading's lines unlit under the pointer
T.catches("1 + (H.a - 1) * v", "1")
-- every gradient makes two new colours
T.catches("first or CreateColor(1, 1, 1, 1), last or", "CreateColor(1, 1, 1, 1),")

-- The user, 23 Dec 2026: "whenever I go down kind of quickly, it looks like it skips some".
T.test("a quick sweep skips no heading: no strip between two takes no mouse, and those jumped over between two frames light", function()
	local ns = open({ "Winterspring", "Blackrock Depths", "Molten Core", "Stratholme" })
	local E, over = ns.Layout.rowFade, ns.U(ns.Layout.headMap.over)
	local a, b, c, d = heading(ns, "Winterspring"), heading(ns, "Blackrock Depths"), heading(ns, "Molten Core"), heading(ns, "Stratholme")
	local quest
	for _, row in ipairs(ns.F.rows) do
		if row:IsShown() and row.data.kind == "quest" then
			quest = quest or row
			T.same({ row:GetHitRectInsets() }, { 0, 0, 0, 0 }, "a quest's row: as it is")
		end
	end
	local function onto(row, from, late)
		WOW.mouseOver[from or a] = nil
		if from then
			WOW.RunScript(from, "OnLeave")
		end
		WOW.now = WOW.now + (late or 0)
		WOW.mouseOver[row] = true
		WOW.RunScript(row, "OnEnter")
	end
	local function lit(...)
		local out = {}
		for i, row in ipairs({ a, b, c, d }) do
			out[i] = row.glow or 0
		end
		T.same(out, { ... })
	end
	onto(a)
	onto(c, a) -- between two frames, over a quest, b and a quest
	lit(1, 1, 1, 0)
	T.eq(quest.hover:IsShown(), false, "a quest jumped over: dark")
	WOW.Advance(E.outT / 2)
	T.near(b.glow, 0.5, 1e-6, "let go like one pointed at")
	WOW.Advance(0.3)
	lit(0, 0, 1, 0)
	onto(a, c) -- and up
	lit(1, 1, 1, 0)
	WOW.Advance(0.3)
	onto(c, a, 0.2)
	T.eq(b.glow, 0, "away for a while in between: not jumped over")
	WOW.Advance(0.3)
	onto(d, c)
	WOW.Advance(0.3)
	onto(a, d)
	lit(1, 0, 0, 1) -- further than a hand goes between two frames
	WOW.Advance(0.3)
	-- folded, each one's mouse area reaches the next's, but for what room the layout leaves between their maps (none while they lie flush)
	local bare = math.max(0, ns.U(ns.Layout.zone.above) - 2 * over)
	for _, zone in ipairs({ "Winterspring", "Blackrock Depths", "Molten Core", "Stratholme" }) do
		ns.cdb.closed[zone] = true
	end
	ns.RenderList()
	WOW.Advance(0.3)
	local foot
	for _, zone in ipairs({ "Winterspring", "Blackrock Depths", "Molten Core", "Stratholme" }) do
		local row = heading(ns, zone)
		local _, top, _, low = WOW.AbsRect(row)
		local _, _, up, down = row:GetHitRectInsets()
		T.near(up, -over, 1e-6, "as far as its map")
		T.ok(not foot or foot - (top - up) <= bare + 1e-6, "no strip over " .. zone)
		foot = low + down
	end
	-- pointed at in its map's 3 px past the row, a redraw keeps it lit (the client's IsMouseOver leaves the hit area's out)
	local row = heading(ns, "Molten Core")
	WOW.mouseOver = {}
	WOW.RunScript(row, "OnEnter")
	function row:IsMouseOver(up, down)
		return (up or 0) >= over and (down or 0) <= -over
	end
	ns.RenderList()
	WOW.Advance(0.05)
	T.eq(row.glow, 1, "still lit after a redraw")
end)
-- a strip between two headings takes no mouse
T.catches("row:SetHitRectInsets(0, 0, -over, -under)", "")
-- a quick sweep skips the headings it jumps over
T.catches("(r.y - a) * (r.y - b) < 0", "false")
-- a redraw darkens a heading pointed at by its map's edge
T.catches("row.past or 0, -(row.under or 0), 0, 0", "")

----------------------------------------
-- Carved stone (round 70, 24 Dec 2026)
----------------------------------------
-- What a heading with it shows, by its place on the band: its grooves' dark and light lines, the ground it lies on (each piece's colour
-- at its left, `a`, and its right, `b`), its thin lines, the stone's marks and the shade on it.
local function carved(ns, row)
	local over, dark, light, band, lines, marks, shade = ns.Layout.headMap.over, {}, {}, {}, {}, {}, {}
	local by = { [-8] = band, [-6] = marks, [-5] = shade, [-3] = lines }
	for _, t in ipairs(row.map and row.map.pool or {}) do
		if t:IsShown() then
			local b, g = T.box(ns, t, row), t._calls.SetGradient
			b.y, b.file, b.a, b.b, b.coords = b.y + over, tostring(t:GetTexture()), g[2], g[3], t._calls.SetTexCoord
			local to = by[t.sub] or b.a.r == 0 and dark or light
			to[#to + 1] = b
		end
	end
	table.sort(band, function(a, b)
		return a.x < b.x
	end)
	table.sort(dark, function(a, b)
		return a.y > b.y -- the foot's first
	end)
	return dark, light, band, lines, marks, shade
end

-- The pieces' area together, and their top; each must be solid, and start in the colour the one before it ends in.
local function solid(band)
	local area, top = 0, math.huge
	for k, b in ipairs(band) do
		area, top = area + b.w * b.h, math.min(top, b.y)
		T.ok(b.a.a == 1 and b.b.a == 1, "nothing shows through")
		if band[k + 1] and band[k + 1].x > b.x + 0.01 and band[k + 1].y == b.y then
			T.near(b.b.g, band[k + 1].a.g, 1e-6, "no step")
		end
	end
	return area, top
end

local function rgb(c)
	return { c.r, c.g, c.b }
end

local function inked(ns, row, k)
	local c, z = row.count._color, ns.C.zone
	T.near(c[1], z[1] * k, 1e-6, "its count")
	T.near(c[3], z[3] * k, 1e-6, "its count")
end

T.test("Carved stone: what a heading lies on: a zone's one stone in every theme, much lighter than the list; a dungeon's its own colour, deeper; a near one lighter", function()
	local ns = open({ "Winterspring" })
	local Logic, V, tint = ns.Logic, ns.Layout.headCarve, ns.Layout.headPlace.tint
	local function light(c)
		return Logic.Lightness(c)
	end
	T.near(light({ 1, 1, 1 }), 100, 0.01)
	T.near(light({ 0, 0, 0 }), 0, 0.01)
	T.near(Logic.Apart({ 1, 1, 1 }, { 0, 0, 0 }), 100, 0.01)
	local brown, green = Logic.AtLightness({ 0.3, 0.24, 0.17 }, 16), Logic.AtLightness({ 0.14, 0.3, 0.2 }, 16)
	T.near(light(brown), 16, 0.01, "as light as asked")
	local function lit(want, why, ...)
		local a, b = Logic.CarvedGround(V, ...)
		T.near(light(a), want[1], 0.01, why .. ": its left")
		T.near(light(b), want[2], 0.01, why .. ": its right")
		return a, b
	end
	local zone = lit({ 37, 44 }, "open", brown, nil, true, false, 1)
	lit({ 33, 41 }, "folded", brown, nil, false, false, 1)
	lit({ 33, 43 }, "your card's: deeper", brown, nil, true, true, 1)
	lit({ 28, 36 }, "never near black", { 0, 0, 0 }, nil, false, false, 1)
	lit({ 44, 44 }, "on the lightest list, light letters still show", Logic.AtLightness(brown, 40), nil, true, false, 1)
	local pine = Logic.CarvedGround(V, green, nil, true, false, 1)
	T.ok(Logic.Apart(pine, zone) < Logic.Apart(Logic.AtLightness(brown, 37), Logic.AtLightness(green, 37)) / 2, "a green theme's the same stone")
	T.ok(pine[2] - pine[1] > zone[2] - zone[1] + 0.02, "with a hint of its green")
	local a, b = lit({ 16, 29 }, "a dungeon's", brown, tint[1], true, false, 1)
	T.ok(a[3] > a[1] * 1.5 and b[3] > b[1] * 1.5, "blue from end to end")
	T.near(Logic.Apart(a, (Logic.CarvedGround(V, green, tint[1], true, false, 1))), 0, 0.01, "in a green theme the same blue")
	local near = Logic.CarvedGround(V, green, tint[2], true, false, 1)
	T.near(light(near), 22, 0.01, "a raid's green there: lighter")
	T.ok(near[2] - near[1] > 0.12, "and more of its green")
	for at, open in ipairs({ false, true }) do
		for k = 1, 3 do
			local l, r = Logic.CarvedGround(V, Logic.AtLightness(green, 34), tint[k], open, false, 1)
			T.ok(light(l) <= V.top[at][1] + 0.01 and light(r) <= V.top[at][2] + 0.01, "never too light for its name")
			for _, m in ipairs({ brown, green }) do
				local z1, z2 = Logic.CarvedGround(V, m, nil, open, false, 1)
				l, r = Logic.CarvedGround(V, m, tint[k], open, false, 1)
				T.ok(light(z1) - light(l) > 9.9 and light(z2) - light(r) > 9.9, "told apart by their light alone")
			end
		end
	end
	local half, under = Logic.CarvedGround(V, brown, tint[1], true, false, 0.5), lit({ 26.5, 31.5 }, "Strength 45: half as much lighter", brown, nil, true, false, 0.5)
	T.near(half[3], (a[3] + under[3]) / 2, 1e-6, "Strength 45: halfway to a zone's")
end)
-- a raid's heading lost in a green theme
T.catches("V.near.up * near +", "")
-- a zone's heading green in Pine, near a raid's
T.catches("Logic.Between(V.stone, stone, V.keep)", "stone")

T.test("Carved stone: a groove at every heading's foot, edge to edge, no picture; solid down to it, its stone and shade over all of it; a thin line over and under", function()
	local ns = open({ "Winterspring", "Blackrock Depths", "Molten Core", "Warsong Gulch" }, { db = { texHeads = "carve" } })
	local L = ns.Layout
	local V, P, h = L.headCarve, L.headPlace, L.zone.h + 2 * L.headMap.over
	for zone, k in pairs({ Winterspring = 0, ["Blackrock Depths"] = 1, ["Molten Core"] = 2, ["Warsong Gulch"] = 3 }) do
		local row = heading(ns, zone)
		for at, open in ipairs({ true, false }) do
			at = 3 - at
			local dark, light, band, lines, marks, shade = carved(ns, row)
			T.eq(#dark .. " " .. #light, (row.data.below and 2 or 1) .. " 1", zone .. ": one groove, and a dark line over it under a zone's quests")
			T.near(light[1].y + light[1].h, h, 0.05, "to its foot")
			T.near(dark[1].y + dark[1].h, light[1].y, 0.01, "the dark right over the light")
			T.near(dark[1].h, 2 * light[1].h, 0.01, "twice as thick")
			T.ok(dark[1].x <= 0.01 and dark[1].w >= L.ls.w - 0.01 and light[1].w == dark[1].w, "edge to edge")
			T.near(dark[1].a.a, V.dark, 1e-6)
			T.near(light[1].a.a, V.light, 1e-6)
			T.eq(#parts(row), 0, "no picture")
			local area, top = solid(band)
			T.near(area, dark[1].w * (dark[1].y - top), 0.1, "all of it, down to the groove, not under it")
			local icon = row.placeIcon and row.placeIcon:IsShown() or false
			T.eq(#band .. " " .. #lines .. " " .. tostring(icon), "3 4 " .. tostring(k > 0), zone .. ": its ground, its lines and its icon")
			T.eq(#marks .. #shade, "11", "the stone's marks and its shade")
			for _, b in ipairs({ marks[1], shade[1] }) do
				T.ok(math.abs(b.y - top) < 0.01 and math.abs(b.w * b.h - area) < 0.1, "over all of its ground, no further")
			end
			T.ok(marks[1].file:find("HeadStone", 1, true) and shade[1].file:find("CornerShade", 1, true), "in the stone's picture")
			T.near(marks[1].a.a, V.marks.a, 1e-6)
			T.near(shade[1].a.a, V.shade, 1e-6)
			inked(ns, row, V.count[at])
			local l, r = rgb(band[1].a), rgb(band[3].b)
			local lit, foot = k > 0 and V.own[at] or V.plain[at], 0
			T.near(ns.Logic.Lightness(r) - ns.Logic.Lightness(l), lit[2] - lit[1], 0.6, "lighter to the right")
			for _, b in ipairs(lines) do
				foot = math.max(foot, b.y + b.h)
				T.ok(b.y < 0.05 or math.abs(b.y + b.h - dark[1].y) < 0.05, "over it or right over the groove")
				T.near(b.a.r, (P.line[k] or ns.C.zoneRule)[1], 1e-6, "its kind's line, or the list's gold")
			end
			T.near(foot, dark[1].y, 0.05)
			if k > 0 then
				local own = P.tint[k]
				for i = 1, 3 do
					for j = 1, 3 do
						T.ok(own[i] <= own[j] + 0.1 or l[i] > l[j] and r[i] > r[j], "its kind's colour at both ends")
					end
				end
			end
			if open then
				row:Click()
				WOW.Advance(1)
				row = heading(ns, zone)
				T.ok(not row.data.open, "fixture: folded")
			end
		end
	end
end)

T.test("Carved stone: a heading right under another zone's quests has the groove's dark line over it, gone as those fold; each zone's stone its own, always the same", function()
	local ns = open({ "Winterspring", "Molten Core", "Tanaris" }, { db = { texHeads = "carve" } })
	local V, at, zones = ns.Layout.headCarve, {}, {}
	local function over(zone)
		local row = heading(ns, zone)
		local dark, _, _, _, marks = carved(ns, row)
		at[zone] = at[zone] or marks[1].coords
		T.eq(table.concat(marks[1].coords, " "), table.concat(at[zone], " "), "the same marks each time")
		T.eq(#dark == 2, row.data.below or false, zone .. ": the dark line right under open quests alone")
		if dark[2] then
			T.near(dark[2].y + dark[2].h, 0, 0.05, "right over it")
			T.near(dark[2].h, dark[1].h, 0.01, "as thick as the groove's")
			T.near(dark[2].w, dark[1].w, 0.01, "as wide")
			T.near(dark[2].a.a, V.dark, 1e-6, "as dark")
		end
		return #dark == 2
	end
	for _, r in ipairs(ns.rows) do
		if r.kind == "zone" then
			zones[#zones + 1] = r.zone
		end
	end
	T.ok(not over(zones[1]), "the list's first")
	T.ok(over(zones[2]) and over(zones[3]), "under open quests")
	heading(ns, zones[1]):Click()
	WOW.Advance(1)
	T.ok(not over(zones[2]), "under a folded heading, which ends in its own groove")
	T.ok(over(zones[3]), "the next one's stays")
	heading(ns, zones[1]):Click()
	WOW.Advance(1)
	T.ok(over(zones[2]), "and back")
	WOW.place = { sub = "", real = zones[1] }
	ns.KeepSettings({ zoneFirst = true })
	WOW.Advance(1)
	T.ok(not over(zones[2]), "under your zone's card, which has its own edge")
	ns.KeepSettings({ zoneFirst = false })
	WOW.Advance(1)
	T.ok(over(zones[2]), "the card gone: there")
	-- the same row, its quests folded away over it with nothing else of it changed
	local row = heading(ns, zones[2])
	local r = {}
	for k, v in pairs(row.data) do
		r[k] = v
	end
	T.eq(#carved(ns, row), 2, "fixture: the line there")
	r.below = nil
	ns.ListKit.FillMap(row, r)
	T.eq(#carved(ns, row), 1, "gone: under open quests alone")
	ns.ListKit.FillMap(row, row.data)
	T.ok(at[zones[1]][1] ~= at[zones[2]][1] and at[zones[2]][1] ~= at[zones[3]][1], "not one stone on them all")
	for _, c in pairs(at) do
		for _, v in ipairs(c) do
			T.ok(v >= 0 and v <= 1, "inside the picture: nothing smeared")
		end
	end
end)
-- the dark line over a heading left when the quests above it fold
T.catches("and m.r.below == r.below", "")
-- every carved heading the same piece of stone
T.catches('spot(m.r.zone or "")', 'spot("")')

T.test("a picture heading's lines are whole pixels thick at every window scale", function()
	for _, look in ipairs({ "map", "paper", "carve" }) do
		local ns = open({ "Winterspring", "Molten Core" }, { db = { texHeads = look } })
		local seen = {}
		for _, scale in ipairs({ 80, 120, 100 }) do
			ns.KeepSettings({ scale = scale })
			WOW.Advance(1)
			local thick = ns.U(ns.Thick(ns.Layout.headMap.line.h))
			seen[#seen + 1] = thick
			for _, zone in ipairs({ "Winterspring", "Molten Core" }) do
				local n = 0
				for _, t in ipairs(heading(ns, zone).map.pool) do
					if t:IsShown() and math.abs(t:GetHeight() - thick) < 1e-6 then
						n = n + 1
					end
				end
				T.ok(n >= 2, look .. " " .. zone .. " at " .. scale .. "%: over and under it")
			end
		end
		T.ok(seen[1] ~= seen[2], "fixture: not one thickness at them all")
	end
end)
-- picture headings' lines keep the old scale's thickness
T.catches("m.px == ns.Pixel() and ", "")

T.test("Carved stone: a heading on a row another zone had just before has its own stone", function()
	local names = { "Winterspring", "Tanaris", "Azshara" }
	local ns = open(names, { db = { texHeads = "carve" } })
	local own = {}
	for _, zone in ipairs(names) do
		local _, _, _, _, marks = carved(ns, heading(ns, zone))
		own[zone] = table.concat(marks[1].coords, " ")
	end
	local first = ns.F.rows[1]
	for i, zone in ipairs(names) do
		ns.SetSearch("Quest " .. i)
		WOW.Advance(1)
		T.ok(heading(ns, zone) == first, "fixture: the first row")
		local _, _, _, _, marks = carved(ns, first)
		T.eq(table.concat(marks[1].coords, " "), own[zone], zone)
	end
end)
-- a carved heading with the stone of the zone before
T.catches("and (not cut.carved or m.r.zone == r.zone) ", "")

T.test("Carved stone: the list's darkness, its background, the theme and Strength each show at once; back to a map, none of it stays", function()
	local ns = open({ "Winterspring", "Blackrock Depths" }, { db = { schema = 4, texHeads = "carve", texList = "coll", listLight = 75 } })
	local row, zone, V, Logic = heading(ns, "Blackrock Depths"), heading(ns, "Winterspring"), ns.Layout.headCarve, ns.Logic
	local function ground(r)
		local _, _, band = carved(ns, r)
		solid(band)
		return rgb(band[1].a), rgb(band[#band].b)
	end
	local was, own = ground(zone), ground(row)
	ns.KeepSettings({ listLight = 20 })
	T.ok(Logic.Lightness(ground(zone)) < Logic.Lightness(was) - 2, "as dark as the list is now")
	T.ok(Logic.Lightness(ground(row)) < Logic.Lightness(own) - 2, "a dungeon's too")
	ns.KeepSettings({ listLight = 75 })
	ns.KeepSettings({ texList = "smooth" })
	T.ok(Logic.Apart(ground(zone), was) > 1, "on the smooth ground: its colour")
	ns.KeepSettings({ texList = "coll" })
	T.near(Logic.Apart(ground(zone), was), 0, 1e-6, "and back")
	ns.SetLook("pine")
	WOW.Advance(1)
	row, zone = heading(ns, "Blackrock Depths"), heading(ns, "Winterspring")
	local pine = ground(zone)
	T.ok(Logic.Apart(pine, was) > 0.5 and Logic.Apart(pine, was) < 6, "a green theme: a hint of it, still stone")
	T.ok(Logic.Apart(ground(row), own) < 4, "a dungeon's hardly changes")
	inked(ns, zone, V.count[2])
	ns.SetLook("classic")
	WOW.Advance(1)
	row, zone = heading(ns, "Blackrock Depths"), heading(ns, "Winterspring")
	ns.KeepSettings({ texHeadsStrong = 45 })
	local dark, light, band, lines, marks, shade = carved(ns, row)
	solid(band)
	T.near(dark[1].a.a, V.dark / 2, 1e-6, "half as strong")
	T.near(marks[1].a.a, V.marks.a / 2, 1e-6)
	T.near(shade[1].a.a, V.shade / 2, 1e-6)
	T.near(light[1].a.a, V.light / 2, 1e-6)
	T.near(lines[#lines].b.a, V.line.a[2] / 2, 1e-6)
	WOW.mouseOver[row] = true
	WOW.RunScript(row, "OnEnter")
	T.ok(row.hover:IsShown(), "lit")
	T.near(T.box(ns, row.hover, row).h, ns.Layout.zone.h + 2 * ns.Layout.headMap.over, 0.01, "the whole band")
	WOW.mouseOver[row] = nil
	WOW.RunScript(row, "OnLeave")
	WOW.Advance(1)
	T.ok(not row.hover:IsShown())
	ns.KeepSettings({ texHeads = "map" })
	row = heading(ns, "Blackrock Depths")
	T.ok(#parts(row) > 0 and row.map.top == nil, "its painting")
	T.near(row.count._color[1], ns.C.count[1], 1e-6, "its count as it was")
	WOW.RunScript(row, "OnEnter")
	T.ok(not row.hover:IsShown(), "which lights itself again")
	ns.KeepSettings({ texHeads = "carve" })
	row = heading(ns, "Winterspring")
	dark, light, band, lines = carved(ns, row)
	T.eq(#light .. #band .. #lines, "134", "and back")
	ns.KeepSettings({ texHeads = "line" })
	row = heading(ns, "Winterspring")
	T.near(row.count._color[1], ns.C.count[1], 1e-6, "Simple: its count as it was")
	dark, light, band, lines = carved(ns, row)
	T.eq(#dark + #light + #band + #lines, 0, "and nothing behind it")
end)
-- a carved heading left on the list's old ground
T.catches(" and m.on == on\n", "\n")
-- a carved heading's count kept by Simple
T.catches("\t\t\tK.InkCount(row)\n", "")

T.test("Carved stone on your card: solid, round where the card is, a line under a dungeon's alone, no groove where the heading ends it; the sort panel in full", function()
	local ns = open({ "Winterspring", "Molten Core" }, { db = { zoneFirst = true }, place = { sub = "", real = "Molten Core" } })
	local cuts = heading(ns, "Molten Core").map.cuts
	T.ok(tostring(cuts.cap:GetTexture()):find("CardCornerTop", 1, true), "fixture: Zone map cuts its picture to the card's corner")
	ns.KeepSettings({ texHeads = "carve" })
	local row, C = heading(ns, "Molten Core"), ns.Layout.here.card
	T.ok(not tostring(row.map.cuts.cap:GetTexture()):find("CardCorner", 1, true), "round already: not cut again")
	T.ok(row.data.here and row.data.cap, "yours, the card's first")
	local function corners(band)
		local n = 0
		for _, b in ipairs(band) do
			if b.file:find("BadgePill", 1, true) then
				n = n + 1
				T.near(b.w, C.round, 0.01, "as round as the card")
			end
		end
		return n
	end
	local w, h = ns.Layout.list.w - 2 * C.pad, ns.Layout.zone.h + 2 * ns.Layout.headMap.over
	-- (its stone and its shade: in from the card's side at its corners, the whole width between them)
	local function steps(list)
		local y1, y2, whole = math.huge, 0, 0
		for _, b in ipairs(list) do
			y1, y2 = math.min(y1, b.y), math.max(y2, b.y + b.h)
			whole = whole + (b.w > w - 0.01 and b.h or 0)
		end
		for _, b in ipairs(list) do
			local round = b.y < y1 + 0.01 or row.data.foot and b.y + b.h > y2 - 0.01
			T.ok(math.abs(b.x * 2 + b.w - w - 2 * list[1].x) < 0.01 and (not round or b.w < w - 0.8 * C.round), "clear of the round corners")
		end
		return whole > 0.6 * h
	end
	local dark, light, band, lines, marks, shade = carved(ns, row)
	T.eq(corners(band), 2, "at its top")
	T.ok(steps(marks) and steps(shade), "its stone and shade over it")
	T.near(dark[1].w, w, 0.01, "the groove as wide as the card")
	local area, top = solid(band)
	T.near(area, w * (dark[1].y - top), 0.1, "nothing left out, nothing twice")
	T.eq(#lines, 2, "one line")
	T.near(lines[1].y + lines[1].h, dark[1].y, 0.05, "under it")
	row:Click()
	WOW.Advance(1)
	row = heading(ns, "Molten Core")
	T.ok(row.data.foot, "fixture: folded, it ends the card")
	dark, light, band, lines, marks, shade = carved(ns, row)
	T.eq(#dark + #light + #lines, 0, "the card's own edge is there")
	T.eq(corners(band), 4, "round all round")
	T.near((solid(band)), w * h, 0.1)
	T.ok(steps(marks) and steps(shade), "and there")
	ns.ListKit.ToggleSortPanel()
	T.ok(#parts(ns.F.sortPanel.strips.raid.row) > 0, "the sort panel's groups keep their pictures")
end)
-- a carved heading's colour cut to the card's corner twice
T.catches("cut.carved and SQUARE or m.", "")
-- a groove under a heading that ends the card
T.catches("if not m.r.foot then", "if true then")
-- a carved heading's stone over the card's round corner
T.catches("{ in1, 0, t }", "{ 0, 0, t }")
