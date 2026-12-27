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
	local db = opts.db or {}
	db.schema = 4
	local ns = T.Load({ db = db, cdb = opts.cdb or {} })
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
T.test("behind each opened zone's quests: from under its heading to 16 px past the last one, the list wide; a folded one has none", function()
	local ns = open({ { "Searing Gorge", 2 }, { "Silverpine Forest", 3 }, { "Winterspring", 1 } })
	local L, F = ns.Layout, ns.F
	local function check(names)
		local on = beds(ns)
		T.eq(#on, #names, "one each")
		for i, n in ipairs(names) do
			local head, last, b = T.box(ns, row(ns, n[1]), F.list), T.box(ns, row(ns, n[2]), F.list), T.box(ns, on[i], F.list)
			T.near(b.y, head.y + head.h + L.headMap.over, 0.01, "from the foot of its heading's map")
			T.near(b.y + b.h, last.y + last.h + ns.Px(16), 0.01, "to just under its last quest")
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
-- an opened zone's ground ends with its last quest's row
T.catches("K.RowH(r) + O.under ", "K.RowH(r) ")

T.test("it moves with the rows, and is laid out again only when they are", function()
	local ns = open({ { "Searing Gorge", 12 }, { "Silverpine Forest", 12 } })
	local K, F, L = ns.ListKit, ns.F, ns.Layout
	local b = F.openBeds[2]
	local was, size = T.box(ns, b, F.list).y, 0
	b.SetSize = function()
		size = size + 1
	end
	K.SetListPos(30)
	T.near(T.box(ns, b, F.list).y, was - ns.Whole(30), 0.01, "as far as the list, by whole pixels as its rows")
	local r = row(ns, "Silverpine Forest")
	T.near(T.box(ns, b, F.list).y, T.box(ns, r, F.list).y + L.zone.h + L.headMap.over, 0.01, "still under its heading")
	ns.RenderList()
	T.eq(size, 0, "the same list drawn again: nothing made anew")
end)
-- the ground between two pixels, its quests on them
T.catches("K.PlaceBeds, drawn)", "K.PlaceBeds, pos)")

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
-- a map with nothing explored half as strong
T.catches("Logic.FadeOnce(stops, a)", "stops")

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
		db = { zoneFirst = true } })
	local on = beds(ns)
	T.eq(#on, 1, "your zone has its card")
	local H, share = ns.Layout.here, ns.Layout.here.share
	H.share = 0.01 -- too tall to hold: its card scrolls with the rest
	ns.RenderList()
	T.ok(ns.ListKit.flow, "fixture: it scrolls")
	T.eq(#beds(ns), 1, "scrolling too, your zone has its card")
	H.share = share
	ns.RenderList()
	on = beds(ns)
	T.near(T.box(ns, on[1], ns.F.list).y, T.box(ns, row(ns, "Cooking"), ns.F.list).y + ns.Layout.zone.h
		+ ns.Layout.headMap.over, 0.01, "Cooking's")
	T.eq(#drawn(on[1]), 0, "no drawing")
	T.ok(on[1].base:IsShown() and on[1].base:GetAlpha() > 0.3, "its ground")
end)
-- your zone's card with a second ground behind it
T.catches("(K.flow and K.mine or 0) + ", "")

T.test("the settings: its map's strength and its ground's darkness at once; at 0 no drawing, the names as they were", function()
	local ns = open({ { "Winterspring", 3 } })
	local C, O, Logic = ns.C, ns.Layout.openZone, ns.Logic
	local ink = ns.QuestInk
	ns.QuestInk = function()
		return 0.2, 0.6, 0.2, { 0.2, 0.6, 0.2, 1 }, C.hereBright
	end
	ns.SetLook("wine")
	WOW.Advance(1)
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
	local function dark()
		return select(4, b.base:GetVertexColor())
	end
	local function want(at)
		return 1 - Logic.OpenLight(Logic.ZoneDark(at)) / Logic.ListLight(at)
	end
	ns.KeepSettings({ listLight = 75 })
	T.near(dark(), want(25), TOL, "darker than the list round it")
	ns.KeepSettings({ openMapStrong = 25 })
	T.near(most(), 1 - (1 - O.a / 2) ^ 2, TOL, "each half as strong")
	ns.KeepSettings({ openMapStrong = 0 })
	T.eq(#drawn(b), 0, "0: no drawing")
	T.near(dark(), want(25), TOL, "its ground stays")
	T.near(name(), 0.6, 0.005, "the names as they were")
	ns.KeepSettings({ listLight = 0 })
	T.near(dark(), want(100), TOL, "both as dark as they go")
	T.near(Logic.OpenDark(1, 100), 1, TOL)
	ns.KeepSettings({ openPicStrong = 0 })
	ns.KeepSettings({ openMapStrong = 25 })
	T.near(most(), 1 - (1 - O.a / 2) ^ 2, TOL, "back, whatever dungeons have")
	ns.QuestInk = ink
end)
-- a dim quest's name dim on the drawing
T.catches(" or K.OpenDrawn(q.zone)", "")
-- the opened zone stays as it is however light the list is made
T.catches("return Logic.ZoneDark(ns.ListDark())", "return 20")

-- One brightness for both since round 82: both light at its one end and dark at the other, whichever is the darker between.
T.test("the opened zone as bright as it is to be, whichever is the darker: black over the list's stone, or its own", function()
	local ns = open({ { "Winterspring", 3 } }, { db = { texList = "coll" } })
	local Logic, b = ns.Logic, beds(ns)[1]
	local function file()
		return tostring(b.base:GetTexture())
	end
	T.ok(Logic.OpenLight(ns.ZoneDark()) > Logic.ListLight(ns.ListDark()), "fixture: as it comes the list is the darker")
	T.ok(file():find("TileCollections", 1, true), "its own stone over the dark list: " .. file())
	T.eq(select(4, b.base:GetVertexColor()), 1, "whole")
	ns.KeepSettings({ listLight = 100 })
	T.ok(file():find("WHITE8X8", 1, true), "darker than the list: black over it")
	ns.KeepSettings({ listLight = 35 })
	ns.KeepSettings({ texList = "smooth" })
	T.ok(file():find("WHITE8X8", 1, true) and select(4, b.base:GetVertexColor()) == 1, "a plain ground where the list has no stone")
	local was = { Logic.OpenLight(Logic.ZoneDark(0)), Logic.ListLight(0) }
	for d = 5, 100, 5 do
		local now = { Logic.OpenLight(Logic.ZoneDark(d)), Logic.ListLight(d) }
		T.ok(now[1] < was[1] and now[2] < was[2], d .. ": each step darker, both")
		was = now
	end
end)
-- Round 67 (docs/decisions/panel-texture.md): the picture worked into the list's stone is one size in one place; the rows cover it.
-- Where a texture showing it lies on the panel, and the part of the picture it shows: the same share of each.
local function placed(ns, t, from, note)
	local H, box = ns.Layout.list.h, T.box(ns, t, ns.F.listHolder)
	local c = (t._calls or {}).SetTexCoord or { 0, 1, 0, 1 }
	T.near(c[1], 0, TOL, note .. ": from its left")
	T.near(c[2], 1, TOL, note .. ": to its right")
	T.near(c[3], box.y / H, 1e-5, note .. ": its own part, at the top")
	T.near(c[4], (box.y + box.h) / H, 1e-5, note .. ": and at the foot")
	T.near(box.y, from, 0.01, note .. ": from there")
end

local function foot(ns, i)
	local b = T.box(ns, beds(ns)[i], ns.F.listHolder)
	return b.y + b.h
end

T.test("the list's picture: never behind the quests or a heading while the zones have their maps; from the last one's foot, put", function()
	for _, heads in ipairs({ "map", "paper", "line" }) do
		local ns = open({ { "Searing Gorge", 3 }, { "Winterspring", 2 } }, { db = { texList = "lionTop", texHeads = heads } })
		local art = ns.F.listSurf.art
		T.ok(art:IsShown(), "under a short list")
		placed(ns, art, foot(ns, 2), heads)
		for _, b in ipairs(beds(ns)) do
			T.ok(not (b.art and b.art:IsShown()), heads .. ": none on a zone's ground")
		end
		local was = T.box(ns, art, ns.F.listHolder).y
		row(ns, "Searing Gorge"):Click()
		WOW.Advance(1)
		T.ok(T.box(ns, art, ns.F.listHolder).y < was - 10, heads .. ": more of it bare")
		placed(ns, art, foot(ns, 1), heads .. ", one folded")
		row(ns, "Winterspring"):Click()
		WOW.Advance(1)
		local last = T.box(ns, row(ns, "Winterspring"), ns.F.listHolder)
		placed(ns, art, last.y + last.h + ns.Layout.zone.over, heads .. ", all folded")
	end
	local ns = open({ { "Winterspring", 40 } }, { db = { texList = "book" } })
	T.ok(not (ns.F.listSurf.art and ns.F.listSurf.art:IsShown()), "a full list: nowhere")
end)
-- the list's picture behind the quests and headings
T.catches("K.ArtThroughout() and 0 or min(rowsEnd(from), L.list.h)", "0")

T.test("both at 0: the picture behind the quests too, where the panel has it, however the list scrolls; not behind headings", function()
	local ns = open({ { "Searing Gorge", 14 }, { "Winterspring", 14 } }, { db = { texList = "book" } })
	local Logic, K = ns.Logic, ns.ListKit
	ns.KeepSettings({ openMapStrong = 0 })
	ns.KeepSettings({ openPicStrong = 0 })
	local function check(note)
		for i, b in ipairs(beds(ns)) do
			T.ok(b.art:IsShown() and tostring(b.art:GetTexture()):find("ListBook", 1, true), note)
			placed(ns, b.art, T.box(ns, b, ns.F.listHolder).y, note .. ", " .. i)
		end
	end
	check("as it opens")
	K.SetListPos(37)
	check("scrolled")
	K.SetListPos(1e6)
	check("at its end")
	T.ok(not ns.F.listSurf.art:IsShown(), "the panel itself, behind the headings: plain stone")
	local lit = beds(ns)[1].art
	T.near((lit:GetVertexColor()), ns.SurfaceArt.Tones().light[1] * Logic.OpenLight(20), TOL, "as dark as the ground there")
	ns.KeepSettings({ openMapStrong = 50 })
	T.ok(not beds(ns)[1].art:IsShown(), "the maps back: plain stone")
	ns.KeepSettings({ openMapStrong = 0 })
	ns.KeepSettings({ texList = "coll" })
	T.ok(not beds(ns)[1].art:IsShown(), "Collections: no picture")
end)
-- the picture behind the quests scrolls away with them
T.catches("\t\t\tplacePicture(blocks[i].on, y)\n", "")

T.test("with headings of stone and nothing behind the quests the picture is whole, on the panel; on a zone's own ground only where that hides it", function()
	local ns = open({ { "Winterspring", 3 } }, { db = { texList = "signSide", listLight = 75, texHeads = "carve", openMapStrong = 0, openPicStrong = 0 } })
	local b, art = beds(ns)[1], ns.F.listSurf.art
	placed(ns, art, 0, "whole")
	T.ok(not (b.art and b.art:IsShown()), "seen through the zone's shade")
	ns.KeepSettings({ listLight = 35 })
	T.ok(b.art:IsShown(), "its own stone over a darker list: the picture on it")
	ns.KeepSettings({ texHeads = "map" })
	placed(ns, art, foot(ns, 1), "headings with maps")
end)

T.test("a short list: a soft shadow under its last zone on the bare panel; none where the list fills it", function()
	local ns = open({ { "Winterspring", 2 } })
	local W, F = ns.Layout.openZone.fall, ns.F
	T.ok(F.listFall[1]:IsShown() and F.listFall[2]:IsShown(), "under it")
	local b, t = T.box(ns, beds(ns)[1], F.listHolder), T.box(ns, F.listFall[1], F.listHolder)
	T.near(t.y, b.y + b.h + W[1][1], 0.6, "from its foot")
	T.near(t.w, ns.Layout.list.w, 0.01, "the panel's width")
	ns = open({ { "Winterspring", 40 } })
	T.ok(not ns.F.listFall or not ns.F.listFall[1]:IsShown(), "a full list has none")
end)

----------------------------------------
-- The list glides to a zone just opened (the user, 23 Dec 2026: "smoothly scroll down so as the zone is fully in view and
-- its quests are fully in view each time")
----------------------------------------
local MANY = {}
for i = 1, 18 do
	MANY[i] = 6
end

local function folded(counts)
	local zones, closed = {}, {}
	for i, n in ipairs(counts) do
		zones[i] = { "Zone " .. i, n }
		closed["Zone " .. i] = true
	end
	local ns = open(zones, { cdb = { closed = closed } })
	return ns, 2 * ns.Layout.row.h -- the fades' height
end

-- Zone i from its heading's map to its ground's foot, down the list's area.
local function extent(ns, i, last)
	local head, foot = T.box(ns, row(ns, "Zone " .. i), ns.F.listArea), T.box(ns, row(ns, "Quest " .. last), ns.F.listArea)
	return head.y - ns.Layout.headMap.over, foot.y + foot.h + ns.Layout.openZone.under
end

T.test("a zone opened near the foot: the list glides down until its last quest is clear of the fade, no further", function()
	local ns, clear = folded(MANY)
	T.eq(ns.ListKit.ListPos(), 0, "fixture: at the top")
	row(ns, "Zone 16"):Click()
	T.eq(ns.ListKit.ListPos(), 0, "opened where it is")
	local at, steps = 0, 0
	for _ = 1, 30 do
		WOW.Advance(1 / 60)
		local pos = ns.ListKit.ListPos()
		T.ok(pos >= at, "only ever down")
		steps, at = steps + (pos > at and 1 or 0), pos
	end
	T.ok(steps > 8, "over many frames, not in a jump: " .. steps)
	local _, foot = extent(ns, 16, 90096)
	T.near(foot, ns.Layout.ls.h - clear, ns.Pixel() / 2 + 0.01, "all of it in view, clear of the fade")
	row(ns, "Zone 16"):Click()
	WOW.Advance(1)
	row(ns, "Zone 2"):Click()
	WOW.Advance(1)
	T.eq(ns.ListKit.ListPos(), 0, "one all in view as it opens moves nothing")
end)
-- an opened zone jumped to
T.catches('ns.Glide("list", listPos, setListPos, to - pos, maxPos(), OPEN_TIME', "setListPos(to")

T.test("a zone too tall for the list: from its heading on, clear of the top's fade; one cut off at the top comes down", function()
	local ns, clear = folded({ 6, 6, 6, 6, 6, 40, 6, 6 })
	row(ns, "Zone 6"):Click()
	WOW.Advance(1)
	local head = T.box(ns, row(ns, "Zone 6"), ns.F.listArea).y - ns.Layout.headMap.over
	T.near(head, clear, ns.Pixel() / 2 + 0.01, "its heading under the fade")
	ns.ListKit.SetListPos(ns.ListKit.ListPos() - 0.5 * clear) -- Zone 5 half in the fade
	local five = row(ns, "Zone 5")
	T.ok(T.box(ns, five, ns.F.listArea).y < clear, "fixture")
	five:Click()
	WOW.Advance(1)
	local top = extent(ns, 5, 90030)
	T.near(top, clear, ns.Pixel() / 2 + 0.01, "down out of it")
end)
-- a tall zone's heading scrolled away
T.catches("clear), top - clear, ", "clear), ")

T.test("the glide to an opened zone: from the row's menu too, never for one shut, and the wheel takes over from it", function()
	local ns, clear = folded(MANY)
	local went = {}
	local show = ns.ListKit.ShowZone
	ns.ListKit.ShowZone = function(zone)
		went[#went + 1] = zone
		show(zone)
	end
	local items, root = {}, { CreateTitle = function() end, CreateDivider = function() end }
	function root.CreateButton(_, text, fn)
		items[text] = fn
	end
	MenuUtil = { CreateContextMenu = function(_, make)
		make(nil, root)
	end }
	WOW.RunScript(row(ns, "Zone 16"), "OnClick", "RightButton")
	items.Expand()
	T.same(went, { "Zone 16" }, "by the menu")
	WOW.Advance(1)
	local _, foot = extent(ns, 16, 90096)
	T.near(foot, ns.Layout.ls.h - clear, ns.Pixel() / 2 + 0.01)
	row(ns, "Zone 16"):Click()
	T.eq(ns.GlideLeft("list"), 0, "shut: no glide")
	WOW.Advance(1)
	row(ns, "Zone 16"):Click()
	WOW.Advance(0.05)
	local mid = ns.ListKit.ListPos()
	WOW.RunScript(ns.F.list, "OnMouseWheel", 1)
	WOW.Advance(1)
	T.ok(ns.ListKit.ListPos() ~= mid and ns.GlideLeft("list") == 0, "the wheel goes on from there")
end)
