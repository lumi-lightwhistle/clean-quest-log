-- openzone (round 56, the user's pick "14", 23 Dec 2026, docs/decisions/open-zone.md): behind an opened
-- zone's quests the list darker, and on it the zone's map, faint and in brown, on from where its heading's slice ends; a
-- dungeon's big painting; its setting (UI/List/OpenZone.lua, L.openZone).
local TOL = 1e-6
local MAPS = { [1452] = "Winterspring", [1421] = "Silverpine Forest", [1427] = "Searing Gorge" }

-- zones: { name, how many quests } each. opts: db, place (your zone), explored (all of every map).
local function open(zones, opts)
	opts = opts or {}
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
		[2717] = { "Molten Core" } } } })
	WOW.areaNames = { [1584] = "Blackrock Depths", [2717] = "Molten Core" }
	WOW.mapInfo = {}
	for ui, name in pairs(MAPS) do
		WOW.mapInfo[ui] = { name = name, mapType = 3 }
		WOW.mapArt[ui] = { layer = { layerWidth = 1004, layerHeight = 669, tileWidth = 1004, tileHeight = 669 }, tiles = { ui } }
	end
	C_MapExplorationInfo = opts.explored and { GetExploredMapTextures = function(ui)
		return { { textureWidth = 1004, textureHeight = 669, offsetX = 0, offsetY = 0, fileDataIDs = { ui + 9000 } } }
	end } or {}
	WOW.place = opts.place
	local ns = T.Load({ db = opts.db or {}, cdb = {} })
	ns.Show()
	WOW.Advance(1)
	return ns
end

local function row(ns, name)
	for _, r in ipairs(ns.F.rows) do
		local d = r:IsShown() and r.data
		if d and (d.zone or d.q and d.q.title) == name then
			return r
		end
	end
	T.fail("no row " .. name)
end

