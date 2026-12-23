-- headplace (round 46, 23 Dec 2026, docs/decisions/panel-texture.md): a dungeon's, a raid's or a battleground's heading:
-- which it is, its own painting and picture, its kind's colour over the right side only, its icon before the count
-- (UI/List/HeadPlace.lua, HeadMap.lua, HeadRules.lua; L.headPlace).
local TOL = 1e-6
local AREAS = { [1584] = "Blackrock Depths", [2717] = "Molten Core", [3277] = "Warsong Gulch", [16606] = "Darkspear Islands", [16611] = "Ruins of Lordaeron",
	[2918] = "Champions' Hall", [2017] = "Stratholme", [40001] = "New Hold", [618] = "Winterspring" }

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
	T.FakeQuestie({ extra = extra, zones = { ui = { [618] = 1452 }, dungeons = { [1584] = { "Blackrock Depths" }, [2717] = { "Molten Core" }, [2017] = { "Stratholme" },
		[2918] = { "Champions' Hall", { { 618, 50, 50 } } }, [40001] = { "New Hold" } } } })
	WOW.areaNames = AREAS
	WOW.mapInfo = { [1452] = { name = "Winterspring", mapType = 3 } }
	WOW.mapArt[1452] = { layer = { layerWidth = 1004, layerHeight = 669, tileWidth = 1004, tileHeight = 669 }, tiles = { 1452 } }
	WOW.place, WOW.player.faction = opts.place, opts.side or "Alliance"
	local ns = T.Load({ db = opts.db or {}, cdb = {} })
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
	for zone, want in pairs({ ["Blackrock Depths"] = { "BlackrockDepths", 1, "questlog-questtypeicon-dungeon-2x" }, ["Molten Core"] = { "MoltenCore", 2, "questlog-questtypeicon-raid-2x" },
		["Warsong Gulch"] = { "PlaceArt", 3, "UI-PVP-Alliance" }, ["Darkspear Islands"] = { "PlaceArt", 3, "UI-PVP-Alliance" },
		["Ruins of Lordaeron"] = { "PlaceArt", 1, "questlog-questtypeicon-dungeon-2x" } }) do
		local row = heading(ns, zone)
		local art, tint, icon = parts(row)
		T.ok(#art > 0 and tostring(art[1]:GetTexture()):find(want[1], 1, true), zone .. ": its painting")
		T.ok(#tint > 0, zone .. ": its colour")
		local from = fades(tint[1])
		T.near(from.b / from.r, tints[want[2]][3] / tints[want[2]][1], 1e-3, zone .. ": its kind's colour")
		T.ok(icon, zone .. ": its icon")
		T.eq(icon:GetAtlas() or tostring(icon:GetTexture()):match("([^\\]+)$"), want[3], zone .. ": its kind's icon")
		T.ok(not row.rule:IsShown(), zone .. ": no thin line")
	end
	local art, tint, icon = parts(heading(ns, "Winterspring"))
	T.ok(#art > 0 and #tint == 0 and not icon, "a zone: its map alone")
	T.ok(heading(ns, "Cooking").rule:IsShown(), "neither: the thin line")
end)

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
	local strong = ns.Tex("heads", "strong") / 100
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
		T.ok(at[4] and at[4] >= 0.4 and at[4] <= 0.7, "a map's: " .. ui)
	end
	for area, pic in pairs(L.headPlace.at) do
		T.ok(pic.none or pic.list and pic.list >= 0.7 and pic.list * L.headPlace.dim * L.headMap.hot <= 2, "a painting's: " .. area)
	end
	local z = lights(heading(ns, "Winterspring"))
	T.near(z[1].c.r, L.headMap.at[1452][4], TOL, "Winterspring, light by itself, held down")
	-- a dark one: what is over whole in a second pass, adding
	local want, row = L.headPlace.at[2017].list * L.headPlace.dim, heading(ns, "Stratholme")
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

T.test("\"Old paper\": a map with little colour, all of it back under the pointer; a dungeon's painting and your card's as they were", function()
	local ns = open({ "Blackrock Depths", "Winterspring" })
	local L, P = ns.Layout, ns.Layout.headMap.paper
	local plain, stone = lights(heading(ns, "Winterspring")), lights(heading(ns, "Blackrock Depths"))
	T.eq(plain[1].grey, 0, "Zone map: in colour")
	ns.SetTex("heads", "look", "paper")
	WOW.Advance(1)
	local row = heading(ns, "Winterspring")
	T.ok(not row.rule:IsShown() and row.map.cut, "its map still")
	local dim = L.headMap.at[1452][4]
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
	ns = open({ "Winterspring", "Blackrock Depths" }, { place = { sub = "", real = "Winterspring" }, db = { zoneFirst = true, zoneHold = true, texHeads = "paper" } })
	row = heading(ns, "Winterspring")
	T.ok(row.data.here, "fixture: your zone's card")
	T.eq(lights(row)[1].grey, 0, "your card's map keeps its colours")
end)

T.test("your card in a dungeon keeps the colour and lines it was picked with", function()
	local ns = open({ "Blackrock Depths", "Winterspring" }, { place = { sub = "", real = "Blackrock Depths" }, db = { zoneFirst = true, zoneHold = true } })
	local row, P = heading(ns, "Blackrock Depths"), ns.Layout.headPlace
	T.ok(row.data.here, "fixture: your zone's card")
	local _, tint = parts(row)
	local c = fades(tint[1])
	T.near(c.b / c.r, math.min(1, P.mineTint[1][3] * P.mineDim) / (P.mineTint[1][1] * P.mineDim), TOL, "its colour")
	T.near(select(2, fades(row.map.lines[1][1])).a, P.line.mine * ns.Tex("heads", "strong") / 100, TOL, "its line")
end)

T.test("a battleground's icon is your own side's PvP badge, neither side's before you have one", function()
	for side, badge in pairs({ Alliance = "Alliance", Horde = "Horde", Neutral = "FFA" }) do
		local ns = open({ "Warsong Gulch" }, { side = side })
		local _, _, icon = parts(heading(ns, "Warsong Gulch"))
		T.eq(tostring(icon:GetTexture()):match("([^\\]+)$"), "UI-PVP-" .. badge, side)
	end
end)

T.test("the colour lies over the painting's right side only, clear where it starts, and on to the heading's end", function()
	local ns = open({ "Blackrock Depths" })
	local row, U, W, w = heading(ns, "Blackrock Depths"), ns.U, ns.Layout.headPlace.win, ns.Layout.ls.w
	local art, tint, icon = parts(row)
	local function x(t)
		return T.box(ns, t, row).x
	end
	T.near(x(tint[1]), U(w - W.right - W.turn), 0.01, "from the painting's turn")
	T.eq(fades(tint[1]).a, 0, "clear there")
	T.ok(x(art[1]) < x(tint[1]), "the painting alone before it")
	T.eq(fades(art[1]).a, 0, "the painting out of the panel")
	local last = tint[#tint]
	T.near(x(last) + last:GetWidth(), U(w), 0.01, "to the end")
	T.ok(x(icon) > x(tint[1]) and x(icon) + icon:GetWidth() < T.box(ns, row.count, row).x, "the icon on it, before the count")
end)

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

T.test("a client without the big portals: the small ones, else the map's", function()
	WOW.missingAtlas["questlog-questtypeicon-dungeon-2x"] = true
	local ns = open({ "Blackrock Depths" })
	T.eq(select(3, parts(heading(ns, "Blackrock Depths"))):GetAtlas(), "questlog-questtypeicon-dungeon")
	WOW.missingAtlas["questlog-questtypeicon-dungeon"] = true
	ns = open({ "Blackrock Depths" })
	T.eq(tostring(select(3, parts(heading(ns, "Blackrock Depths"))):GetTexture()):match("([^\\]+)$"), "Dungeon")
	WOW.missingAtlas["questlog-questtypeicon-dungeon-2x"], WOW.missingAtlas["questlog-questtypeicon-dungeon"] = nil, nil
end)

T.test("your zone's: the icon in its own column on its colour, 'You are here' before it", function()
	local ns = open({ "Winterspring", "Molten Core" }, { db = { zoneFirst = true, zoneHold = true }, place = { sub = "", real = "Molten Core" } })
	local row = heading(ns, "Molten Core")
	T.ok(row.data.here, "yours")
	local _, tint, icon = parts(row)
	local at, tag = T.box(ns, icon, row), T.box(ns, row.hereTag, row)
	local L, side = ns.Layout, T.box(ns, row, row).w
	T.near(side - (at.x + at.w / 2), L.quest.padR + L.quest.box.w + L.quest.box.gap + L.quest.chain / 2, 0.02, "in its column")
	T.near(at.x - (tag.x + tag.w), L.headPlace.icon.gap, 0.02, "the tag just before it")
	T.ok(T.box(ns, tint[1], row).x < tag.x + tag.w, "on its colour")
end)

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

T.test("a heading's row as a quest, or with Thin line, keeps neither painting nor icon; a zone's map after it is in colour", function()
	local ns = open({ "Blackrock Depths", "Winterspring" })
	local row = heading(ns, "Blackrock Depths")
	local art = parts(row)
	T.ok(art[1].grey > 0, "a little of its colour gone")
	ns.SetTex("heads", "look", "line")
	local a, t, icon = parts(row)
	T.ok(#a == 0 and #t == 0 and not icon and row.rule:IsShown(), "Thin line")
	ns.SetTex("heads", "look", "map")
	T.ok(select(3, parts(heading(ns, "Blackrock Depths"))), "back")
	local K = ns.ListKit
	K.FillMap(row, { kind = "zone", zone = "Winterspring", open = true, count = 1 })
	a, t, icon = parts(row)
	T.ok(#a > 0 and #t == 0 and not icon, "a zone's: no icon")
	for _, piece in ipairs(row.map.pool) do
		T.ok(not piece:IsShown() or piece.grey == 0, "in full colour")
	end
	K.FillMap(row, nil)
	T.eq(#parts(row), 0, "a quest's: nothing")
end)
