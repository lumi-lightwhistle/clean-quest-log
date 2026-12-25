-- heremap (rounds 46 and 53, the user's picks "4" and "5b", 23 Dec 2026, docs/decisions/zone-first.md): your zone's card with
-- its heading's picture carried on down behind its quests, drawn in the card's brown and fading, held or scrolling: a zone's
-- map, a dungeon's big painting; its colours stay in the heading (UI/List/HereMap.lua, HeadMap.lua; L.headMap, L.headPlace).
local TOL = 1e-6
local AREAS = { [1584] = "Blackrock Depths", [2057] = "Scholomance", [3277] = "Warsong Gulch", [618] = "Winterspring" }

-- `zones`: { name, how many quests } each; you stand in opts.place.
local function open(zones, opts)
	local spec, id = {}, 90000
	for i, z in ipairs(zones) do
		spec[i] = { name = z[1] }
		for n = 1, z[2] do
			id = id + 1
			spec[i][n] = { id = id, title = "Quest " .. id, level = 58, desc = "x", obj = "y", xp = 500,
				objectives = { { "Thing slain", 1, 8 } } }
		end
	end
	T.MockLog()
	WOW.SetLog(spec)
	T.FakeQuestie({ extra = {}, zones = { ui = { [618] = 1452 }, dungeons = { [1584] = { "Blackrock Depths" },
		[2057] = { "Scholomance" } } } })
	WOW.areaNames = AREAS
	WOW.mapInfo = { [1452] = { name = "Winterspring", mapType = 3 }, [1421] = { name = "Silverpine Forest", mapType = 3 },
		[1427] = { name = "Searing Gorge", mapType = 3 } }
	for ui in pairs(WOW.mapInfo) do
		WOW.mapArt[ui] = { layer = { layerWidth = 1004, layerHeight = 669, tileWidth = 1004, tileHeight = 669 }, tiles = { ui } }
	end
	if opts.explored then
		WOW.Explore(1452)
	end
	WOW.place = opts.place
	local db = { zoneFirst = true }
	for k, v in pairs(opts.db or {}) do
		db[k] = v
	end
	local ns = T.Load({ db = db, cdb = opts.cdb or {} })
	ns.Show()
	WOW.Advance(1)
	return ns, ns.F.listHeld and ns.F.listHeld:IsShown() and ns.F.listHeld or ns.F.hereFlow
end

local function heading(ns, zone)
	for _, rows in ipairs({ ns.F.listHeld and ns.F.listHeld.rows or {}, ns.F.rows }) do
		for _, row in ipairs(rows) do
			if row:IsShown() and row.data and row.data.kind == "zone" and row.data.zone == zone then
				return row
			end
		end
	end
	T.fail("no heading " .. zone)
end

-- A pool's shown pieces whose file has `f` in its name.
local function shown(pool, f)
	local out = {}
	for _, t in ipairs(pool or {}) do
		if t:IsShown() and tostring(t:GetTexture()):find(f, 1, true) then
			out[#out + 1] = t
		end
	end
	return out
end

-- Both ends of a piece's strength across, and its part of its file.
local function look(t)
	local g, c = t._calls.SetGradient, t._calls.SetTexCoord or { 0, 1, 0, 1 }
	return { a0 = g[2].a, a1 = g[3].a, r = g[2].r, g = g[2].g, b = g[2].b, u0 = c[1], u1 = c[2], v0 = c[3], v1 = c[4] }
end

local function foot(b)
	return b.y + b.h
end

----------------------------------------
T.test("the zone's map goes on where its heading's slice ends: one picture, there in brown, fading", function()
	local ns, on = open({ { "Silverpine Forest", 4 }, { "Winterspring", 1 } }, { place = { sub = "", real = "Silverpine Forest" } })
	local L, F = ns.Layout, ns.F
	local row, card = heading(ns, "Silverpine Forest"), on.card
	local top, down = shown(row.map.pool, "1421"), shown(card.down[1].pool, "1421")
	T.ok(#top > 0 and #top == #down, "the same pieces across")
	local mask, D, ink = card.down[1].fade, L.headMap.drawn, ns.Logic.CardInk(ns.SurfaceArt.Tones())
	T.ok(mask._texture:find("HereFade", 1, true), "one soft mask")
	for i, t in ipairs(down) do
		local a, b, x, y = look(top[i]), look(t), T.box(ns, top[i], F.list), T.box(ns, t, F.list)
		T.near(y.x, x.x, 0.01, "under the heading's own piece")
		T.near(y.w, x.w, 0.01)
		T.near(y.y, foot(x), 0.01, "from its foot")
		T.near(b.u0, a.u0, TOL, "the same strip of the map")
		T.near(b.v0, a.v1, TOL, "on from where the heading's ends")
		T.near((b.v1 - b.v0) / y.h, (a.v1 - a.v0) / x.h, TOL, "as large")
		T.near(b.a0, a.a0 * D.a, TOL, "as faint across as a drawing")
		T.near(b.a1, a.a1 * D.a, TOL)
		T.ok(t.grey == 1 and top[i].grey == 0, "its own colours gone, the heading's kept")
		T.near(b.r, ink[1] * D.lit, TOL, "drawn in the card's brown")
		T.near(b.b, ink[3] * D.lit, TOL)
		T.ok(#t._masks == 2 and t._masks[1] == mask and t._masks[2] == card.down[1].round, "fading, and cut to the round corner")
		local sub = select(2, t:GetDrawLayer())
		T.ok(sub > select(2, card.stone[1]:GetDrawLayer()) and sub <= 7, "over the card's stone")
	end
	local m, piece, box = T.box(ns, mask, F.list), T.box(ns, down[1], F.list), T.box(ns, card.base[9], F.list)
	T.near(m.y, piece.y, 0.01, "whole at the heading's foot")
	T.near(foot(piece), foot(box), 0.01, "a short card's down to the card's foot")
	T.near(m.h, L.headMap.hold, 0.01, "as if it went on: no dark band there")
	local round = T.box(ns, card.down[1].round, F.list)
	T.ok(card.down[1].round._texture:find("CardCornerFoot", 1, true), "its corner cut")
	T.near(foot(round), foot(box), 0.01, "at the card's own")
	T.near(round.x + round.w, box.x + box.w, 0.01)
end)
-- the map in its own colours behind the quests
T.catches(", nil, D and 1 or nil", "")
-- a short card's drawing squeezed to a dark band at its foot
T.catches("last and max(deep, hold) or ", "")
-- the card's map starts anew under its heading
T.catches("cut.y + cut.h, cut.w", "cut.y, cut.w")
-- a short card's map runs out of its foot
T.catches("min(deep or 0, room)", "room")

-- The user, 23 Dec: "the bright zone background" hard to read on.
T.test("no zone's map brighter than another on your card, however light it is", function()
	local ns = open({ { "Silverpine Forest", 2 }, { "Winterspring", 2 } }, { place = { sub = "", real = "Winterspring" } })
	local M = ns.Layout.headMap
	local function bright(zone, file)
		return look(shown(heading(ns, zone).map.pool, file)[1]).r
	end
	T.near(bright("Winterspring", "1452"), M.calm / M.at[1452][3], TOL, "a light one dimmed to the same")
	T.near(bright("Silverpine Forest", "1421"), ns.Layout.headSpots[1421][3] * M.bright, TOL, "another's as any in the list")
	for ui, at in pairs(M.at) do
		T.ok(at[3] > 60 and at[3] < 160, "measured: " .. ui)
	end
end)
-- a light zone's map glares behind "You are here"
T.catches("min(M.mineDim, M.calm / (p.at and p.at[3] or M.light))", "M.mineDim")

T.test("no further than the approved picture's reach, nor to the map's torn edge", function()
	local ns, on = open({ { "Winterspring", 18 } }, { place = { sub = "", real = "Winterspring" } })
	local L = ns.Layout
	local s = on.card.down[1]
	T.near(T.box(ns, shown(s.pool, "1452")[1], ns.F.list).h, L.headMap.down, 0.01, "a long list: as far as it reaches")
	T.near(T.box(ns, s.fade, ns.F.list).h, L.headMap.down, 0.01, "and faded to nothing there")
	T.ok(not s.round._texture:find("CardCorner", 1, true), "no corner there to cut")
	ns, on = open({ { "Searing Gorge", 18 } }, { place = { sub = "", real = "Searing Gorge" } })
	local v1 = look(shown(on.card.down[1].pool, "1427")[1]).v1
	T.near(v1, (669 - L.headMap.torn) / 669, TOL, "a slice near the map's foot: to its edge")
end)
-- the map's torn edge behind the quests
T.catches("(cut.mh - M.torn - cut", "(cut.mh - cut")

T.test("your card's map starts higher, so what it was picked for lies under the tag, folded too; any other zone's, where it was picked", function()
	local ns = open({ { "Silverpine Forest", 2 }, { "Winterspring", 2 } }, { place = { sub = "", real = "Winterspring" }, explored = true })
	local M = ns.Layout.headMap
	local function top(zone, file)
		return look(shown(heading(ns, zone).map.pool, file)[1]).v0 * 669
	end
	T.near(top("Winterspring", "1452"), M.at[1452][2] - M.mineUp, 0.5, "yours: under the tag")
	T.near(top("Silverpine Forest", "1421"), ns.Layout.headSpots[1421][2], 0.5, "another's: as picked")
	heading(ns, "Winterspring"):Click()
	WOW.Advance(1)
	T.near(top("Winterspring", "1452"), M.at[1452][2] - M.mineUp, 0.5, "folded: the same picture")
	local strong = look(shown(heading(ns, "Winterspring").map.pool, "1452")[2]).a0
	WOW.explored = {} -- a map with nothing explored over it, as a city's
	ns.Layout.headSpots[1452] = { 20, 400, 0.6, from = 0.5, to = 0.9 } -- the list's alone (round 55)
	WOW.Fire("MAP_EXPLORATION_UPDATED")
	WOW.Advance(1)
	T.near(top("Winterspring", "1452"), M.at[1452][2] - M.mineUp, 0.5, "the list's own start is not your card's")
	T.near(look(shown(heading(ns, "Winterspring").map.pool, "1452")[2]).a0, strong, TOL, "nor how strong it is, a city's too")
	local first = shown(heading(ns, "Winterspring").map.pool, "1452")[1]
	T.near(T.box(ns, first, heading(ns, "Winterspring")).x, ns.U(M.mine[1][1] * (ns.Layout.list.w - 2 * ns.Layout.here.card.pad)
		+ ns.Layout.here.card.pad - (ns.Layout.ls.x - ns.Layout.list.x)), 0.02, "nor where it comes in")
end)
-- your card in a city stronger than you approved it
T.catches("cut.once = spot and ", "cut.once = ")
-- your card's landmark hidden behind "You are here"
T.catches("r.here and M.mineUp or ", "")
-- the list's place moves your card's map
T.catches("not (r.here or r.place)", "not r.place")
-- your card's slice from the map's middle
T.catches("p = ui and { ui = ui, at = L.headMap.at[ui] } or false", "p = ui and { ui = ui } or false")

T.test("each heading's in a card ends at the next one's; folded, or with no picture, none", function()
	local zones = { { "Silverpine Forest", 3 }, { "Winterspring", 3 } }
	local place = { sub = "Silverpine Forest", real = "Winterspring" }
	local ns, on = open(zones, { place = place })
	local one = T.box(ns, shown(on.card.down[1].pool, "1452")[1], ns.F.list)
	local two = T.box(ns, shown(on.card.down[2].pool, "1421")[1], ns.F.list)
	local nxt = T.box(ns, shown(heading(ns, "Winterspring").map.pool, "1452")[1], ns.F.list)
	T.ok(one.y > nxt.y, "the second's under its own heading")
	T.near(foot(two), nxt.y, 0.01, "the first's to the second's top")
	heading(ns, "Silverpine Forest"):Click()
	WOW.Advance(1)
	T.eq(#shown(on.card.down[2].pool, ""), 0, "folded: none under it")
	T.ok(#shown(on.card.down[1].pool, "1452") > 0, "the other's stays")
	for _, look in ipairs({ "line", "carve" }) do
		ns, on = open(zones, { place = place, db = { texHeads = look } })
		T.eq(#shown(on.card.down[1].pool, "") + #shown(on.card.down[2].pool, ""), 0, "headings with no pictures: none: " .. look)
	end
	ns.KeepSettings({ texHeads = "map" })
	WOW.Advance(1)
	T.ok(#shown(on.card.down[1].pool, "1452") > 0, "picked again: at once")
end)
-- a town's picture on behind the zone's heading
T.catches("\t\t\tto = tops[i] - M.over\n", "")

-- The user, 23 Dec 2026: "I don't like how the color bleeds into the area below. Is it possible to just maintain that to the
-- header section?" and, the same day: "The background art doesn't continue into the … quest listing frame bit."
T.test("a dungeon's big painting is one picture from its heading on down, there in brown; its colour in the heading alone", function()
	for zone, file in pairs({ ["Blackrock Depths"] = "LOREBG-BlackrockDepths", Scholomance = "LOREBG-Scholomance" }) do
		local ns, on = open({ { zone, 8 }, { "Winterspring", 3 } }, { place = { sub = "", real = zone } })
		local B, ink = ns.Layout.headPlace.big, ns.Logic.CardInk(ns.SurfaceArt.Tones())
		local row, pool = heading(ns, zone), on.card.down[1].pool
		local top, down = shown(row.map.pool, file), shown(pool, file)
		T.ok(row.data.here and #shown(row.map.pool, "TileSandstone") > 0, zone .. ": its colour in its heading")
		T.eq(#shown(row.map.pool, "DUNGEONBUTTON"), 0, zone .. ": the small painting is not under it")
		T.ok(#top > 0 and #down > 0, zone .. ": its painting in both")
		T.eq(#shown(pool, ""), #down, zone .. ": and nothing else under it")
		local x, y, a, b = T.box(ns, top[1], ns.F.list), T.box(ns, down[1], ns.F.list), look(top[1]), look(down[1])
		T.near(y.y, foot(x), 0.01, "from the heading's foot")
		T.near(b.v0, a.v1, TOL, "on from where the heading's ends")
		T.near(b.u0, a.u0, TOL)
		T.ok(down[1].grey == 1 and top[1].grey == B.grey, "its colours gone there, nearly whole in the heading")
		T.near(b.b / b.r, ink[3] / ink[1], TOL, "in the card's brown")
		T.near(b.a1, a.a1 * B.low, TOL, "and half as strong")
		local adds = 0
		for _, t in ipairs(down) do
			adds = adds + (t.add and 1 or 0)
		end
		T.eq(adds * 2, zone == "Scholomance" and #down or 0, "a dark painting lit once more")
		local was = b.r
		ns.ListKit.LightMap(row, true)
		T.ok(look(down[1]).r > was or was == 1, "brighter with its heading")
		ns.ListKit.LightMap(row, false)
		T.near(look(down[1]).r, was, TOL)
	end
	local ns, on = open({ { "Warsong Gulch", 8 }, { "Winterspring", 3 } }, { place = { sub = "", real = "Warsong Gulch" } })
	local row = heading(ns, "Warsong Gulch")
	T.ok(row.data.here and #shown(row.map.pool, "TileSandstone") > 0, "a battleground's: its colour in its heading")
	ns.ListKit.LightMap(row, true)
	ns.KeepSettings({ texHeadsStrong = 45 })
	WOW.Advance(1)
	T.eq(#shown(on.card.down[1].pool, ""), 0, "with no big painting: the bare card")
	ns, on = open({ { "Winterspring", 3 }, { "Blackrock Depths", 3 } }, { place = { sub = "", real = "Winterspring" } })
	T.ok(#shown(on.card.down[1].pool, "1452") > 0, "fixture: a zone's map goes on down")
	WOW.place = { sub = "", real = "Blackrock Depths" }
	WOW.Say("ZONE_CHANGED_NEW_AREA")
	WOW.Advance(1)
	T.ok(heading(ns, "Blackrock Depths").data.here, "in at its door")
	T.eq(#shown(on.card.down[1].pool, "1452"), 0, "the zone's map gone from behind the quests")
	WOW.place = { sub = "", real = "Warsong Gulch" }
	WOW.Say("ZONE_CHANGED_NEW_AREA")
	WOW.Advance(1)
	T.eq(#shown(on.card.down[1].pool, ""), 0, "and the dungeon's, in a place with none")
end)
-- a dungeon's painting full strength behind the quests
T.catches("low and k * B.low or ", "")
-- a dungeon's painting grey, not brown, behind the quests
T.catches("low and ink(1) or C.", "C.")
-- the last zone's map left behind a dungeon's quests
T.catches("s.shown = deep >= M.least\n", "s.shown = deep >= M.least\n\tif p and p.pic and not big then return end\n")

T.test("it follows the strength picked and the pointer on its heading", function()
	local ns, on = open({ { "Silverpine Forest", 4 } }, { place = { sub = "", real = "Silverpine Forest" } })
	local row, pool = heading(ns, "Silverpine Forest"), on.card.down[1].pool
	local function last()
		local t = shown(pool, "1421")
		return look(t[#t])
	end
	local was = last()
	ns.KeepSettings({ texHeadsStrong = 45 })
	WOW.Advance(1)
	T.near(last().a1, was.a1 / 2, TOL, "half as strong")
	ns.ListKit.LightMap(row, true)
	T.near(last().r, was.r * ns.C.lightBright, TOL, "brighter with its heading")
	ns.Redraw({ list = true })
	T.near(last().r, was.r * ns.C.lightBright, TOL, "the list drawn again under the pointer: still")
	on.card.key = nil -- (another height)
	ns.Redraw({ list = true })
	T.near(last().r, was.r * ns.C.lightBright, TOL, "drawn again under the pointer: still")
	ns.ListKit.LightMap(row, false)
	T.near(last().r, was.r, TOL)
	ns.ListKit.LightMap(row, true)
	T.near(last().r, was.r * ns.C.lightBright, TOL, "and each time it comes back")
	ns.ListKit.LightMap(row, false)
end)
-- the strength slider leaves the card's map
T.catches("if K.RenderDowns then", "if false then")
-- the heading alone lit under the pointer
T.catches("\t\t\t\ts.hot = m.hot\n", "")
-- a draw puts the card's light out
T.catches("\t\tK.LightCard(row) -- HereMap.lua\n", "")