local function beds(ns)
	local out = {}
	for _, b in ipairs(ns.F.openBeds) do
		if b:IsVisible() then
			out[#out + 1] = b
		end
	end
	return out
end

local function drawn(b)
	local out = {}
	for _, t in ipairs(b.m.pool) do
		if t:IsShown() then
			out[#out + 1] = t
		end
	end
	return out
end

-- A piece's strength at both ends, its colour, its part of its file.
local function look(t)
	local g, c = t._calls.SetGradient, t._calls.SetTexCoord
	return { a0 = g[2].a, a1 = g[3].a, r = g[3].r, g = g[3].g, b = g[3].b, u0 = c[1], u1 = c[2], v0 = c[3], v1 = c[4] }
end

----------------------------------------
T.test("behind each opened zone's quests: from under its heading to 8 px past the last one, the list wide; a folded one has none", function()
	local ns = open({ { "Searing Gorge", 2 }, { "Silverpine Forest", 3 }, { "Winterspring", 1 } })
	local L, F = ns.Layout, ns.F
	local function check(names)
		local on = beds(ns)
		T.eq(#on, #names, "one each")
		for i, n in ipairs(names) do
			local head, last, b = T.box(ns, row(ns, n[1]), F.list), T.box(ns, row(ns, n[2]), F.list), T.box(ns, on[i], F.list)
			T.near(b.y, head.y + head.h + L.headMap.over, 0.01, "from the foot of its heading's map")
			T.near(b.y + b.h, last.y + last.h + ns.Px(8), 0.01, "to just under its last quest")
			T.near(b.x, L.ls.x - L.list.x, 0.01)
			T.near(b.w, L.ls.w, 0.01, "the list's whole width")
			T.ok(on[i]:GetFrameLevel() < row(ns, n[1]):GetFrameLevel(), "under the rows")
			T.eq(on[i]:GetParent():GetParent(), F.listArea, "cut off with them at the list's ends")
		end
	end
	check({ { "Searing Gorge", "Quest 90002" }, { "Silverpine Forest", "Quest 90005" }, { "Winterspring", "Quest 90006" } })
	row(ns, "Silverpine Forest"):Click()
	WOW.Advance(1)
	check({ { "Searing Gorge", "Quest 90002" }, { "Winterspring", "Quest 90006" } })
end)

T.test("it moves with the rows, and is laid out again only when they are", function()
	local ns = open({ { "Searing Gorge", 12 }, { "Silverpine Forest", 12 } })
	local K, F, L = ns.ListKit, ns.F, ns.Layout
	local b = F.openBeds[2]
	local was, size = T.box(ns, b, F.list).y, 0
	b.SetSize = function()
		size = size + 1
	end
	K.SetListPos(30)
	T.near(T.box(ns, b, F.list).y, was - 30, 0.01, "as far as the list")
	local r = row(ns, "Silverpine Forest")
	T.near(T.box(ns, b, F.list).y, T.box(ns, r, F.list).y + L.zone.h + L.headMap.over, 0.01, "still under its heading")
	ns.RenderList()
	T.eq(size, 0, "the same list drawn again: nothing made anew")
end)

-- The client lays what you explored over the bare map, each as strong as the approved picture's two; the bare map alone as
-- strong as both.
T.test("the zone's map goes on where its heading's slice ends: one picture, there faint and in brown", function()
	for _, both in ipairs({ false, true }) do
		local ns = open({ { "Silverpine Forest", 3 } }, { explored = both })
		local L, Logic = ns.Layout, ns.Logic
		local O, b, slice = L.openZone, beds(ns)[1], nil
		for _, t in ipairs(row(ns, "Silverpine Forest").map.pool) do
			if t:IsShown() and tostring(t:GetTexture()):find("1421", 1, true) then
				slice = slice or look(t)
			end
		end
		local ink, dim = Logic.CardInk(ns.SurfaceArt.Tones(), true), O.lit * O.even / O.at[1421]
		local strong, files, most, foot = both and O.a or 1 - (1 - O.a) ^ 2, {}, 0, 0
		for _, t in ipairs(drawn(b)) do
			local p = look(t)
			files[tostring(t:GetTexture())] = true
			T.near(p.v0, slice.v1, both and 0.35 or TOL, "on from where the heading's ends")
			T.eq(t.grey, 1, "none of its own colour")
			T.near(p.r, ink[1] * dim, TOL, "in brown")
			T.near(p.b, ink[3] * dim, TOL)
			most, foot = math.max(most, p.a0, p.a1), T.box(ns, t, b).h
		end
		T.same(files, both and { ["1421"] = true, ["10421"] = true } or { ["1421"] = true }, "the map, and what you explored of it")
		T.near(most, strong, TOL, "as strong as the approved picture at its right end")
		T.near(foot, T.box(ns, b, b).h, 0.01, "down to the ground's foot")
		T.ok(not b.m.fade._texture:find("HereFade", 1, true), "cut off there with it, not faded")
		T.ok(ink[2] < ink[1] and ink[3] < ink[2], "brown")
	end
end)

T.test("only the zones in view have one; one scrolled into view gets its own", function()
	local ns = open({ { "Searing Gorge", 26 }, { "Silverpine Forest", 26 }, { "Winterspring", 26 } })
	local K, F = ns.ListKit, ns.F
	T.eq(#beds(ns), 1, "the first fills the list")
	local kept = beds(ns)[1]
	local head = K.tops[28] -- Silverpine Forest's
	K.SetListPos(head - 200)
	T.eq(#beds(ns), 2, "two in view")
	T.ok(kept:IsVisible(), "the first keeps the one it had")
	local at, mine = T.box(ns, row(ns, "Silverpine Forest"), F.list), nil
	for _, b in ipairs(beds(ns)) do
		mine = mine or math.abs(T.box(ns, b, F.list).y - at.y - ns.Layout.zone.h - ns.Layout.headMap.over) < 0.01 and b
	end
	T.ok(mine and tostring(drawn(mine)[1]:GetTexture()) == "1421", "its own map under its heading")
	K.SetListPos(1e6)
	T.eq(#beds(ns), 1, "at the end: the last one's alone")
	T.eq(tostring(drawn(beds(ns)[1])[1]:GetTexture()), "1452")
	T.ok(#F.openBeds <= 2, "none made beyond those in view at once")
end)

T.test("a long zone's fades out as far down as the approved picture's, or at the map's torn edge", function()
	local ns = open({ { "Winterspring", 18 } })
	local L = ns.Layout
	local b = beds(ns)[1]
	T.near(T.box(ns, drawn(b)[1], b).h, L.openZone.down, 0.01, "as far as it reaches")
	T.ok(b.m.fade._texture:find("HereFade", 1, true), "softly")
	T.near(T.box(ns, b.m.fade, b).h, L.openZone.down, 0.01, "gone there")
	T.ok(T.box(ns, b.base, b).h > L.openZone.down, "the ground goes on")
	ns.Layout.headSpots[1452] = { 20, 500, 0.6 }
	WOW.Fire("MAP_EXPLORATION_UPDATED")
	WOW.Advance(1)
	T.near(look(drawn(b)[1]).v1, (669 - L.headMap.torn) / 669, TOL, "a place near the map's foot: to its edge")
	ns.Layout.headSpots[1452] = { 20, 610, 0.6 }
	WOW.Fire("MAP_EXPLORATION_UPDATED")
	WOW.Advance(1)
	T.eq(#drawn(b), 0, "no room under it: the ground alone")
end)

T.test("every map as light as another, however light it is", function()
	local ns = open({ { "Winterspring", 1 } })
	local O, L = ns.Layout.openZone, ns.Layout
	for ui in pairs(L.headSpots) do
		T.ok(O.at[ui], "measured: " .. ui)
	end
	for ui, light in pairs(O.at) do
		T.ok(L.headSpots[ui] and light > 0.3 and light < 1, "a zone's: " .. ui)
	end
	for _, p in pairs(L.headPlace.at) do
		local name = p.big and p.big.file:match("LOREBG%-(%w+)$")
		T.ok(not name or O.big.at[name] or name:find("AhnQiraj"), "a painting's: " .. tostring(name))
	end
end)

T.test("a dungeon's or raid's big painting, its landmark by the right end; its colour stays in the heading", function()
	local ns = open({ { "Blackrock Depths", 2 }, { "Molten Core", 2 } })
	local L = ns.Layout
	local Z, B = L.openZone.big, L.headPlace.big
	for i, name in ipairs({ "BlackrockDepths", "MoltenCore" }) do
		local b = beds(ns)[i]
		local at, all = Z.at[name], drawn(b)
		T.ok(#all > 0 and all[1]:GetTexture():find("LOREBG-" .. name, 1, true), "its painting")
		local last, box = look(all[#all]), T.box(ns, all[#all], b)
		T.near(box.x + box.w, L.ls.w, 0.01, "to the list's side")
		local u = last.u1 - Z.x / B.k / B.art[5]
		T.near(u, (B.art[1] + at[1]) / B.art[5], TOL, "its landmark that far in")
		T.near(last.v0, (B.art[2] + at[2]) / B.art[6], TOL, "from its own height")
		T.eq(all[1].grey, 1)
		T.ok(last.r > last.g and last.g > last.b, "in the same brown")
		T.near(look(all[1]).a0, 0, TOL, "coming in softly")
	end
end)

T.test("a heading with no picture (a profession): the ground alone; none behind your zone, which has its card", function()
	local ns = open({ { "Cooking", 2 }, { "Winterspring", 2 } }, { place = { sub = "", real = "Winterspring" },
		db = { zoneFirst = true, zoneHold = false } })
	local on = beds(ns)
	T.eq(#on, 1, "your zone has its card")
	T.near(T.box(ns, on[1], ns.F.list).y, T.box(ns, row(ns, "Cooking"), ns.F.list).y + ns.Layout.zone.h
		+ ns.Layout.headMap.over, 0.01, "Cooking's")
	T.eq(#drawn(on[1]), 0, "no drawing")
	T.ok(on[1].base:IsShown() and on[1].base:GetAlpha() > 0.3, "its ground")
end)

T.test("the setting: Plain takes the drawing away and leaves the names as they were; its strength and the ground's, at once", function()
	local ns = open({ { "Winterspring", 3 } })
	local C, O, Logic = ns.C, ns.Layout.openZone, ns.Logic
	local rgb = ns.QuestTitleRGB
	ns.QuestTitleRGB = function()
		return 0.2, 0.6, 0.2
	end
	ns.Repaint()
	local function name()
		return select(2, row(ns, "Quest 90001").title:GetTextColor())
	end
	local function most()
		local a = 0
		for _, t in ipairs(drawn(beds(ns)[1])) do
			a = math.max(a, look(t).a0, look(t).a1)
		end
		return a
	end
	local b = beds(ns)[1]
	T.near(most(), 1 - (1 - O.a) ^ 2, TOL, "a bare map: as strong as two")
	T.near(name(), 0.6 * C.hereBright, 0.005, "a dim name a little brighter on the drawing")
	T.near(b.base:GetAlpha(), O.deep, TOL, "as dark as the approved picture")
	ns.SetTex("open", "strong", 50)
	T.near(most(), 1 - (1 - O.a / 2) ^ 2, TOL, "each half as strong")
	ns.SetTex("open", "look", "plain")
	T.eq(#drawn(b), 0, "Plain: no drawing")
	T.near(b.base:GetAlpha(), O.deep, TOL, "its ground stays")
	T.near(name(), 0.6, 0.005, "the names as they were")
	ns.SetTex("open", "dark", 100)
	T.near(b.base:GetAlpha(), 1 - (1 - O.deep) ^ 2, TOL, "as if twice")
	ns.SetTex("open", "dark", 0)
	T.near(b.base:GetAlpha() + select(4, b.lip:GetVertexColor()), 0, TOL, "0%: as the rest of the list")
	T.near(Logic.OpenDark(1, 100), 1, TOL)
	ns.SetTex("open", "look", "faint")
	T.ok(#drawn(b) > 0, "back")
	ns.QuestTitleRGB = rgb
end)
